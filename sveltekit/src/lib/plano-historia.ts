// "A História da Bíblia em Um Ano": plano fixo só da conta do Felipe,
// dentro dos recursos extras em Meus Planos. Não é público, não entra
// na escolha anual dos três planos e nenhum outro usuário o vê.
//
// A escala de Ussher é o mapa da era de cada dia, não a régua da
// leitura: criação em 4004 a.C. no dia 1 e Apocalipse, por volta de
// 95 d.C., no dia 365, cerca de 11 anos de história por dia. A leitura
// de cada era é distribuída pelos dias dela para a carga ficar
// equilibrada, sem o Novo Testamento inteiro cair em dez dias.

import type { DiaProprio, FaixaGravada } from '#lib/estado.ts';

type Trecho = [livro: string, de: number, ate: number];
type Era = {
	/** Primeiro e último dia do ano (1 a 365). */
	de: number;
	ate: number;
	nome: string;
	trechos: Trecho[];
};

const eras: Era[] = [
	{
		de: 1,
		ate: 31,
		nome: 'a criação e a queda',
		trechos: [
			['genesis', 1, 4],
			['salmos', 8, 8],
			['salmos', 19, 19],
			['salmos', 104, 104],
			['proverbios', 8, 8],
			['jo', 38, 42],
			['salmos', 90, 90],
			['eclesiastes', 1, 3],
			['genesis', 5, 5],
			['1cronicas', 1, 1]
		]
	},
	{
		de: 32,
		ate: 147,
		nome: 'de Adão ao dilúvio',
		trechos: [
			['jo', 1, 37],
			['salmos', 1, 7],
			['salmos', 11, 18],
			['salmos', 23, 24],
			['salmos', 29, 29],
			['salmos', 33, 33],
			['salmos', 46, 46],
			['salmos', 73, 73],
			['salmos', 91, 91],
			['salmos', 103, 103],
			['salmos', 121, 121],
			['salmos', 139, 139],
			['proverbios', 1, 7],
			['proverbios', 9, 16],
			['eclesiastes', 4, 12],
			['genesis', 6, 6]
		]
	},
	{
		de: 148,
		ate: 148,
		nome: 'o dilúvio',
		trechos: [['genesis', 7, 9]]
	},
	{
		de: 149,
		ate: 181,
		nome: 'as nações e Babel',
		trechos: [
			['genesis', 10, 11],
			['1cronicas', 1, 2],
			['salmos', 2, 2],
			['salmos', 47, 47],
			['salmos', 67, 67],
			['salmos', 82, 82],
			['salmos', 96, 100],
			['proverbios', 17, 24],
			['cantares', 1, 8]
		]
	},
	{
		de: 182,
		ate: 212,
		nome: 'os patriarcas',
		trechos: [['genesis', 12, 50]]
	},
	{
		de: 213,
		ate: 243,
		nome: 'o Êxodo e a conquista',
		trechos: [
			['exodo', 1, 40],
			['levitico', 1, 27],
			['numeros', 1, 36],
			['deuteronomio', 1, 34],
			['josue', 1, 24]
		]
	},
	{
		de: 244,
		ate: 273,
		nome: 'os juízes e os primeiros reis',
		trechos: [
			['juizes', 1, 21],
			['rute', 1, 4],
			['1samuel', 1, 31],
			['2samuel', 1, 24],
			['1reis', 1, 11],
			['salmos', 51, 51],
			['proverbios', 25, 31]
		]
	},
	{
		de: 274,
		ate: 304,
		nome: 'os reis e os profetas',
		trechos: [
			['1reis', 12, 22],
			['2reis', 1, 24],
			['2cronicas', 10, 35],
			['isaias', 1, 39],
			['oseias', 1, 14],
			['joel', 1, 3],
			['amos', 1, 9],
			['obadias', 1, 1],
			['jonas', 1, 4],
			['miqueias', 1, 7],
			['naum', 1, 3],
			['habacuque', 1, 3],
			['sofonias', 1, 3],
			['jeremias', 1, 52]
		]
	},
	{
		de: 305,
		ate: 334,
		nome: 'o exílio, o retorno e os anos de silêncio',
		trechos: [
			['2reis', 25, 25],
			['2cronicas', 36, 36],
			['lamentacoes', 1, 5],
			['ezequiel', 1, 48],
			['daniel', 1, 12],
			['isaias', 40, 66],
			['esdras', 1, 10],
			['ester', 1, 10],
			['neemias', 1, 13],
			['ageu', 1, 2],
			['zacarias', 1, 14],
			['malaquias', 1, 4]
		]
	},
	{
		de: 335,
		ate: 365,
		nome: 'de Belém ao Apocalipse',
		trechos: [
			['lucas', 1, 24],
			['mateus', 1, 28],
			['marcos', 1, 16],
			['joao', 1, 21],
			['atos', 1, 28],
			['romanos', 1, 16],
			['1corintios', 1, 16],
			['2corintios', 1, 13],
			['galatas', 1, 6],
			['efesios', 1, 6],
			['filipenses', 1, 4],
			['colossenses', 1, 4],
			['1tessalonicenses', 1, 5],
			['2tessalonicenses', 1, 3],
			['1timoteo', 1, 6],
			['2timoteo', 1, 4],
			['tito', 1, 3],
			['filemom', 1, 1],
			['hebreus', 1, 13],
			['tiago', 1, 5],
			['1pedro', 1, 5],
			['2pedro', 1, 3],
			['1joao', 1, 5],
			['2joao', 1, 1],
			['3joao', 1, 1],
			['judas', 1, 1],
			['apocalipse', 1, 22]
		]
	}
];

/** Marcos do vídeo, no dia do ano de cada um. */
const marcos: Record<number, string> = {
	1: 'Adão criado',
	148: 'o dilúvio',
	186: 'a promessa a Abraão',
	206: 'a família de Jacó desce ao Egito',
	224: 'o mar Vermelho',
	305: 'a destruição do templo pela Babilônia',
	318: 'Malaquias',
	342: 'a rededicação do templo',
	351: 'Roma conquista Jerusalém',
	356: 'o nascimento de Jesus',
	359: 'a morte e a ressurreição',
	363: 'a destruição do segundo templo',
	365: 'o Apocalipse'
};

/** Ano da escala de Ussher para o dia: 4004 a.C. a cerca de 95 d.C. */
function anoDaEscala(dia: number): string {
	const ano = Math.round(-4004 + ((dia - 1) * 4099) / 364);
	if (ano < 0) return `${-ano} a.C.`;
	if (ano === 0) return '1 a.C.';
	return `${ano} d.C.`;
}

/** Capítulo do marco, lido no dia dele mesmo fora da fatia da era. */
const leituraDoMarco: Record<number, Trecho> = {
	1: ['genesis', 1, 2],
	148: ['genesis', 7, 9],
	186: ['genesis', 12, 12],
	206: ['genesis', 46, 46],
	224: ['exodo', 14, 14],
	305: ['2reis', 25, 25],
	318: ['malaquias', 1, 4],
	342: ['daniel', 8, 8],
	351: ['lucas', 2, 2],
	356: ['mateus', 1, 2],
	359: ['mateus', 27, 28],
	363: ['mateus', 24, 24],
	365: ['apocalipse', 21, 22]
};

function capitulosDaEra(era: Era): { livro: string; capitulo: number }[] {
	const capitulos: { livro: string; capitulo: number }[] = [];
	for (const [livro, de, ate] of era.trechos) {
		for (let capitulo = de; capitulo <= ate; capitulo++) capitulos.push({ livro, capitulo });
	}
	return capitulos;
}

function faixasDe(capitulos: { livro: string; capitulo: number }[]): FaixaGravada[] {
	const faixas: FaixaGravada[] = [];
	for (const { livro, capitulo } of capitulos) {
		const ultima = faixas[faixas.length - 1];
		if (ultima && ultima.book === livro && ultima.toChapter === capitulo - 1) {
			ultima.toChapter = capitulo;
		} else {
			faixas.push({ book: livro, fromChapter: capitulo, toChapter: capitulo });
		}
	}
	return faixas;
}

/** Os 365 dias, cada um com o marcador da escala no topo. */
export const diasDoPlanoHistoria: DiaProprio[] = (() => {
	const dias: DiaProprio[] = [];
	for (const era of eras) {
		const capitulos = capitulosDaEra(era);
		const totalDeDias = era.ate - era.de + 1;
		for (let i = 0; i < totalDeDias; i++) {
			const dia = era.de + i;
			// Fatia proporcional da era: todo dia lê, sem dia vazio nem
			// dia com a era inteira.
			const inicio = Math.floor((i * capitulos.length) / totalDeDias);
			const fim = Math.max(inicio + 1, Math.floor(((i + 1) * capitulos.length) / totalDeDias));
			const marco = marcos[dia];
			dias.push({
				numero: dia,
				titulo: `Dia ${dia}, por volta de ${anoDaEscala(dia)}, ${marco ?? era.nome}`,
				descricao:
					dia === 1
						? 'Datas aproximadas pela contagem de Ussher, discutidas principalmente nos primeiros meses.'
						: undefined,
				faixas: faixasDe([
					...(leituraDoMarco[dia]
						? capitulosDaEra({ de: dia, ate: dia, nome: '', trechos: [leituraDoMarco[dia]] })
						: []),
					...capitulos.slice(inicio, Math.min(fim, capitulos.length))
				])
			});
		}
	}
	return dias;
})();

export const idDoPlanoHistoria = 'historia-da-biblia';
export const tituloDoPlanoHistoria = 'A História da Bíblia em Um Ano';
export const descricaoDoPlanoHistoria =
	'Toda a história bíblica em um ano, da criação ao Apocalipse, pela escala de Ussher: cerca de 11 anos de história por dia. Datas aproximadas pela contagem de Ussher, discutidas principalmente nos primeiros meses.';
