// Microanimações (Felipe, 01/01/2027): premir para confirmar e
// velocity tilt. Movimento reduzido desliga o efeito visual, mas
// premir continua exigindo segurar, é regra de segurança.
export function premirParaConfirmar(aoConfirmar: () => void, ms = 900) {
	return (no: HTMLElement) => {
		let relogio: ReturnType<typeof setTimeout> | undefined;
		const soltar = () => { clearTimeout(relogio); no.classList.remove('premindo'); };
		const apertar = () => {
			no.classList.add('premindo');
			relogio = setTimeout(() => { soltar(); aoConfirmar(); }, ms);
		};
		no.addEventListener('pointerdown', apertar);
		no.addEventListener('pointerup', soltar);
		no.addEventListener('pointerleave', soltar);
		no.addEventListener('click', (e) => e.preventDefault(), true);
		return () => {
			no.removeEventListener('pointerdown', apertar);
			no.removeEventListener('pointerup', soltar);
			no.removeEventListener('pointerleave', soltar);
		};
	};
}
