import { base } from '#lib/base.ts';
import { redirect } from '@sveltejs/kit';
export const prerender = false;
export function load({ params }: { params: { id: string } }) {
	redirect(307, `${base}/conversas?persona=charles-spurgeon&conversa=${encodeURIComponent(params.id)}`);
}
