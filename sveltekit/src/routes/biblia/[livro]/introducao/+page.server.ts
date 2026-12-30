import { error } from '@sveltejs/kit';
import { readFile } from 'node:fs/promises';
import path from 'node:path';
import { canon, livroPorSlug } from '#lib/dados.ts';
import type { EntryGenerator, PageServerLoad } from './$types';

export const entries: EntryGenerator = () => canon.map((livro) => ({ livro: livro.slug }));

export const load: PageServerLoad = async ({ params }) => {
	const livro = livroPorSlug(params.livro);
	if (!livro) error(404, 'Livro não encontrado.');
	const caminho = path.join(
		process.cwd(),
		'static',
		'dados',
		'biblia',
		'introducoes',
		`${livro.slug}.json`
	);
	const introducao = JSON.parse(await readFile(caminho, 'utf8')) as {
		sections: { heading: string; body: string }[];
		quote?: string;
		quoteAttributed?: boolean;
		quoteSource?: string;
	};
	return { livro, introducao };
};
