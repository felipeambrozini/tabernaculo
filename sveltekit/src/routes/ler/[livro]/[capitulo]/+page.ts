import { base } from '#lib/base.ts';
import { canon, livroPorSlug } from '#lib/dados.ts';
import { redirect } from '@sveltejs/kit';
import type { PageLoad } from './$types';

// /ler abre o capítulo por cima do shell (sem barra de abas, voltar
// para onde se estava), preservando versículos e os parâmetros do dia
// (diaDoCronograma/plano/diaDoPlano/capitulos) na URL. Inválido cai na
// aba Bíblia, como o redirect da rota no Flutter.
export const prerender = false;

export const load: PageLoad = async ({ params, fetch }) => {
	const livro = livroPorSlug(params.livro);
	const capitulo = Number(params.capitulo);
	if (!livro || !Number.isInteger(capitulo) || capitulo < 1 || capitulo > livro.capitulos) {
		redirect(307, `${base}/biblia`);
	}
	const resposta = await fetch(`${base}/dados/biblia/${livro.slug}/${capitulo}.json`);
	if (!resposta.ok) redirect(307, `${base}/biblia`);
	const dados = (await resposta.json()) as {
		titulo: string;
		versiculos: Record<string, string>;
	};
	let falas: Record<string, [number, number][]> = {};
	try {
		const respostaFalas = await fetch(`${base}/dados/biblia/falas_divinas/${livro.slug}.json`);
		if (respostaFalas.ok) {
			const todas = (await respostaFalas.json()) as Record<
				string,
				Record<string, [number, number][]>
			>;
			falas = todas[String(capitulo)] ?? {};
		}
	} catch {}
	const posicao = canon.findIndex((item) => item.slug === livro.slug);
	const anterior =
		capitulo > 1
			? { livro: livro.slug, nome: livro.nome, capitulo: capitulo - 1 }
			: posicao > 0
				? {
						livro: canon[posicao - 1].slug,
						nome: canon[posicao - 1].nome,
						capitulo: canon[posicao - 1].capitulos
					}
				: null;
	const proximo =
		capitulo < livro.capitulos
			? { livro: livro.slug, nome: livro.nome, capitulo: capitulo + 1 }
			: posicao < canon.length - 1
				? { livro: canon[posicao + 1].slug, nome: canon[posicao + 1].nome, capitulo: 1 }
				: null;
	return {
		livro,
		capitulo,
		titulo: dados.titulo,
		tituloFormal: livro.nome,
		tituloIntroducao: `Introdução: ${livro.nome}`,
		versiculos: dados.versiculos,
		falas,
		anterior,
		proximo
	};
};
