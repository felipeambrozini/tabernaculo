<script lang="ts">
	import Barra from '#lib/Barra.svelte';
	import { base } from '#lib/base.ts';
	import { buscarJson } from '#lib/dados.ts';
	type Marco = { quando: string; titulo: string; texto: string; capitulo: number };
	let marcos = $state<Marco[]>([]);
	$effect(() => { buscarJson<Marco[]>('/dados/linha-do-tempo.json').then((lista) => (marcos = lista)); });
</script>
<svelte:head><title>Linha do tempo | Tabernáculo</title></svelte:head>
<Barra titulo="Linha do tempo" voltar="/biblioteca" />
<div class="pagina linha">
	<p class="intro">Toque num marco para ler o capítulo da <em>Autobiografia</em></p>
	{#each marcos as marco, i (marco.titulo)}
		<a
			class={['marco', { primeiro: i === 0, ultimo: i === marcos.length - 1 }]}
			href="{base}/biblioteca/autobiografia/{marco.capitulo}"
			aria-label="Ler na Autobiografia, capítulo {marco.capitulo}: {marco.titulo}"
		>
			<span class="quando">{marco.quando}</span>
			<span class="titulo">{marco.titulo}</span>
			<span class="texto">{marco.texto}</span>
		</a>
	{/each}
</div>

<style>
	/* ListView da TelaLinhaDoTempo: respiro 16/8/16/32, que é o
	   .pagina (ele já soma a barra de abas fixa embaixo). */
	.linha {
		display: grid;
		align-content: start;
	}

	/* Aviso do topo em bodySmall (13 no apoio), 12 até o primeiro marco. */
	.intro {
		margin: 0 0 12px;
		font-size: 13px;
		line-height: 1.45;
		color: var(--texto-suave);
	}

	/* TabernaculoMarcoDaLinhaDoTempo, sem cartão: fio de 2 do outline
	   em left 11 ligando os marcos, ponto de 10 do primary em left 7
	   com o centro a 22 do topo, texto a partir de 32 com respiro
	   12/8/12. O fio começa no primeiro ponto e termina no último.
	   O marco inteiro é o toque, com raio 12. */
	.marco {
		position: relative;
		display: block;
		padding: 12px 8px 12px 32px;
		border-radius: 12px;
		color: var(--texto);
		text-decoration: none;
		-webkit-tap-highlight-color: transparent;
	}

	.marco::before {
		content: '';
		position: absolute;
		left: 11px;
		top: 0;
		bottom: 0;
		width: 2px;
		background: var(--traco);
	}

	.marco.primeiro::before {
		top: 22px;
	}

	.marco.ultimo::before {
		bottom: auto;
		height: 22px;
	}

	.marco::after {
		content: '';
		position: absolute;
		left: 7px;
		top: 17px;
		width: 10px;
		height: 10px;
		border-radius: 999px;
		background: var(--metal);
	}

	.marco:hover {
		background: rgb(from var(--metal) r g b / 0.05);
	}

	.marco:active {
		background: rgb(from var(--metal) r g b / 0.12);
	}

	/* quando em labelMedium (12 no apoio), 2 até o título titleMedium
	   (Montserrat 16/600), 4 até o texto bodyMedium (15). */
	.quando {
		display: block;
		margin-bottom: 2px;
		font-size: 12px;
		line-height: 1.35;
		color: var(--texto-suave);
	}

	.titulo {
		display: block;
		margin-bottom: 4px;
		font-size: 16px;
		font-weight: 600;
		line-height: 1.35;
	}

	.texto {
		display: block;
		font-size: 15px;
		line-height: 1.5;
	}
</style>
