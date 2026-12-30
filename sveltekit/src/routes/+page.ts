import { base } from '#lib/base.ts';
import { redirect } from '@sveltejs/kit';

export function load() {
	redirect(307, `${base}/hoje`);
}
