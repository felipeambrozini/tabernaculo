// Lembretes fora da folha de ajustes: o cadastro guardado neste
// aparelho, o rearmar na abertura e na troca do plano anual, e a rota
// que o toque na notificação abre (lembretes_acoes.dart do Flutter).
import { ativarLembretes, desativarLembretes } from '#lib/conta.ts';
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
	if (chaveDoLembrete === 'leitura') return recursos.cronogramaAtivo !== false ? '/plano' : '/hoje';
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
