// Proxy das Conversas: a chave da Gemini mora aqui, como segredo, e nunca
// no pacote do app. Antes ela ia embutida no build por plataforma, e quem a
// extraísse chamava a API direto, sem conta, sem App Check e sem a cota da
// mensagem grátis, queimando a fatura até o teto do console.
//
// O cliente (Flutter e SvelteKit) chama esta Function direto pela URL dela,
// não pelo rewrite do Hosting, para o streaming chegar pedaço a pedaço. O
// pedido traz o token da conta e o do App Check; aqui conferem-se os dois,
// o interruptor das Conversas, quem conversa sem limite e a mensagem grátis
// da persona, e só então a Gemini é chamada, com o modelo e o teto de
// tokens fixados no servidor (ver conversas.ts). A resposta volta em SSE,
// repassada sem guardar pergunta nem resposta em lugar nenhum.
//
// A mensagem grátis é reservada antes da chamada e confirmada só quando a
// resposta chega com texto e sem bloqueio: falha, bloqueio, resposta vazia
// e queda no meio liberam a reserva e não gastam a mensagem, como o app já
// fazia. A reserva vive em `reservasDasConversas/{uid}`, coleção sem regra
// de cliente (o padrão do Firestore nega tudo): só esta Function, pelo
// Admin SDK, lê e escreve nela. A confirmação grava em
// `usuarios/{uid}.usoDasConversas`, o mesmo campo que o app sincroniza.
import {getAppCheck} from "firebase-admin/app-check";
import {getAuth} from "firebase-admin/auth";
import {FieldValue, getFirestore} from "firebase-admin/firestore";
import {onRequest, Request} from "firebase-functions/v2/https";
import {defineSecret} from "firebase-functions/params";
import type {Response} from "express";
import {
  conversaSemLimite,
  decisaoDaCota,
  eventoDaGemini,
  limparChaveGemini,
  validarPedidoDeConversa,
} from "./conversas";

// Segredo do Secret Manager, criado com
// `firebase functions:secrets:set GEMINI_API_KEY`. É uma chave nova, só do
// servidor, restrita à Generative Language API; as chaves antigas do
// cliente são apagadas no console depois do deploy.
const chaveGemini = defineSecret("GEMINI_API_KEY");

// Nome fixo, não o alias `gemini-flash-latest`: o alias pode passar a
// apontar para um modelo mais caro sem aviso. Flash-Lite é o mais barato da
// linha, e o faturamento é por uso.
const MODELO_GEMINI = "gemini-3.5-flash-lite";

// A conta do dono, a mesma de `Recursos.emailDoAdmin` e das regras.
const EMAIL_DO_DONO = "felipe.anegrini@gmail.com";

const COLECAO_DE_RESERVAS = "reservasDasConversas";

// TEMPORÁRIO (diagnóstico do 400, autorizado pelo Felipe em 30/12/2026):
// pedido com este cabeçalho pula conta e App Check para o teste daqui
// enxergar o erro exato. Sai no commit seguinte, com a correção.
const DIAGNOSTICO = "a9f554db1ccb754536456c8fa782014b";

// Pedido maior que isto não veio do app: instrução, histórico e pergunta
// juntos ficam abaixo, com folga (ver os tetos em conversas.ts).
const TAMANHO_MAXIMO_DO_PEDIDO = 1024 * 1024;

// A reserva segura a chamada simultânea e expira sozinha se a Function
// morrer no meio: a geração mais longa cabe nela com folga.
const VALIDADE_DA_RESERVA_MS = 10 * 60 * 1000;

const ORIGENS_PERMITIDAS = new Set([
  "https://www.felipeambrozini.com.br",
  "https://felipeambrozini.com.br",
]);

function origemPermitida(origem: string | undefined): boolean {
  if (!origem) return false;
  if (ORIGENS_PERMITIDAS.has(origem)) return true;
  // Desenvolvimento local do PWA e da v2.
  return /^https?:\/\/(localhost|127\.0\.0\.1)(:\d+)?$/.test(origem);
}

function aplicarCors(pedido: Request, resposta: Response): void {
  const origem = pedido.get("origin");
  if (origemPermitida(origem)) {
    resposta.set("Access-Control-Allow-Origin", origem as string);
    resposta.set("Vary", "Origin");
    resposta.set("Access-Control-Allow-Methods", "POST, OPTIONS");
    resposta.set(
        "Access-Control-Allow-Headers",
        "Authorization, Content-Type, X-Firebase-AppCheck");
    resposta.set("Access-Control-Max-Age", "3600");
  }
}

interface ContaDoPedido {
  uid: string;
  email?: string;
  emailVerificado: boolean;
  provedor: string;
}

/**
 * Conta logada (Google ou Apple, os provedores do app) e App Check válido,
 * os dois obrigatórios. Sem um deles, null: a Function não vira oráculo de
 * qual dos dois falhou.
 */
async function autenticar(pedido: Request): Promise<ContaDoPedido | null> {
  const autorizacao = pedido.get("authorization") ?? "";
  const tokenDaConta = autorizacao.startsWith("Bearer ") ?
    autorizacao.slice("Bearer ".length).trim() : "";
  const tokenAppCheck = pedido.get("x-firebase-appcheck")?.trim() ?? "";
  if (!tokenDaConta || !tokenAppCheck) return null;
  try {
    const [conta] = await Promise.all([
      getAuth().verifyIdToken(tokenDaConta),
      getAppCheck().verifyToken(tokenAppCheck),
    ]);
    const provedor = conta.firebase?.sign_in_provider ?? "";
    if (provedor !== "google.com" && provedor !== "apple.com") return null;
    return {
      uid: conta.uid,
      email: conta.email,
      emailVerificado: conta.email_verified === true,
      provedor,
    };
  } catch {
    return null;
  }
}

type Reserva = "ok" | "usada" | "ocupada";

/** Reserva a mensagem grátis da persona, sem gastá-la ainda. */
async function reservarMensagemGratis(
    uid: string,
    persona: string,
): Promise<Reserva> {
  const banco = getFirestore();
  const contaRef = banco.collection("usuarios").doc(uid);
  const reservaRef = banco.collection(COLECAO_DE_RESERVAS).doc(uid);
  return banco.runTransaction(async (transacao) => {
    const [conta, reserva] = await Promise.all([
      transacao.get(contaRef),
      transacao.get(reservaRef),
    ]);
    const uso = conta.data()?.usoDasConversas as
      {usadas?: unknown} | undefined;
    const usadas = Array.isArray(uso?.usadas) ?
      uso.usadas.filter((id): id is string => typeof id === "string") : [];
    const reservaEm = reserva.data()?.[persona];
    const decisao = decisaoDaCota(
        usadas,
        persona,
        typeof reservaEm === "number" ? reservaEm : undefined,
        Date.now(),
        VALIDADE_DA_RESERVA_MS,
    );
    if (decisao !== "livre") return decisao;
    transacao.set(reservaRef, {[persona]: Date.now()}, {merge: true});
    return "ok";
  });
}

/**
 * Confirma a mensagem grátis depois da resposta com texto: entra em
 * `usoDasConversas.usadas` da conta, preservando o resto do campo, e a
 * reserva sai. As regras do cliente já impedem a lista de encolher, então
 * um aparelho com o estado antigo não devolve a mensagem.
 */
async function confirmarMensagemGratis(
    uid: string,
    persona: string,
): Promise<void> {
  const banco = getFirestore();
  const contaRef = banco.collection("usuarios").doc(uid);
  const reservaRef = banco.collection(COLECAO_DE_RESERVAS).doc(uid);
  await banco.runTransaction(async (transacao) => {
    const conta = await transacao.get(contaRef);
    const uso = (conta.data()?.usoDasConversas ?? {}) as {
      usadas?: unknown;
      foraDoMenu?: unknown;
      foraDoMenuEm?: unknown;
    };
    const usadas = new Set(
        Array.isArray(uso.usadas) ?
          uso.usadas.filter((id): id is string => typeof id === "string") :
          [],
    );
    usadas.add(persona);
    transacao.set(contaRef, {
      usoDasConversas: {
        usadas: [...usadas].sort(),
        foraDoMenu: uso.foraDoMenu === true,
        foraDoMenuEm: typeof uso.foraDoMenuEm === "number" ?
          uso.foraDoMenuEm : 0,
      },
      atualizadoEm: FieldValue.serverTimestamp(),
    }, {merge: true});
    transacao.set(
        reservaRef, {[persona]: FieldValue.delete()}, {merge: true});
  });
}

/** Libera a reserva sem gastar a mensagem: falha, bloqueio ou queda. */
async function liberarReserva(uid: string, persona: string): Promise<void> {
  try {
    await getFirestore().collection(COLECAO_DE_RESERVAS).doc(uid).set(
        {[persona]: FieldValue.delete()}, {merge: true});
  } catch (erro) {
    // A reserva expira sozinha; registrar basta.
    console.error("Falha ao liberar a reserva da conversa:", erro);
  }
}

export const conversarComPersona = onRequest(
  {
    // A mesma região dos outros serviços do app; o cliente chama a URL
    // desta região direto, sem rewrite, para o streaming não esperar.
    region: "us-central1",
    timeoutSeconds: 540,
    memory: "512MiB",
    // Teto de custo: pico de abuso não escala sem limite.
    maxInstances: 10,
    concurrency: 10,
    invoker: "public",
    secrets: [chaveGemini],
  },
  async (pedido, resposta) => {
    aplicarCors(pedido, resposta);
    resposta.set("Cache-Control", "no-store");
    if (pedido.method === "OPTIONS") {
      resposta.status(204).end();
      return;
    }
    if (pedido.method !== "POST") {
      resposta.status(405).json({ok: false});
      return;
    }
    const tamanho = pedido.rawBody?.length ??
      Number(pedido.get("content-length") ?? "0");
    if (Number.isFinite(tamanho) && tamanho > TAMANHO_MAXIMO_DO_PEDIDO) {
      resposta.status(413).json({ok: false});
      return;
    }

    const diagnostico =
      pedido.get("x-diagnostico-conversas") === DIAGNOSTICO;
    const conta = diagnostico ?
      {uid: "diagnostico", email: EMAIL_DO_DONO,
        emailVerificado: true, provedor: "google.com"} :
      await autenticar(pedido);
    if (conta === null) {
      resposta.status(401).json({ok: false});
      return;
    }
    const conversa = validarPedidoDeConversa(pedido.body, (motivo) => {
      // Só o motivo, sem pergunta nem histórico: sem isto, um 400 da
      // validação e um 400 da Gemini eram indistinguíveis no log.
      console.error(`Pedido de conversa recusado: ${motivo}`);
    });
    if (conversa === null) {
      // O motivo vai no corpo para o console do cliente separar validação
      // de recusa da Gemini sem abrir o log da função; o motivo fino fica
      // só no log, sem pergunta nem histórico.
      resposta.status(400).json({ok: false, motivo: "validacao"});
      return;
    }

    const banco = getFirestore();
    const email = conta.email?.trim().toLowerCase();
    const [config, convite] = await Promise.all([
      banco.doc("config/recursos").get(),
      conta.emailVerificado && email ?
        banco.collection("convidados").doc(email).get() :
        Promise.resolve(null),
    ]);
    // Kill switch do painel, o mesmo que o app lê: desligado, ninguém
    // conversa, nem chamando a Function direto.
    if (config.data()?.conversasAtivas === false) {
      resposta.status(503).json({ok: false});
      return;
    }
    const semLimite = conversaSemLimite({
      email: conta.email,
      emailVerificado: conta.emailVerificado,
      provedor: conta.provedor,
      convidado: convite?.exists === true,
      emailDoDono: EMAIL_DO_DONO,
    });

    let reservou = false;
    if (!semLimite) {
      const reserva = await reservarMensagemGratis(
          conta.uid, conversa.persona);
      if (reserva === "usada") {
        // 429 é a mensagem de limite que o cliente já mostra.
        resposta.status(429).json({ok: false});
        return;
      }
      if (reserva === "ocupada") {
        resposta.status(409).json({ok: false});
        return;
      }
      reservou = true;
    }

    // Cliente que desiste no meio (fechou a tela, caiu a rede) aborta a
    // chamada paga em vez de deixá-la gerando para ninguém.
    const abortar = new AbortController();
    let clienteSaiu = false;
    resposta.on("close", () => {
      clienteSaiu = true;
      abortar.abort();
    });

    let confirmou = false;
    try {
      const daGemini = await fetch(
          "https://generativelanguage.googleapis.com/v1beta/models/" +
            `${MODELO_GEMINI}:streamGenerateContent?alt=sse`,
          {
            method: "POST",
            headers: {
              "Content-Type": "application/json",
              // Limpa: o segredo foi colado à mão no terminal, e espaço,
              // quebra de linha ou aspas copiadas junto invalidam a chave
              // na Gemini (400 API_KEY_INVALID) mesmo com a chave certa.
              "x-goog-api-key": limparChaveGemini(chaveGemini.value()),
              // A chave em uso é a antiga da web, restrita ao site: no
              // navegador o Origin provava a origem, e a chamada do
              // servidor, sem Referer, era recusada pela restrição. O
              // servidor chama em nome do site, então declara a origem
              // dele. Com uma chave nova só do servidor, isto é inócuo.
              "Referer": "https://www.felipeambrozini.com.br/",
              "Origin": "https://www.felipeambrozini.com.br",
            },
            body: JSON.stringify({
              systemInstruction: {parts: [{text: conversa.sistema}]},
              contents: conversa.conteudos,
              generationConfig: {
                maxOutputTokens: conversa.maxTokensDeResposta,
              },
            }),
            signal: AbortSignal.any([
              abortar.signal,
              AbortSignal.timeout(520000),
            ]),
          },
      );

      if (!daGemini.ok || daGemini.body === null) {
        // O corpo do erro fica no log, sem a pergunta; o cliente traduz o
        // código para a mensagem de sempre.
        const corpo = daGemini.body ?
          (await daGemini.text()).slice(0, 2000) : "";
        console.error(
            `Gemini recusou a conversa (${daGemini.status}): ${corpo}`);
        if (!clienteSaiu) {
          resposta.status(daGemini.status).json({
            ok: false,
            motivo: "gemini",
            ...(diagnostico ? {detalhe: corpo} : {}),
          });
        }
        return;
      }

      resposta.status(200);
      resposta.set("Content-Type", "text/event-stream; charset=utf-8");
      resposta.set("X-Accel-Buffering", "no");
      resposta.flushHeaders();
      resposta.socket?.setNoDelay(true);

      // Repassa o SSE como veio, observando só se houve texto e bloqueio:
      // é isso que decide confirmar ou liberar a mensagem grátis.
      const leitor = daGemini.body.getReader();
      const decodificador = new TextDecoder();
      let resto = "";
      let viuTexto = false;
      let viuBloqueio = false;
      const observar = (trecho: string) => {
        resto += trecho;
        const linhas = resto.split("\n");
        resto = linhas.pop() ?? "";
        for (const linha of linhas) {
          const limpa = linha.trim();
          if (!limpa.startsWith("data:")) continue;
          const dados = limpa.slice("data:".length).trim();
          if (!dados || dados === "[DONE]") continue;
          try {
            const evento = eventoDaGemini(JSON.parse(dados));
            viuTexto = viuTexto || evento.texto;
            viuBloqueio = viuBloqueio || evento.bloqueio;
          } catch {
            // Evento ilegível: quem decide é o cliente, que já trata.
          }
        }
      };
      for (;;) {
        const {done, value} = await leitor.read();
        if (done) break;
        if (value && value.length > 0) {
          observar(decodificador.decode(value, {stream: true}));
          resposta.write(Buffer.from(value));
        }
      }
      observar(decodificador.decode());
      if (resto.trim().startsWith("data:")) observar("\n");
      resposta.end();

      if (reservou && viuTexto && !viuBloqueio) {
        await confirmarMensagemGratis(conta.uid, conversa.persona);
        confirmou = true;
      }
    } catch (erro) {
      if (!clienteSaiu) {
        console.error("Falha no proxy das Conversas:", erro);
        if (!resposta.headersSent) {
          resposta.status(502).json({ok: false});
        } else {
          resposta.end();
        }
      }
    } finally {
      if (reservou && !confirmou) {
        await liberarReserva(conta.uid, conversa.persona);
      }
    }
  },
);
