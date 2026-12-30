import type { PageLoad } from './$types';

// Id só existe no aparelho/conta: nada para pré-renderizar.
export const prerender = false;

export const load: PageLoad = ({ params }) => ({ id: params.id });
