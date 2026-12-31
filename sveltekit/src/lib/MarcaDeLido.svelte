<script lang="ts">
	import { untrack } from 'svelte';
	// O ícone do botão de marcar como lido (marca_de_lido.dart): círculo
	// vazio enquanto falta ler, círculo com check depois. Ao marcar, o
	// metal enche o círculo a partir do centro e se desfaz deixando o
	// check, em 350 ms. Só o gesto de marcar anima: o que já abre lido
	// aparece pronto, e desmarcar troca na hora.
	import Icone from '#lib/Icone.svelte';
	import { reduzMovimento } from '#lib/movimento.ts';

	let { lido, tamanho = 14 }: { lido: boolean; tamanho?: number } = $props();

	let fase = $state<'pronto' | 'enchendo' | 'desfazendo'>('pronto');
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
		fase = 'enchendo';
		relogios.push(setTimeout(() => (fase = 'desfazendo'), 175));
		relogios.push(setTimeout(() => (fase = 'pronto'), 350));
	});

	$effect(() => () => {
		for (const relogio of relogios) clearTimeout(relogio);
	});
</script>

<span class="marca" style="width: {tamanho}px; height: {tamanho}px" aria-hidden="true">
	<Icone nome={lido && fase !== 'enchendo' ? 'circleCheck' : 'circle'} {tamanho} />
	{#if fase !== 'pronto'}
		<span class={{ enche: true, desfazendo: fase === 'desfazendo' }}>
			<Icone nome="solidCircle" {tamanho} />
		</span>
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
	.enche {
		grid-area: 1 / 1;
		display: grid;
		place-items: center;
		animation: encher 175ms cubic-bezier(0.33, 1, 0.68, 1) both;
	}
	.enche.desfazendo {
		animation: desfazer 175ms cubic-bezier(0.33, 1, 0.68, 1) both;
	}
	@keyframes encher {
		from {
			opacity: 1;
			transform: scale(0);
		}
		to {
			opacity: 1;
			transform: scale(1);
		}
	}
	@keyframes desfazer {
		from {
			opacity: 1;
			transform: scale(1);
		}
		to {
			opacity: 0;
			transform: scale(1);
		}
	}
</style>
