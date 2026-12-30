import { base } from '#lib/base.ts';
import { redirect } from '@sveltejs/kit';
import type { PageLoad } from './$types';

export const prerender = false;

export const load: PageLoad = ({ url }) => {
	const data = url.searchParams.get('data');
	const livro = url.searchParams.get('livro');
	const parametros = new URLSearchParams({ leitura: 'promessas' });
	if (data) parametros.set('data', data);
	if (livro) parametros.set('livro', livro);
	redirect(307, `${base}/devocional?${parametros}`);
};
