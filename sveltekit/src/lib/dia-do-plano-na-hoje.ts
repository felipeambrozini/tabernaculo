import type { DiaMontado } from '#lib/planos.ts';

/**
 * O dia do plano preso à data em que a Hoje o mostrou. `veioDaVirada`
 * marca o dia que entrou porque o anterior foi completado e o dia
 * virou: ele é a leitura de hoje mesmo com o anterior marcado, e não
 * pode ser confundido com um fixado preso já no próximo pendente no
 * mesmo dia em que o anterior foi concluído.
 */
export type DiaDoPlanoFixado = { data: string; numero: number; veioDaVirada?: boolean };

function ultimoMarcadoAntesDe(
	dias: DiaMontado[],
	marcados: ReadonlySet<number>,
	numero: number
): DiaMontado | undefined {
	return dias
		.filter((dia) => dia.numero < numero && marcados.has(dia.numero))
		.sort((a, b) => b.numero - a.numero)[0];
}

/**
 * O dia do plano personalizado na Hoje, como o anual (Felipe,
 * 01/01/2027): o dia concluído fica no cartão mostrando "Dia lido" e
 * só muda à meia-noite, e só se o anterior foi completado. Sem fixado
 * válido, o cartão nasce no último dia marcado antes do pendente, não
 * no pendente: concluir fora da Hoje não pode fazer o próximo dia
 * aparecer para marcar no mesmo dia. Fixado de hoje preso já no
 * pendente, sem ter vindo da virada, volta para o dia concluído.
 * Plano todo lido mostra o último dia hoje e sai amanhã.
 */
export function escolherDiaDoPlanoNaHoje(
	dias: DiaMontado[],
	marcados: ReadonlySet<number>,
	fixado: DiaDoPlanoFixado | undefined,
	dataDeHoje: string
): { dia: DiaMontado; fixado: DiaDoPlanoFixado } | null {
	const diaFixado = fixado ? dias.find((dia) => dia.numero === fixado.numero) : undefined;
	if (fixado && diaFixado && fixado.data === dataDeHoje) {
		if (!marcados.has(diaFixado.numero) && !fixado.veioDaVirada) {
			const concluido = ultimoMarcadoAntesDe(dias, marcados, diaFixado.numero);
			if (concluido) {
				return { dia: concluido, fixado: { data: dataDeHoje, numero: concluido.numero } };
			}
		}
		return { dia: diaFixado, fixado };
	}
	if (fixado && diaFixado && fixado.data < dataDeHoje) {
		if (!marcados.has(diaFixado.numero)) {
			// Não completou o anterior: fica o mesmo dia, quantos dias
			// passarem, com a marca da virada preservada.
			return { dia: diaFixado, fixado: { ...fixado, data: dataDeHoje } };
		}
		const proximo = dias.find((dia) => !marcados.has(dia.numero));
		if (!proximo) return null;
		return {
			dia: proximo,
			fixado: { data: dataDeHoje, numero: proximo.numero, veioDaVirada: true }
		};
	}
	const proximo = dias.find((dia) => !marcados.has(dia.numero));
	if (!proximo) {
		const ultimo = dias[dias.length - 1];
		if (!ultimo) return null;
		return { dia: ultimo, fixado: { data: dataDeHoje, numero: ultimo.numero } };
	}
	const concluido = ultimoMarcadoAntesDe(dias, marcados, proximo.numero);
	if (concluido) {
		return { dia: concluido, fixado: { data: dataDeHoje, numero: concluido.numero } };
	}
	return { dia: proximo, fixado: { data: dataDeHoje, numero: proximo.numero } };
}
