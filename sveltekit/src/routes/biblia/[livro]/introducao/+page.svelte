<script lang="ts">
	import Barra from '#lib/Barra.svelte';
	import Icone from '#lib/Icone.svelte';
	import IntroducaoDeLivro from '#lib/IntroducaoDeLivro.svelte';
	import { tituloDaIntroducao } from '#lib/dados.ts';
	import { observarUsuario } from '#lib/conta.ts';
	import { base } from '#lib/base.ts';
	import type { PageData } from './$types';

	let { data }: { data: PageData } = $props();
	let logado = $state(false);
	$effect(() => {
		let cancelar: (() => void) | undefined;
		observarUsuario((u) => (logado = u !== null)).then((fn) => (cancelar = fn));
		return () => cancelar?.();
	});
</script>

<svelte:head>
	<title>{tituloDaIntroducao(data.livro)} | Tabernáculo</title>
	<meta name="description" content="{tituloDaIntroducao(data.livro)} no Tabernáculo." />
	<meta property="og:title" content="{tituloDaIntroducao(data.livro)} | Tabernáculo" />
</svelte:head>

<Barra titulo="Introdução" voltar="/biblia/{data.livro.slug}/1">
	<a class="acao-barra" href="{base}/busca" aria-label="Buscar" title="Buscar">
		<Icone nome="magnifyingGlass" tamanho={24} />
	</a>
	{#if logado}
		<a class="acao-barra" href="{base}/notas?aba=biblia" aria-label="Favoritos e notas" title="Favoritos e notas">
			<Icone nome="bookmark" tamanho={24} />
		</a>
	{/if}
</Barra>

<!-- A rota já nasce aberta, com o título formal e sem chevron nem botão
     extra: o mesmo cartão do capítulo (abertura_de_livro.dart). -->
<article class="pagina leitor">
	<IntroducaoDeLivro livro={data.livro} sempreAberta />
</article>

<style>
	.acao-barra {
		display: grid;
		place-items: center;
		width: 48px;
		height: 48px;
		border-radius: 50%;
		color: var(--metal);
		text-decoration: none;
	}
	.acao-barra:hover { background: rgb(from var(--metal) r g b / 0.05); }
	.acao-barra:active { background: rgb(from var(--metal) r g b / 0.16); }

	.leitor { padding-inline: 20px; }
</style>
