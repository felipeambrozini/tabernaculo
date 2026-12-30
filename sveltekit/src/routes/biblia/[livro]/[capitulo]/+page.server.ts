import { error } from '@sveltejs/kit';
import { readFile } from 'node:fs/promises';
import path from 'node:path';
import { canon, livroPorSlug } from '#lib/dados.ts';
import type { EntryGenerator, PageServerLoad } from './$types';


// O título completo de cada livro (Livro.tituloFormal do app): aparece só
// no capítulo 1 e no cabeçalho da introdução. O canon.json gerado não o
// traz, então ele mora aqui, copiado de lib/dados/canon.dart.
const titulosFormais: Record<string, string> = {
	'genesis': 'O Primeiro Livro de Moisés, chamado Gênesis',
	'exodo': 'O Segundo Livro de Moisés, chamado Êxodo',
	'levitico': 'O Terceiro Livro de Moisés, chamado Levítico',
	'numeros': 'O Quarto Livro de Moisés, chamado Números',
	'deuteronomio': 'O Quinto Livro de Moisés, chamado Deuteronômio',
	'josue': 'O Livro de Josué',
	'juizes': 'O Livro de Juízes',
	'rute': 'O Livro de Rute',
	'1samuel': 'O Primeiro Livro de Samuel',
	'2samuel': 'O Segundo Livro de Samuel',
	'1reis': 'O Primeiro Livro de Reis',
	'2reis': 'O Segundo Livro de Reis',
	'1cronicas': 'O Primeiro Livro das Crônicas',
	'2cronicas': 'O Segundo Livro das Crônicas',
	'esdras': 'O Livro de Esdras',
	'neemias': 'O Livro de Neemias',
	'ester': 'O Livro de Ester',
	'jo': 'O Livro de Jó',
	'salmos': 'O Livro de Salmos',
	'proverbios': 'O Livro de Provérbios',
	'eclesiastes': 'O Livro de Eclesiastes',
	'cantares': 'Cantares de Salomão',
	'isaias': 'O Livro de Isaías',
	'jeremias': 'O Livro de Jeremias',
	'lamentacoes': 'As Lamentações de Jeremias',
	'ezequiel': 'O Livro de Ezequiel',
	'daniel': 'O Livro de Daniel',
	'oseias': 'O Livro de Oseias',
	'joel': 'O Livro de Joel',
	'amos': 'O Livro de Amós',
	'obadias': 'O Livro de Obadias',
	'jonas': 'O Livro de Jonas',
	'miqueias': 'O Livro de Miqueias',
	'naum': 'O Livro de Naum',
	'habacuque': 'O Livro de Habacuque',
	'sofonias': 'O Livro de Sofonias',
	'ageu': 'O Livro de Ageu',
	'zacarias': 'O Livro de Zacarias',
	'malaquias': 'O Livro de Malaquias',
	'mateus': 'O Evangelho Segundo Mateus',
	'marcos': 'O Evangelho Segundo Marcos',
	'lucas': 'O Evangelho Segundo Lucas',
	'joao': 'O Evangelho Segundo João',
	'atos': 'Os Atos dos Apóstolos',
	'romanos': 'A Carta do Apóstolo Paulo aos Romanos',
	'1corintios': 'Primeira Carta do Apóstolo Paulo aos Coríntios',
	'2corintios': 'A Segunda Carta do Apóstolo Paulo aos Coríntios',
	'galatas': 'A Carta do Apóstolo Paulo aos Gálatas',
	'efesios': 'A Carta do Apóstolo Paulo aos Efésios',
	'filipenses': 'A Carta do Apóstolo Paulo aos Filipenses',
	'colossenses': 'A Carta do Apóstolo Paulo aos Colossenses',
	'1tessalonicenses': 'A Primeira Carta do Apóstolo Paulo aos Tessalonicenses',
	'2tessalonicenses': 'A Segunda Carta do Apóstolo Paulo aos Tessalonicenses',
	'1timoteo': 'A Primeira Carta do Apóstolo Paulo a Timóteo',
	'2timoteo': 'A Segunda Carta do Apóstolo Paulo a Timóteo',
	'tito': 'A Carta de Paulo a Tito',
	'filemom': 'A Carta de Paulo a Filemom',
	'hebreus': 'A Carta aos Hebreus',
	'tiago': 'A Carta de Tiago',
	'1pedro': 'A Primeira Carta de Pedro',
	'2pedro': 'A Segunda Carta de Pedro',
	'1joao': 'A Primeira Carta de João',
	'2joao': 'A Segunda Carta de João',
	'3joao': 'A Terceira Carta de João',
	'judas': 'A Carta de Judas',
	'apocalipse': 'O Apocalipse de João'
};

const contracoes: Record<string, string> = { 'O ': 'ao ', 'A ': 'à ', 'Os ': 'aos ', 'As ': 'às ' };
const contracoesSemArtigo: Record<string, string> = { cantares: 'aos ', '1corintios': 'à ' };

/** "Introdução ao Livro de Josué", como tituloDaIntroducao do app. */
function tituloDaIntroducao(slug: string, tituloFormal: string): string {
	for (const [artigo, contracao] of Object.entries(contracoes)) {
		if (tituloFormal.startsWith(artigo)) {
			return `Introdução ${contracao}${tituloFormal.slice(artigo.length)}`;
		}
	}
	return `Introdução ${contracoesSemArtigo[slug] ?? ''}${tituloFormal}`;
}

export const entries: EntryGenerator = () =>
	canon.flatMap((livro) =>
		Array.from({ length: livro.capitulos }, (_, i) => ({
			livro: livro.slug,
			capitulo: String(i + 1)
		}))
	);

export const load: PageServerLoad = async ({ params }) => {
	const livro = livroPorSlug(params.livro);
	const capitulo = Number(params.capitulo);
	if (!livro || !Number.isInteger(capitulo) || capitulo < 1 || capitulo > livro.capitulos) {
		error(404, 'Capítulo não encontrado.');
	}

	const caminho = path.join(
		process.cwd(),
		'static',
		'dados',
		'biblia',
		livro.slug,
		`${capitulo}.json`
	);
	const dados = JSON.parse(await readFile(caminho, 'utf8')) as {
		numero: number;
		titulo: string;
		versiculos: Record<string, string>;
	};

	const posicao = canon.findIndex((item) => item.slug === livro.slug);
	const anterior =
		capitulo > 1
			? { livro: livro.slug, nome: livro.nome, capitulo: capitulo - 1 }
			: posicao > 0
				? {
						livro: canon[posicao - 1].slug,
						nome: canon[posicao - 1].nome,
						capitulo: canon[posicao - 1].capitulos
					}
				: null;
	const proximo =
		capitulo < livro.capitulos
			? { livro: livro.slug, nome: livro.nome, capitulo: capitulo + 1 }
			: posicao < canon.length - 1
				? { livro: canon[posicao + 1].slug, nome: canon[posicao + 1].nome, capitulo: 1 }
				: null;

	let falas: Record<string, [number, number][]> = {};
	try {
		const todas = JSON.parse(
			await readFile(
				path.join(process.cwd(), 'static', 'dados', 'biblia', 'falas_divinas', `${livro.slug}.json`),
				'utf8'
			)
		) as Record<string, Record<string, [number, number][]>>;
		falas = todas[String(capitulo)] ?? {};
	} catch {
		falas = {};
	}

	const tituloFormal = titulosFormais[livro.slug] ?? livro.nome;
	return {
		livro,
		capitulo,
		titulo: dados.titulo,
		tituloFormal,
		tituloIntroducao: tituloDaIntroducao(livro.slug, tituloFormal),
		versiculos: dados.versiculos,
		falas,
		anterior,
		proximo
	};
};
