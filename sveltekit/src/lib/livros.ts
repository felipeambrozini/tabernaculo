// Leitura de livros da Biblioteca neste aparelho e a fusão com a conta,
// no espírito do LeituraDeLivros do Flutter (lib/dados/leitura_de_livros.dart).
//
// Bases de capítulo: aqui posição e capítulos lidos são a partir de 1
// (a rota /biblioteca/<slug>/<capítulo>), e os destaques a partir de 0,
// como no Flutter. No documento da conta (campo `livros`) posição e
// lidos são a partir de 0, como o Flutter grava: a conversão mora só
// em fundirLivrosDaConta/serializarLivrosParaConta, para nenhum outro
// lugar precisar lembrar dela.
//
// A recência de cada livro (quando a leitura parou nele) mora na chave
// tabernaculo:livro-em:<slug>, gravada a cada posição: é ela que ordena
// "Seus livros" na Hoje, como livrosEmLeitura do Flutter ordena pelo
// `em` da posição. Livro sem carimbo (posição de versão antiga) vale 0
// e fica depois dos carimbados, sem sumir da lista.
import { sinoDeConclusao } from '#lib/sons.ts';

const chavePosicao = (slug: string) => `tabernaculo:livro:${slug}`;
const chaveFracao = (slug: string) => `tabernaculo:livro-fracao:${slug}`;
const chaveLidos = (slug: string) => `tabernaculo:livro-lidos:${slug}`;
const chaveConcluidas = (slug: string) => `tabernaculo:livro-concluidas:${slug}`;
const chaveEm = (slug: string) => `tabernaculo:livro-em:${slug}`;

function lerJson<T>(chave: string, padrao: T): T {
	try {
		const cru = localStorage.getItem(chave);
		return cru ? (JSON.parse(cru) as T) : padrao;
	} catch {
		return padrao;
	}
}

/** Capítulo onde a leitura parou, a partir de 1; 0 sem posição. */
export function posicaoDe(slug: string): number {
	const capitulo = Number(localStorage.getItem(chavePosicao(slug)) ?? 0);
	return Number.isInteger(capitulo) && capitulo > 0 ? capitulo : 0;
}

export function fracaoDe(slug: string, capitulo: number): number {
	const guardada = lerJson<{ capitulo?: number; fracao?: number }>(chaveFracao(slug), {});
	if (guardada.capitulo !== capitulo) return 0;
	const fracao = Number(guardada.fracao ?? 0);
	return Number.isFinite(fracao) ? Math.min(1, Math.max(0, fracao)) : 0;
}

/** Quando a leitura parou neste livro (ms); 0 se nunca carimbado. */
export function lidoEmDe(slug: string): number {
	const em = Number(localStorage.getItem(chaveEm(slug)) ?? 0);
	return Number.isFinite(em) && em > 0 ? em : 0;
}

let ultimoEm = 0;
/** Agora em ms, sempre maior que o anterior (mesma regra do Flutter). */
function agoraCarimbo(): number {
	const agora = Date.now();
	return (ultimoEm = agora > ultimoEm ? agora : ultimoEm + 1);
}

export function registrarPosicao(slug: string, capitulo: number, fracao = 0): void {
	localStorage.setItem(chavePosicao(slug), String(capitulo));
	localStorage.setItem(
		chaveFracao(slug),
		JSON.stringify({ capitulo, fracao: Math.min(1, Math.max(0, fracao)) })
	);
	localStorage.setItem(chaveEm(slug), String(agoraCarimbo()));
}

/** Capítulos lidos da obra, a partir de 1, migrando a chave antiga. */
export function lidosDe(slug: string): Set<number> {
	const lidos = new Set<number>(
		lerJson<number[]>(chaveLidos(slug), []).filter(
			(c) => Number.isInteger(c) && c > 0
		)
	);
	const prefixoAntigo = `lido:biblioteca:${slug}:`;
	let migrou = false;
	for (let i = localStorage.length - 1; i >= 0; i--) {
		const chave = localStorage.key(i);
		if (!chave?.startsWith(prefixoAntigo)) continue;
		const capitulo = Number(chave.slice(prefixoAntigo.length));
		if (Number.isInteger(capitulo) && capitulo > 0 && localStorage.getItem(chave) === '1') {
			lidos.add(capitulo);
		}
		localStorage.removeItem(chave);
		migrou = true;
	}
	if (migrou) gravarLidos(slug, lidos);
	return lidos;
}

function gravarLidos(slug: string, lidos: Set<number>): void {
	if (lidos.size) {
		localStorage.setItem(chaveLidos(slug), JSON.stringify([...lidos].sort((a, b) => a - b)));
	} else {
		localStorage.removeItem(chaveLidos(slug));
	}
}

export function foiLido(slug: string, capitulo: number): boolean {
	return lidosDe(slug).has(capitulo);
}

export function quantosLidos(slug: string): number {
	return lidosDe(slug).size;
}

/** Marca ou desmarca; devolve o estado novo. */
export function alternarLido(slug: string, capitulo: number): boolean {
	const lidos = lidosDe(slug);
	const marcar = !lidos.has(capitulo);
	if (marcar) lidos.add(capitulo);
	else lidos.delete(capitulo);
	gravarLidos(slug, lidos);
	if (marcar) sinoDeConclusao();
	return marcar;
}

export function definirLido(slug: string, capitulo: number, lido: boolean): void {
	const lidos = lidosDe(slug);
	const novo = lido && !lidos.has(capitulo);
	if (lido) lidos.add(capitulo);
	else lidos.delete(capitulo);
	gravarLidos(slug, lidos);
	if (novo) sinoDeConclusao();
}

export function concluidasDe(slug: string): number {
	const voltas = Number(localStorage.getItem(chaveConcluidas(slug)) ?? 0);
	return Number.isInteger(voltas) && voltas > 0 ? voltas : 0;
}

/**
 * Terminar a leitura (LeituraDeLivros.concluir do Flutter): a obra é dada
 * como lida, posição e capítulos marcados voltam ao zero e a contagem de
 * leituras sobe. Favoritos e notas continuam.
 */
export function concluirLeitura(slug: string): void {
	localStorage.removeItem(chavePosicao(slug));
	localStorage.removeItem(chaveFracao(slug));
	localStorage.removeItem(chaveLidos(slug));
	localStorage.removeItem(chaveEm(slug));
	localStorage.setItem(chaveConcluidas(slug), String(concluidasDe(slug) + 1));
	sinoDeConclusao();
}

/** Slugs com qualquer progresso local (posição, lidos ou voltas). */
export function slugsComProgresso(): string[] {
	const slugs = new Set<string>();
	for (let i = 0; i < localStorage.length; i++) {
		const chave = localStorage.key(i) ?? '';
		for (const prefixo of [
			'tabernaculo:livro:',
			'tabernaculo:livro-lidos:',
			'tabernaculo:livro-concluidas:'
		]) {
			if (chave.startsWith(prefixo)) slugs.add(chave.slice(prefixo.length));
		}
	}
	return [...slugs].filter(Boolean).sort();
}

// --- sincronia com a conta (campo `livros` de usuarios/{uid}) --- //

/** Um livro no formato da conta (capítulos a partir de 0). */
export type LivroDaConta = {
	concluidas: number;
	posicao?: { capitulo: number; fracao: number; em: number };
	lidos: number[];
	[chave: string]: unknown;
};

function livroLocalParaConta(slug: string): LivroDaConta {
	const capitulo = posicaoDe(slug);
	const livro: LivroDaConta = {
		concluidas: concluidasDe(slug),
		lidos: [...lidosDe(slug)].map((c) => c - 1).sort((a, b) => a - b)
	};
	if (capitulo > 0) {
		livro.posicao = {
			capitulo: capitulo - 1,
			fracao: fracaoDe(slug, capitulo),
			em: lidoEmDe(slug)
		};
	}
	return livro;
}

function aplicarLivroDaConta(slug: string, livro: LivroDaConta): void {
	if (livro.concluidas > 0) {
		localStorage.setItem(chaveConcluidas(slug), String(livro.concluidas));
	} else {
		localStorage.removeItem(chaveConcluidas(slug));
	}
	gravarLidos(slug, new Set(livro.lidos.map((c) => c + 1)));
	if (livro.posicao) {
		localStorage.setItem(chavePosicao(slug), String(livro.posicao.capitulo + 1));
		localStorage.setItem(
			chaveFracao(slug),
			JSON.stringify({
				capitulo: livro.posicao.capitulo + 1,
				fracao: Math.min(1, Math.max(0, livro.posicao.fracao || 0))
			})
		);
		if (livro.posicao.em > 0) {
			localStorage.setItem(chaveEm(slug), String(livro.posicao.em));
			if (livro.posicao.em > ultimoEm) ultimoEm = livro.posicao.em;
		} else {
			localStorage.removeItem(chaveEm(slug));
		}
	} else {
		// Sem posição na volta vencedora: o livro terminou (ou nunca
		// começou) e a posição local não pode ressuscitar.
		localStorage.removeItem(chavePosicao(slug));
		localStorage.removeItem(chaveFracao(slug));
		localStorage.removeItem(chaveEm(slug));
	}
}

function livroRemotoConfiavel(bruto: unknown): LivroDaConta | null {
	if (!bruto || typeof bruto !== 'object') return null;
	const remoto = bruto as Record<string, unknown>;
	const concluidasBrutas = Number(remoto.concluidas ?? 0);
	const concluidas = Number.isInteger(concluidasBrutas)
		? Math.min(1000, Math.max(0, concluidasBrutas))
		: 0;
	const lidos = [
		...new Set(
			(Array.isArray(remoto.lidos) ? remoto.lidos : []).filter(
				(c): c is number => Number.isInteger(c) && c >= 0 && c < 10000
			)
		)
	].sort((a, b) => a - b);
	const livro: LivroDaConta = { ...remoto, concluidas, lidos };
	delete livro.posicao;
	const posicao = remoto.posicao as
		| { capitulo?: unknown; fracao?: unknown; em?: unknown }
		| undefined;
	if (
		posicao &&
		Number.isInteger(posicao.capitulo) &&
		(posicao.capitulo as number) >= 0 &&
		(posicao.capitulo as number) < 10000
	) {
		const em = Number(posicao.em ?? 0);
		livro.posicao = {
			capitulo: posicao.capitulo as number,
			fracao: Math.min(1, Math.max(0, Number(posicao.fracao ?? 0) || 0)),
			// Carimbo no futuro não pode vencer para sempre (limitarCarimboNoFuturo).
			em: Number.isFinite(em) && em > 0 ? Math.min(em, Date.now()) : 0
		};
	}
	return livro;
}

/**
 * Funde os livros da conta com os deste aparelho e devolve o mapa já
 * fundido, pronto para subir (LeituraDeLivros.fundir do Flutter): por
 * livro, a volta (leituras concluídas) maior vence por inteiro, porque
 * terminar um livro zera a leitura e uma cópia velha não pode
 * ressuscitar a posição; na mesma volta, os capítulos lidos se somam e
 * vale a posição mais recente pelo carimbo `em`.
 *
 * A forma antiga da v2 ({ slug: capítulo a partir de 1 }, sem volta nem
 * lidos) é convertida antes, sem apagar o que a conta já tinha.
 */
export function fundirLivrosDaConta(
	bruto: Record<string, unknown>
): Record<string, LivroDaConta> {
	const remotos: Record<string, LivroDaConta> = {};
	const mapa =
		bruto.livros && typeof bruto.livros === 'object'
			? (bruto.livros as Record<string, unknown>)
			: {};
	for (const [slug, valor] of Object.entries(mapa)) {
		const livro = livroRemotoConfiavel(valor);
		if (livro) remotos[slug] = livro;
	}
	for (const [slug, valor] of Object.entries(bruto)) {
		if (typeof valor === 'number' && valor > 0 && !remotos[slug]) {
			remotos[slug] = {
				concluidas: 0,
				posicao: { capitulo: valor - 1, fracao: 0, em: 0 },
				lidos: []
			};
		}
	}

	const fundidos: Record<string, LivroDaConta> = {};
	const slugs = [...new Set([...Object.keys(remotos), ...slugsComProgresso()])].sort();
	for (const slug of slugs) {
		const remoto = remotos[slug];
		const local = livroLocalParaConta(slug);
		if (!remoto) {
			fundidos[slug] = local;
			continue;
		}
		if (remoto.concluidas > local.concluidas) {
			aplicarLivroDaConta(slug, remoto);
			fundidos[slug] = remoto;
			continue;
		}
		if (remoto.concluidas < local.concluidas) {
			const vencedor: LivroDaConta = { ...remoto, ...local };
			if (!local.posicao) delete vencedor.posicao;
			fundidos[slug] = vencedor;
			continue;
		}
		const lidos = [...new Set([...local.lidos, ...remoto.lidos])].sort((a, b) => a - b);
		const posicao =
			remoto.posicao && (!local.posicao || remoto.posicao.em > local.posicao.em)
				? remoto.posicao
				: local.posicao;
		const fundido: LivroDaConta = { ...remoto, concluidas: local.concluidas, lidos };
		if (posicao) fundido.posicao = posicao;
		else delete fundido.posicao;
		aplicarLivroDaConta(slug, fundido);
		fundidos[slug] = fundido;
	}
	return fundidos;
}
