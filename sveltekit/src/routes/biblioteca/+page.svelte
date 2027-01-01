<script lang="ts">
	import { base } from '#lib/base.ts';
	import { catalogo, catalogoExtras, normalizar } from '#lib/dados.ts';
	import { abrirFolhaDeEntrar } from '#lib/entrar.ts';
	import { observarRecursosDoApp } from '#lib/recursos.ts';
	import {
		compartilharPlano,
		excluirPlanoCompartilhado,
		observarUsuario,
		sairDoPlanoCompartilhado
	} from '#lib/conta.ts';
	import {
		copiaPlanosLocal,
		salvarPlanos,
		type CopiaPlanos,
		type PlanoDoUsuario
	} from '#lib/estado.ts';
	import { planoEstaConcluido, removerPlanoDaCopia, sincronizarConclusao } from '#lib/planos.ts';
	import CartaoDePlano from '../plano/CartaoDePlano.svelte';
	import { posicaoDe, quantosLidos } from './leitura.ts';
	import Barra from '#lib/Barra.svelte';
	import Icone from '#lib/Icone.svelte';
	import Capa from '#lib/Capa.svelte';
	import NumeroQueConta from '#lib/NumeroQueConta.svelte';
	import ProgressoFino from '#lib/ProgressoFino.svelte';
	import { troca } from '#lib/movimento.ts';

	let busca = $state('');
	// A seção fica na sessão: abrir uma obra em Sermões e voltar cai
	// em Sermões, não em Livros, como a aba guardada do Flutter.
	type Secao = 'livros' | 'revistas' | 'sermoes' | 'planos';
	let secao = $state<Secao>('livros');
	function escolherSecao(nova: Secao) {
		secao = nova;
		try {
			sessionStorage.setItem('tabernaculo:biblioteca-secao', nova);
		} catch {
			// Sem sessão guardada, a seção vale só nesta montagem.
		}
	}
	let tema = $state('todos');
	let logado = $state(false);
	let ehDono = $state(false);
	// A guarda da seção espera conta e recursos: restaurada em
	// Revista, ela cairia em Livros antes de o dono ser conhecido.
	let usuarioConhecido = $state(false);
	let recursosConhecidos = $state(false);
	let extrasLigados = $state(false);
	// Interruptores da Biblioteca (Recursos do Flutter): desligada some
	// com abas e busca; sem a dividida é a estante única de sempre.
	let bibliotecaAtiva = $state(true);
	let divididaLigada = $state(true);
	// Progresso dos cartões, só com conta: lidos e se já começou.
	let progresso = $state<Record<string, { lidos: number; comecou: boolean }>>({});
	function lerProgresso() {
		const mapa: Record<string, { lidos: number; comecou: boolean }> = {};
		for (const obra of [...catalogo, ...catalogoExtras]) {
			mapa[obra.slug] = { lidos: quantosLidos(obra.slug), comecou: posicaoDe(obra.slug) > 0 };
		}
		progresso = mapa;
	}
	let planos = $state<PlanoDoUsuario[]>([]);
	// Meus planos da Biblioteca (aba_dos_meus_planos.dart com origem
	// biblioteca): cartão completo, concluídos fora, interruptor próprio.
	let copiaPlanos = $state<CopiaPlanos>({
		planos: [],
		planos_lidos: {},
		planos_concluidos: {},
		planos_recomecados: {}
	});
	let uidPlanos = $state('');
	let planoPersonalizadoAtivo = $state(true);
	let avisoPlanos = $state('');
	const planosVisiveis = $derived(
		planos.filter((plano) => !planoEstaConcluido(plano, copiaPlanos.planos_lidos[plano.id]))
	);
	function carregarPlanos() {
		// Cópia local: carregarPlanos roda dentro do $effect da
		// montagem, e ler copiaPlanos logo depois de gravá-lo fazia o
		// efeito se disparar sem parar, objeto novo a cada volta, até
		// effect_update_depth_exceeded. Trabalhar na cópia local e só
		// gravá-la pronta quebra o ciclo, como no Ajustes.
		const copia = copiaPlanosLocal();
		let mudou = false;
		for (const plano of copia.planos) {
			if (sincronizarConclusao(copia, plano)) mudou = true;
		}
		if (mudou) salvarPlanos(copia);
		copiaPlanos = copia;
		planos = copia.planos.filter((plano) => plano.origem === 'biblioteca');
	}
	async function compartilharPlanoDaBiblioteca(plano: PlanoDoUsuario) {
		if (!uidPlanos) return;
		avisoPlanos = '';
		try {
			if (!plano.compartilhado) {
				await compartilharPlano(uidPlanos, plano);
				copiaPlanos = {
					...copiaPlanos,
					planos: copiaPlanos.planos.map((p) =>
						p.id === plano.id
							? {
									...p,
									compartilhado: true,
									criadoPor: uidPlanos,
									participantes: p.participantes?.length
										? p.participantes
										: [{ uid: uidPlanos, lidos: copiaPlanos.planos_lidos[p.id] ?? [] }]
								}
							: p
					)
				};
				salvarPlanos(copiaPlanos);
				carregarPlanos();
			}
			const link = `${location.origin}${base}/plano/${encodeURIComponent(plano.id)}`;
			const texto = `Venha ler comigo o plano ${plano.titulo} no Tabernáculo\n${link}`;
			if (navigator.share) {
				await navigator.share({ text: texto });
				return;
			}
			await navigator.clipboard.writeText(texto);
			avisoPlanos = 'Link do plano copiado';
		} catch (erro) {
			if (erro instanceof Error && erro.name === 'AbortError') return;
			avisoPlanos = 'Não foi possível compartilhar';
		}
	}
	// Excluir/sair: a nuvem vem antes do espelho local, como no Flutter.
	async function removerPlanoDaBiblioteca(plano: PlanoDoUsuario, modo: 'excluir' | 'sair') {
		if (plano.compartilhado) {
			try {
				if (modo === 'sair') await sairDoPlanoCompartilhado(plano.id);
				else await excluirPlanoCompartilhado(plano.id);
			} catch {
				avisoPlanos =
					modo === 'sair'
						? 'Não foi possível sair agora. Verifique a conexão e tente de novo.'
						: 'Não foi possível excluir agora. Verifique a conexão e tente de novo.';
				return;
			}
		}
		const proxima = { ...copiaPlanos, planos: [...copiaPlanos.planos] };
		removerPlanoDaCopia(proxima, plano.id);
		salvarPlanos(proxima);
		carregarPlanos();
	}
	let folhaTemas = $state<HTMLDialogElement | null>(null);
	// Lista vertical ou blocos: uma escolha só, guardada no aparelho,
	// valendo em Livros, Revista e Sermões.
	let emBlocos = $state(false);
	$effect(() => {
		emBlocos = localStorage.getItem('tabernaculo:biblioteca-em-blocos') === '1';
		try {
			const guardada = sessionStorage.getItem('tabernaculo:biblioteca-secao');
			if (
				guardada === 'livros' ||
				guardada === 'revistas' ||
				guardada === 'sermoes' ||
				guardada === 'planos'
			) {
				secao = guardada;
			}
		} catch {
			// Sem sessão guardada, abre em Livros.
		}
	});
	function alternarBlocos() {
		emBlocos = !emBlocos;
		localStorage.setItem('tabernaculo:biblioteca-em-blocos', emBlocos ? '1' : '0');
	}
	let copiado = $state('');

	$effect(() => {
		let cancelar: (() => void) | undefined;
		observarUsuario((u) => {
			usuarioConhecido = true;
			logado = u !== null;
			uidPlanos = u?.uid ?? '';
			ehDono = u?.email?.trim().toLowerCase() === 'felipe.anegrini@gmail.com';
		}).then((fn) => (cancelar = fn));
		// Só planos da Biblioteca: plano da Bíblia nunca aparece aqui,
		// como no Flutter (origem do plano separa as duas áreas).
		carregarPlanos();
		lerProgresso();
		const aoMudar = () => lerProgresso();
		window.addEventListener('tabernaculo:estado-pessoal', aoMudar);
		window.addEventListener('tabernaculo:sincronia-terminou', aoMudar);
		return () => {
			cancelar?.();
			window.removeEventListener('tabernaculo:estado-pessoal', aoMudar);
			window.removeEventListener('tabernaculo:sincronia-terminou', aoMudar);
		};
	});
	$effect(() =>
		observarRecursosDoApp((recursos) => {
			recursosConhecidos = true;
			extrasLigados = recursos.recursosExtrasAtivo === true;
			bibliotecaAtiva = recursos.bibliotecaAtiva !== false;
			planoPersonalizadoAtivo = recursos.planoPersonalizadoAtivo !== false;
			divididaLigada = recursos.bibliotecaDivididaAtivo !== false;
		})
	);
	// Recursos extras e dividida como no Flutter: o interruptor ou a
	// conta do dono. A revista e os púlpitos só na dividida com extras.
	const extras = $derived(extrasLigados || ehDono);
	const dividida = $derived(divididaLigada || ehDono);
	$effect(() => {
		if (!usuarioConhecido || !recursosConhecidos) return;
		if ((!extras || !dividida) && secao === 'revistas') escolherSecao('livros');
		if (!dividida && secao === 'sermoes') escolherSecao('livros');
		// Tema que a folha de agora não oferece (Sermões ao dividir) sai.
		if (tema !== 'todos' && !temas.includes(tema)) tema = 'todos';
	});

	// Ordem fixa da folha (TemaDaBiblioteca), sem Sermões: com a Biblioteca
	// dividida, as obras desse tema moram todas na seção Sermões.
	const ordemDosTemas = [
		'Sermões',
		'Pregação e ministério',
		'Vida cristã',
		'Salvação',
		'Biografia e história',
		'Estudo bíblico',
		'Puritanos'
	];
	// Com a dividida, a folha é só da seção Livros e o tema Sermões fica
	// de fora; na estante única ele entra, como no Flutter.
	const temas = $derived(
		ordemDosTemas.filter((nome) =>
			catalogo.some(
				(obra) => obra.tema === nome && (!dividida || obra.secao === 'livros')
			)
		)
	);
	// O funil é da seção Livros (ou da estante única): nas outras seções
	// ele não aparece nem filtra, mesmo com tema escolhido em Livros.
	const comFunil = $derived(!dividida || secao === 'livros');

	const estante = $derived(
		dividida && extras ? [...catalogo, ...catalogoExtras] : catalogo
	);
	const doTema = $derived(
		estante.filter(
			(obra) =>
				(!dividida || obra.secao === secao) &&
				(!comFunil || tema === 'todos' || obra.tema === tema)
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
	{#if bibliotecaAtiva}
		<a class="acao-barra" href="{base}/busca?aba=biblioteca&voltar=/biblioteca" aria-label="Buscar" title="Buscar">
			<Icone nome="magnifyingGlass" tamanho={24} />
		</a>
	{/if}
	{#if logado}
		<a class="acao-barra" href="{base}/notas?aba=biblioteca" aria-label="Favoritos e notas" title="Favoritos e notas">
			<Icone nome="bookmark" tamanho={24} />
		</a>
	{/if}
</Barra>
{#if bibliotecaAtiva}
	<nav class="abas-secao" aria-label="Seções da Biblioteca">
		<button type="button" class={{ ativa: secao === 'livros' }} aria-pressed={secao === 'livros'} onclick={() => escolherSecao('livros')}>Livros</button>
		{#if dividida && extras}
			<button type="button" class={{ ativa: secao === 'revistas' }} aria-pressed={secao === 'revistas'} onclick={() => escolherSecao('revistas')}>Revista</button>
		{/if}
		{#if dividida}
			<button type="button" class={{ ativa: secao === 'sermoes' }} aria-pressed={secao === 'sermoes'} onclick={() => escolherSecao('sermoes')}>Sermões</button>
		{/if}
		<button type="button" class={{ ativa: secao === 'planos' }} aria-pressed={secao === 'planos'} onclick={() => escolherSecao('planos')}>Meus planos</button>
	</nav>
{/if}

{#if !bibliotecaAtiva}
	<div class="pagina">
		<section class="biblioteca-desativada">
			<span class="desativada-icone"><Icone nome="bookBookmark" tamanho={44} /></span>
			<h2>Biblioteca desativada</h2>
			<p>A Biblioteca está desativada temporariamente</p>
		</section>
	</div>
{:else if secao === 'planos'}
	<!-- TabernaculoAbaDosMeusPlanos: sem conta, o cartão de entrar ocupa o
	     lugar da lista; com conta, os planos e o caminho para criar. -->
	<div class="pagina estante">
		{#if !planoPersonalizadoAtivo}
			<div class="cartao-entrar">
				<h2>Planos indisponíveis</h2>
				<p>
					Os planos de leitura personalizados estão desligados no momento. Tente de novo mais
					tarde.
				</p>
			</div>
		{:else if !logado}
			<div class="cartao-entrar">
				<h2>Entre para ver seus planos</h2>
				<p>Os planos de leitura ficam guardados na sua conta. Entre para criar os seus.</p>
				<button class="botao botao-primario" type="button" onclick={() => abrirFolhaDeEntrar()}>
					Entrar
				</button>
			</div>
		{:else}
			<div class="cabeca-planos">
				<h2>Seus planos</h2>
				<a class="botao botao-primario" href="{base}/plano/novo?origem=biblioteca">
					<Icone nome="plus" tamanho={16} />
					Criar plano
				</a>
			</div>
			{#if avisoPlanos}<p class="sem-planos" role="status">{avisoPlanos}</p>{/if}
			{#if planosVisiveis.length}
				<div class="lista-planos">
					{#each planosVisiveis as plano (plano.id)}
						<CartaoDePlano
							{plano}
							lidos={(copiaPlanos.planos_lidos[plano.id] ?? []).length}
							uid={uidPlanos}
							aoCompartilhar={compartilharPlanoDaBiblioteca}
							aoRemover={removerPlanoDaBiblioteca}
						/>
					{/each}
				</div>
			{:else}
				<!-- Sem plano fixo aqui: vazia pode ser quem nunca criou, ou
				     todos concluídos no perfil. -->
				<p class="sem-planos">
					{planos.length === 0
						? 'Nenhum plano ainda: toque em Criar plano para escolher os livros'
						: 'Os planos concluídos ficam no seu perfil'}
				</p>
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
					placeholder={dividida && secao === 'sermoes' ? 'Buscar sermão' : dividida && secao === 'revistas' ? 'Buscar revista' : 'Buscar livro'}
					aria-label={dividida && secao === 'sermoes' ? 'Buscar sermão' : dividida && secao === 'revistas' ? 'Buscar revista' : 'Buscar livro'}
					autocomplete="off"
					bind:value={busca}
				/>
				{#if busca}
					<button class="sufixo" type="button" in:troca={{ x: 8, y: 0 }} aria-label="Limpar busca" title="Limpar busca" onclick={() => (busca = '')}>
						<Icone nome="xmark" tamanho={24} />
					</button>
				{/if}
			</div>

			{#if comFunil}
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

		{#if comFunil && tema !== 'todos'}
			<div class="tema-escolhido">
				<p aria-live="polite">{tema}, {doTema.length} {doTema.length === 1 ? 'livro' : 'livros'}</p>
				<button class="botao-quieto" type="button" onclick={() => (tema = 'todos')}>Ver todos</button>
			</div>
		{/if}

		{#if obras.length}
			{#key secao}
			<div class={{ "lista-obras": true, "em-blocos": emBlocos }} in:troca>
				{#each obras as obra (obra.slug)}
					<article class="cartao-obra">
						<a class="conteudo-obra" href="{base}/biblioteca/{obra.slug}">
							{#if obra.capa}
								<Capa classe="capa" src="{base}{obra.capa}" slug={obra.slug} carregamento="lazy" />
							{:else}
								<span class="capa capa-tipografica">{obra.titulo}</span>
							{/if}
							<span class="textos-obra">
								<strong>{obra.titulo}</strong>
								<span class="subtitulo-obra">{obra.subtitulo}</span>
								{#if logado && (progresso[obra.slug]?.lidos ?? 0) > 0}
									<ProgressoFino fracao={obra.capitulos ? progresso[obra.slug].lidos / obra.capitulos : 0} rotulo="{progresso[obra.slug].lidos} de {obra.capitulos} capítulos lidos" />
									<span class="legenda-obra legenda-progresso"><NumeroQueConta valor={progresso[obra.slug].lidos} formato={(n) => `${n} de ${obra.capitulos} capítulos lidos`} /></span>
								{:else if logado && progresso[obra.slug]?.comecou}
									<span class="legenda-obra">Leitura começada</span>
								{:else}
									<span class="legenda-obra">{obra.capitulos} capítulos</span>
								{/if}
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
			{/key}
		{:else if busca}
			<p class="sem-resultado" aria-live="polite">
				Nenhum livro com "{busca.trim()}"{#if comFunil && tema !== 'todos'} em {tema}{/if}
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
		top: calc(56px + env(safe-area-inset-top));
		transition: transform 0.25s ease;
		z-index: 9;
		display: flex;
		justify-content: center;
		overflow-x: auto;
		background: var(--fundo);
		border-bottom: 1px solid var(--divisor);
	}
	.abas-secao button {
		transition: background-color 140ms cubic-bezier(0.33, 1, 0.68, 1), color 140ms cubic-bezier(0.33, 1, 0.68, 1);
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
		margin-top: 12px;
	}
	.tema-escolhido p {
		flex: 1;
		margin: 0;
		font-size: 14px;
		font-weight: 600;
		color: var(--texto-suave);
	}

	/* Lista da estante: separador de 12, e o mesmo respiro entre a
	   busca e o primeiro cartão. A margem de cima precisa ser os
	   12 inteiros: ela colapsa com a de baixo da linha da busca,
	   vale a maior, não a soma. */
	.lista-obras {
		display: grid;
		gap: 12px;
		margin-top: 12px;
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
		/* Faixa de cima reservada ao compartilhar: o botão de 48
		   no canto encostava na capa centrada, sobretudo em
		   cartão estreito. Com 52 de respiro, o ícone termina
		   12px antes da capa e o toque não invade o livro. */
		padding: 52px 16px 16px;
	}
	.lista-obras.em-blocos :global(.capa) {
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
	/* Título da obra inteiro, quebrando em quantas linhas precisar:
	   reticências só quando não tiver jeito. */
	.lista-obras.em-blocos .textos-obra strong {
		overflow-wrap: break-word;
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
	:global(.capa) {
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
		:global(.capa) { width: 109.2px; height: 145.6px; }
	}

	/* TabernaculoAvisoVazio da Biblioteca desativada. */
	.biblioteca-desativada {
		display: grid;
		justify-items: center;
		align-content: center;
		min-height: calc(100dvh - 56px - 80px - 16px);
		padding: 32px;
		text-align: center;
	}
	.desativada-icone {
		display: grid;
		place-items: center;
		color: var(--traco);
	}
	.biblioteca-desativada h2 {
		margin-top: 16px;
		font-size: 19px;
		font-weight: 600;
		line-height: 1.25;
	}
	.biblioteca-desativada p {
		margin: 8px 0 0;
		font-size: 13px;
		line-height: 1.45;
		color: var(--texto-suave);
	}
	/* TabernaculoProgressoFino do cartão: trilho fino no metal. */
	.legenda-progresso { margin-top: 6px; }

	.sem-resultado {
		margin: 12px 0 0;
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
	/* Mesmo respiro da cabeça da seção ao primeiro plano e entre
	   os planos: 10, como o separador da lista. */
	.lista-planos {
		display: grid;
		gap: 10px;
		margin-top: 10px;
	}
	.sem-planos {
		margin: 10px 0 0;
		font-size: 15px;
		line-height: 1.5;
		color: var(--texto-suave);
	}
	@media (prefers-reduced-motion: reduce) {
		.abas-secao { transition: none; }
	}
</style>
