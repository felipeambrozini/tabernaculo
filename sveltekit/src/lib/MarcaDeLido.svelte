<script lang="ts">
	import { untrack } from 'svelte';
	// O ícone do botão de marcar como lido (marca_de_lido.dart): círculo
	// vazio enquanto falta ler, círculo com check depois. Ao marcar, o
	// check se desenha traço a traço dentro do círculo, em 300 ms
	// (Felipe, 01/01/2027). Só o gesto de marcar anima: o que já abre lido
	// aparece pronto, e desmarcar troca na hora.
	import Icone from '#lib/Icone.svelte';
	import { reduzMovimento } from '#lib/movimento.ts';

	let { lido, tamanho = 14 }: { lido: boolean; tamanho?: number } = $props();

	let fase = $state<'pronto' | 'desenhando'>('pronto');
	let anterior = untrack(() => lido);
	let relogios: ReturnType<typeof setTimeout>[] = [];

	$effect(() => {
		const atual = lido;
		if (atual === anterior) return;
		const marcando = atual && !anterior;
		anterior = atual;
		for (const relogio of relogios) clearTimeout(relogio);
		relogios = [];
		if (!marcando || reduzMovimento()) {
			fase = 'pronto';
			return;
		}
		fase = 'desenhando';
		relogios.push(setTimeout(() => (fase = 'pronto'), 300));
	});

	$effect(() => () => {
		for (const relogio of relogios) clearTimeout(relogio);
	});
</script>

<span class="marca" style="width: {tamanho}px; height: {tamanho}px" aria-hidden="true">
	{#if fase === 'desenhando'}
		<svg class="desenha" width={tamanho} height={tamanho} viewBox="0 0 24 24" fill="none" aria-hidden="true">
			<circle class="traco-circulo" cx="12" cy="12" r="9" />
			<path class="traco-check" d="M8 12.5 L11 15.5 L16 9" />
		</svg>
	{:else}
		<Icone nome={lido ? 'circleCheck' : 'circle'} {tamanho} />
	{/if}
</span>

<style>
	.marca {
		position: relative;
		flex: none;
		display: inline-grid;
		place-items: center;
	}
	.marca :global(svg) {
		grid-area: 1 / 1;
	}
	.desenha {
		grid-area: 1 / 1;
	}
	.desenha circle,
	.desenha path {
		stroke: var(--metal-claro);
		stroke-width: 1.8;
		stroke-linecap: round;
		stroke-linejoin: round;
	}
	.traco-circulo {
		stroke-dasharray: 57;
		stroke-dashoffset: 57;
		animation: desenhar 300ms cubic-bezier(0.33, 1, 0.68, 1) forwards;
	}
	.traco-check {
		stroke-dasharray: 12;
		stroke-dashoffset: 12;
		animation: desenhar 180ms cubic-bezier(0.33, 1, 0.68, 1) 120ms forwards;
	}
	@keyframes desenhar {
		to {
			stroke-dashoffset: 0;
		}
	}
	@media (prefers-reduced-motion: reduce) {
		.traco-circulo,
		.traco-check {
			animation: none;
			stroke-dashoffset: 0;
		}
	}
</style>
