<script lang="ts">
	// Indicador de voz na barra de cima (TabernaculoIndicadorDeVozNaBarra
	// do Flutter): anel de progresso de 28 com pausar/retomar/cancelar,
	// para quem rolou para longe da pílula ainda controlar a leitura.
	import Icone from '#lib/Icone.svelte';
	import { alternarVoz, encerrarVoz, observarVoz, type EstadoDaVoz } from '#lib/voz.ts';

	let voz = $state<EstadoDaVoz | null>(null);
	$effect(() => observarVoz((estado) => (voz = estado)));
	const noAr = $derived(
		voz?.chave != null && !voz.trecho && (voz.tocando || voz.pausado || voz.preparando)
	);
	const preparando = $derived((voz?.preparando ?? false) && !(voz?.tocando ?? false));
	const retomar = $derived((voz?.pausado ?? false) && !(voz?.tocando ?? false));
	const fracao = $derived(
		voz && voz.duracao > 0 ? Math.min(1, Math.max(0, voz.posicao / voz.duracao)) : null
	);
	const circunferencia = 2 * Math.PI * 13;

	function aoTocar() {
		if (!voz?.chave) return;
		if (preparando) encerrarVoz();
		else void alternarVoz(voz.chave, voz.titulo);
	}
</script>

{#if noAr}
	<button
		class="icone indicador-voz"
		type="button"
		onclick={aoTocar}
		aria-label={preparando ? 'Cancelar o preparo' : retomar ? 'Retomar a leitura' : 'Pausar a leitura'}
		title={preparando ? 'Cancelar o preparo' : retomar ? 'Retomar a leitura' : 'Pausar a leitura'}
	>
		<svg class="anel" viewBox="0 0 28 28" aria-hidden="true">
			<circle class="anel-fundo" cx="14" cy="14" r="13" />
			<circle
				class={{ 'anel-progresso': true, girando: preparando || fracao === null }}
				cx="14"
				cy="14"
				r="13"
				stroke-dasharray={preparando || fracao === null
					? `${circunferencia * 0.3} ${circunferencia * 0.7}`
					: `${circunferencia * (fracao ?? 0)} ${circunferencia}`}
			/>
		</svg>
		<span class="indicador-icone">
			<Icone nome={preparando ? 'hourglassStart' : retomar ? 'circlePlay' : 'circlePause'} tamanho={18} />
		</span>
	</button>
{/if}

<style>
	.icone {
		position: relative;
		display: grid;
		place-items: center;
		width: 48px;
		height: 48px;
		border: 0;
		border-radius: 999px;
		background: transparent;
		color: var(--metal);
		cursor: pointer;
		-webkit-tap-highlight-color: transparent;
		transition: background-color 140ms ease-out;
	}
	.icone:hover { background: rgb(from var(--metal) r g b / 0.05); }
	.icone:focus-visible { background: rgb(from var(--metal) r g b / 0.08); outline: 1px solid var(--metal); outline-offset: -1px; }
	.icone:active { background: rgb(from var(--metal) r g b / 0.16); }
	.anel {
		position: absolute;
		width: 28px;
		height: 28px;
		transform: rotate(-90deg);
	}
	.anel circle {
		fill: none;
		stroke-width: 2;
	}
	.anel-fundo { stroke: var(--superficie-alta); }
	.anel-progresso {
		stroke: var(--metal);
		stroke-linecap: round;
	}
	.anel-progresso.girando {
		animation: anel-girando 1.2s linear infinite;
		transform-origin: center;
	}
	@keyframes anel-girando {
		to { transform: rotate(360deg); }
	}
	.indicador-icone {
		display: grid;
		place-items: center;
	}
	@media (prefers-reduced-motion: reduce) {
		.icone { transition: none; }
		.anel-progresso.girando { animation: none; }
	}
</style>
