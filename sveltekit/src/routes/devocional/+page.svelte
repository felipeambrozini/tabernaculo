<script lang="ts">
	import { base } from '#lib/base.ts';
	import Devocional from '#lib/Devocional.svelte';
	import Barra from '#lib/Barra.svelte';
	import Icone from '#lib/Icone.svelte';
	import { chaveDoDia } from '#lib/dados.ts';
	import { diaLocal } from '#lib/abertura.ts';
	import { observarUsuario, type Usuario } from '#lib/conta.ts';
	import { goto } from '$app/navigation';
	import { page } from '$app/state';
	import { browser } from '$app/env';

	const hoje = new Date();
	// dataLonga do Flutter: "30 de dezembro".
	const meses = [
		'janeiro', 'fevereiro', 'março', 'abril', 'maio', 'junho',
		'julho', 'agosto', 'setembro', 'outubro', 'novembro', 'dezembro'
	];
	const dataLonga = `${hoje.getDate()} de ${meses[hoje.getMonth()]}`;
	// Ler tudo da Hoje pousa na leitura certa: ?leitura=promessas abre o
	// chip de Promessas, ?livro=interprete abre o bloco do Intérprete.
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
	$effect(() => {
		const data = page.url.searchParams.get('data');
		if (!data) return;
		const partes = data.split('-').map(Number);
		const dia = partes[0] > 31 ? partes[2] : partes[0];
		const mes = partes[1];
		if (!dia || !mes) return;
		const parametros = new URLSearchParams(page.url.search);
		parametros.delete('data');
		const busca = parametros.toString();
		void goto(`${base}/devocional/${mes}-${dia}${busca ? `?${busca}` : ''}`, { replaceState: true });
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
		// A data nova leva a leitura e o bloco atuais, como a URL do Flutter.
		const busca = page.url.search;
		goto(`${base}/devocional/${mes}-${dia}${busca}`);
	}

	function escolherData() {
		// O seletor de data do Flutter abre pelo ícone de calendário da barra;
		// aqui o campo nativo abre pelo mesmo gesto, sem formulário na página.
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
<Barra titulo="Hoje, {dataLonga}">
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
	<Devocional chave={chaveDoDia(hoje)} titulo={`Devocional de ${dataLonga}`} {leituraInicial} {livroInicial} />
</div>

<style>
	/* TabernaculoBotaoDeData: IconButton do metal na barra de cima. */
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
