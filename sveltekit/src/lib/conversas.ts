import { avisarMudancaPessoal } from './estado.ts';

export type MensagemConversa = {
	id: string;
	papel: 'user' | 'assistant';
	texto: string;
	momento: number;
	pendente?: boolean;
};
export type ConversaGuardada = {
	id: string;
	titulo: string;
	momento: number;
	cortada: boolean;
	mensagens: MensagemConversa[];
};
type Mapa = Record<string, Record<string, ConversaGuardada>> & {
	apagadas?: Record<string, number>;
};
export type MapaConversas = Mapa;

const CHAVE = 'tabernaculo:conversas';
export const MAX_MENSAGENS = 120;
const PERSONAS = new Set(['spurgeon', 'felipe']);

function mensagemCrua(v: unknown): MensagemConversa | null {
	if (!v || typeof v !== 'object') return null;
	const m = v as Record<string, unknown>;
	// Formato antigo da v2: { autor, texto, em }.
	const papel = m.papel === 'user' || m.autor === 'usuario' ? 'user' : 'assistant';
	const texto = typeof m.texto === 'string' ? m.texto : '';
	const momento = Number(m.momento ?? m.em ?? 0) || 0;
	if (!texto) return null;
	return {
		id: typeof m.id === 'string' && m.id ? m.id : `m${momento}-${texto.length}`,
		papel,
		texto,
		momento,
		...(m.pendente === true ? { pendente: true } : {})
	};
}

function conversaCrua(v: unknown, idDaChave?: string): ConversaGuardada | null {
	if (!v || typeof v !== 'object') return null;
	const c = v as Record<string, unknown>;
	const mensagens = (Array.isArray(c.mensagens) ? c.mensagens : [])
		.map(mensagemCrua)
		.filter((m): m is MensagemConversa => Boolean(m))
		.slice(-MAX_MENSAGENS);
	// A chave do mapa é o id da conversa (serializarConversas do Flutter);
	// ela resgata uma conversa cujo campo id veio vazio ou ausente.
	const id = typeof c.id === 'string' && c.id ? c.id : (idDaChave ?? '');
	if (!id) return null;
	return {
		id,
		titulo:
			typeof c.titulo === 'string' && c.titulo
				? c.titulo
				: (mensagens.find((m) => m.papel === 'user')?.texto ?? ''),
		momento: Number(c.momento ?? mensagens.at(-1)?.momento ?? 0) || 0,
		cortada: c.cortada === true || (Array.isArray(c.mensagens) && c.mensagens.length > MAX_MENSAGENS),
		mensagens
	};
}

/**
 * O mapa cru por trás da entrada, nos formatos que já existiram:
 * - mapa, como o Flutter grava em usuarios/{uid}.conversas
 *   (_empurrarCampo faz json.decode antes de gravar, e o firestore.rules
 *   exige `conversas is map`);
 * - string JSON, como a v2 antiga tentava gravar e como o aparelho guarda
 *   em localStorage (inclusive codificada duas vezes, por segurança).
 * undefined é ausência (nada na conta ainda); null é presente mas
 * ilegível — quem funde não pode empurrar o local por cima disso.
 */
function mapaCruDe(
	entrada: unknown
): Record<string, unknown> | null | undefined {
	if (entrada == null || entrada === '') return undefined;
	let valor: unknown = entrada;
	if (typeof valor === 'string') {
		try {
			valor = JSON.parse(valor);
			if (typeof valor === 'string') valor = JSON.parse(valor);
		} catch {
			return null;
		}
	}
	if (!valor || typeof valor !== 'object' || Array.isArray(valor)) return null;
	return valor as Record<string, unknown>;
}

export function analisarConversas(entrada: unknown): Mapa {
	const mapa: Mapa = {};
	const cru = mapaCruDe(entrada);
	if (!cru) return mapa;
	try {
		for (const [chave, valor] of Object.entries(cru)) {
			if (chave === 'apagadas' && valor && typeof valor === 'object') {
				mapa.apagadas = {};
				for (const [id, quando] of Object.entries(valor as Record<string, unknown>)) {
					const lapide = PERSONAS.has(id) ? `conversa-${id}` : id;
					if (typeof quando === 'number') mapa.apagadas[lapide] = quando;
				}
				continue;
			}
			if (Array.isArray(valor)) {
				const mensagens = valor
					.map(mensagemCrua)
					.filter((m): m is MensagemConversa => Boolean(m));
				if (!mensagens.length) continue;
				const conversa: ConversaGuardada = {
					id: `conversa-${chave}`,
					titulo: mensagens.find((m) => m.papel === 'user')?.texto ?? '',
					momento: mensagens.at(-1)?.momento ?? 0,
					cortada: mensagens.length > MAX_MENSAGENS,
					mensagens: mensagens.slice(-MAX_MENSAGENS)
				};
				(mapa[chave] ??= {})[conversa.id] = conversa;
			} else if (valor && typeof valor === 'object') {
				for (const [idDaChave, item] of Object.entries(
					valor as Record<string, unknown>
				)) {
					const conversa = conversaCrua(item, idDaChave);
					if (conversa) (mapa[chave] ??= {})[conversa.id] = conversa;
				}
			}
		}
	} catch {
		return {};
	}
	return mapa;
}

function lerMapa(): Mapa {
	if (typeof localStorage === 'undefined') return {};
	const mapa = analisarConversas(localStorage.getItem(CHAVE));
	// Migra o formato antigo da v2, uma conversa por persona.
	for (const persona of PERSONAS) {
		const antiga = localStorage.getItem(`tabernaculo:conversa:${persona}`);
		if (!antiga || mapa[persona]) continue;
		const migrada = analisarConversas(JSON.stringify({ [persona]: JSON.parse(antiga) }));
		if (migrada[persona]) mapa[persona] = migrada[persona];
	}
	return mapa;
}

function gravarMapa(mapa: Mapa, avisar = true) {
	localStorage.setItem(CHAVE, JSON.stringify(mapa));
	if (avisar) avisarMudancaPessoal();
}

export function conversasDe(persona: string): ConversaGuardada[] {
	return Object.values(lerMapa()[persona] ?? {}).sort((a, b) => b.momento - a.momento);
}

export function conversaDe(persona: string, id: string): ConversaGuardada | null {
	return lerMapa()[persona]?.[id] ?? null;
}

export function novaConversa(persona: string, titulo: string): ConversaGuardada {
	const mapa = lerMapa();
	const conversa: ConversaGuardada = {
		id: `c${Date.now()}-${Math.floor(Math.random() * 0x7fffffff)}`,
		titulo,
		momento: Date.now(),
		cortada: false,
		mensagens: []
	};
	(mapa[persona] ??= {})[conversa.id] = conversa;
	gravarMapa(mapa);
	return conversa;
}

export function registrarMensagem(
	persona: string,
	conversaId: string,
	mensagem: MensagemConversa
): ConversaGuardada | null {
	const mapa = lerMapa();
	if (mapa.apagadas?.[conversaId]) return null;
	const atual =
		mapa[persona]?.[conversaId] ??
		({
			id: conversaId,
			titulo: mensagem.papel === 'user' ? mensagem.texto : '',
			momento: mensagem.momento,
			cortada: false,
			mensagens: []
		} satisfies ConversaGuardada);
	const mensagens = [...atual.mensagens.filter((m) => m.id !== mensagem.id), mensagem].sort(
		(a, b) => a.momento - b.momento
	);
	const cortada = atual.cortada || mensagens.length > MAX_MENSAGENS;
	const conversa: ConversaGuardada = {
		...atual,
		titulo: atual.titulo || (mensagem.papel === 'user' ? mensagem.texto : ''),
		momento: Math.max(atual.momento, mensagem.momento),
		cortada,
		mensagens: mensagens.slice(-MAX_MENSAGENS)
	};
	(mapa[persona] ??= {})[conversaId] = conversa;
	gravarMapa(mapa);
	return conversa;
}

export function marcarRespondidas(persona: string, conversaId: string) {
	const mapa = lerMapa();
	const conversa = mapa[persona]?.[conversaId];
	if (!conversa) return;
	conversa.mensagens = conversa.mensagens.map(({ pendente: _p, ...m }) => m);
	gravarMapa(mapa);
}

export function apagarConversa(persona: string, conversaId: string) {
	const mapa = lerMapa();
	if (mapa[persona]) delete mapa[persona][conversaId];
	(mapa.apagadas ??= {})[conversaId] = Date.now();
	gravarMapa(mapa);
}

export function apagarTodas(persona: string) {
	const mapa = lerMapa();
	const agora = Date.now();
	for (const id of Object.keys(mapa[persona] ?? {})) (mapa.apagadas ??= {})[id] = agora;
	delete mapa[persona];
	gravarMapa(mapa);
}

export function restaurarConversas(persona: string, conversas: ConversaGuardada[]) {
	const mapa = lerMapa();
	let momento = Date.now();
	for (const conversa of [...conversas].reverse()) {
		if (mapa.apagadas) delete mapa.apagadas[conversa.id];
		(mapa[persona] ??= {})[conversa.id] = { ...conversa, momento: momento++ };
	}
	gravarMapa(mapa);
}

export function serializarConversas(): string {
	return JSON.stringify(lerMapa());
}

/**
 * Funde o histórico da conta com o deste aparelho, por id de conversa e
 * de mensagem e com as lápides de exclusão, como o fundirConversas do
 * Flutter (lib/dados/conversas.dart): nada que só existe num dos lados
 * some, a lápide mais nova que a conversa apaga dos dois lados e a
 * conversa que continuou depois da exclusão volta inteira.
 *
 * O remoto chega como mapa, que é o formato de usuarios/{uid}.conversas
 * no Firestore; a string JSON da v2 antiga também é aceita na leitura.
 * O resultado é o mapa que sobe de volta no mesmo campo — nunca string:
 * o firestore.rules exige `conversas is map`, e a string fazia o setDoc
 * inteiro da sincronia ser recusado (o histórico antigo nunca descia e
 * nenhum campo subia). Remoto presente mas ilegível devolve null e não
 * toca no local: quem chama omite o campo e não empurra nada por cima
 * de um histórico que esta versão não soube ler.
 */
export function fundirConversas(remotoEntrada: unknown): Mapa | null {
	if (mapaCruDe(remotoEntrada) === null) return null;
	const local = lerMapa();
	const remoto = analisarConversas(remotoEntrada);
	const lapides: Record<string, number> = { ...(local.apagadas ?? {}) };
	for (const [id, quando] of Object.entries(remoto.apagadas ?? {})) {
		lapides[id] = Math.max(lapides[id] ?? 0, quando);
	}
	const resultado: Mapa = {};
	const personas = new Set([
		...Object.keys(local).filter((k) => k !== 'apagadas'),
		...Object.keys(remoto).filter((k) => k !== 'apagadas')
	]);
	for (const persona of personas) {
		const ids = new Set([
			...Object.keys(local[persona] ?? {}),
			...Object.keys(remoto[persona] ?? {})
		]);
		for (const id of ids) {
			const a = local[persona]?.[id];
			const b = remoto[persona]?.[id];
			const maisNova = Math.max(a?.momento ?? 0, b?.momento ?? 0);
			if ((lapides[id] ?? 0) >= maisNova && lapides[id]) continue;
			delete lapides[id];
			const porId = new Map<string, MensagemConversa>();
			// União por id, a cópia local vence a repetida, como no Flutter.
			for (const m of [...(a?.mensagens ?? []), ...(b?.mensagens ?? [])]) {
				if (!porId.has(m.id)) porId.set(m.id, m);
			}
			const mensagens = [...porId.values()].sort((x, y) => x.momento - y.momento);
			(resultado[persona] ??= {})[id] = {
				id,
				titulo: a?.titulo || b?.titulo || '',
				momento: maisNova,
				cortada: Boolean(a?.cortada || b?.cortada || mensagens.length > MAX_MENSAGENS),
				mensagens: mensagens.slice(-MAX_MENSAGENS)
			};
		}
	}
	if (Object.keys(lapides).length) resultado.apagadas = lapides;
	gravarMapa(resultado, false);
	return resultado;
}

/** Fala anterior da conversa, no vocabulário do pedido ao proxy. */
export type FalaAnterior = { autor: 'usuario' | 'persona'; texto: string };

/**
 * O pedido ao proxy das Conversas: só a persona, a pergunta nova e o
 * histórico. A instrução de sistema é montada no servidor
 * (`functions/src/conversas.ts`, textos em
 * `functions/src/assets/personas.json`) e resposta anterior não vira fala
 * da persona lá: o cliente não manda `systemInstruction` nem falas no
 * formato da Gemini.
 *
 * O histórico vai limitado às últimas 20 falas, começando no usuário e
 * com autores alternados, como o servidor valida; `limparResposta` tira
 * os marcadores de citação já resolvidos das respostas guardadas, para o
 * modelo não aprender a copiar número de capítulo.
 */
export function montarPedidoDeConversa(
	personaId: string,
	anteriores: FalaAnterior[],
	pergunta: string,
	limparResposta: (texto: string) => string = (texto) => texto
): { persona: string; pergunta: string; historico: FalaAnterior[] } {
	const historico: FalaAnterior[] = [];
	for (const mensagem of anteriores.slice(-20)) {
		if (!mensagem.texto.trim()) continue;
		if (historico.length === 0 && mensagem.autor !== 'usuario') continue;
		if (historico.at(-1)?.autor === mensagem.autor) continue;
		historico.push({
			autor: mensagem.autor,
			texto: mensagem.autor === 'persona' ? limparResposta(mensagem.texto) : mensagem.texto
		});
	}
	return { persona: personaId, pergunta, historico };
}
