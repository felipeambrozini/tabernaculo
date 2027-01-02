// Leitura de livros da Biblioteca: o progresso mora em #lib/livros.ts
// (posição com recência, capítulos lidos, voltas e a fusão com a
// conta); aqui ficam só os dias de plano da Biblioteca que a leitura
// conclui, que dependem dos planos.
import { gravarDiaDoPlanoSeCompartilhado } from '#lib/conta.ts';
import { copiaPlanosLocal, salvarPlanos } from '#lib/estado.ts';
import { diasDoPlano } from '#lib/planos.ts';
import { registrarDiaDoPlanoConcluido } from '#lib/dia-do-plano-na-hoje.ts';
import { foiLido } from '#lib/livros.ts';

export {
	posicaoDe,
	fracaoDe,
	lidoEmDe,
	registrarPosicao,
	lidosDe,
	foiLido,
	quantosLidos,
	alternarLido,
	definirLido,
	concluidasDe,
	concluirLeitura
} from '#lib/livros.ts';

export type DiaDePlanoConcluido = { planoId: string; titulo: string; dia: number };

/**
 * Marca os dias de plano da Biblioteca cujos capítulos acabaram de ficar
 * todos lidos (marcarDiasDaBibliotecaConcluidos do Flutter). Devolve os
 * dias marcados, para o aviso com Desfazer.
 */
export function marcarDiasDaBibliotecaConcluidos(
	slug: string,
	capitulo: number
): DiaDePlanoConcluido[] {
	const copia = copiaPlanosLocal();
	const marcados: DiaDePlanoConcluido[] = [];
	for (const plano of copia.planos) {
		if (plano.origem !== 'biblioteca') continue;
		const jaLidos = new Set(copia.planos_lidos[plano.id] ?? []);
		diasDoPlano(plano).forEach((itens, indice) => {
			const dia = indice + 1;
			if (jaLidos.has(dia) || !itens.length) return;
			if (!itens.some((item) => item.livro === slug && item.capitulo === capitulo)) return;
			if (!itens.every((item) => foiLido(item.livro, item.capitulo))) return;
			jaLidos.add(dia);
			marcados.push({ planoId: plano.id, titulo: plano.titulo, dia });
		});
		if (marcados.some((m) => m.planoId === plano.id)) {
			copia.planos_lidos = {
				...copia.planos_lidos,
				[plano.id]: [...jaLidos].sort((a, b) => a - b)
			};
		}
	}
	if (marcados.length) {
		for (const marcado of marcados) {
			registrarDiaDoPlanoConcluido(marcado.planoId, marcado.dia, true);
		}
		salvarPlanos(copia);
		for (const marcado of marcados) {
			const plano = copia.planos.find((p) => p.id === marcado.planoId);
			if (plano) gravarDiaDoPlanoSeCompartilhado(plano, marcado.dia, true).catch(() => {});
		}
	}
	return marcados;
}

/** Desfaz a marca de um dia de plano feita pelo aviso. */
export function desmarcarDiaDoPlano(planoId: string, dia: number): void {
	const copia = copiaPlanosLocal();
	const lidos = (copia.planos_lidos[planoId] ?? []).filter((d) => d !== dia);
	copia.planos_lidos = { ...copia.planos_lidos, [planoId]: lidos };
	registrarDiaDoPlanoConcluido(planoId, dia, false);
	salvarPlanos(copia);
	const plano = copia.planos.find((p) => p.id === planoId);
	if (plano) gravarDiaDoPlanoSeCompartilhado(plano, dia, false).catch(() => {});
}
