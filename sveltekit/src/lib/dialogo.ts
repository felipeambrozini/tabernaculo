// Attachments dos diálogos e menus. Nascer com o atributo `open` não
// serve: sem showModal o <dialog> fica no fluxo da página, muitas vezes
// fora da vista, e o foco continua na tela de trás.

/** Abre o <dialog> como modal assim que ele entra na tela. */
export function modal(dialogo: HTMLDialogElement): void {
	dialogo.showModal();
}

/**
 * Modal que só sai pelos botões (portões da conta): Esc e o Voltar do
 * Android não o dispensam. Se o navegador fechar mesmo assim, reabre.
 */
export function modalSemSaida(dialogo: HTMLDialogElement): () => void {
	const segurar = (evento: KeyboardEvent) => {
		if (evento.key === 'Escape') evento.preventDefault();
	};
	const reabrir = () => {
		if (dialogo.isConnected && !dialogo.open) dialogo.showModal();
	};
	dialogo.dataset.segura = '';
	dialogo.addEventListener('keydown', segurar);
	dialogo.addEventListener('close', reabrir);
	dialogo.showModal();
	return () => {
		dialogo.removeEventListener('keydown', segurar);
		dialogo.removeEventListener('close', reabrir);
	};
}

/**
 * Menu aberto fecha com toque fora ou Esc, que devolve o foco ao botão.
 * Vai no elemento que envolve o botão e o menu, só enquanto está aberto.
 */
export function fecharAoSair(fechar: () => void): (envolve: HTMLElement) => () => void {
	return (envolve) => {
		const aoTocar = (evento: PointerEvent) => {
			if (!envolve.contains(evento.target as Node)) fechar();
		};
		const aoTeclar = (evento: KeyboardEvent) => {
			if (evento.key !== 'Escape') return;
			fechar();
			envolve.querySelector<HTMLElement>('[aria-haspopup]')?.focus();
		};
		document.addEventListener('pointerdown', aoTocar, true);
		document.addEventListener('keydown', aoTeclar);
		return () => {
			document.removeEventListener('pointerdown', aoTocar, true);
			document.removeEventListener('keydown', aoTeclar);
		};
	};
}
