import { base } from '#lib/base.ts';
import { livroPorSlug } from '#lib/dados.ts';
import { redirect } from '@sveltejs/kit';
import type { PageLoad } from './$types';

// Link do site na raiz (rotaDoLinkDoSite do Flutter): ?plano=<slug>-<id>
// vira /plano/<id> e ?ler=joao.3.16 vira /ler/joao/3?versiculos=16.
// Plano vence ler; alvo inválido cai na Hoje.
export const prerender = false;

export const load: PageLoad = ({ url }) => {
	const plano = url.searchParams.get('plano');
	if (plano != null) {
		const id = plano.split('-').pop() ?? '';
		redirect(307, /^[a-z0-9]+$/.test(id) ? `${base}/plano/${id}` : `${base}/hoje`);
	}
	const ler = url.searchParams.get('ler');
	if (ler != null) {
		const [slug, capituloTexto, versiculoTexto] = ler.split('.');
		const livro = livroPorSlug(slug ?? '');
		const capitulo = Number(capituloTexto);
		if (livro && Number.isInteger(capitulo) && capitulo >= 1 && capitulo <= livro.capitulos) {
			const versiculo = Number(versiculoTexto);
			const busca =
				Number.isInteger(versiculo) && versiculo >= 1 ? `?versiculos=${versiculo}` : '';
			redirect(307, `${base}/ler/${livro.slug}/${capitulo}${busca}`);
		}
		redirect(307, `${base}/hoje`);
	}
	redirect(307, `${base}/hoje`);
};
