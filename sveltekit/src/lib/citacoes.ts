// Citações dentro do texto da introdução (abertura_de_livro.dart do
// Flutter): "Sermão N" leva ao capítulo do púlpito, em modo consulta, e
// o título inteiro de uma obra da estante leva ao sumário dela. Sermão
// de púlpito ainda em inglês só vira link nos recursos extras; fora
// deles o texto fica como está, sem prometer toque que não leva a
// lugar nenhum. O título de O Tabernáculo Metropolitano fica de fora
// da busca por título, porque nas introduções ele nomeia o prédio.
import { base } from '#lib/base.ts';
import { catalogo, obraParaAbrir } from '#lib/dados.ts';

export type TrechoComCitacao = { texto: string; href?: string; rotulo?: string };

// Capítulos de New Park Street que juntam mais de um número de sermão.
const capitulosJuntosDeNewParkStreet: [number, number][] = [
	[7, 8],
	[39, 40],
	[41, 42],
	[61, 62],
	[66, 67],
	[81, 82],
	[141, 142],
	[154, 155],
	[268, 270],
	[297, 298],
	[331, 332]
];

// Números do Metropolitano que são dois sermões cada (1451A e 1451B),
// um por capítulo: a citação pelo número abre o primeiro dos dois.
const sermoesDivididosDoMetropolitano = [
	1451, 1452, 1454, 1457, 1459, 1461, 1463, 1465, 1467, 1634
];

/** O capítulo de um sermão citado pelo número, na obra do púlpito dele. */
export function capituloDoSermaoCitado(
	numero: number
): { obra: string; capitulo: number } | null {
	if (numero >= 1 && numero <= 347) {
		let capitulo = numero;
		for (const [de, ate] of capitulosJuntosDeNewParkStreet) {
			if (numero > de) capitulo -= (numero < ate ? numero : ate) - de;
		}
		return { obra: 'o_pulpito_de_new_park_street', capitulo };
	}
	if (numero >= 348 && numero <= 3563) {
		let capitulo = numero - 347;
		// 389 e 390 moram num capítulo só.
		if (numero >= 390) capitulo--;
		capitulo += sermoesDivididosDoMetropolitano.filter(
			(dividido) => numero > dividido
		).length;
		return { obra: 'o_pulpito_do_tabernaculo_metropolitano', capitulo };
	}
	return null;
}

type Citacao = { inicio: number; fim: number; href: string; rotulo: string };

function escapar(texto: string): string {
	return texto.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
}

/**
 * O parágrafo partido em trechos, com href nos que citam obra ou
 * sermão. [recursosExtras] libera os púlpitos em inglês.
 */
export function trechosComCitacoes(
	paragrafo: string,
	recursosExtras: boolean
): TrechoComCitacao[] {
	const citacoes: Citacao[] = [];
	// "Sermão 1595: O vale da sombra da morte": o título inteiro entra
	// no link, até a vírgula ou o ponto que retoma a frase.
	for (const achado of paragrafo.matchAll(/Sermão (\d+)(?:-(\d+))?(?:: [^.,;!?()"]+)?/g)) {
		const destino = capituloDoSermaoCitado(Number(achado[1]));
		if (!destino) continue;
		const obra = obraParaAbrir(destino.obra);
		if (!obra || (obra.ingles && !recursosExtras)) continue;
		citacoes.push({
			inicio: achado.index,
			fim: achado.index + achado[0].length,
			href: `${base}/consultar/${destino.obra}/${destino.capitulo}`,
			rotulo: `Abrir o ${achado[0]} na Biblioteca`
		});
	}
	const obras = catalogo
		.filter((obra) => obra.slug !== 'o_tabernaculo_metropolitano_sua_historia_e_obra')
		.sort((a, b) => b.titulo.length - a.titulo.length);
	for (const obra of obras) {
		for (const achado of paragrafo.matchAll(new RegExp(escapar(obra.titulo), 'gi'))) {
			const inicio = achado.index;
			const fim = inicio + achado[0].length;
			if (citacoes.some((c) => inicio < c.fim && fim > c.inicio)) continue;
			citacoes.push({
				inicio,
				fim,
				href: `${base}/biblioteca/${obra.slug}`,
				rotulo: `Abrir ${obra.titulo} na Biblioteca`
			});
		}
	}
	citacoes.sort((a, b) => a.inicio - b.inicio);
	const trechos: TrechoComCitacao[] = [];
	let cursor = 0;
	for (const citacao of citacoes) {
		if (citacao.inicio > cursor) {
			trechos.push({ texto: paragrafo.slice(cursor, citacao.inicio) });
		}
		trechos.push({
			texto: paragrafo.slice(citacao.inicio, citacao.fim),
			href: citacao.href,
			rotulo: citacao.rotulo
		});
		cursor = citacao.fim;
	}
	if (cursor < paragrafo.length) trechos.push({ texto: paragrafo.slice(cursor) });
	return trechos;
}
