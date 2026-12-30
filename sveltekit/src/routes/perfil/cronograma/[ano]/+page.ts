import { base } from '#lib/base.ts';
import { redirect } from '@sveltejs/kit';
import type { PageLoad } from './$types';

// Ano que não é número, ou que ainda não passou, volta para o perfil: o
// ano corrente vive na aba Plano (main.dart do Flutter).
export const prerender = false;

export const load: PageLoad = ({ params }) => {
	const ano = Number.parseInt(params.ano, 10);
	if (!Number.isInteger(ano) || ano >= new Date().getFullYear()) {
		redirect(307, `${base}/perfil`);
	}
	return { ano };
};
