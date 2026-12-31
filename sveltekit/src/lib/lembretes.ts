// Lembretes fora da folha de ajustes: o cadastro guardado neste
// aparelho, o rearmar na abertura e na troca do plano anual, e a rota
// que o toque na notificação abre (lembretes_acoes.dart do Flutter).
import { ativarLembretes, desativarLembretes } from '#lib/conta.ts';
import { planoDoDia } from '#lib/dados.ts';
import { chaveDeLeitura, planoAnualDoAno } from '#lib/estado.ts';
import { parametrosDoDiaDoCronograma, type ItemDoDia } from '#lib/planos.ts';
import { recursosAtuais } from '#lib/recursos.ts';

export type HorariosDeLembrete = {
	leitura: number;
	manha: number;
	noite: number;
	promessas: number;
	interpreteManha: number;
	interpreteNoite: number;
};

export type CadastroDeLembretes = HorariosDeLembrete & {
	ativo: boolean;
	alteradoEm?: number;
};

export const horariosPadrao: HorariosDeLembrete = {
	leitura: 6 * 60,
	manha: 6 * 60,
	noite: 18 * 60,
	promessas: 6 * 60,
	interpreteManha: 6 * 60,
	interpreteNoite: 18 * 60
};

const chave = 'tabernaculo:lembretes';

export function lerCadastroDeLembretes(): CadastroDeLembretes {
	const cadastro: CadastroDeLembretes = { ativo: false, ...horariosPadrao };
	try {
		const cru = JSON.parse(localStorage.getItem(chave) ?? '{}') as Partial<CadastroDeLembretes>;
		cadastro.ativo = cru.ativo === true;
		if (typeof cru.alteradoEm === 'number') cadastro.alteradoEm = cru.alteradoEm;
		for (const campo of Object.keys(horariosPadrao) as (keyof HorariosDeLembrete)[]) {
			const valor = cru[campo];
			if (typeof valor === 'number' && valor >= 0 && valor <= 1439) cadastro[campo] = valor;
		}
	} catch {}
	return cadastro;
}

export function gravarCadastroDeLembretes(cadastro: CadastroDeLembretes) {
	try {
		localStorage.setItem(chave, JSON.stringify({ ...cadastro, alteradoEm: Date.now() }));
	} catch {}
	// A cópia da conta leva os horários junto (ver estado.copiaLocal).
	window.dispatchEvent(new CustomEvent('tabernaculo:estado-pessoal'));
}

/**
 * Rearma na abertura (reagendarLembretesSeNecessario): confere o
 * cadastro do servidor com os horários e o fuso de agora, sem pedir
 * permissão de novo. Sem permissão concedida, não tenta.
 */
export async function rearmarLembretes(): Promise<void> {
	const cadastro = lerCadastroDeLembretes();
	if (!cadastro.ativo) return;
	if (!('Notification' in window) || Notification.permission !== 'granted') return;
	await ativarLembretes(cadastro).catch(() => {});
}

/** Sair da conta cancela e limpa (nuvem.sair do Flutter). */
export async function cancelarLembretesAoSair(): Promise<void> {
	const cadastro = lerCadastroDeLembretes();
	try {
		localStorage.removeItem(chave);
	} catch {}
	if (cadastro.ativo) await desativarLembretes().catch(() => {});
}

/**
 * A rota do toque na notificação (caminhoDoLembrete): leitura desligada
 * no painel cai na Hoje, em vez de abrir a tela desativada. Nula para
 * chave desconhecida.
 */
export function caminhoDoLembrete(chaveDoLembrete: string): string | null {
	const recursos = recursosAtuais();
	if (chaveDoLembrete === 'leitura') {
		if (recursos.cronogramaAtivo === false) return '/hoje';
		// Um capítulo só: direto nele na Bíblia, com o contexto do dia
		// para marcar ao chegar ao fim. Dois ou mais: Cronograma no dia
		// certo, aberto e rolado até ele, para a pessoa ver o conjunto
		// antes de começar (decisão de Felipe, 2026-12-31).
		const hoje = new Date();
		const plano = planoAnualDoAno(hoje.getFullYear());
		const dia = planoDoDia(hoje, plano);
		if (!dia) return '/plano';
		const itens: ItemDoDia[] = [];
		for (const faixa of dia.ranges) {
			if (faixa.fromVerse != null && faixa.toVerse != null) {
				itens.push({
					tipo: 'capitulo',
					livro: faixa.book,
					capitulo: faixa.fromChapter,
					deVersiculo: faixa.fromVerse,
					ateVersiculo: faixa.toVerse
				});
			} else {
				for (let capitulo = faixa.fromChapter; capitulo <= faixa.toChapter; capitulo++) {
					itens.push({ tipo: 'capitulo', livro: faixa.book, capitulo });
				}
			}
		}
		const primeiro = itens[0];
		if (!primeiro || primeiro.tipo !== 'capitulo') return '/plano';
		if (itens.length > 1) return `/plano?dia=${dia.date}`;
		const parametros = parametrosDoDiaDoCronograma(
			chaveDeLeitura(hoje.getFullYear(), dia.date, plano),
			itens
		);
		const recorte =
			primeiro.deVersiculo != null && primeiro.ateVersiculo != null
				? primeiro.ateVersiculo > primeiro.deVersiculo
					? `v=${primeiro.deVersiculo}-${primeiro.ateVersiculo}`
					: `v=${primeiro.deVersiculo}`
				: '';
		const consulta = [recorte, parametros].filter(Boolean).join('&');
		return `/biblia/${primeiro.livro}/${primeiro.capitulo}${consulta ? `?${consulta}` : ''}`;
	}
	const interprete =
		chaveDoLembrete === 'interprete_manha' || chaveDoLembrete === 'interprete_noite';
	const leitura = interprete
		? chaveDoLembrete === 'interprete_manha'
			? 'manha'
			: 'noite'
		: chaveDoLembrete;
	if (leitura !== 'manha' && leitura !== 'noite' && leitura !== 'promessas') return null;
	const ativa =
		leitura === 'manha'
			? recursos.manhaAtivo !== false
			: leitura === 'noite'
				? recursos.noiteAtivo !== false
				: recursos.promessasAtivo !== false;
	if (!ativa || (interprete && recursos.interpreteAtivo === false)) return '/hoje';
	return `/devocional/${leitura}?livro=${interprete ? 'interprete' : 'manha-e-noite'}`;
}
