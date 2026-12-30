import { base } from '#lib/base.ts';
import { error } from '@sveltejs/kit';
import { obraParaAbrir } from '#lib/dados.ts';
import type { PageLoad } from './$types';

export const prerender = false;

export const load: PageLoad = async ({ params, fetch }) => {
	const obra = obraParaAbrir(params.obra);
	const capitulo = Number(params.capitulo);
	if (!obra || !Number.isInteger(capitulo) || capitulo < 1 || capitulo > obra.capitulos) {
		error(404, 'Capítulo não encontrado.');
	}

	const resposta = await fetch(`${base}/dados/biblioteca/${obra.pasta ?? obra.secao}/${obra.slug}/${capitulo}.json`);
	if (!resposta.ok) error(404, 'Capítulo não encontrado.');
	const dados = (await resposta.json()) as { titulo: string; paragrafos: string[] };

	return { obra, capitulo, titulo: dados.titulo, paragrafos: dados.paragrafos };
};
