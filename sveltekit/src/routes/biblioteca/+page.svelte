<script lang="ts">
	import { base } from '#lib/base.ts';
	import { catalogo, catalogoExtras, normalizar } from '#lib/dados.ts';
	import { observarRecursosDoApp } from '#lib/recursos.ts';
	import { observarUsuario } from '#lib/conta.ts';
	import { copiaPlanosLocal, type PlanoDoUsuario } from '#lib/estado.ts';
	import Barra from '#lib/Barra.svelte';
	import Icone from '#lib/Icone.svelte';

	let busca = $state('');
	let secao = $state<'livros' | 'revistas' | 'sermoes' | 'planos'>('livros');
	let tema = $state('todos');
	let logado = $state(false);
	let ehDono = $state(false);
	let extrasLigados = $state(false);
	let planos = $state<PlanoDoUsuario[]>([]);
	let folhaTemas = $state<HTMLDialogElement | null>(null);
	// Lista vertical ou blocos: uma escolha só, guardada no aparelho,
	// valendo em Livros, Revistas e Sermões.
	let emBlocos = $state(false);
	$effect(() => {
		emBlocos = localStorage.getItem('tabernaculo:biblioteca-em-blocos') === '1';
	});
	function alternarBlocos() {
		emBlocos = !emBlocos;
		localStorage.setItem('tabernaculo:biblioteca-em-blocos', emBlocos ? '1' : '0');
	}
	let copiado = $state('');

	$effect(() => {
		let cancelar: (() => void) | undefined;
		observarUsuario((u) => {
			logado = u !== null;
			ehDono = u?.email?.trim().toLowerCase() === 'felipe.anegrini@gmail.com';
		}).then((fn) => (cancelar = fn));
		// Só planos da Biblioteca: plano da Bíblia nunca aparece aqui,
		// como no Flutter (origem do plano separa as duas áreas).
		planos = copiaPlanosLocal().planos.filter((plano) => plano.origem === 'biblioteca');
		return () => cancelar?.();
	});
	$effect(() =>
		observarRecursosDoApp((recursos) => (extrasLigados = recursos.recursosExtrasAtivo === true))
	);
	// Recursos extras como no Flutter: o interruptor ou a conta do dono.
	const extras = $derived(extrasLigados || ehDono);
	$effect(() => {
		if (!extras && secao === 'revistas') secao = 'livros';
	});

	// Ordem fixa da folha (TemaDaBiblioteca), sem Sermões: com a Biblioteca
	// dividida, as obras desse tema moram todas na seção Sermões.
	const ordemDosTemas = [
		'Pregação e ministério',
		'Vida cristã',
		'Salvação',
		'Biografia e história',
		'Estudo bíblico',
		'Puritanos'
	];
	const temas = ordemDosTemas.filter((nome) =>
		catalogo.some((obra) => obra.secao === 'livros' && obra.tema === nome)
	);

	const estante = $derived(extras ? [...catalogo, ...catalogoExtras] : catalogo);
	const doTema = $derived(
		estante.filter(
			(obra) =>
				obra.secao === secao && (secao !== 'livros' || tema === 'todos' || obra.tema === tema)
		)
	);
	// A busca da estante procura só no título, dentro do tema escolhido.
	const obras = $derived(
		doTema.filter((obra) => {
			const termo = normalizar(busca);
			return !termo || normalizar(obra.titulo).includes(termo);
		})
	);

	function escolherTema(nome: string) {
		tema = nome;
		folhaTemas?.close();
	}

	async function compartilhar(slug: string, titulo: string) {
		const link = `${location.origin}${base}/biblioteca/${slug}`;
		const texto = `Venha ler ${titulo} na Biblioteca do Tabernáculo\n${link}`;
		try {
			if (navigator.share) {
				await navigator.share({ text: texto });
				return;
			}
			throw new Error('sem compartilhar');
		} catch (erro) {
			if (erro instanceof Error && erro.name === 'AbortError') return;
			try {
				await navigator.clipboard.writeText(texto);
				copiado = slug;
				setTimeout(() => (copiado = ''), 2500);
			} catch {
				// Sem folha nem área de transferência, o cartão continua abrindo a obra.
			}
		}
	}
</script>

<svelte:head>
	<title>Biblioteca | Tabernáculo</title>
	<meta name="description" content="Livros e sermões de Charles Spurgeon na Biblioteca do Tabernáculo." />
	<meta property="og:title" content="Biblioteca | Tabernáculo" />
</svelte:head>

<!-- AppBar da TelaBiblioteca: busca, favoritos/notas (só com conta) e
     ajustes; a TabBar mora no rodapé da barra, centrada, com
     labelPadding de 16: Livros, Sermões e Meus planos como aba. -->
<Barra titulo="Biblioteca">
	<!-- Lista ou blocos no topo, ao lado da lupa, valendo para todas
	     as seções: na linha da busca parecia valer só para uma. -->
	<button
		class="acao-barra"
		type="button"
		aria-pressed={emBlocos}
		aria-label={emBlocos ? 'Ver em lista' : 'Ver em blocos'}
		title={emBlocos ? 'Ver em lista' : 'Ver em blocos'}
		onclick={alternarBlocos}
	>
		<Icone nome={emBlocos ? 'listUl' : 'tableCellsLarge'} tamanho={24} />
	</button>
	<a class="acao-barra" href="{base}/busca?aba=biblioteca&voltar=/biblioteca" aria-label="Buscar" title="Buscar">
		<Icone nome="magnifyingGlass" tamanho={24} />
	</a>
	{#if logado}
		<a class="acao-barra" href="{base}/notas" aria-label="Favoritos e notas" title="Favoritos e notas">
			<Icone nome="bookmark" tamanho={24} />
		</a>
	{/if}
</Barra>
<nav class="abas-secao" aria-label="Seções da Biblioteca">
	<button type="button" class={{ ativa: secao === 'livros' }} aria-pressed={secao === 'livros'} onclick={() => (secao = 'livros')}>Livros</button>
	{#if extras}
		<button type="button" class={{ ativa: secao === 'revistas' }} aria-pressed={secao === 'revistas'} onclick={() => (secao = 'revistas')}>Revistas</button>
	{/if}
	<button type="button" class={{ ativa: secao === 'sermoes' }} aria-pressed={secao === 'sermoes'} onclick={() => (secao = 'sermoes')}>Sermões</button>
	<button type="button" class={{ ativa: secao === 'planos' }} aria-pressed={secao === 'planos'} onclick={() => (secao = 'planos')}>Meus planos</button>
</nav>

{#if secao === 'planos'}
	<!-- TabernaculoAbaDosMeusPlanos: sem conta, o cartão de entrar ocupa o
	     lugar da lista; com conta, os planos e o caminho para criar. -->
	<div class="pagina estante">
		{#if !logado}
			<div class="cartao-entrar">
				<h2>Entre para ver seus planos</h2>
				<p>Os planos de leitura ficam guardados na sua conta. Entre para criar os seus.</p>
				<a class="botao botao-primario" href="{base}/perfil">Entrar</a>
			</div>
		{:else}
			<div class="cabeca-planos">
				<h2>Seus planos</h2>
				<a class="botao botao-primario" href="{base}/plano/novo?origem=biblioteca">
					<Icone nome="plus" tamanho={16} />
					Criar plano
				</a>
			</div>
			{#if planos.length}
				<div class="lista-planos">
					{#each planos as plano (plano.id)}
						<a class="cartao-plano" href="{base}/plano/{encodeURIComponent(plano.id)}">
							<strong>{plano.titulo}</strong>
							<span>{plano.dias} dias</span>
						</a>
					{/each}
				</div>
			{:else}
				<p class="sem-planos">Nenhum plano ainda: toque em Criar plano para escolher os livros</p>
			{/if}
		{/if}
	</div>
{:else}
	<div class="pagina estante">
		<!-- Linha da busca: padding 16/12/16/4, funil de tema só nos livros,
		     sempre no metal. -->
		<div class="linha-busca">
			<div class="campo-busca">
				<span class="prefixo" aria-hidden="true"><Icone nome="magnifyingGlass" tamanho={24} /></span>
				<input
					class="campo"
					type="search"
					placeholder={secao === 'sermoes' ? 'Buscar sermão' : secao === 'revistas' ? 'Buscar revista' : 'Buscar livro'}
					aria-label={secao === 'sermoes' ? 'Buscar sermão' : secao === 'revistas' ? 'Buscar revista' : 'Buscar livro'}
					autocomplete="off"
					bind:value={busca}
				/>
				{#if busca}
					<button class="sufixo" type="button" aria-label="Limpar busca" title="Limpar busca" onclick={() => (busca = '')}>
						<Icone nome="xmark" tamanho={24} />
					</button>
				{/if}
			</div>

			{#if secao === 'livros'}
				<button
					class="botao-filtro"
					type="button"
					aria-label={tema === 'todos' ? 'Filtrar por tema' : `Tema: ${tema}`}
					title={tema === 'todos' ? 'Filtrar por tema' : `Tema: ${tema}`}
					aria-haspopup="dialog"
					onclick={() => folhaTemas?.showModal()}
				>
					<Icone nome="filter" tamanho={24} />
				</button>
			{/if}
		</div>

		{#if secao === 'livros' && tema !== 'todos'}
			<div class="tema-escolhido">
				<p aria-live="polite">{tema}, {doTema.length} {doTema.length === 1 ? 'livro' : 'livros'}</p>
				<button class="botao-quieto" type="button" onclick={() => (tema = 'todos')}>Ver todos</button>
			</div>
		{/if}

		{#if obras.length}
			<div class={{ "lista-obras": true, "em-blocos": emBlocos }}>
				{#each obras as obra (obra.slug)}
					<article class="cartao-obra">
						<a class="conteudo-obra" href="{base}/biblioteca/{obra.slug}">
							{#if obra.capa}
								<img class="capa" src="{base}{obra.capa}" alt="" loading="lazy" />
							{:else}
								<span class="capa capa-tipografica">{obra.titulo}</span>
							{/if}
							<span class="textos-obra">
								<strong>{obra.titulo}</strong>
								<span class="subtitulo-obra">{obra.subtitulo}</span>
								<span class="legenda-obra">{obra.capitulos} capítulos</span>
							</span>
						</a>
						<button
							class="compartilhar"
							type="button"
							aria-label="Compartilhar {obra.titulo}"
							title="Compartilhar {obra.titulo}"
							onclick={() => compartilhar(obra.slug, obra.titulo)}
						>
							<Icone nome="shareNodes" tamanho={24} />
						</button>
						{#if copiado === obra.slug}
							<span class="copiado" aria-live="polite">Link copiado</span>
						{/if}
					</article>
				{/each}
			</div>
		{:else if busca}
			<p class="sem-resultado" aria-live="polite">
				Nenhum livro com "{busca.trim()}"{#if secao === 'livros' && tema !== 'todos'} em {tema}{/if}
			</p>
		{/if}
	</div>
{/if}

<!-- Folha de temas: bottom sheet sem sombra, fecha ao escolher. -->
<dialog
	class="folha-temas"
	bind:this={folhaTemas}
	aria-label="Filtrar por tema"
	onclick={(evento) => {
		if (evento.target === folhaTemas) folhaTemas?.close();
	}}
>
	<div class="alca" aria-hidden="true"></div>
	<h2 class="folha-titulo">Filtrar por tema</h2>
	<hr class="filete-metal filete-centrado" />
	<div class="chips">
		<button type="button" class="chip" aria-pressed={tema === 'todos'} onclick={() => escolherTema('todos')}>Todos</button>
		{#each temas as nome}
			<button type="button" class="chip" aria-pressed={tema === nome} onclick={() => escolherTema(nome)}>{nome}</button>
		{/each}
	</div>
</dialog>

<style>
	.acao-barra {
		border: 0;
		background: transparent;
		cursor: pointer;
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

	/* TabBar do tema: 14/600, escolhido na cor secondary, indicador no
	   metal, divisor embaixo, abas centradas com padding de 16. */
	.abas-secao {
		position: sticky;
		top: 56px;
		z-index: 9;
		display: flex;
		justify-content: center;
		overflow-x: auto;
		background: var(--fundo);
		border-bottom: 1px solid var(--divisor);
	}
	.abas-secao button {
		min-height: 48px;
		padding: 0 16px;
		border: 0;
		background: transparent;
		color: var(--texto-suave);
		font: inherit;
		font-size: 14px;
		font-weight: 600;
		white-space: nowrap;
		cursor: pointer;
		display: grid;
		place-items: center;
	}
	.abas-secao button:hover { background: rgb(from var(--metal) r g b / 0.05); }
	.abas-secao button:active { background: rgb(from var(--metal) r g b / 0.12); }
	.abas-secao .ativa {
		color: var(--metal-claro);
		box-shadow: inset 0 -2px 0 var(--metal);
	}

	.estante { padding-top: 12px; }

	.linha-busca {
		display: flex;
		align-items: center;
		gap: 4px;
		margin: 0 0 4px;
	}
	.campo-busca {
		position: relative;
		display: flex;
		align-items: center;
		flex: 1;
		min-width: 0;
	}
	.campo-busca .campo {
		padding-left: 48px;
		padding-right: 48px;
	}
	.prefixo {
		position: absolute;
		left: 0;
		display: grid;
		place-items: center;
		width: 48px;
		color: var(--texto-suave);
		pointer-events: none;
	}
	.sufixo {
		display: grid;
		place-items: center;
		width: 48px;
		height: 48px;
		margin-left: -48px;
		border: 0;
		border-radius: 50%;
		background: transparent;
		color: var(--metal);
		cursor: pointer;
	}
	.sufixo:hover { background: rgb(from var(--metal) r g b / 0.05); }
	.sufixo:active { background: rgb(from var(--metal) r g b / 0.16); }

	/* Funil do tema: sempre no metal, com ou sem tema escolhido. */
	.botao-filtro {
		display: grid;
		place-items: center;
		width: 48px;
		height: 48px;
		border: 0;
		border-radius: 50%;
		background: transparent;
		color: var(--metal);
		cursor: pointer;
		flex: none;
	}
	.botao-filtro:hover { background: rgb(from var(--metal) r g b / 0.05); }
	.botao-filtro:active { background: rgb(from var(--metal) r g b / 0.16); }

	/* Folha inferior do tema: surfaceContainer, topo arredondado de 14,
	   elevação 0, alça de deslize; headlineSmall centrado e chips. */
	.folha-temas {
		width: min(720px, 100%);
		max-height: 75dvh;
		margin: auto auto 0;
		padding: 0 16px 24px;
		border: 0;
		border-radius: 14px 14px 0 0;
		background: var(--superficie);
		color: var(--texto);
		box-shadow: none;
		overflow-y: auto;
	}
	.folha-temas::backdrop { background: rgb(0 0 0 / 0.54); }
	.alca {
		width: 32px;
		height: 4px;
		margin: 8px auto 0;
		border-radius: 2px;
		background: rgb(from var(--texto-suave) r g b / 0.4);
	}
	.folha-titulo {
		margin-top: 12px;
		font-size: 19px;
		text-align: center;
	}
	.filete-centrado { margin: 8px auto 16px; }
	.chips {
		display: flex;
		flex-wrap: wrap;
		gap: 8px;
	}

	/* TabernaculoTemaEscolhido: titleSmall e "Ver todos" terciário. */
	.tema-escolhido {
		display: flex;
		align-items: center;
		gap: 8px;
		margin-top: 8px;
	}
	.tema-escolhido p {
		flex: 1;
		margin: 0;
		font-size: 14px;
		font-weight: 600;
		color: var(--texto-suave);
	}

	/* Lista da estante: padding 16/8/16/32, separador de 12. */
	.lista-obras {
		display: grid;
		gap: 12px;
		margin-top: 8px;
	}
	/* Em blocos: grade de capas, duas colunas no celular e mais em tela
	   larga, capa grande no centro e sem o subtítulo. */
	.lista-obras.em-blocos {
		grid-template-columns: repeat(auto-fill, minmax(150px, 1fr));
	}
	.lista-obras.em-blocos .conteudo-obra {
		flex-direction: column;
		align-items: center;
		text-align: center;
		padding: 16px;
	}
	.lista-obras.em-blocos .capa {
		width: 110px;
		height: 146px;
	}
	.lista-obras.em-blocos .subtitulo-obra {
		display: none;
	}
	.lista-obras.em-blocos .textos-obra {
		padding-bottom: 0;
		justify-items: center;
	}
	.lista-obras.em-blocos .textos-obra strong {
		display: -webkit-box;
		-webkit-box-orient: vertical;
		-webkit-line-clamp: 2;
		line-clamp: 2;
		overflow: hidden;
	}
	.lista-obras.em-blocos .compartilhar {
		position: absolute;
		top: 4px;
		right: 4px;
		margin: 0;
	}

	/* TabernaculoCartaoDaObra: Card padding 16, capa 104, vão de 14,
	   titleLarge, bodySmall, sp12, legenda labelMedium e shareNodes no
	   canto, no metal, com a largura reservada. */
	.cartao-obra {
		position: relative;
		display: flex;
		align-items: flex-start;
		border: 1px solid var(--borda);
		border-radius: 14px;
		background: var(--superficie);
	}
	.cartao-obra:hover {
		background-image: linear-gradient(rgb(from var(--metal) r g b / 0.05), rgb(from var(--metal) r g b / 0.05));
		box-shadow: inset 0 0 0 1px rgb(from var(--metal) r g b / 0.65);
	}
	.conteudo-obra {
		display: flex;
		align-items: flex-start;
		gap: 14px;
		flex: 1;
		min-width: 0;
		padding: 16px 0 16px 16px;
		color: var(--texto);
		text-decoration: none;
	}
	.compartilhar {
		display: grid;
		place-items: center;
		width: 48px;
		height: 48px;
		margin: 8px 8px 0 0;
		border: 0;
		border-radius: 50%;
		background: transparent;
		color: var(--metal);
		cursor: pointer;
		flex: none;
	}
	.compartilhar:hover { background: rgb(from var(--metal) r g b / 0.05); }
	.compartilhar:active { background: rgb(from var(--metal) r g b / 0.16); }
	.copiado {
		position: absolute;
		right: 16px;
		bottom: 8px;
		font-size: 12px;
		color: var(--texto-suave);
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
		display: grid;
		flex: 1;
		min-width: 0;
		padding-bottom: 16px;
	}
	.textos-obra strong {
		font-family: 'Cinzel', serif;
		font-size: 18px;
		font-weight: 600;
		line-height: 1.25;
		color: var(--metal);
	}
	.subtitulo-obra {
		margin-top: 4px;
		font-size: 13px;
		line-height: 1.45;
		color: var(--texto-suave);
	}
	.legenda-obra {
		margin-top: 12px;
		font-size: 12px;
		line-height: 1.4;
		color: var(--texto-suave);
	}
	@media (min-width: 720px) {
		.capa { width: 109.2px; height: 145.6px; }
	}

	.sem-resultado {
		margin: 8px 0 0;
		font-size: 15px;
		line-height: 1.5;
	}

	/* Cartão de entrar da aba Meus planos: padding 20, título e texto
	   centrados, botão embaixo. */
	.cartao-entrar {
		margin-top: 16px;
		padding: 20px;
		border: 1px solid var(--borda);
		border-radius: 14px;
		background: var(--superficie);
		text-align: center;
	}
	.cartao-entrar h2 { font-size: 18px; }
	.cartao-entrar p {
		margin: 8px 0 16px;
		font-size: 15px;
		line-height: 1.5;
	}
	.cabeca-planos {
		display: flex;
		align-items: center;
		gap: 8px;
		margin-top: 4px;
	}
	.cabeca-planos h2 {
		flex: 1;
		font-family: 'Montserrat', system-ui, sans-serif;
		font-size: 14px;
		font-weight: 600;
		color: var(--texto-suave);
	}
	.lista-planos {
		display: grid;
		gap: 10px;
		margin-top: 12px;
	}
	.cartao-plano {
		display: grid;
		gap: 4px;
		padding: 16px;
		border: 1px solid var(--borda);
		border-radius: 14px;
		background: var(--superficie);
		color: var(--texto);
		text-decoration: none;
	}
	.cartao-plano strong {
		font-family: 'Cinzel', serif;
		font-size: 18px;
		font-weight: 600;
		color: var(--metal);
	}
	.cartao-plano span {
		font-size: 12px;
		color: var(--texto-suave);
	}
	.sem-planos {
		margin: 12px 0 0;
		font-size: 15px;
		line-height: 1.5;
		color: var(--texto-suave);
	}
</style>
