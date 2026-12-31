<script lang="ts">
	import { base } from '#lib/base.ts';
	import Devocional from '#lib/Devocional.svelte';
	import Barra from '#lib/Barra.svelte';
	import Icone from '#lib/Icone.svelte';
	import { diaLocal } from '#lib/abertura.ts';
	import { observarUsuario, type Usuario } from '#lib/conta.ts';
	import { goto } from '$app/navigation';
	import { page } from '$app/state';
	import { browser } from '$app/env';
	import type { PageData } from './$types';

	let { data }: { data: PageData } = $props();

	// A barra do Flutter mostra só a data longa ("30 de dezembro"); o título
	// da rota vem como "Devocional de 30 de dezembro".
	const dataLonga = $derived(data.titulo.replace(/^Devocional de /, ''));
	const meses = [
		'janeiro', 'fevereiro', 'março', 'abril', 'maio', 'junho',
		'julho', 'agosto', 'setembro', 'outubro', 'novembro', 'dezembro'
	];
	const hoje = new Date();
	const ehHoje = $derived(dataLonga === `${hoje.getDate()} de ${meses[hoje.getMonth()]}`);

	// Ler tudo da Hoje e o Compartilhar do Intérprete pousam na leitura
	// certa: ?leitura=promessas abre o chip, ?livro=interprete o bloco.
	const leituraInicial = $derived.by(() => {
		const leitura = browser ? page.url.searchParams.get('leitura') : null;
		return leitura === 'manha' || leitura === 'promessas' || leitura === 'noite'
			? leitura
			: undefined;
	});
	const livroInicial = $derived.by(() => {
		const livro = browser ? page.url.searchParams.get('livro') : null;
		return livro === 'interprete' || livro === 'manha-e-noite' ? livro : undefined;
	});

	let usuario = $state<Usuario | null>(null);
	$effect(() => {
		let cancelar: (() => void) | undefined;
		observarUsuario((atual) => (usuario = atual)).then((fn) => (cancelar = fn));
		return () => cancelar?.();
	});

	let dataEscolhida = $state(diaLocal(hoje));
	let campoData = $state<HTMLInputElement | null>(null);

	function abrir() {
		const [, mes, dia] = dataEscolhida.split('-').map(Number);
		if (!mes || !dia) return;
		const busca = page.url.search;
		goto(`${base}/devocional/${mes}-${dia}${busca}`);
	}

	function escolherData() {
		try {
			campoData?.showPicker();
		} catch {
			campoData?.focus();
			campoData?.click();
		}
	}
</script>

<!-- Barra do Flutter: busca, notas (só com conta), calendário e os
     sliders que a Barra já traz no fim. -->
<Barra titulo={ehHoje ? `Hoje, ${dataLonga}` : dataLonga}>
	<a class="icone-barra" href="{base}/busca?aba=devocionais&voltar=/devocional" aria-label="Buscar" title="Buscar">
		<Icone nome="magnifyingGlass" tamanho={24} />
	</a>
	{#if usuario}
		<a class="icone-barra" href="{base}/notas?aba=devocional" aria-label="Favoritos e notas" title="Favoritos e notas">
			<Icone nome="bookmark" tamanho={24} />
		</a>
	{/if}
	<button class="icone-barra" type="button" onclick={escolherData} aria-label="Escolher data" title="Escolher data">
		<Icone nome="calendarDays" tamanho={24} />
	</button>
</Barra>
<input
	bind:this={campoData}
	class="campo-data"
	type="date"
	bind:value={dataEscolhida}
	onchange={abrir}
	aria-label="Escolher data"
/>
<div class="pagina">
	{#if !ehHoje}
		<div class="voltar">
			<a class="botao-quieto" href="{base}/devocional">
				<Icone nome="calendarCheck" tamanho={14} />
				Voltar para hoje
			</a>
		</div>
	{/if}
	<Devocional chave={data.chave} titulo={data.titulo} {leituraInicial} {livroInicial} comData />
</div>

<style>
	/* "Voltar para hoje" do Flutter: ação quieta centrada, 12 acima do
	   alternador. */
	.voltar {
		display: flex;
		justify-content: center;
		margin-bottom: 12px;
	}
	.icone-barra {
		display: grid;
		place-items: center;
		width: 48px;
		height: 48px;
		padding: 0;
		border: 0;
		border-radius: 50%;
		background: transparent;
		color: var(--metal);
		cursor: pointer;
		text-decoration: none;
	}
	.icone-barra:hover {
		background: rgb(from var(--metal) r g b / 0.05);
	}
	.campo-data {
		position: absolute;
		width: 1px;
		height: 1px;
		opacity: 0;
		pointer-events: none;
	}
</style>
