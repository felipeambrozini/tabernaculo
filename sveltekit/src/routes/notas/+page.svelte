<script lang="ts">
	import Barra from '#lib/Barra.svelte';
	import Icone from '#lib/Icone.svelte';
	import { base } from '#lib/base.ts';
	import { livroPorSlug } from '#lib/dados.ts';
	import { marcacoes, salvarMarcacoes, type Marcacao } from '#lib/estado.ts';

	let lista = $state<Marcacao[]>([]);

	$effect(() => {
		lista = marcacoes().sort(
			(a, b) =>
				a.livro.localeCompare(b.livro) || a.capitulo - b.capitulo || a.versiculo - b.versiculo
		);
	});

	function remover(marcacao: Marcacao) {
		lista = lista.filter((m) => m !== marcacao);
		salvarMarcacoes(lista);
	}
</script>

<svelte:head>
	<title>Favoritos e notas | Tabernáculo</title>
	<meta name="description" content="Versículos favoritos e notas do Tabernáculo." />
</svelte:head>

<Barra titulo="Favoritos e notas" voltar="/perfil" />
<div class="pagina notas">
	{#if lista.length}
		<ul class="lista">
			{#each lista as marcacao}
				<li class="cartao nota">
					<div class="nota-topo">
						<a
							class="referencia"
							href="{base}/biblia/{marcacao.livro}/{marcacao.capitulo}?v={marcacao.versiculo}"
						>
							{livroPorSlug(marcacao.livro)?.nome} {marcacao.capitulo}:{marcacao.versiculo}
						</a>
						<button
							class="remover"
							type="button"
							aria-label="Remover {livroPorSlug(marcacao.livro)?.nome} {marcacao.capitulo}:{marcacao.versiculo} dos favoritos"
							title="Remover"
							onclick={() => remover(marcacao)}
						>
							<Icone nome="trash" tamanho={20} />
						</button>
					</div>
					{#if marcacao.nota}<p class="nota-texto">{marcacao.nota}</p>{/if}
				</li>
			{/each}
		</ul>
	{:else}
		<section class="vazio">
			<span class="vazio-icone"><Icone nome="bookmark" tamanho={44} /></span>
			<h2>Nenhum versículo marcado ainda</h2>
			<p>Abra um capítulo da Bíblia, toque num versículo e marque como favorito ou escreva uma nota.</p>
			<p class="vazio-acao"><a class="botao botao-primario" href="{base}/biblia">Abrir a Bíblia</a></p>
		</section>
	{/if}
</div>

<style>
	/* TabernaculoListaDeNotas: respiro 16/16/16/32 (o .pagina já soma a
	   barra de abas fixa embaixo), cartões separados por 10. */
	.notas {
		padding-top: 16px;
	}

	.lista {
		display: grid;
		gap: 10px;
		list-style: none;
		margin: 0;
		padding: 0;
	}

	/* TabernaculoCartaoDeNota: padding 16/12/8/12 dentro do cartão de
	   raio 14; referência titleSmall (14/600) no secondary e o trash
	   de 20 num IconButton de 48 no metal, encostado à direita. */
	.nota {
		padding: 12px 8px 12px 16px;
	}

	.nota-topo {
		display: flex;
		align-items: center;
		gap: 8px;
	}

	.referencia {
		flex: 1;
		min-width: 0;
		font-size: 14px;
		font-weight: 600;
		line-height: 1.35;
		color: var(--metal-claro);
		text-decoration: none;
	}

	.remover {
		display: grid;
		place-items: center;
		width: 48px;
		height: 48px;
		flex: none;
		border: 0;
		border-radius: 999px;
		background: transparent;
		color: var(--metal);
		cursor: pointer;
		-webkit-tap-highlight-color: transparent;
		transition: background-color 140ms ease-out;
	}

	.remover:hover {
		background: rgb(from var(--metal) r g b / 0.05);
	}

	.remover:focus-visible {
		background: rgb(from var(--metal) r g b / 0.08);
		outline: none;
	}

	.remover:active {
		background: rgb(from var(--metal) r g b / 0.16);
	}

	/* A nota na TabernaculoCaixaDeCitacao: fundo surfaceContainerHighest,
	   raio 10, fio de 3 do primary à esquerda, padding 12, texto
	   bodyMedium itálico, 12 abaixo da referência. */
	.nota-texto {
		margin: 12px 8px 0 0;
		padding: 12px;
		border-left: 3px solid var(--metal);
		border-radius: 10px;
		background: var(--superficie-alta);
		font-size: 15px;
		font-style: italic;
		line-height: 1.55;
	}

	/* TabernaculoAvisoVazio: centrado, respiro 32, ícone de 44 no
	   outline, 16 até o título headlineSmall (Cinzel 19/600), 8 até o
	   detalhe bodySmall (13 no apoio), 12 até a ação. */
	.vazio {
		display: grid;
		justify-items: center;
		align-content: center;
		min-height: calc(100dvh - 56px - 80px - 16px);
		padding: 32px;
		text-align: center;
	}

	.vazio-icone {
		display: grid;
		place-items: center;
		color: var(--traco);
	}

	.vazio h2 {
		margin-top: 16px;
		font-size: 19px;
		font-weight: 600;
		line-height: 1.25;
	}

	.vazio p {
		margin: 8px 0 0;
		font-size: 13px;
		line-height: 1.45;
		color: var(--texto-suave);
	}

	.vazio .vazio-acao {
		margin-top: 12px;
	}

	@media (prefers-reduced-motion: reduce) {
		.remover {
			transition: none;
		}
	}
</style>
