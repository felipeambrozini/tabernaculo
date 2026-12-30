<script lang="ts">
	import Barra from '#lib/Barra.svelte';
	import Icone from '#lib/Icone.svelte';
	import Player from '#lib/Player.svelte';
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
	<title>Introdução a {data.livro.nome} | Tabernáculo</title>
	<meta name="description" content="Introdução ao livro de {data.livro.nome} no Tabernáculo." />
	<meta property="og:title" content="Introdução a {data.livro.nome} | Tabernáculo" />
</svelte:head>

<Barra titulo="Introdução" voltar="/biblia/{data.livro.slug}/1">
	<a class="acao-barra" href="{base}/busca" aria-label="Buscar" title="Buscar">
		<Icone nome="magnifyingGlass" tamanho={24} />
	</a>
	{#if logado}
		<a class="acao-barra" href="{base}/notas" aria-label="Favoritos e notas" title="Favoritos e notas">
			<Icone nome="bookmark" tamanho={24} />
		</a>
	{/if}
</Barra>

<!-- TabernaculoAberturaDeLivro aberto: o mesmo cartão do capítulo, com
     filete, seções headlineSmall, corpo bodyMedium/1,7 e a frase final
     na caixa de citação. -->
<article class="pagina leitor">
	<div class="cartao-abertura">
		<div class="cabecalho-abertura">
			<img class="capa capa-escura" src="{base}/capas/capa_biblia_spurgeon_dark.webp" alt="" />
			<img class="capa capa-clara" src="{base}/capas/capa_biblia_spurgeon_light.webp" alt="" />
			<div class="textos-introducao">
				<h1>Introdução a {data.livro.nome}</h1>
				<p class="subtitulo-introducao">Bíblia de Estudo Charles Haddon Spurgeon</p>
				<p class="aviso-introducao">Obra imaginada, escrita com inteligência artificial no estilo de Spurgeon</p>
			</div>
			<span class="chevron aberto" aria-hidden="true"><Icone nome="chevronDown" tamanho={24} /></span>
		</div>

		<div class="corpo-abertura">
			<hr class="filete-metal filete-abertura" />
			<div class="voz-abertura">
				<Player caminho="biblia/introducoes/{data.livro.slug}.mp3" titulo="Introdução de {data.livro.nome}" />
			</div>

			{#each data.introducao.sections as secao}
				<section>
					<h2>{secao.heading}</h2>
					{#each secao.body.split(/\n{2,}/) as paragrafo}
						<p>{paragrafo}</p>
					{/each}
				</section>
			{/each}

			{#if data.introducao.quote}
				<blockquote class="cartao-frase">
					<p>"{data.introducao.quote}"</p>
					{#if data.introducao.quoteSource}
						<footer>Charles Spurgeon, {data.introducao.quoteSource}</footer>
					{/if}
				</blockquote>
			{/if}
		</div>
	</div>

	<p class="ler">
		<a class="botao botao-primario" href="{base}/biblia/{data.livro.slug}/1">
			<Icone nome="bookOpenReader" tamanho={16} />
			Ler {data.livro.nome} 1
		</a>
	</p>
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

	.cartao-abertura {
		border: 1px solid var(--borda);
		border-radius: 14px;
		background: var(--superficie);
	}
	.cabecalho-abertura {
		display: flex;
		align-items: center;
		gap: 14px;
		padding: 16px;
	}
	.capa {
		width: 78px;
		height: 104px;
		border-radius: 3px;
		object-fit: cover;
		flex: none;
	}
	.capa-clara { display: none; }
	:global(:root[data-theme='claro']) .capa-clara { display: block; }
	:global(:root[data-theme='claro']) .capa-escura { display: none; }
	.textos-introducao {
		flex: 1;
		min-width: 0;
	}
	/* titleLarge: Cinzel 18/600. */
	.textos-introducao h1 { font-size: 18px; }
	.subtitulo-introducao {
		margin: 4px 0 0;
		font-size: 12px;
		line-height: 1.4;
		color: var(--texto-suave);
	}
	.aviso-introducao {
		margin: 4px 0 0;
		font-size: 13px;
		line-height: 1.45;
		color: var(--texto-suave);
	}
	.chevron {
		color: var(--metal);
		flex: none;
		transition: transform 0.22s ease-out;
	}
	.chevron.aberto { transform: rotate(180deg); }
	@media (min-width: 720px) {
		.capa { width: 109.2px; height: 145.6px; }
	}
	@media (prefers-reduced-motion: reduce) {
		.chevron { transition: none; }
	}

	/* _IntroducaoAberta: padding 16/0/16/16, filete, sp16, seções. */
	.corpo-abertura { padding: 0 16px 16px; }
	.filete-abertura { margin: 0 0 16px; }
	.voz-abertura { margin-bottom: 16px; }
	.voz-abertura :global(.player) { margin: 0; }
	section { margin-bottom: 12px; }
	/* headlineSmall: Cinzel 19/600, sp8 abaixo. */
	section h2 {
		margin-bottom: 8px;
		font-size: 19px;
	}
	/* bodyMedium com altura 1,7 e sp10 entre parágrafos. */
	section p {
		margin: 0 0 10px;
		font-size: 15px;
		line-height: 1.7;
	}

	/* _CartaoDaFrase: caixa de citação com fundo, padding 14, frase
	   itálica bodyMedium/1,6 na cor secondary, atribuição labelMedium. */
	.cartao-frase {
		margin: 0;
		padding: 14px;
		border-left: 3px solid var(--metal);
		border-radius: 10px;
		background: var(--superficie-alta);
	}
	.cartao-frase p {
		margin: 0;
		font-size: 15px;
		font-style: italic;
		line-height: 1.6;
		color: var(--metal-claro);
	}
	.cartao-frase footer {
		margin-top: 8px;
		font-size: 12px;
		line-height: 1.4;
		color: var(--texto-suave);
	}

	.ler { margin: 16px 0 0; }
</style>
