<script lang="ts">
	import { base } from '#lib/base.ts';
	import Icone from '#lib/Icone.svelte';
	import Ajustes from '#lib/Ajustes.svelte';
	import { page } from '$app/state';
	import IndicadorDeVoz from '#lib/IndicadorDeVoz.svelte';
	import { registrarReservaDoVoltar, voltarOuReserva } from '#lib/voltar.ts';
	import { centrarTituloNaBarra, encolherParaCaber } from '#lib/encolher-texto.ts';
	import type { Snippet } from 'svelte';

	let { titulo, voltar, children }: { titulo: string; voltar?: string; children?: Snippet } = $props();

	const caminho = $derived.by(() => {
		const bruto = page.url.pathname;
		const semBase = base && bruto.startsWith(base) ? bruto.slice(base.length) : bruto;
		return semBase.length > 1 ? semBase.replace(/\/$/, '') : semBase;
	});

	// Ajustes só nas telas em que o Flutter põe o TabernaculoBotaoDeAjustes:
	// Hoje (cabeçalho próprio), Bíblia, Devocional, Biblioteca (sumário,
	// livro, capítulo e linha do tempo), Plano, Conversas, Notas, Perfil
	// e Sobre. Busca, FAQ, privacidade, termos, licenças, admin, plano
	// aberto/novo e histórico da persona não têm.
	const comAjustes = $derived(
		caminho === '/biblia' ||
			caminho.startsWith('/biblia/') ||
			caminho === '/devocional' ||
			caminho.startsWith('/devocional/') ||
			caminho === '/biblioteca' ||
			caminho.startsWith('/biblioteca/') ||
			caminho === '/plano' ||
			caminho === '/meus-planos' ||
			caminho === '/conversas' ||
			caminho === '/notas' ||
			caminho === '/perfil' ||
			caminho === '/sobre'
	);

	function aoVoltar(evento: MouseEvent) {
		if (voltar) voltarOuReserva(evento);
	}

	// A reserva da seta fica registrada enquanto a tela está aberta,
	// para o voltar do Android espelhar a seta mesmo sem tela embaixo
	// na pilha (a guarda em lib/voltar.ts, ouvida no layout).
	$effect(() => {
		if (!voltar) return;
		return registrarReservaDoVoltar(voltar);
	});

</script>

<!-- TabernaculoAppBar do Flutter: 56px (kToolbarHeight), fundo surface,
     título Cinzel 20/600 no primary e centrado na barra inteira
     (centerTitle), voltar em arrowLeft e ações em IconButton de 48px
     com ícone de 24 no metal. O botão da direita é o sliders dos
     ajustes (TabernaculoBotaoDeAjustes), abrindo a folha de ajustes. -->
<header class="barra" {@attach centrarTituloNaBarra}>
	<span class="lado">
		{#if voltar}
			<a
				class="icone"
				href="{base}{voltar}"
				aria-label={voltar === '/hoje' ? 'Ir para a Hoje' : 'Voltar'}
				onclick={aoVoltar}
			>
				<Icone nome="arrowLeft" tamanho={24} />
			</a>
		{/if}
	</span>
	<h1 title={titulo} data-titulo-barra {@attach encolherParaCaber}>{titulo}</h1>
	<span class="lado acoes">
		{#if caminho.startsWith('/biblia/') || caminho.startsWith('/biblioteca/') || caminho === '/devocional' || caminho.startsWith('/devocional/')}
			<IndicadorDeVoz />
		{/if}
		{#if children}{@render children()}{/if}
		{#if comAjustes}<Ajustes />{/if}
	</span>
</header>

<style>
	/* Lados na largura do conteúdo e título na coluna do meio. Centrar
	   na barra inteira é do centrarTituloNaBarra (centerTitle do
	   Flutter), sem realimentar os observadores. */
	.barra {
		position: sticky;
		top: 0;
		z-index: 9;
		display: grid;
		grid-template-columns: auto minmax(0, 1fr) auto;
		align-items: center;
		height: calc(56px + env(safe-area-inset-top));
		padding: env(safe-area-inset-top) 4px 0;
		background: var(--fundo);
	}

	h1 {
		justify-self: start;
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
		outline: 1px solid var(--metal); outline-offset: -1px;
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
