import { base } from '#lib/base.ts';
import { redirect } from '@sveltejs/kit';

// A linha do tempo mora dentro da aba Biblioteca
// (/biblioteca/linha-do-tempo, como no Flutter); o caminho antigo só
// redireciona para ela.
export function load() {
	redirect(307, `${base}/biblioteca/linha-do-tempo`);
}
