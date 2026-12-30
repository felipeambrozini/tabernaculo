import { base } from '#lib/base.ts';
import { redirect } from '@sveltejs/kit';
import type { PageLoad } from './$types';

export const prerender = false;

export const load: PageLoad = ({ params, url }) => {
	const parametros = new URLSearchParams();
	const versiculos = url.searchParams.get('versiculos');
	const v = url.searchParams.get('v') ?? versiculos;
	if (v) parametros.set('v', v);
	const busca = parametros.toString();
	redirect(307, `${base}/biblia/${params.livro}/${params.capitulo}${busca ? `?${busca}` : ''}`);
};
