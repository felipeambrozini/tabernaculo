// A divisão de um plano do usuário em dias, num lugar só: a lista de
// Meus planos conta os dias para o progresso do cartão e a tela do
// plano (/plano/:id) lista os mesmos dias. Antes cada tela montava a
// sua cópia dentro do próprio +page.svelte.

import { livroPorSlug } from '#lib/dados.ts';
import type { PlanoDoUsuario } from '#lib/estado.ts';

export type TrechoDoDia = { livro: string; capitulo: number };

export function capitulosDoPlano(plano: PlanoDoUsuario): TrechoDoDia[] {
	const todos: TrechoDoDia[] = [];
	for (const slug of plano.livros) {
		const livro = livroPorSlug(slug);
		if (!livro) continue;
		for (let capitulo = 1; capitulo <= livro.capitulos; capitulo++) {
			todos.push({ livro: slug, capitulo });
		}
	}
	return todos;
}

export function diasDoPlano(plano: PlanoDoUsuario): TrechoDoDia[][] {
	const todos = capitulosDoPlano(plano);
	const porDia = Math.max(1, Math.ceil(todos.length / Math.max(1, plano.dias)));
	const lista: TrechoDoDia[][] = [];
	for (let i = 0; i < todos.length; i += porDia) lista.push(todos.slice(i, i + porDia));
	return lista;
}
