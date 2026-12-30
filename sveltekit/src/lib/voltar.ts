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

/** Para onclick de link de voltar: pop real, ou deixa o href agir. */
export function voltarOuReserva(evento: MouseEvent) {
	if (podeVoltar()) {
		evento.preventDefault();
		history.back();
	}
}
