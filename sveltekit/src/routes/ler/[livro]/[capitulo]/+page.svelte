<script lang="ts">
	import Capitulo from '../../../biblia/[livro]/[capitulo]/+page.svelte';
	import Icone from '#lib/Icone.svelte';
	import { base } from '#lib/base.ts';
	import { registrarReservaDoVoltar, voltarOuReserva } from '#lib/voltar.ts';
	import type { PageData } from './$types';

	let { data }: { data: PageData } = $props();

	// Reserva da seta registrada para o voltar do Android espelhá-la
	// sem tela embaixo na pilha (guarda em lib/voltar.ts).
	$effect(() => registrarReservaDoVoltar('/hoje'));
</script>

<!-- Por cima do shell: voltar pop real, reserva na Hoje (voltarPara). -->
<a class="voltar-ler" href="{base}/hoje" aria-label="Voltar" onclick={voltarOuReserva}>
	<Icone nome="arrowLeft" tamanho={24} />
</a>
<Capitulo {data} />

<style>
	.voltar-ler {
		position: fixed;
		top: env(safe-area-inset-top);
		left: 4px;
		z-index: 10;
		display: grid;
		place-items: center;
		width: 48px;
		height: 56px;
		border-radius: 999px;
		color: var(--metal);
		text-decoration: none;
	}
	.voltar-ler:hover { background: rgb(from var(--metal) r g b / 0.05); }
	.voltar-ler:active { background: rgb(from var(--metal) r g b / 0.16); }
</style>
