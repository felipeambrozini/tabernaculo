import type { DiaMontado } from '#lib/planos.ts';

/**
 * O dia do plano preso à data em que a Hoje o mostrou. `veioDaVirada`
 * marca o dia que entrou porque o anterior foi completado e o dia
 * virou: ele é a leitura de hoje mesmo com o anterior marcado, e não
 * pode ser confundido com um fixado preso já no próximo pendente no
 * mesmo dia em que o anterior foi concluído.
 */
export type DiaDoPlanoFixado = { data: string; numero: number; veioDaVirada?: boolean };

/** Data local do aparelho, `AAAA-MM-DD`, a mesma forma do fixado. */
export function dataLocalDeHoje(agora = new Date()): string {
	return `${agora.getFullYear()}-${String(agora.getMonth() + 1).padStart(2, '0')}-${String(
		agora.getDate()
	).padStart(2, '0')}`;
}

/**
 * Quando cada dia foi concluído neste aparelho, só local: é o que
 * separa "concluiu hoje, o cartão fica no Dia lido" de "concluiu
 * ontem, à meia-noite vira", quando o fixado não existe neste
 * aparelho (reinstalação, login de novo, conclusão em outro lugar).
 * Sem registro, a conclusão não é de hoje: prender o dia concluído
 * de novo adiaria a virada um dia inteiro, como aconteceu com
 * Provérbios 1 em 02/01/2027.
 */
const CHAVE_CONCLUIDO_EM = 'tabernaculo:dia-do-plano-concluido-em';

type RegistroDeConclusao = Record<string, Record<string, string>>;

function lerRegistroDeConclusao(): RegistroDeConclusao {
	try {
		const gravado = JSON.parse(localStorage.getItem(CHAVE_CONCLUIDO_EM) ?? '{}');
		if (gravado && typeof gravado === 'object') return gravado as RegistroDeConclusao;
	} catch {}
	return {};
}

function gravarRegistroDeConclusao(registro: RegistroDeConclusao): void {
	try {
		localStorage.setItem(CHAVE_CONCLUIDO_EM, JSON.stringify(registro));
	} catch {}
}

/** Marca/desmarca grava ou apaga a data da conclusão do dia. */
export function registrarDiaDoPlanoConcluido(
	planoId: string,
	numero: number,
	marcado: boolean,
	data: string = dataLocalDeHoje()
): void {
	const registro = lerRegistroDeConclusao();
	const doPlano = { ...(registro[planoId] ?? {}) };
	if (marcado) doPlano[String(numero)] = data;
	else delete doPlano[String(numero)];
	if (Object.keys(doPlano).length) registro[planoId] = doPlano;
	else delete registro[planoId];
	gravarRegistroDeConclusao(registro);
}

/** Datas de conclusão dos dias do plano neste aparelho, por número. */
export function concluidosEmDoPlano(planoId: string): Record<number, string> {
	const doPlano = lerRegistroDeConclusao()[planoId] ?? {};
	const resultado: Record<number, string> = {};
	for (const [numero, data] of Object.entries(doPlano)) {
		if (typeof data === 'string') resultado[Number(numero)] = data;
	}
	return resultado;
}

/** Recomeçar ou excluir o plano apaga as datas de conclusão dele. */
export function esquecerConcluidosDoPlano(planoId: string): void {
	const registro = lerRegistroDeConclusao();
	if (!(planoId in registro)) return;
	delete registro[planoId];
	gravarRegistroDeConclusao(registro);
}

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
 * só muda à meia-noite, e só se o anterior foi completado. Quem diz
 * se a conclusão foi hoje é a data registrada ao marcar, não a
 * existência do fixado: sem fixado neste aparelho, ou com fixado de
 * hoje preso no dia concluído sem registro de hoje, a virada que
 * devia ter acontecido à meia-noite acontece agora, em vez de o dia
 * concluído ficar preso mais um dia. Fixado de hoje preso já no
 * pendente, com o anterior concluído hoje, volta para o concluído.
 * Plano todo lido mostra o último dia hoje e sai amanhã.
 */
export function escolherDiaDoPlanoNaHoje(
	dias: DiaMontado[],
	marcados: ReadonlySet<number>,
	fixado: DiaDoPlanoFixado | undefined,
	dataDeHoje: string,
	concluidosEm: Record<number, string> = {}
): { dia: DiaMontado; fixado: DiaDoPlanoFixado } | null {
	const concluidoHoje = (numero: number) => concluidosEm[numero] === dataDeHoje;
	const proximo = dias.find((dia) => !marcados.has(dia.numero));
	const virada = (): { dia: DiaMontado; fixado: DiaDoPlanoFixado } | null =>
		proximo
			? {
					dia: proximo,
					fixado: { data: dataDeHoje, numero: proximo.numero, veioDaVirada: true }
				}
			: null;
	const diaFixado = fixado ? dias.find((dia) => dia.numero === fixado.numero) : undefined;
	if (fixado && diaFixado && fixado.data === dataDeHoje) {
		if (marcados.has(diaFixado.numero)) {
			// Dia da virada marcado hoje fica; dia concluído hoje fica.
			// Preso no concluído sem conclusão de hoje, a virada já
			// devia ter trazido o próximo: traz agora.
			if (fixado.veioDaVirada || concluidoHoje(diaFixado.numero)) {
				return { dia: diaFixado, fixado };
			}
			return virada();
		}
		if (!fixado.veioDaVirada) {
			const concluido = ultimoMarcadoAntesDe(dias, marcados, diaFixado.numero);
			if (concluido && concluidoHoje(concluido.numero)) {
				return { dia: concluido, fixado: { data: dataDeHoje, numero: concluido.numero } };
			}
			if (concluido) {
				// O pendente já é o dia da virada, não o próximo
				// adiantado no dia da conclusão.
				return {
					dia: diaFixado,
					fixado: { data: dataDeHoje, numero: diaFixado.numero, veioDaVirada: true }
				};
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
		return virada();
	}
	if (!proximo) {
		const ultimo = dias[dias.length - 1];
		if (!ultimo || !concluidoHoje(ultimo.numero)) return null;
		return { dia: ultimo, fixado: { data: dataDeHoje, numero: ultimo.numero } };
	}
	const concluido = ultimoMarcadoAntesDe(dias, marcados, proximo.numero);
	if (concluido && concluidoHoje(concluido.numero)) {
		return { dia: concluido, fixado: { data: dataDeHoje, numero: concluido.numero } };
	}
	if (concluido) return virada();
	return { dia: proximo, fixado: { data: dataDeHoje, numero: proximo.numero } };
}
