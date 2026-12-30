import { base } from '#lib/base.ts';
import canonJson from './gerado/canon.json';
import catalogoJson from './gerado/catalogo.json';
import catalogoExtrasJson from './gerado/catalogo-extras.json';
import cronogramaJson from './gerado/cronograma.json';
import cronogramaBissextoJson from './gerado/cronograma_bissexto.json';
import cronologicoJson from './gerado/cronologico.json';
import cronologicoBissextoJson from './gerado/cronologico_bissexto.json';
import genesisApocalipseJson from './gerado/genesis_apocalipse.json';
import genesisApocalipseBissextoJson from './gerado/genesis_apocalipse_bissexto.json';

export type LivroCanon = {
	slug: string;
	nome: string;
	abrev: string;
	capitulos: number;
	testamento: 'antigo' | 'novo';
};

export type Obra = {
	slug: string;
	titulo: string;
	subtitulo: string;
	secao: 'livros' | 'sermoes' | 'revistas';
	capa: string | null;
	capitulos: number;
	tema: string | null;
	// Recursos extras em inglês (revista e púlpitos): a pasta em
	// dados/biblioteca/ nem sempre é a seção (a revista mora em revista/
	// e aparece em Revistas).
	pasta?: string;
	ingles?: boolean;
};

export type FaixaDoPlano = {
	book: string;
	fromChapter: number;
	toChapter: number;
	fromVerse?: number;
	toVerse?: number;
};

export type DiaDoPlano = {
	date: string;
	label: string;
	ranges: FaixaDoPlano[];
};

export type ChavePlanoAnual = 'tabernaculo' | 'cronologico' | 'genesis_apocalipse';

export type PlanoAnual = {
	chave: ChavePlanoAnual;
	titulo: string;
	descricao: string;
};

export const planosAnuais: PlanoAnual[] = [
	{
		chave: 'tabernaculo',
		titulo: 'Cronograma do Tabernáculo',
		descricao:
			'Começa por Marcos, João e Lucas, segue por Atos com as cartas lidas em paralelo aos relatos, passa pelo Antigo Testamento e termina com Mateus, Hebreus e Apocalipse'
	},
	{
		chave: 'cronologico',
		titulo: 'Bíblia Em Ordem Cronológica',
		descricao:
			'Na ordem dos acontecimentos: Jó entre os patriarcas, os salmos na vida de Davi e Salomão, os profetas junto aos reis'
	},
	{
		chave: 'genesis_apocalipse',
		titulo: 'Gênesis a Apocalipse em Um Ano',
		descricao: 'Na ordem dos livros, de Gênesis a Apocalipse'
	}
];

export function planoAnualPorChave(chave: string | null | undefined): PlanoAnual {
	return planosAnuais.find((plano) => plano.chave === chave) ?? planosAnuais[0];
}

export function ehBissexto(ano: number): boolean {
	return (ano % 4 === 0 && ano % 100 !== 0) || ano % 400 === 0;
}

const cronogramas: Record<ChavePlanoAnual, [DiaDoPlano[], DiaDoPlano[]]> = {
	tabernaculo: [cronogramaJson as DiaDoPlano[], cronogramaBissextoJson as DiaDoPlano[]],
	cronologico: [cronologicoJson as DiaDoPlano[], cronologicoBissextoJson as DiaDoPlano[]],
	genesis_apocalipse: [
		genesisApocalipseJson as DiaDoPlano[],
		genesisApocalipseBissextoJson as DiaDoPlano[]
	]
};

export function cronogramaDoPlano(
	plano: ChavePlanoAnual = 'tabernaculo',
	ano = new Date().getFullYear()
): DiaDoPlano[] {
	return cronogramas[plano][ehBissexto(ano) ? 1 : 0];
}

export const canon = canonJson as LivroCanon[];
export const catalogo = catalogoJson as Obra[];
// Revista e púlpitos, fora da estante pública: só nos recursos extras,
// como no Flutter (obraDaRevista e obrasDosPulpitos).
export const catalogoExtras = catalogoExtrasJson as Obra[];
export const cronograma = cronogramaJson as DiaDoPlano[];

export function livroPorSlug(slug: string): LivroCanon | undefined {
	return canon.find((livro) => livro.slug === slug);
}

export function obraPorSlug(slug: string): Obra | undefined {
	return catalogo.find((obra) => obra.slug === slug);
}

// A obra que a rota /biblioteca/<slug> abre: o catálogo e, atrás dos
// recursos extras, as obras ainda em inglês. Busca e planos continuam
// só com obraPorSlug, como no Flutter.
export function obraParaAbrir(slug: string): Obra | undefined {
	return obraPorSlug(slug) ?? catalogoExtras.find((obra) => obra.slug === slug);
}

export function normalizar(texto: string): string {
	return texto
		.normalize('NFD')
		.replace(/[\u0300-\u036f]/g, '')
		.toLowerCase()
		.trim();
}

/** Resolve "jo 3 16", "João 3:16" ou "gn 1" para livro, capítulo e versículo. */
export function resolverReferencia(
	entrada: string
): { livro: LivroCanon; capitulo: number; versiculo?: number; versiculoFinal?: number } | null {
	const limpo = normalizar(entrada).replace(/[:.\-–—]/g, ' ');
	const partes = limpo.split(/\s+/).filter(Boolean);
	if (partes.length === 0) return null;

	for (let corte = partes.length; corte >= 1; corte--) {
		const nome = partes.slice(0, corte).join(' ');
		const livro = canon.find(
			(item) =>
				normalizar(item.nome) === nome ||
				normalizar(item.abrev) === nome ||
				normalizar(item.slug) === nome.replace(/\s/g, '')
		);
		if (!livro) continue;
		const numeros = partes.slice(corte).map(Number);
		const capitulo = numeros[0] ?? 1;
		if (!Number.isInteger(capitulo) || capitulo < 1 || capitulo > livro.capitulos) return null;
		const versiculo = numeros[1];
		const versiculoFinal = numeros[2];
		return {
			livro,
			capitulo,
			versiculo: versiculo > 0 ? versiculo : undefined,
			versiculoFinal:
				versiculo > 0 && versiculoFinal >= versiculo ? versiculoFinal : undefined
		};
	}
	return null;
}

export function chaveDoDia(data = new Date()): string {
	return `${data.getDate()}-${data.getMonth() + 1}`;
}

export function rotuloDoDia(data = new Date()): string {
	return data.toLocaleDateString('pt-BR', {
		weekday: 'long',
		day: 'numeric',
		month: 'long'
	});
}

export function planoDoDia(
	data = new Date(),
	plano: ChavePlanoAnual = 'tabernaculo'
): DiaDoPlano | undefined {
	const dd = String(data.getDate()).padStart(2, '0');
	const mm = String(data.getMonth() + 1).padStart(2, '0');
	return cronogramaDoPlano(plano, data.getFullYear()).find(
		(dia) => dia.date === `${dd}-${mm}`
	);
}

export async function buscarJson<T>(caminho: string): Promise<T> {
	const resposta = await fetch(caminho.startsWith('/') ? `${base}${caminho}` : caminho);
	if (!resposta.ok) throw new Error(`Não foi possível carregar ${caminho}`);
	return (await resposta.json()) as T;
}

/** Progresso local da fatia experimental. A sincronização com a conta fica fora. */
export function alternarLocal(chave: string): boolean {
	const atual = localStorage.getItem(chave) === '1';
	if (atual) localStorage.removeItem(chave);
	else localStorage.setItem(chave, '1');
	return !atual;
}

export function estaLocal(chave: string): boolean {
	return typeof localStorage !== 'undefined' && localStorage.getItem(chave) === '1';
}
