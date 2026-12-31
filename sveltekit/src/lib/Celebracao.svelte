<script lang="ts">
	// Celebração curta do metal ao concluir dia, semana, livro ou plano
	// (TabernaculoCelebracao): um clarão de filetes dourados uma vez só,
	// em 650 ms, sem bloquear o próximo toque e fora da árvore de
	// semântica. Dispara quando o disparo conclui de verdade; abrir a
	// tela já concluída não celebra, desmarcar também não.
	import type { Snippet } from 'svelte';
	import { deveCelebrar, reduzMovimento } from '#lib/movimento.ts';

	let {
		disparo,
		children
	}: {
		disparo: string | number | boolean | null;
		children: Snippet;
	} = $props();

	let celebrando = $state(false);
	let anterior: string | number | boolean | null | undefined;
	let relogio: ReturnType<typeof setTimeout> | undefined;

	$effect(() => {
		const atual = disparo;
		const primeiro = anterior === undefined;
		const celebrar = !primeiro && deveCelebrar(anterior, atual);
		anterior = atual;
		if (!celebrar || reduzMovimento()) return;
		celebrando = false;
		requestAnimationFrame(() => {
			celebrando = true;
			clearTimeout(relogio);
			relogio = setTimeout(() => (celebrando = false), 650);
		});
	});

	$effect(() => () => clearTimeout(relogio));

	const filetes = Array.from({ length: 14 }, (_, i) => (i / 14) * 360);
</script>

<span class="celebracao">
	{@render children()}
	{#if celebrando}
		<svg class="clarim" viewBox="0 0 100 100" preserveAspectRatio="none" aria-hidden="true">
			<circle class="anel" cx="50" cy="50" r="30" />
			{#each filetes as angulo (angulo)}
				<line
					class="filete"
					x1="50"
					y1="32"
					x2="50"
					y2="14"
					transform="rotate({angulo} 50 50)"
				/>
			{/each}
		</svg>
	{/if}
</span>

<style>
	.celebracao {
		position: relative;
		display: block;
	}
	.clarim {
		position: absolute;
		inset: 0;
		width: 100%;
		height: 100%;
		overflow: visible;
		pointer-events: none;
		color: var(--metal);
	}
	.anel {
		fill: none;
		stroke: currentColor;
		stroke-width: 1.5;
		vector-effect: non-scaling-stroke;
		transform-origin: center;
		animation: anel 650ms cubic-bezier(0.33, 1, 0.68, 1) both;
	}
	.filete {
		stroke: currentColor;
		stroke-width: 2;
		stroke-linecap: round;
		vector-effect: non-scaling-stroke;
		transform-origin: center;
		animation: filete 650ms cubic-bezier(0.33, 1, 0.68, 1) both;
	}
	@keyframes anel {
		from {
			opacity: 0.35;
			transform: scale(0.3);
		}
		to {
			opacity: 0;
			transform: scale(1);
		}
	}
	@keyframes filete {
		from {
			opacity: 0.9;
			transform: translateY(14px);
		}
		to {
			opacity: 0;
			transform: translateY(-8px);
		}
	}
</style>
