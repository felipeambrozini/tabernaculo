import { base } from '#lib/base.ts';
import { redirect } from '@sveltejs/kit';
import type { PageLoad } from './$types';

export const prerender = false;

export const load: PageLoad = ({ params, url }) => {
	const parametros = new URLSearchParams();
	const paragrafo = url.searchParams.get('paragrafo');
	if (paragrafo) parametros.set('paragrafo', paragrafo);
	parametros.set('consulta', '1');
	const busca = parametros.toString();
	redirect(307, `${base}/biblioteca/${params.slug}/${params.capitulo}${busca ? `?${busca}` : ''}`);
};
