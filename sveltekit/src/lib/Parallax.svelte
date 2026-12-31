<script lang="ts">
	// Parallax leve (TabernaculoParallax): o filho anda uma fração da
	// rolagem, como um cabeçalho ou capa que fica um pouco para trás.
	// Nunca dentro do capítulo, e parado com animações reduzidas.
	import type { Snippet } from 'svelte';
	import { reduzMovimento } from '#lib/movimento.ts';

	let {
		fator = 0.18,
		teto = 36,
		classe = '',
		children
	}: {
		fator?: number;
		teto?: number;
		classe?: string;
		children: Snippet;
	} = $props();

	let desvio = $state(0);
	let quadro = 0;

	$effect(() => {
		if (reduzMovimento()) return;
		const aoRolar = () => {
			cancelAnimationFrame(quadro);
			quadro = requestAnimationFrame(() => {
				desvio = Math.min(teto, Math.max(-teto, window.scrollY * fator));
			});
		};
		aoRolar();
		window.addEventListener('scroll', aoRolar, { passive: true });
		return () => {
			window.removeEventListener('scroll', aoRolar);
			cancelAnimationFrame(quadro);
		};
	});
</script>

<div class="parallax {classe}" style="transform: translateY({desvio}px)">
	{@render children()}
</div>

<style>
	.parallax {
		will-change: transform;
	}
	@media (prefers-reduced-motion: reduce) {
		.parallax {
			transform: none !important;
		}
	}
</style>
