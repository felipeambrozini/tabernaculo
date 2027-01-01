// Lembretes diários do devocional — o servidor que decide quem avisar.
//
// Roda a cada minuto (Cloud Scheduler, infra do Google — sem os atrasos de
// 10-30 min do cron do GitHub Actions que matou a versão anterior). É o
// único caminho de lembrete na web — `flutter_local_notifications_web` não
// implementa `zonedSchedule` (lança `UnsupportedError`), então lá não existe
// reserva local — por isso a cadência apertada: cada minuto de atraso aqui é
// um minuto de atraso na única notificação que a web recebe.
// Lê só os documentos vencidos da coleção `lembretes` no Firestore
// (`proximoEnvio` <= agora; {fid, minutosManha, minutosNoite, fuso}, gravada
// pelo app, ver lib/dados/lembretes.dart) e envia via FCM uma mensagem
// **data-only** para quem venceu o horário. Documentos antigos ainda trazem
// {token} em vez de {fid}; os dois formatos são aceitos na transição:
//
//   - data-only acorda o handler Dart com o app morto no Android, que exibe
//     via notificação local (o lembrete local recorrente de reserva do
//     Android continua rodando por conta própria, sem cancelamento cruzado —
//     ver `LembretesReais._armarReservas` em lib/dados/lembretes.dart);
//   - na web, o service worker (firebase-messaging-sw.js) lê os mesmos dados
//     e exibe por conta própria;
//   - `minutos` vai junto para o app saber suprimir um push muito tardio (ver
//     `pushAindaVale`).
//
// Confiabilidade: tolerância de 60 min depois do horário cadastrado + um
// envio único por dia marcado no próprio documento
// (`ultimoEnvioManha`/`ultimoEnvioNoite`, escritos só aqui) — uma falha
// transitória (rede, cota) tem 60 tentativas antes de desistir do dia, não
// 12. O cron do GitHub pulava lembrete quase todo dia porque exigia minuto
// exato; isto aqui não.
//
// Consulta barata: cada avaliação grava `proximoEnvio` (quando o documento
// volta a ser lido, no máximo 60 min à frente), então o documento só é lido
// perto de um horário seu. Documento sem o campo (cadastro novo, APK antigo
// que regrava com .set) é marcado pelo gatilho `prepararLembrete`.
//
// Conteúdo: assets/conteudo-lembretes.json — gerado dos JSONs do app
// (manha_e_noite/promessas_de_deus/o_interprete) só com referência e título,
// que é tudo que a notificação usa ("Venha ler a reflexão para sua manhã em
// Gênesis 1:2"). Regenerar se algum dia o conteúdo anual mudar.
import {randomBytes} from "node:crypto";
import {initializeApp} from "firebase-admin/app";
import {
  DocumentReference,
  FieldValue,
  getFirestore,
  Timestamp,
} from "firebase-admin/firestore";
import {getMessaging, Message, SendResponse} from "firebase-admin/messaging";
import {onDocumentWritten} from "firebase-functions/v2/firestore";
import {onRequest} from "firebase-functions/v2/https";
import {onSchedule} from "firebase-functions/v2/scheduler";
import conteudoJson from "./assets/conteudo-lembretes.json";
import {
  chaveDoCliente,
  chaveDoErro,
  expiracaoDoErro,
  LimitadorDeTaxa,
  normalizarErro,
} from "./erro";
import {
  calcularProximoEnvio,
  deveEnviar,
  referenciaDoSlot,
} from "./regras";
import {
  DadosDoLembrete,
  DefinicaoDoSlot,
  DiaConteudo,
  SLOTS,
} from "./slots";

initializeApp();

// Proxy das Conversas: a chave da Gemini como segredo do servidor, com
// conta, App Check e cota conferidos antes da chamada (proxy_conversas.ts).
export {conversarComPersona, meuAcessoIlimitado} from "./proxy_conversas";

const COLECAO = "lembretes";

// Mesma região do Firestore: o gatilho precisa estar nela.
const REGIAO_DO_BANCO = "southamerica-east1";

// Limite do sendEach e do WriteBatch.
const TAMANHO_MAXIMO_LOTE = 500;

const conteudoPorDia = conteudoJson as Record<string, DiaConteudo>;

type Alvo = {fid: string} | {token: string};

type Interruptores = (interruptor: string) => boolean;

// O id do documento de lembrete é o próprio FID/token do aparelho, e a
// mensagem de erro do FCM/Firestore pode trazê-lo no texto: log de lembrete
// nunca leva id, caminho, fuso nem o erro inteiro, só o código dele.
function codigoDoErro(erro: unknown): string {
  const codigo = (erro as {code?: unknown} | null)?.code;
  if (typeof codigo === "string" || typeof codigo === "number") {
    return String(codigo);
  }
  return erro instanceof Error ? erro.name : "erro";
}

function alvoDe(d: DadosDoLembrete): Alvo | null {
  if (typeof d.fid === "string" && d.fid.length > 0) return {fid: d.fid};
  if (typeof d.token === "string" && d.token.length > 0) {
    return {token: d.token};
  }
  return null;
}

function agoraNoFuso(fuso: string, agora: Date): {
  diaISO: string;
  minutoDoDia: number;
} {
  const partes = new Intl.DateTimeFormat("en-CA", {
    timeZone: fuso,
    year: "numeric",
    month: "2-digit",
    day: "2-digit",
    hour: "2-digit",
    minute: "2-digit",
    hourCycle: "h23",
  }).formatToParts(agora);
  const p = (tipo: string) => partes.find((x) => x.type === tipo)?.value ?? "";
  const hora = Number(p("hour"));
  const minuto = Number(p("minute"));
  return {
    diaISO: `${p("year")}-${p("month")}-${p("day")}`,
    minutoDoDia: hora * 60 + minuto,
  };
}

function mensagem(
    alvo: Alvo,
    chave: string,
    titulo: string,
    corpo: string,
    minutosDoSlot: number,
): Message {
  return {
    ...alvo,
    // Sem `notification`: data-only é o que acorda o handler no Android e
    // entrega ao service worker na web — cada lado exibe por conta própria.
    android: {priority: "high" as const},
    // Na web, sem urgência alta o Chrome pode segurar o push de um PWA
    // fechado até sabe-se lá quando; o TTL de 1h casa com a tolerância de
    // envio — depois disso o aviso já não vale.
    webpush: {headers: {Urgency: "high", TTL: "3600"}},
    data: {
      chave,
      titulo,
      corpo,
      minutos: String(minutosDoSlot),
    },
  };
}

interface Envio {
  slot: DefinicaoDoSlot;
  /** Dia a que o slot pertence (ontem na virada da meia-noite). */
  diaISO: string;
  message: Message;
}

interface Avaliacao {
  ref: DocumentReference;
  minutoDoDia: number;
  alvosMinuto: number[];
  envios: Envio[];
  confirmados: Envio[];
  alvoMorto: boolean;
}

function planejarEnvios(
    alvo: Alvo,
    d: DadosDoLembrete,
    local: {diaISO: string; minutoDoDia: number},
    ligado: Interruptores,
): Envio[] {
  return SLOTS.flatMap((slot) => {
    const alvoMinuto = slot.minutos(d);
    if (alvoMinuto === undefined) return [];
    const referencia = referenciaDoSlot(
        local.diaISO, local.minutoDoDia, alvoMinuto);
    if (
      !slot.interruptores.every(ligado) ||
      !deveEnviar(local.minutoDoDia, alvoMinuto, d[slot.campoUltimoEnvio],
          referencia.diaISO)
    ) {
      return [];
    }
    const conteudo = conteudoPorDia[referencia.diaChave];
    const ano = Number(referencia.diaISO.slice(0, 4));
    const corpo = conteudo && slot.corpo(conteudo, ano, d);
    if (!corpo) return [];
    return [{
      slot,
      diaISO: referencia.diaISO,
      message: mensagem(alvo, slot.chave, slot.titulo, corpo, alvoMinuto),
    }];
  });
}

function avaliar(
    ref: DocumentReference,
    d: DadosDoLembrete,
    agora: Date,
    ligado: Interruptores,
): Avaliacao {
  // Documento inválido sai sem alvos: só volta à consulta em 60 min.
  const avaliacao: Avaliacao = {
    ref,
    minutoDoDia: 0,
    alvosMinuto: [],
    envios: [],
    confirmados: [],
    alvoMorto: false,
  };
  const alvo = alvoDe(d);
  if (
    alvo === null ||
    typeof d.minutosManha !== "number" ||
    typeof d.minutosNoite !== "number" ||
    typeof d.fuso !== "string"
  ) {
    console.warn("Documento de lembrete fora do contrato.");
    return avaliacao;
  }
  let local: ReturnType<typeof agoraNoFuso>;
  try {
    local = agoraNoFuso(d.fuso, agora);
  } catch {
    console.warn("Documento de lembrete com fuso inválido.");
    return avaliacao;
  }
  return {
    ...avaliacao,
    minutoDoDia: local.minutoDoDia,
    alvosMinuto: SLOTS.map((slot) => slot.minutos(d))
      .filter((minutos) => minutos !== undefined),
    envios: planejarEnvios(alvo, d, local, ligado),
  };
}

async function lerInterruptores(): Promise<Interruptores> {
  // Interruptores do painel (ver lib/dados/config_admin.dart): sem o
  // documento vale ligado, igual no app — um documento velho nunca desliga
  // um recurso novo por acidente. Uma leitura só por execução.
  let rec: Record<string, unknown> | null = null;
  try {
    const r = await getFirestore().doc("config/recursos").get();
    rec = r.exists ? (r.data() as Record<string, unknown>) : null;
  } catch {}
  return (interruptor) => (rec?.[interruptor] as boolean | undefined) ?? true;
}

async function enviarEmFatias(mensagens: Message[]): Promise<SendResponse[]> {
  const respostas: SendResponse[] = [];
  for (let i = 0; i < mensagens.length; i += TAMANHO_MAXIMO_LOTE) {
    const fatia = await getMessaging().sendEach(
        mensagens.slice(i, i + TAMANHO_MAXIMO_LOTE));
    respostas.push(...fatia.responses);
  }
  return respostas;
}

function registrarRespostas(
    avaliacoes: Avaliacao[],
    respostas: SendResponse[],
): number {
  const envios = avaliacoes.flatMap(
      (a) => a.envios.map((envio) => ({a, envio})));
  let enviados = 0;
  envios.forEach(({a, envio}, i) => {
    const r = respostas[i];
    if (r.success) {
      enviados++;
      a.confirmados.push(envio);
      return;
    }
    const codigo = r.error?.code ?? 0;
    console.error(
        `Falha ao enviar ${envio.slot.chave}: ${codigoDoErro(r.error)}`);
    // Só UNREGISTERED apaga o cadastro: é o FID/token que não existe mais.
    // `invalid-argument` também cobre mensagem malformada e alvo do tipo
    // errado — apagar o documento por isso calava o aparelho para sempre,
    // sem nada na tela; mantendo, o próximo slot tenta de novo e o erro
    // fica no log. Outros códigos (rede, cota) são passageiros.
    if (codigo === "messaging/registration-token-not-registered" ||
        codigo === "messaging/installation-id-not-registered") {
      a.alvoMorto = true;
    }
  });
  return enviados;
}

type Gravacao = {
  ref: DocumentReference;
  atualizacao: Record<string, string | Timestamp> | "apagar";
};

// Um documento que sumiu entre a leitura e a escrita (a pessoa desligou o
// lembrete) derruba o commit do lote inteiro; nesse caso grava um a um, para
// os outros até 499 não ficarem vencidos e receberem o mesmo push de novo.
async function gravarEmLotes(gravacoes: Gravacao[]): Promise<void> {
  for (let i = 0; i < gravacoes.length; i += TAMANHO_MAXIMO_LOTE) {
    const fatia = gravacoes.slice(i, i + TAMANHO_MAXIMO_LOTE);
    const lote = getFirestore().batch();
    for (const {ref, atualizacao} of fatia) {
      if (atualizacao === "apagar") lote.delete(ref);
      else lote.update(ref, atualizacao);
    }
    try {
      await lote.commit();
    } catch (erro) {
      console.error(
          `Lote de lembretes falhou (${codigoDoErro(erro)}), ` +
          "gravando um a um.");
      await Promise.all(fatia.map(async ({ref, atualizacao}) => {
        try {
          if (atualizacao === "apagar") await ref.delete();
          else await ref.update(atualizacao);
        } catch (erroDoDocumento) {
          console.error(
              `Falha ao gravar lembrete: ${codigoDoErro(erroDoDocumento)}`);
        }
      }));
    }
  }
}

async function gravarResultados(
    avaliacoes: Avaliacao[],
    agora: Date,
): Promise<void> {
  await gravarEmLotes(avaliacoes.map((a): Gravacao => {
    if (a.alvoMorto) return {ref: a.ref, atualizacao: "apagar"};
    const reenviar = a.confirmados.length < a.envios.length;
    const atualizacao: Record<string, string | Timestamp> = {
      proximoEnvio: Timestamp.fromDate(calcularProximoEnvio(
          agora, a.minutoDoDia, a.alvosMinuto, reenviar)),
    };
    for (const envio of a.confirmados) {
      atualizacao[envio.slot.campoUltimoEnvio] = envio.diaISO;
    }
    return {ref: a.ref, atualizacao};
  }));
}

export const enviarLembretes = onSchedule(
  // O runtime (nodejs22) vem do "engines.node" do package.json — na v7 das
  // functions não se define runtime por aqui. Cron unix, não "every X
  // minutes": esse atalho não tem forma de dizer "1" (singular quebra o
  // parser do Scheduler).
  {schedule: "* * * * *", timeZone: "Etc/UTC", timeoutSeconds: 120,
    maxInstances: 1},
  async () => {
    const agora = new Date();
    const ligado = await lerInterruptores();

    // Teto por execução, do mais vencido para o menos: cadastro em massa
    // (a coleção aceita escrita sem login) não pode estourar o timeout
    // antes de gravarResultados e travar o push de todo mundo; o restante
    // entra no minuto seguinte, já com os primeiros reagendados.
    const vencidos = await getFirestore().collection(COLECAO)
      .where("proximoEnvio", "<=", Timestamp.fromDate(agora))
      .orderBy("proximoEnvio").limit(500).get();
    console.log(`${vencidos.size} lembrete(s) vencido(s).`);

    const avaliacoes = vencidos.docs.map((doc) =>
      avaliar(doc.ref, doc.data() as DadosDoLembrete, agora, ligado));
    const mensagens = avaliacoes.flatMap(
        (a) => a.envios.map((envio) => envio.message));
    const respostas = await enviarEmFatias(mensagens);
    const enviados = registrarRespostas(avaliacoes, respostas);
    await gravarResultados(avaliacoes, agora);

    const removidos = avaliacoes.filter((a) => a.alvoMorto).length;
    console.log(`${enviados} push(es) enviado(s), ${removidos} removido(s).`);
  },
);

// Documento sem `proximoEnvio` (cadastro novo, APK antigo que regrava com
// .set e apaga o campo) nunca entra na consulta acima: marca como vencido
// agora, para a execução do próximo minuto pegá-lo. Não entra em loop porque
// depois da escrita o documento passa a ter o campo.
export const prepararLembrete = onDocumentWritten(
  {document: `${COLECAO}/{id}`, region: REGIAO_DO_BANCO},
  async (evento) => {
    const depois = evento.data?.after;
    if (!depois?.exists || depois.get("proximoEnvio") !== undefined) return;
    await depois.ref.update({proximoEnvio: Timestamp.now()});
  },
);

// --- relatórios de erro da web ------------------------------------------- //
//
// `POST /tabernaculo/api/erro` (rewrite do Hosting, ver firebase.json) recebe
// os erros que acontecem antes do primeiro quadro (beacon do index.html) e os
// que o Dart já trata (lib/dados/monitoramento.dart). Sem login e sem cookie:
// a defesa é o formato fechado de normalizarErro, o limite por cliente e o
// teto de instâncias. Nada é lido de volta pelo cliente; a coleção `erros`
// existe para o dono investigar no console.
const TAMANHO_MAXIMO_DO_RELATORIO = 32 * 1024;

// Sal por instância: o hash do IP só vive na memória deste processo.
const SAL_DO_CLIENTE = randomBytes(16).toString("hex");
const LIMITE_DE_ERROS = new LimitadorDeTaxa();

function ipDoPedido(cabecalho: string | undefined, ip: string | undefined): string {
  // `x-forwarded-for` traz a cadeia inteira e o chamador pode prepend um
  // endereço falso; o último item é o que a infraestrutura do Google
  // acrescentou, esse não é forjável pelo cliente.
  const partes = cabecalho?.split(",").map((parte) => parte.trim())
    .filter((parte) => parte.length > 0);
  return partes?.[partes.length - 1] || ip || "desconhecido";
}

export const registrarErro = onRequest(
  {
    timeoutSeconds: 10,
    memory: "256MiB",
    // Sem isso a Function fica privada e o rewrite do Hosting não a alcança.
    invoker: "public",
    // Teto de custo: um pico de spam não escala para dezenas de instâncias.
    maxInstances: 10,
  },
  async (pedido, resposta) => {
    resposta.set("Cache-Control", "no-store");
    if (pedido.method !== "POST") {
      resposta.status(405).json({ok: false});
      return;
    }
    // Content-Length pode faltar (chunked) ou mentir: vale o corpo bruto.
    const tamanho = pedido.rawBody?.length ??
      Number(pedido.get("content-length") ?? "0");
    if (Number.isFinite(tamanho) && tamanho > TAMANHO_MAXIMO_DO_RELATORIO) {
      resposta.status(413).json({ok: false});
      return;
    }

    const dados = normalizarErro(pedido.body);
    if (dados === null) {
      resposta.status(400).json({ok: false});
      return;
    }

    const cliente = chaveDoCliente(
        ipDoPedido(pedido.get("x-forwarded-for"), pedido.ip),
        SAL_DO_CLIENTE);
    if (!LIMITE_DE_ERROS.permitir(cliente)) {
      resposta.status(429).json({ok: false});
      return;
    }

    try {
      await getFirestore().collection("erros").doc(chaveDoErro(dados)).set(
          {
            ...dados,
            ocorrencias: FieldValue.increment(1),
            ultimaEm: FieldValue.serverTimestamp(),
            // Campo da política de TTL da coleção (ver expiracaoDoErro).
            expiraEm: Timestamp.fromDate(expiracaoDoErro(new Date())),
          },
          {merge: true},
      );
    } catch (erro) {
      // O beacon não tenta de novo: registrar a falha no Cloud Logging já é
      // o suficiente para o dono perceber que a coleção parou de crescer.
      console.error("Falha ao gravar relatório de erro:", erro);
    }
    resposta.status(204).end();
  },
);
