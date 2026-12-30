import { error } from '@sveltejs/kit';
import { readFile } from 'node:fs/promises';
import path from 'node:path';
import { canon, catalogo, catalogoExtras, obraParaAbrir } from '#lib/dados.ts';
import type { EntryGenerator, PageServerLoad } from './$types';

export const entries: EntryGenerator = () =>
	[...catalogo, ...catalogoExtras].map((obra) => ({ obra: obra.slug }));

// Obras de sermões com filtro por livro da Bíblia no sumário
// (ObraDaBiblioteca.deSermoes do app); Sermões em Velas e Apenas uma
// Reunião de Oração ficam na seção sem esse filtro.
const deSermoes = new Set([
	'tipos_e_emblemas',
	'as_gloriosas_realizacoes_de_cristo',
	'o_consolador_dos_aflitos',
	'conversas_com_lavradores',
	'esbocos_de_sermoes',
	'mensagens_a_multidao',
	'ate_que_ele_venha',
	'cristo_no_antigo_testamento',
	'o_pulpito_de_new_park_street',
	'o_pulpito_do_tabernaculo_metropolitano'
]);

// Livro do texto-base de um capítulo, como livroDoTextoBase do app: só os
// primeiros parágrafos contam, abrindo o parágrafo ou fechando a citação.
// Nomes em inglês para os púlpitos dos recursos extras, na ordem do
// cânon: o texto-base vem citado em inglês, "(Malachi 3:6)".
const nomesEmIngles = [
	'Genesis', 'Exodus', 'Leviticus', 'Numbers', 'Deuteronomy', 'Joshua',
	'Judges', 'Ruth', '1 Samuel', '2 Samuel', '1 Kings', '2 Kings',
	'1 Chronicles', '2 Chronicles', 'Ezra', 'Nehemiah', 'Esther', 'Job',
	'Psalms', 'Psalm', 'Proverbs', 'Ecclesiastes', 'Song of Solomon',
	'Isaiah', 'Jeremiah', 'Lamentations', 'Ezekiel', 'Daniel', 'Hosea',
	'Joel', 'Amos', 'Obadiah', 'Jonah', 'Micah', 'Nahum', 'Habakkuk',
	'Zephaniah', 'Haggai', 'Zechariah', 'Malachi', 'Matthew', 'Mark',
	'Luke', 'John', 'Acts', 'Romans', '1 Corinthians', '2 Corinthians',
	'Galatians', 'Ephesians', 'Philippians', 'Colossians',
	'1 Thessalonians', '2 Thessalonians', '1 Timothy', '2 Timothy',
	'Titus', 'Philemon', 'Hebrews', 'James', '1 Peter', '2 Peter',
	'1 John', '2 John', '3 John', 'Jude', 'Revelation'
];
const slugsEmIngles = [
	'genesis', 'exodo', 'levitico', 'numeros', 'deuteronomio', 'josue',
	'juizes', 'rute', '1samuel', '2samuel', '1reis', '2reis', '1cronicas',
	'2cronicas', 'esdras', 'neemias', 'ester', 'jo', 'salmos', 'salmos',
	'proverbios', 'eclesiastes', 'cantares', 'isaias', 'jeremias',
	'lamentacoes', 'ezequiel', 'daniel', 'oseias', 'joel', 'amos',
	'obadias', 'jonas', 'miqueias', 'naum', 'habacuque', 'sofonias',
	'ageu', 'zacarias', 'malaquias', 'mateus', 'marcos', 'lucas', 'joao',
	'atos', 'romanos', '1corintios', '2corintios', 'galatas', 'efesios',
	'filipenses', 'colossenses', '1tessalonicenses', '2tessalonicenses',
	'1timoteo', '2timoteo', 'tito', 'filemom', 'hebreus', 'tiago',
	'1pedro', '2pedro', '1joao', '2joao', '3joao', 'judas', 'apocalipse'
];
const porNome = new Map<string, string>([
	...canon.map((livro) => [livro.nome, livro.slug] as const),
	['Salmo', 'salmos'],
	['Cantares', 'cantares'],
	['Oséias', 'oseias'],
	...nomesEmIngles.map((nome, i) => [nome, slugsEmIngles[i]] as const)
]);
const nomes = [...porNome.keys()]
	.sort((a, b) => b.length - a.length)
	.map((nome) => nome.replace(/[.*+?^${}()|[\]\\]/g, '\\$&'))
	.join('|');
const referencia = new RegExp(`(${nomes}) (\\d+):(\\d+)`);
const referenciaDeCapituloUnico = new RegExp(`(${nomes}) (\\d+)[,:]`);

function livroDoTextoBase(inicio: string[]): string | null {
	for (const paragrafo of inicio.slice(0, 4)) {
		const abertura = referencia.exec(paragrafo);
		if (abertura && abertura.index === 0) return porNome.get(abertura[1]) ?? null;
		const aberturaUnica = referenciaDeCapituloUnico.exec(paragrafo);
		if (aberturaUnica && aberturaUnica.index === 0) {
			const slug = porNome.get(aberturaUnica[1]);
			if (slug && canon.find((l) => l.slug === slug)?.capitulos === 1) return slug;
		}
		const fechos: string[] = [];
		const parenteses = /\(([^()]*)\)\.?\s*$/.exec(paragrafo);
		if (parenteses) fechos.push(parenteses[1]);
		const aspas = paragrafo.lastIndexOf('"');
		if (aspas >= 0 && aspas < paragrafo.length - 1) fechos.push(paragrafo.slice(aspas + 1));
		for (const trecho of fechos) {
			const achado = referencia.exec(trecho);
			if (achado) return porNome.get(achado[1]) ?? null;
		}
	}
	return null;
}

export const load: PageServerLoad = async ({ params }) => {
	const obra = obraParaAbrir(params.obra);
	if (!obra) error(404, 'Obra não encontrada.');

	const caminho = path.join(
		process.cwd(),
		'static',
		'dados',
		'biblioteca',
		obra.pasta ?? obra.secao,
		obra.slug,
		'indice.json'
	);
	const indice = JSON.parse(await readFile(caminho, 'utf8')) as {
		capitulos: {
			titulo: string;
			arquivo: string;
			inicio?: string[];
			numero?: number | null;
			ano?: number | null;
			tema?: string | null;
		}[];
	};
	const comFiltro = deSermoes.has(obra.slug);
	// Revista e púlpitos: busca e filtros por tema/ano (e número, nos
	// sermões) como no sumário do Flutter. Livro de sermões sem
	// metadados fica só com o filtro pelos 66 livros.
	const ehRevista = obra.secao === 'revistas';
	const comMetadados =
		comFiltro &&
		indice.capitulos.some(
			(c) => c.numero != null || c.ano != null || (c.tema?.trim() ?? '') !== ''
		);

	return {
		obra,
		comFiltro,
		ehRevista,
		comMetadados,
		capitulos: indice.capitulos.map((capitulo, i) => ({
			numero: i + 1,
			titulo: capitulo.titulo,
			livro: comFiltro ? livroDoTextoBase(capitulo.inicio ?? []) : null,
			// Número do sermão, ano e tema do capítulo, quando o índice
			// os traz (revista e púlpitos em inglês).
			numeroDoSermao: capitulo.numero ?? null,
			ano: capitulo.ano ?? null,
			tema: capitulo.tema?.trim() ? capitulo.tema : null
		}))
	};
};
