<script lang="ts">
	import { base } from '#lib/base.ts';
	import Icone from '#lib/Icone.svelte';
	import Ajustes from '#lib/Ajustes.svelte';
	import type { Snippet } from 'svelte';

	let { titulo, voltar, children }: { titulo: string; voltar?: string; children?: Snippet } = $props();

</script>

<!-- TabernaculoAppBar do Flutter: 56px (kToolbarHeight), fundo surface,
     título Cinzel 20/600 no primary e centrado na barra inteira
     (centerTitle), voltar em arrowLeft e ações em IconButton de 48px
     com ícone de 24 no metal. O botão da direita é o sliders dos
     ajustes (TabernaculoBotaoDeAjustes), abrindo a folha de ajustes. -->
<header class="barra">
	<span class="lado">
		{#if voltar}
			<a class="icone" href="{base}{voltar}" aria-label="Voltar">
				<Icone nome="arrowLeft" tamanho={24} />
			</a>
		{/if}
	</span>
	<h1>{titulo}</h1>
	<span class="lado acoes">
		{#if children}{@render children()}{/if}
		<Ajustes />
	</span>
</header>


<style>
	/* Grade igual à barra da Bíblia (barra-capitulo): o título mora no
	   fluxo, entre os lados, e encolhe com reticências em vez de os
	   ícones ficarem em cima do texto, como acontecia no Devocional
	   com o título absoluto centrado e quatro ações. */
	.barra {
		position: sticky;
		top: 0;
		z-index: 9;
		display: grid;
		grid-template-columns: minmax(0, 1fr) minmax(0, auto) minmax(0, 1fr);
		align-items: center;
		height: calc(56px + env(safe-area-inset-top));
		padding: env(safe-area-inset-top) 4px 0;
		background: var(--fundo);
	}

	h1 {
		min-width: 0;
		font-size: 20px;
		font-weight: 600;
		line-height: 1.2;
		text-align: center;
		white-space: nowrap;
		overflow: hidden;
		text-overflow: ellipsis;
	}

	/* leadingWidth de 56 com o IconButton de 48 centrado nele. */
	.lado {
		min-width: 0;
		display: flex;
		align-items: center;
		justify-content: center;
		width: 56px;
		flex: none;
	}

	.acoes {
		width: auto;
		justify-content: flex-end;
	}

	/* IconButton do tema: alvo de 48, overlay redondo, ícone no metal;
	   hover 5%, foco 8%, pressionado 16% do primary em 140ms. */
	.icone {
		display: grid;
		place-items: center;
		width: 48px;
		height: 48px;
		border: 0;
		border-radius: 999px;
		background: transparent;
		color: var(--metal);
		text-decoration: none;
		cursor: pointer;
		-webkit-tap-highlight-color: transparent;
		transition: background-color 140ms ease-out;
	}

	.icone:hover {
		background: rgb(from var(--metal) r g b / 0.05);
	}

	.icone:focus-visible {
		background: rgb(from var(--metal) r g b / 0.08);
		outline: none;
	}

	.icone:active {
		background: rgb(from var(--metal) r g b / 0.16);
	}

	@media (prefers-reduced-motion: reduce) {
		.icone {
			transition: none;
		}
	}
</style>
