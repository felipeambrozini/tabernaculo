import { base } from '#lib/base.ts';
import { redirect } from '@sveltejs/kit';

// Novo plano com origem na Biblioteca (/biblioteca/novo no Flutter).
export function load() {
	redirect(307, `${base}/plano/novo?origem=biblioteca`);
}
