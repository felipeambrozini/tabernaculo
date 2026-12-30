// Referências bíblicas como no canon.dart do Flutter: trechos de uma
// referência que cita mais de uma passagem, faixa de versículos com o
// recorte inteiro, Salmo no singular e intervalo como se lê ("1 e 2",
// "1 a 3"). A Hoje, o Devocional e a Bíblia leem daqui em vez de cada
// tela remontar a sua versão.
import { base } from '#lib/base.ts';
import { resolverReferencia, type LivroCanon } from '#lib/dados.ts';

export type FaixaDeVersiculos = {
	livro: LivroCanon;
	capitulo: number;
	deVersiculo: number;
	ateVersiculo: number;
};

/** "7" para um só, "1 e 2" para seguidos, "1 a 3" para os demais. */
export function intervaloDeNumeros(de: number, ate: number): string {
	if (ate === de) return `${de}`;
	if (ate === de + 1) return `${de} e ${ate}`;
	return `${de} a ${ate}`;
}

/** Nome do livro numa referência: "Salmo 23:1", no singular. */
export function nomeNaReferencia(livro: LivroCanon): string {
	return livro.slug === 'salmos' ? 'Salmo' : livro.nome;
}

/**
 * Separa em trechos uma referência que cita mais de uma passagem, como
 * "Judas 1:1, 1 Coríntios 1:2, 1 Pedro 1:2" ou "Js 5:12 e Hb 4:9". A
 * vírgula dentro de uma passagem ("Zc 1:12,13") não vira trecho novo:
 * o número solto que segue continua na passagem anterior.
 */
export function trechosDaReferencia(referencia: string): string[] {
	const trechos: string[] = [];
	for (const bruto of referencia.split(/[,;]\s*|\s+e\s+/)) {
		const trecho = bruto.trim();
		if (!trecho) continue;
		if (trechos.length && /^\d+(-\d+)?$/.test(trecho)) {
			trechos[trechos.length - 1] = `${trechos[trechos.length - 1]},${trecho}`;
		} else {
			trechos.push(trecho);
		}
	}
	return trechos;
}

/** Livro, capítulo e faixa de cada trecho que o canon resolve, na ordem. */
export function faixasDaReferencia(referencia: string): FaixaDeVersiculos[] {
	const faixas: FaixaDeVersiculos[] = [];
	for (const trecho of trechosDaReferencia(referencia)) {
		const resolvida = resolverReferencia(trecho);
		if (!resolvida?.versiculo) continue;
		faixas.push({
			livro: resolvida.livro,
			capitulo: resolvida.capitulo,
			deVersiculo: resolvida.versiculo,
			ateVersiculo: resolvida.versiculoFinal ?? resolvida.versiculo
		});
	}
	return faixas;
}

/** Os livros citados, sem repetir, na ordem em que aparecem. */
export function livrosDaReferencia(referencia: string): LivroCanon[] {
	const livros: LivroCanon[] = [];
	for (const trecho of trechosDaReferencia(referencia)) {
		const livro = resolverReferencia(trecho)?.livro;
		if (livro && !livros.some((item) => item.slug === livro.slug)) livros.push(livro);
	}
	return livros;
}

/** Rótulo da faixa por extenso: "Salmo 119:1 a 56", "João 3:16". */
export function rotuloDaFaixa(faixa: FaixaDeVersiculos): string {
	return `${nomeNaReferencia(faixa.livro)} ${faixa.capitulo}:${intervaloDeNumeros(
		faixa.deVersiculo,
		faixa.ateVersiculo
	)}`;
}

/**
 * Referência por extenso, uma passagem por trecho separadas por "; ":
 * o nome inteiro do livro no lugar de sigla, Salmo no singular e o
 * recorte como intervalo. Trecho que o canon não resolve segue como veio.
 */
export function referenciaPorExtenso(referencia: string): string {
	return trechosDaReferencia(referencia)
		.map((trecho) => {
			const faixa = faixasDaReferencia(trecho)[0];
			if (faixa) return rotuloDaFaixa(faixa);
			const resolvida = resolverReferencia(trecho);
			return resolvida
				? `${nomeNaReferencia(resolvida.livro)} ${resolvida.capitulo}`
				: trecho;
		})
		.join('; ');
}

/** Link para a Bíblia na faixa, com o recorte inteiro em destaque. */
export function linkDaFaixa(faixa: FaixaDeVersiculos): string {
	const versiculos =
		faixa.ateVersiculo > faixa.deVersiculo
			? `${faixa.deVersiculo}-${faixa.ateVersiculo}`
			: `${faixa.deVersiculo}`;
	return `${base}/biblia/${faixa.livro.slug}/${faixa.capitulo}?v=${versiculos}`;
}

/** Link da primeira passagem da referência; sem resolução, a Bíblia. */
export function linkDaReferencia(referencia: string): string {
	const faixa = faixasDaReferencia(referencia)[0];
	if (faixa) return linkDaFaixa(faixa);
	const resolvida = resolverReferencia(referencia);
	return resolvida
		? `${base}/biblia/${resolvida.livro.slug}/${resolvida.capitulo}`
		: `${base}/biblia`;
}
