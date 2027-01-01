// Microanimações (Felipe, 01/01/2027): premir para confirmar e
// velocity tilt. Movimento reduzido desliga o efeito visual, mas
// premir continua exigindo segurar, é regra de segurança.
import { cubicOut } from 'svelte/easing';
import type { TransitionConfig } from 'svelte/transition';
import { reduzMovimento } from '#lib/movimento.ts';
export function premirParaConfirmar(aoConfirmar: () => void, ms = 900) {
	return (no: HTMLElement) => {
		let relogio: ReturnType<typeof setTimeout> | undefined;
		const soltar = () => { clearTimeout(relogio); no.classList.remove('premindo'); };
		const apertar = () => {
			no.classList.add('premindo');
			relogio = setTimeout(() => { soltar(); aoConfirmar(); }, ms);
		};
		const tecla = (e: KeyboardEvent) => {
			if ((e.key === 'Enter' || e.key === ' ') && !e.repeat) { e.preventDefault(); apertar(); }
		};
		const soltarTecla = (e: KeyboardEvent) => {
			if (e.key === 'Enter' || e.key === ' ') soltar();
		};
		no.addEventListener('keydown', tecla);
		no.addEventListener('keyup', soltarTecla);
		no.addEventListener('pointerdown', apertar);
		no.addEventListener('pointerup', soltar);
		no.addEventListener('pointerleave', soltar);
		no.addEventListener('click', (e) => e.preventDefault(), true);
		return () => {
			no.removeEventListener('keydown', tecla);
			no.removeEventListener('keyup', soltarTecla);
			no.removeEventListener('pointerdown', apertar);
			no.removeEventListener('pointerup', soltar);
			no.removeEventListener('pointerleave', soltar);
		};
	};
}

/**
 * Excluir com dobra (Felipe, 01/01/2027): o item dobra sobre si,
 * some e a altura fecha em 300 ms; a lista fecha suave com
 * animate:flip nos irmãos. Movimento reduzido tira na hora.
 */
export function dobra(no: HTMLElement): TransitionConfig {
	const altura = no.offsetHeight;
	const estilo = getComputedStyle(no);
	const margemBaixo = parseFloat(estilo.marginBottom);
	return {
		duration: reduzMovimento() ? 0 : 300,
		easing: cubicOut,
		css: (t, u) =>
			`overflow: hidden; opacity: ${t}; height: ${t * altura}px;` +
			`margin-bottom: ${t * margemBaixo}px; transform-origin: top center;` +
			`transform: perspective(600px) rotateX(${u * -70}deg);`
	};
}
