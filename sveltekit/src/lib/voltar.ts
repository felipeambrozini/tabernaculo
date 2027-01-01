// Voltar de verdade (TabernaculoAppBar do Flutter): pop quando há tela
// embaixo na pilha do app, e só sem ela (F5, link direto) o destino de
// reserva. O SvelteKit grava historyIndex/resetIndex no estado da
// história: índice acima do reset é navegação que nasceu dentro do
// app, com tela embaixo para onde voltar.
export function podeVoltar(): boolean {
	try {
		const estado = history.state as Record<string, unknown> | null;
		const meta = estado?.['sveltekit:metadata'] as
			| { historyIndex?: number; resetIndex?: number }
			| undefined;
		return (
			typeof meta?.historyIndex === 'number' &&
			typeof meta?.resetIndex === 'number' &&
			meta.historyIndex > meta.resetIndex
		);
	} catch {
		return false;
	}
}

// O voltar do Android não conhece a reserva da seta: sem tela embaixo
// na pilha, ele fecha o PWA em vez de ir para onde a seta iria. A
// guarda resolve plantando uma entrada a mais na história, na mesma
// URL e com o mesmo estado do SvelteKit, marcada com o destino da
// seta. O voltar do Android estoura essa entrada, o layout ouve o
// popstate sem a marca e navega para a reserva, igual à seta. Com
// tela embaixo não há guarda: o pop de verdade já espelha a seta.
const CHAVE_DA_GUARDA = 'tabernaculo:guarda-do-voltar';

/** Destino da reserva marcado na entrada atual, se ela é a guarda. */
export function guardaArmada(estado: unknown = history.state): string | null {
	const destino = (estado as Record<string, unknown> | null)?.[CHAVE_DA_GUARDA];
	return typeof destino === 'string' && destino ? destino : null;
}

/**
 * Planta a guarda para a tela atual, se ela tem seta e não há tela
 * embaixo. Devolve o destino guardado, ou null se não precisou.
 */
export function armarGuardaDoVoltar(reserva: string): string | null {
	try {
		if (podeVoltar()) return null;
		const armada = guardaArmada();
		if (armada === reserva) return armada;
		const estado = { ...(history.state as Record<string, unknown> | null) };
		estado[CHAVE_DA_GUARDA] = reserva;
		if (armada) {
			// A seta mudou de destino na mesma tela (consulta com
			// origem, plano da Biblioteca): atualiza a marca sem
			// empilhar outra entrada.
			history.replaceState(estado, '', location.href);
		} else {
			history.pushState(estado, '', location.href);
		}
		return reserva;
	} catch {
		return null;
	}
}

// Quem tem seta registra a reserva dela enquanto está na tela; o
// layout ouve e arma a guarda. Pilha porque a tela que sai e a que
// entra podem coexistir por um instante na troca de rota.
const reservas: { destino: string }[] = [];
const ouvintesDaReserva = new Set<(reserva: string | null) => void>();

function publicarReserva() {
	const atual = reservas.at(-1)?.destino ?? null;
	for (const ouvir of ouvintesDaReserva) ouvir(atual);
}

/** Registra a reserva da seta da tela; o retorno desregistra. */
export function registrarReservaDoVoltar(destino: string): () => void {
	const registro = { destino };
	reservas.push(registro);
	publicarReserva();
	return () => {
		const indice = reservas.indexOf(registro);
		if (indice >= 0) reservas.splice(indice, 1);
		publicarReserva();
	};
}

/** Ouve a reserva da tela atual, já chamando com a de agora. */
export function observarReservaDoVoltar(
	ouvir: (reserva: string | null) => void
): () => void {
	ouvintesDaReserva.add(ouvir);
	ouvir(reservas.at(-1)?.destino ?? null);
	return () => ouvintesDaReserva.delete(ouvir);
}

/** Para onclick de link de voltar: pop real, ou deixa o href agir. */
export function voltarOuReserva(evento: MouseEvent) {
	// Com a guarda armada, o pop estoura a guarda e o layout leva
	// para a reserva, o mesmo caminho do voltar do Android.
	if (podeVoltar() || guardaArmada()) {
		evento.preventDefault();
		history.back();
	}
}
