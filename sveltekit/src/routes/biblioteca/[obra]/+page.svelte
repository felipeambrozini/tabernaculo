<script lang="ts">
	import Barra from '#lib/Barra.svelte';
	import Icone from '#lib/Icone.svelte';
	import { base } from '#lib/base.ts';
	import { canon } from '#lib/dados.ts';
	import { observarUsuario } from '#lib/conta.ts';
	import type { PageData } from './$types';

	let { data }: { data: PageData } = $props();
	let continuar = $state(0);
	let baixando = $state('');
	let logado = $state(false);
	// Filtro por livro da Bíblia do sumário de sermões: mora aqui, e não
	// na estante; a folha fecha ao escolher.
	let livroFiltrado = $state<string | null>(null);
	let folhaLivros = $state<HTMLDialogElement | null>(null);
	const contagem = $derived.by(() => {
		const mapa = new Map<string, number>();
		for (const capitulo of data.capitulos) {
			if (capitulo.livro) mapa.set(capitulo.livro, (mapa.get(capitulo.livro) ?? 0) + 1);
		}
		return mapa;
	});
	const capitulosVisiveis = $derived(
		livroFiltrado ? data.capitulos.filter((c) => c.livro === livroFiltrado) : data.capitulos
	);
	const nomeFiltrado = $derived(canon.find((l) => l.slug === livroFiltrado)?.nome);
	function escolherLivro(slug: string | null) {
		livroFiltrado = slug;
		folhaLivros?.close();
	}
	const audioBase = (import.meta.env.VITE_AUDIO_BASE_URL as string | undefined)?.replace(/\/$/, '');
	$effect(() => {
		continuar = Number(localStorage.getItem(`tabernaculo:livro:${data.obra.slug}`) ?? 0);
		let cancelar: (() => void) | undefined;
		observarUsuario((u) => (logado = u !== null)).then((fn) => (cancelar = fn));
		return () => cancelar?.();
	});
	async function baixarObra() {
		if (!audioBase) return;
		const cache = await caches.open('tabernaculo-audios');
		let feitos = 0;
		for (const capitulo of data.capitulos) {
			const url = `${audioBase}/biblioteca/${data.obra.pasta ?? data.obra.secao}/${data.obra.slug}/${capitulo.numero}.mp3`;
			try { if (!(await cache.match(url))) await cache.add(url); feitos++; } catch {}
			baixando = `Baixando áudios: ${feitos} de ${data.capitulos.length}`;
		}
		baixando = `Áudios da obra guardados neste aparelho: ${feitos} de ${data.capitulos.length}.`;
	}
</script>

<svelte:head>
	<title>{data.obra.titulo} | Biblioteca do Tabernáculo</title>
	<meta name="description" content={data.obra.subtitulo} />
	<meta property="og:title" content="{data.obra.titulo} | Tabernáculo" />
	<meta property="og:description" content={data.obra.subtitulo} />
	{#if data.obra.capa}<meta property="og:image" content="{base}{data.obra.capa}" />{/if}
</svelte:head>

<!-- AppBar da TelaDoLivro: título da obra, favoritos/notas e ajustes. -->
<Barra titulo={data.obra.titulo} voltar="/biblioteca">
	{#if logado}
		<a class="acao-barra" href="{base}/notas" aria-label="Favoritos e notas" title="Favoritos e notas">
			<Icone nome="bookmark" tamanho={24} />
		</a>
	{/if}
</Barra>

<!-- TabernaculoSumarioDoLivro: cartão da obra, sp16, ação primária,
     baixar terciário, sp20 e linhas de capítulo, sem título "Sumário". -->
<div class="pagina sumario">
	<div class="cartao-obra">
		{#if data.obra.capa}
			<img class="capa" src="{base}{data.obra.capa}" alt="" />
		{:else}
			<span class="capa capa-tipografica">{data.obra.titulo}</span>
		{/if}
		<div class="textos-obra">
			<h1>{data.obra.titulo}</h1>
			<p class="subtitulo-obra">{data.obra.subtitulo}</p>
			<p class="legenda-obra">{data.capitulos.length} capítulos</p>
		</div>
	</div>

	<div class="acoes">
		{#if continuar > 1}
			<a class="botao botao-primario" href="{base}/biblioteca/{data.obra.slug}/{continuar}">
				<Icone nome="bookOpenReader" tamanho={16} />
				Continuar de onde parei
			</a>
		{:else}
			<a class="botao botao-primario" href="{base}/biblioteca/{data.obra.slug}/1">
				<Icone nome="bookOpenReader" tamanho={16} />
				Começar a ler
			</a>
		{/if}
	</div>
	{#if audioBase}
		<p class="baixar">
			<button class="botao-quieto" type="button" onclick={baixarObra}>
				<Icone nome="download" tamanho={16} />
				Baixar o áudio
			</button>
		</p>
	{/if}
	{#if baixando}<p class="estado-baixar" aria-live="polite">{baixando}</p>{/if}

	{#if data.comFiltro}
		<div class="filtro-livro">
			<button class="botao" type="button" aria-haspopup="dialog" onclick={() => folhaLivros?.showModal()}>
				<Icone nome="filter" tamanho={14} />
				{nomeFiltrado ? `Texto-base em ${nomeFiltrado}` : 'Filtrar por livro da Bíblia'}
			</button>
			{#if nomeFiltrado}
				<button class="botao-quieto" type="button" onclick={() => (livroFiltrado = null)}>
					<Icone nome="xmark" tamanho={14} />
					Ver todos
				</button>
			{/if}
		</div>
	{/if}

	<ol class="lista">
		{#each capitulosVisiveis as capitulo (capitulo.numero)}
			<li>
				<a href="{base}/biblioteca/{data.obra.slug}/{capitulo.numero}" aria-label="Capítulo {capitulo.numero}, {capitulo.titulo}{capitulo.numero === continuar ? ', parei aqui' : ''}">
					<span class="numero">{capitulo.numero}</span>
					<span class="titulo-capitulo">{capitulo.titulo}</span>
					{#if capitulo.numero === continuar}<span class="parei-aqui">Parei aqui</span>{/if}
				</a>
			</li>
		{/each}
	</ol>
</div>

<!-- Folha dos 66 livros: bottom sheet de 75% sem sombra, fecha ao
     escolher; livro sem sermão fica apagado, com a contagem nos demais. -->
<dialog
	class="folha-livros"
	bind:this={folhaLivros}
	aria-label="Filtrar por livro da Bíblia"
	onclick={(evento) => {
		if (evento.target === folhaLivros) folhaLivros?.close();
	}}
>
	<div class="alca" aria-hidden="true"></div>
	<h2 class="folha-titulo">Filtrar por livro da Bíblia</h2>
	<hr class="filete-metal filete-centrado" />
	<div class="folha-rolagem">
		<button type="button" class="chip" aria-pressed={livroFiltrado === null} onclick={() => escolherLivro(null)}>Todos</button>
		{#each [{ chave: 'antigo', titulo: 'Antigo Testamento' }, { chave: 'novo', titulo: 'Novo Testamento' }] as testamento}
			<h3 class="titulo-secao">{testamento.titulo}</h3>
			<div class="chips">
				{#each canon.filter((l) => l.testamento === testamento.chave) as livro (livro.slug)}
					<button
						type="button"
						class="chip"
						disabled={(contagem.get(livro.slug) ?? 0) === 0}
						aria-pressed={livroFiltrado === livro.slug}
						onclick={() => escolherLivro(livro.slug)}
					>
						{(contagem.get(livro.slug) ?? 0) === 0 ? livro.nome : `${livro.nome} · ${contagem.get(livro.slug)}`}
					</button>
				{/each}
			</div>
		{/each}
	</div>
</dialog>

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

	.sumario { padding-top: 8px; }

	/* TabernaculoCartaoDaObra: Card padding 16, capa 104, vão de 14. */
	.cartao-obra {
		display: flex;
		align-items: flex-start;
		gap: 14px;
		padding: 16px;
		border: 1px solid var(--borda);
		border-radius: 14px;
		background: var(--superficie);
	}
	.capa {
		width: 78px;
		height: 104px;
		border-radius: 4px;
		object-fit: cover;
		flex: none;
	}
	.capa-tipografica {
		display: grid;
		place-items: center;
		padding: 8px;
		border: 1.5px solid rgb(from var(--metal-claro) r g b / 0.5);
		background: var(--superficie-alta);
		color: var(--metal);
		font-size: 14px;
		font-weight: 600;
		line-height: 1.35;
		text-align: center;
		overflow: hidden;
	}
	.textos-obra {
		flex: 1;
		min-width: 0;
	}
	/* titleLarge: Cinzel 18/600. */
	.textos-obra h1 { font-size: 18px; }
	.subtitulo-obra {
		margin: 4px 0 0;
		font-size: 13px;
		line-height: 1.45;
		color: var(--texto-suave);
	}
	.legenda-obra {
		margin: 12px 0 0;
		font-size: 12px;
		line-height: 1.4;
		color: var(--texto-suave);
	}
	@media (min-width: 720px) {
		.capa { width: 109.2px; height: 145.6px; }
	}

	.acoes {
		display: flex;
		flex-wrap: wrap;
		gap: 8px;
		margin-top: 16px;
	}
	.baixar { margin: 8px 0 0; }
	.estado-baixar {
		margin: 8px 0 0;
		font-size: 15px;
		line-height: 1.5;
	}

	/* TabernaculoLinhaDoCapitulo: ListTile sem padding horizontal,
	   número labelLarge tabular numa coluna de 28, título bodyLarge,
	   "Parei aqui" labelMedium à direita. */
	.filtro-livro {
		display: flex;
		flex-wrap: wrap;
		align-items: center;
		gap: 8px;
		margin-top: 20px;
	}
	.filtro-livro + .lista { margin-top: 12px; }
	.folha-livros {
		width: min(720px, 100%);
		height: 75dvh;
		max-height: 75dvh;
		margin: auto auto 0;
		padding: 0 20px 24px;
		border: 0;
		border-radius: 14px 14px 0 0;
		background: var(--superficie);
		color: var(--texto);
		box-shadow: none;
	}
	.folha-livros::backdrop { background: rgb(0 0 0 / 0.54); }
	.alca {
		width: 32px;
		height: 4px;
		margin: 8px auto 0;
		border-radius: 2px;
		background: rgb(from var(--texto-suave) r g b / 0.4);
	}
	.folha-titulo {
		margin-top: 8px;
		font-size: 19px;
		text-align: center;
	}
	.filete-centrado { margin: 8px auto 14px; }
	.folha-rolagem {
		overflow-y: auto;
		max-height: calc(75dvh - 110px);
		padding-bottom: 8px;
	}
	.titulo-secao {
		padding: 16px 4px 8px;
		font-family: 'Montserrat', system-ui, sans-serif;
		font-size: 14px;
		font-weight: 600;
		color: var(--texto-suave);
	}
	.chips {
		display: flex;
		flex-wrap: wrap;
		gap: 8px;
	}
	.chips .chip:disabled {
		opacity: 0.38;
		cursor: default;
	}
	.lista {
		list-style: none;
		margin: 20px 0 0;
		padding: 0;
	}
	.lista a {
		display: flex;
		align-items: center;
		gap: 16px;
		min-height: 56px;
		padding: 8px 0;
		border-radius: 12px;
		color: var(--texto);
		text-decoration: none;
	}
	.lista a:hover { background: rgb(from var(--metal) r g b / 0.05); }
	.lista a:active { background: rgb(from var(--metal) r g b / 0.12); }
	.numero {
		min-width: 28px;
		text-align: center;
		font-size: 14px;
		font-weight: 600;
		font-variant-numeric: tabular-nums;
	}
	.titulo-capitulo {
		flex: 1;
		min-width: 0;
		font-size: 17px;
		line-height: 1.5;
	}
	.parei-aqui {
		font-size: 12px;
		line-height: 1.4;
		color: var(--texto-suave);
		white-space: nowrap;
	}
</style>
