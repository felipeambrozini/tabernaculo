// Contrato do proxy das Conversas (ver `conversarComPersona` em index.ts).
//
// O cliente manda a persona, a instrução de sistema e as falas; o servidor
// fixa o modelo, o teto de tokens de cada persona e os tamanhos aceitos.
// Sem isto, uma conta logada chamaria a Function como uma Gemini livre, com
// o teto de saída que quisesse, e a cota por conta não seguraria o custo.

export interface PersonaDoProxy {
  maxTokensDeResposta: number;
  maxCaracteresDaPergunta: number;
}

// Os mesmos tetos de `lib/dados/personas.dart`: Spurgeon responde um
// conselho, o Felipe entrega sermão e pacote de cortes.
export const PERSONAS_DO_PROXY: Record<string, PersonaDoProxy> = {
  spurgeon: {maxTokensDeResposta: 2048, maxCaracteresDaPergunta: 2000},
  felipe: {maxTokensDeResposta: 16384, maxCaracteresDaPergunta: 20000},
};

export interface FalaDoPedido {
  role: "user" | "model";
  parts: [{text: string}];
}

export interface PedidoDeConversa {
  persona: string;
  sistema: string;
  conteudos: FalaDoPedido[];
  maxTokensDeResposta: number;
}

// A instrução do Felipe com os livros e as leituras do dia passa de 40 mil
// caracteres; o teto folga sem virar um segundo canal de entrada livre.
const MAX_CARACTERES_DO_SISTEMA = 120000;
// Últimas 20 falas do histórico mais a pergunta, como o cliente monta.
const MAX_FALAS = 21;
// Uma resposta do Felipe no teto de 16 mil tokens passa de 60 mil
// caracteres e, em português com Markdown, pode passar de 70 mil; a fala
// guardada volta no histórico seguinte. O teto do pedido inteiro continua
// segurando o total.
const MAX_CARACTERES_DA_FALA = 100000;
const MAX_CARACTERES_DO_PEDIDO = 600000;

function textoDe(valor: unknown): string | null {
  return typeof valor === "string" && valor.length > 0 ? valor : null;
}

/**
 * A chave do segredo, limpa do que a colagem à mão no terminal pode trazer:
 * espaço e quebra de linha em volta ou no meio e aspas copiadas junto do
 * `.env.json`. Qualquer um deles invalida a chave na Gemini (400
 * API_KEY_INVALID) mesmo com a chave certa, e o segredo não pode ser lido
 * de volta para conferir.
 */
export function limparChaveGemini(valor: string): string {
  let chave = valor.replace(/\s+/g, "");
  while (chave.length >= 2 &&
      ((chave.startsWith("\"") && chave.endsWith("\"")) ||
       (chave.startsWith("'") && chave.endsWith("'")))) {
    chave = chave.slice(1, -1).replace(/\s+/g, "");
  }
  return chave;
}

/** O pedido validado, ou null fora do contrato. */
export function validarPedidoDeConversa(
    corpo: unknown,
    aoRecusar?: (motivo: string) => void,
): PedidoDeConversa | null {
  const recusar = (motivo: string): null => {
    aoRecusar?.(motivo);
    return null;
  };
  if (typeof corpo !== "object" || corpo === null) {
    return recusar("corpo não é objeto");
  }
  const dados = corpo as Record<string, unknown>;
  const persona = textoDe(dados.persona);
  const limites = persona ? PERSONAS_DO_PROXY[persona] : undefined;
  if (!persona || !limites) return recusar("persona fora da lista");

  const instrucao = dados.systemInstruction as
    {parts?: unknown} | undefined;
  const partesDoSistema = instrucao?.parts;
  if (!Array.isArray(partesDoSistema) || partesDoSistema.length !== 1) {
    return recusar("instrução de sistema fora do formato");
  }
  const sistema = textoDe(
      (partesDoSistema[0] as {text?: unknown})?.text);
  if (!sistema || sistema.length > MAX_CARACTERES_DO_SISTEMA) {
    return recusar("instrução de sistema vazia ou acima do teto");
  }

  if (!Array.isArray(dados.contents) ||
      dados.contents.length === 0 ||
      dados.contents.length > MAX_FALAS) {
    return recusar("número de falas fora do contrato");
  }
  const conteudos: FalaDoPedido[] = [];
  let total = sistema.length;
  let papelAnterior = "";
  for (const item of dados.contents) {
    const fala = item as {role?: unknown; parts?: unknown};
    if (fala.role !== "user" && fala.role !== "model") {
      return recusar("papel de fala desconhecido");
    }
    // A Gemini exige conversa começando no usuário, papéis alternados e
    // terminando no usuário; o cliente já monta assim.
    if (conteudos.length === 0 && fala.role !== "user") {
      return recusar("conversa não começa no usuário");
    }
    if (fala.role === papelAnterior) {
      return recusar("papéis repetidos em sequência");
    }
    if (!Array.isArray(fala.parts) || fala.parts.length !== 1) {
      return recusar("fala fora do formato");
    }
    const texto = textoDe((fala.parts[0] as {text?: unknown})?.text);
    if (!texto || texto.length > MAX_CARACTERES_DA_FALA) {
      return recusar("fala vazia ou acima do teto");
    }
    total += texto.length;
    conteudos.push({role: fala.role, parts: [{text: texto}]});
    papelAnterior = fala.role;
  }
  if (papelAnterior !== "user") {
    return recusar("conversa não termina no usuário");
  }
  // O teto da pergunta vale para a fala nova, a última: fundida com a
  // anterior que falhou, ela dobra o teto do campo; além disso é entrada
  // fora do app. Fala antiga do histórico não recusa a conversa inteira.
  const pergunta = conteudos[conteudos.length - 1].parts[0].text;
  if (pergunta.length > limites.maxCaracteresDaPergunta * 2 + 2) {
    return recusar("pergunta acima do teto da persona");
  }
  // Conversa longa guardada (sermões do Felipe no histórico) passa do teto
  // total sem ser abuso: caem as falas mais antigas, em pares, e a
  // conversa segue, como na chamada direta de antes do proxy.
  while (total > MAX_CARACTERES_DO_PEDIDO && conteudos.length > 2) {
    const [antiga, respostaAntiga] = conteudos.splice(0, 2);
    total -= antiga.parts[0].text.length +
      respostaAntiga.parts[0].text.length;
  }
  if (total > MAX_CARACTERES_DO_PEDIDO) {
    return recusar("pedido acima do teto total");
  }

  return {
    persona,
    sistema,
    conteudos,
    maxTokensDeResposta: limites.maxTokensDeResposta,
  };
}

/**
 * Quem conversa sem limite, a mesma regra de `Recursos.conversasSemLimite`
 * conferida no servidor: o dono, pela conta Google verificada, e quem tem
 * convite em `convidados/{email}` com o e-mail verificado. Sem verificação,
 * a conta cai na mensagem grátis, nunca no sem limite.
 */
export function conversaSemLimite(dados: {
  email?: string;
  emailVerificado: boolean;
  provedor: string;
  convidado: boolean;
  emailDoDono: string;
}): boolean {
  if (!dados.emailVerificado || !dados.email) return false;
  const email = dados.email.trim().toLowerCase();
  if (email === dados.emailDoDono && dados.provedor === "google.com") {
    return true;
  }
  return dados.convidado;
}

export type DecisaoDaCota = "livre" | "usada" | "ocupada";

/**
 * A mensagem grátis da persona: usada não volta; reserva recente de outro
 * pedido em andamento segura a segunda chamada simultânea sem gastar a
 * mensagem se a primeira falhar.
 */
export function decisaoDaCota(
    usadas: readonly string[],
    persona: string,
    reservaEm: number | undefined,
    agora: number,
    validadeDaReservaMs: number,
): DecisaoDaCota {
  if (usadas.includes(persona)) return "usada";
  if (reservaEm !== undefined && agora - reservaEm < validadeDaReservaMs) {
    return "ocupada";
  }
  return "livre";
}

/**
 * Se um evento do fluxo da Gemini traz texto de resposta, e se traz
 * bloqueio. A cota só confirma com texto e sem bloqueio: bloqueio, resposta
 * vazia e queda no meio não gastam a mensagem grátis, como no cliente.
 */
export function eventoDaGemini(corpo: unknown): {
  texto: boolean;
  bloqueio: boolean;
} {
  const dados = corpo as {
    promptFeedback?: {blockReason?: unknown};
    candidates?: unknown;
  } | null;
  if (!dados || typeof dados !== "object") {
    return {texto: false, bloqueio: false};
  }
  if (dados.promptFeedback?.blockReason) {
    return {texto: false, bloqueio: true};
  }
  const candidatos = dados.candidates;
  const primeiro = Array.isArray(candidatos) ? candidatos[0] : undefined;
  const motivo = (primeiro as {finishReason?: unknown})?.finishReason;
  const partes = (primeiro as {content?: {parts?: unknown}})
    ?.content?.parts;
  let texto = false;
  if (Array.isArray(partes)) {
    for (const parte of partes) {
      const p = parte as {text?: unknown; thought?: unknown};
      if (p.thought !== true && typeof p.text === "string" &&
          p.text.length > 0) {
        texto = true;
      }
    }
  }
  const bloqueios = [
    "SAFETY", "PROHIBITED_CONTENT", "BLOCKLIST", "SPII", "RECITATION",
    "IMAGE_SAFETY",
  ];
  return {
    texto,
    bloqueio: typeof motivo === "string" && bloqueios.includes(motivo),
  };
}
