import { base } from '#lib/base.ts';
import { redirect } from '@sveltejs/kit';
export const prerender = false;
export function load({ url }: { url: URL }) {
	const destino = new URLSearchParams({ persona: 'charles-spurgeon', conversa: 'nova' });
	for (const [k, v] of url.searchParams) destino.set(k, v);
	redirect(307, `${base}/conversas?${destino}`);
}
