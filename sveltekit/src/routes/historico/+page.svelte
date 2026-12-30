<script lang="ts">
	import Barra from '#lib/Barra.svelte';
	import { base } from '#lib/base.ts';
	import { copiaLocal } from '#lib/estado.ts';
	import { livroPorSlug } from '#lib/dados.ts';
	let ultima = $state<{ livro: string; capitulo: number } | null>(null);
	let marcacoes = $state(0);
	let dias = $state(0);
	$effect(() => { const copia = copiaLocal(); ultima = copia.ultima_leitura ?? null; marcacoes = copia.marcacoes.length; dias = copia.dias_lidos.length; });
</script>
<svelte:head><title>Histórico | Tabernáculo</title></svelte:head>
<Barra titulo="Histórico" voltar="/perfil" />
<div class="pagina cartoes">
	<section class="cartao">
		<h2>Última leitura</h2>
		{#if ultima}<p><a href="{base}/biblia/{ultima.livro}/{ultima.capitulo}">{livroPorSlug(ultima.livro)?.nome ?? ultima.livro} {ultima.capitulo}</a></p>
		{:else}<p class="suave">Nenhuma leitura registrada neste aparelho ainda.</p>{/if}
	</section>
	<section class="cartao"><h2>Progresso</h2><p>{dias} dias do plano anual lidos.</p><p>{marcacoes} versículos marcados.</p></section>
</div>

<style>
	/* Cartões no respiro de leitura 16/8/16/32 do Flutter (o .pagina já
	   soma a barra de abas fixa embaixo), separados por 12. */
	.cartoes {
		display: grid;
		gap: 12px;
		align-content: start;
	}

	/* TabernaculoCartao: título titleLarge (Cinzel 18/600 no primary)
	   com 12 até o conteúdo; o cartão em si vem do .cartao global
	   (surfaceContainer, raio 14, fio do traço a 35%, padding 16). */
	h2 {
		margin-bottom: 12px;
		font-size: 18px;
		font-weight: 600;
		line-height: 1.25;
	}

	/* Conteúdo do cartão em bodyMedium: Montserrat 15. */
	p {
		margin: 0;
		font-size: 15px;
		line-height: 1.55;
	}

	p + p {
		margin-top: 4px;
	}

	a {
		color: var(--metal-claro);
	}
</style>
