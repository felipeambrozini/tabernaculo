// A epígrafe de um devocional (spansDeCitacao + _comVersiculosResolvidos
// do Flutter): uma linha por versículo-base, citação entre aspas e
// referência em caixa-alta clicável, com o recorte inteiro no destaque.
// No raro dia com mais de uma passagem, o versículo principal é o
// trecho do JSON (com reticências, como no livro) e os outros vêm
// inteiros da Bíblia servida em /dados/biblia/<slug>/<capítulo>.json.
import { buscarJson } from '#lib/dados.ts';
import {
	faixasDaReferencia,
	linkDaFaixa,
	rotuloDaFaixa,
	type FaixaDeVersiculos
} from '#lib/referencias.ts';

export type ParDaEpigrafe = {
	/** Rótulo por extenso, ex.: "Salmo 102:13 e 14". */
	referencia: string;
	versiculo: string;
	/** Link para a Bíblia no recorte; vazio quando não resolve. */
	href: string;
	faixa?: FaixaDeVersiculos;
};

const capitulos = new Map<string, Promise<Record<string, string>>>();

function capitulo(slug: string, numero: number): Promise<Record<string, string>> {
	const chave = `${slug}/${numero}`;
	let pedido = capitulos.get(chave);
	if (!pedido) {
		pedido = buscarJson<{ versiculos: Record<string, string> }>(
			`/dados/biblia/${slug}/${numero}.json`
		)
			.then((dados) => dados.versiculos)
			.catch(() => ({}));
		capitulos.set(chave, pedido);
	}
	return pedido;
}

async function textoDaFaixa(faixa: FaixaDeVersiculos): Promise<string> {
	const versiculos = await capitulo(faixa.livro.slug, faixa.capitulo);
	const textos: string[] = [];
	for (let numero = faixa.deVersiculo; numero <= faixa.ateVersiculo; numero++) {
		const texto = versiculos[String(numero)];
		if (texto) textos.push(texto);
	}
	return textos.join(' ');
}

/**
 * Os pares (referência, versículo) da leitura, o principal primeiro.
 * Sem referência que resolva, devolve o par como veio do JSON.
 */
export async function paresDaEpigrafe(leitura: {
	referencia: string;
	versiculo: string;
}): Promise<ParDaEpigrafe[]> {
	const faixas = faixasDaReferencia(leitura.referencia);
	if (!faixas.length) {
		return leitura.referencia || leitura.versiculo
			? [{ referencia: leitura.referencia, versiculo: leitura.versiculo, href: '' }]
			: [];
	}
	const pares: ParDaEpigrafe[] = [];
	for (const [indice, faixa] of faixas.entries()) {
		const buscado = await textoDaFaixa(faixa);
		// O trecho do JSON vale para o principal; os outros vão inteiros.
		const versiculo = indice === 0 && leitura.versiculo ? leitura.versiculo : buscado;
		if (!versiculo && indice > 0) continue;
		pares.push({
			referencia: rotuloDaFaixa(faixa),
			versiculo,
			href: linkDaFaixa(faixa),
			faixa
		});
	}
	return pares.length
		? pares
		: [{ referencia: leitura.referencia, versiculo: leitura.versiculo, href: '' }];
}

/** A citação em texto puro, uma linha por versículo-base (textoDeCitacao). */
export function textoDeCitacao(pares: ParDaEpigrafe[]): string {
	return pares
		.filter((par) => par.referencia || par.versiculo)
		.map((par) =>
			[
				par.versiculo ? `"${par.versiculo}"` : '',
				par.referencia ? par.referencia.toUpperCase() : ''
			]
				.filter(Boolean)
				.join(' ')
		)
		.join('\n');
}
