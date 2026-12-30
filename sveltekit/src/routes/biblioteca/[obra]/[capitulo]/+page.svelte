<script lang="ts">
	import Barra from '#lib/Barra.svelte';
	import Icone from '#lib/Icone.svelte';
	import { base } from '#lib/base.ts';
	import { alternarLocal, estaLocal } from '#lib/dados.ts';
	import { observarUsuario } from '#lib/conta.ts';
	import Player from '#lib/Player.svelte';
	import type { PageData } from './$types';
	import { page } from '$app/state';

	let { data }: { data: PageData } = $props();
	let paragrafoDestaque = $state(0);
	$effect(() => {
		const parametros = page.url.searchParams;
		paragrafoDestaque = Number(parametros.get('paragrafo')) || 0;
		if (parametros.get('consulta') !== '1') {
			localStorage.setItem(`tabernaculo:livro:${data.obra.slug}`, String(data.capitulo));
		}
		if (paragrafoDestaque) {
			requestAnimationFrame(() => document.getElementById(`p${paragrafoDestaque}`)?.scrollIntoView({ block: 'center' }));
		}
	});
	let lido = $state(false);
	let logado = $state(false);
	$effect(() => {
		let cancelar: (() => void) | undefined;
		observarUsuario((u) => (logado = u !== null)).then((fn) => (cancelar = fn));
		return () => cancelar?.();
	});
	const chaveLido = $derived(`lido:biblioteca:${data.obra.slug}:${data.capitulo}`);

	$effect(() => {
		lido = estaLocal(chaveLido);
	});
</script>

<svelte:head>
	<title>{data.titulo} | {data.obra.titulo}</title>
	<meta name="description" content={data.paragrafos[0]?.slice(0, 180)} />
	<meta property="og:title" content="{data.titulo} | {data.obra.titulo}" />
</svelte:head>

<!-- AppBar do capítulo aberto: título da obra, capítulos (listUl),
     favoritos/notas e ajustes. -->
<Barra titulo={data.obra.titulo} voltar="/biblioteca/{data.obra.slug}">
	<a class="acao-barra" href="{base}/biblioteca/{data.obra.slug}" aria-label="Capítulos" title="Capítulos">
		<Icone nome="listUl" tamanho={24} />
	</a>
	{#if logado}
		<a class="acao-barra" href="{base}/notas" aria-label="Favoritos e notas" title="Favoritos e notas">
			<Icone nome="bookmark" tamanho={24} />
		</a>
	{/if}
</Barra>

<!-- TabernaculoCapituloAberto: padding 16/8/16/32, obra e capítulo em
     labelMedium, headlineMedium, filete a 14, voz a 16, parágrafos
     bodyLarge/1,7 com sp12 abaixo. -->
<article class="pagina capitulo">
	<p class="contexto">{data.obra.titulo}</p>
	<p class="contexto">Capítulo {data.capitulo} de {data.obra.capitulos}</p>
	<h1>{data.titulo}</h1>
	<hr class="filete-metal filete-capitulo" />
	<div class="voz">
		<Player caminho="biblioteca/{data.obra.pasta ?? data.obra.secao}/{data.obra.slug}/{data.capitulo}.mp3" titulo="{data.obra.titulo}, capítulo {data.capitulo}" />
	</div>

	<div class="texto">
		{#each data.paragrafos as paragrafo, indice}
			<p id="p{indice + 1}" class={{ destaque: paragrafoDestaque === indice + 1 }}>{paragrafo}</p>
		{/each}
	</div>

	{#if data.capitulo < data.obra.capitulos}
		<p class="proximo">
			<a class="botao botao-primario" href="{base}/biblioteca/{data.obra.slug}/{data.capitulo + 1}">
				<Icone nome="chevronRight" tamanho={16} />
				Próximo capítulo
			</a>
		</p>
	{/if}
	<p class="marcar-lido">
		<button class="botao-quieto" type="button" aria-pressed={lido} onclick={() => (lido = alternarLocal(chaveLido))}>
			<Icone nome={lido ? 'circleCheck' : 'circle'} tamanho={14} />
			{lido ? 'Capítulo lido' : 'Marcar como lido'}
		</button>
	</p>

	<!-- TabernaculoBarraDeCapitulo: chevrons nas pontas, padding 12/4. -->
	<nav class="barra-de-capitulo" aria-label="Capítulos vizinhos">
		{#if data.capitulo > 1}
			<a class="chevron-capitulo" href="{base}/biblioteca/{data.obra.slug}/{data.capitulo - 1}" aria-label="Capítulo anterior" title="Capítulo anterior">
				<Icone nome="chevronLeft" tamanho={24} />
			</a>
		{:else}
			<span class="chevron-capitulo desligado" aria-hidden="true"><Icone nome="chevronLeft" tamanho={24} /></span>
		{/if}
		{#if data.capitulo < data.obra.capitulos}
			<a class="chevron-capitulo" href="{base}/biblioteca/{data.obra.slug}/{data.capitulo + 1}" aria-label="Próximo capítulo" title="Próximo capítulo">
				<Icone nome="chevronRight" tamanho={24} />
			</a>
		{:else}
			<span class="chevron-capitulo desligado" aria-hidden="true"><Icone nome="chevronRight" tamanho={24} /></span>
		{/if}
	</nav>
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

	.capitulo { padding-top: 8px; }
	.contexto {
		margin: 0;
		font-size: 12px;
		line-height: 1.4;
		color: var(--texto-suave);
	}
	/* headlineMedium: Cinzel 22/600, sp4 acima. */
	.capitulo h1 { margin-top: 4px; }
	.filete-capitulo { margin: 14px 0 16px; }
	.voz :global(.player) { margin: 0; }

	.texto { margin-top: 16px; }
	.texto p {
		margin: 0;
		padding-bottom: 12px;
		font-size: 17px;
		line-height: 1.7;
		text-wrap: pretty;
	}

	.texto p.destaque { background: rgb(from var(--metal) r g b / 0.14); border-radius: 8px; padding-left: 8px; padding-right: 8px; }
	.proximo {
		margin: 16px 0 0;
		text-align: center;
	}
	.marcar-lido {
		margin: 8px 0 0;
		text-align: center;
	}
	.barra-de-capitulo {
		display: flex;
		justify-content: space-between;
		margin: 8px -8px 0;
		padding: 4px 12px;
	}
	.chevron-capitulo {
		display: grid;
		place-items: center;
		width: 48px;
		height: 48px;
		border-radius: 50%;
		color: var(--metal);
		text-decoration: none;
	}
	a.chevron-capitulo:hover { background: rgb(from var(--metal) r g b / 0.05); }
	a.chevron-capitulo:active { background: rgb(from var(--metal) r g b / 0.16); }
	.chevron-capitulo.desligado {
		color: var(--texto);
		opacity: 0.38;
	}
</style>
