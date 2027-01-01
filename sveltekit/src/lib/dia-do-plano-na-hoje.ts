import type { DiaMontado } from '#lib/planos.ts';

/** O dia do plano preso à data em que a Hoje o mostrou. */
export type DiaDoPlanoFixado = { data: string; numero: number };

/**
 * O dia do plano personalizado na Hoje, como o anual (Felipe,
 * 01/01/2027): a leitura mostrada fica o dia inteiro, marcada ou não,
 * e só muda no dia seguinte, e só se o dia anterior foi completado.
 * Sem fixado de hoje, entra o primeiro dia não lido, o pendente;
 * plano todo lido sem fixado de hoje não entra.
 */
export function escolherDiaDoPlanoNaHoje(
	dias: DiaMontado[],
	marcados: ReadonlySet<number>,
	fixado: DiaDoPlanoFixado | undefined,
	dataDeHoje: string
): { dia: DiaMontado; fixado: DiaDoPlanoFixado } | null {
	if (fixado?.data === dataDeHoje) {
		const dia = dias.find((item) => item.numero === fixado.numero);
		if (dia) return { dia, fixado };
	}
	const dia = dias.find((item) => !marcados.has(item.numero));
	if (!dia) return null;
	return { dia, fixado: { data: dataDeHoje, numero: dia.numero } };
}
