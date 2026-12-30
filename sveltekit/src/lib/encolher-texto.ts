/**
 * FittedBox(scaleDown) do Flutter para títulos de barra: a letra
 * encolhe até caber numa linha, e reticências só aparecem quando nem
 * no tamanho mínimo coube. Vale para a data do Devocional, o nome do
 * livro da Bíblia e o título da obra da Biblioteca.
 */
export function encolherParaCaber(no: HTMLElement) {
	const base = parseFloat(getComputedStyle(no).fontSize) || 20;
	const ajustar = () => {
		no.style.fontSize = `${base}px`;
		if (no.clientWidth > 0 && no.scrollWidth > no.clientWidth) {
			const escala = no.clientWidth / no.scrollWidth;
			no.style.fontSize = `${Math.max(11, Math.floor(base * escala * 10) / 10)}px`;
		}
	};
	ajustar();
	const observador = new ResizeObserver(ajustar);
	observador.observe(no.parentElement ?? no);
	// A Cinzel pode chegar depois da primeira medida e mudar a largura.
	document.fonts?.ready.then(ajustar).catch(() => {});
	return () => observador.disconnect();
}
