<script lang="ts">
	import Barra from '#lib/Barra.svelte';
	import Capa from '#lib/Capa.svelte';
	import Celebracao from '#lib/Celebracao.svelte';
	import NumeroQueConta from '#lib/NumeroQueConta.svelte';
	import ProgressoFino from '#lib/ProgressoFino.svelte';
	import { troca } from '#lib/movimento.ts';
	import Icone from '#lib/Icone.svelte';
	import { base } from '#lib/base.ts';
	import { canon, normalizar } from '#lib/dados.ts';
	import { agendarSincronizacao, observarUsuario } from '#lib/conta.ts';
	import { observarRecursosDoApp } from '#lib/recursos.ts';
	import { concluirLeitura, lidosDe, posicaoDe } from '../leitura.ts';
	import type { PageData } from './$types';

	let { data }: { data: PageData } = $props();

	// Conta e interruptores: o progresso só existe com conta, e a obra em
	// inglês (revista e púlpitos) só abre nos recursos extras ou para o
	// dono, como na TelaDoLivro do Flutter. O prerender é estático, então
	// o portão é no cliente: sem ele, a rota direta diz não encontrado.
	let logado = $state(false);
	let ehDono = $state(false);
	let contaConhecida = $state(false);
	let extrasLigados = $state(false);
	let ouvirAtivo = $state(true);
	let gracaPassou = $state(false);
	const extras = $derived(extrasLigados || ehDono);
	const barrada = $derived(data.obra.ingles === true && !extras);
	$effect(() => {
		const relogio = setTimeout(() => (gracaPassou = true), 1500);
		let cancelar: (() => void) | undefined;
		observarUsuario((u) => {
			logado = u !== null;
			ehDono = u?.email?.trim().toLowerCase() === 'felipe.anegrini@gmail.com';
			contaConhecida = true;
			lerLeitura();
		}).then((fn) => (cancelar = fn));
		const pararRecursos = observarRecursosDoApp((recursos) => {
			extrasLigados = recursos.recursosExtrasAtivo === true;
			ouvirAtivo = recursos.ouvirTextosAtivo !== false;
		});
		lerLeitura();
		const aoMudar = () => lerLeitura();
		window.addEventListener('tabernaculo:estado-pessoal', aoMudar);
		window.addEventListener('tabernaculo:sincronia-terminou', aoMudar);
		return () => {
			clearTimeout(relogio);
			cancelar?.();
			pararRecursos();
			window.removeEventListener('tabernaculo:estado-pessoal', aoMudar);
			window.removeEventListener('tabernaculo:sincronia-terminou', aoMudar);
		};
	});

	// Posição e lidos da conta neste aparelho: continuar vale inclusive
	// do capítulo 1, e sem conta o sumário abre sempre no começo.
	let posicao = $state(0);
	let lidos = $state<Set<number>>(new Set());
	function lerLeitura() {
		posicao = posicaoDe(data.obra.slug);
		lidos = lidosDe(data.obra.slug);
	}
	const continuar = $derived(logado && posicao >= 1 && posicao <= data.capitulos.length ? posicao : 0);
	const quantosLidos = $derived(logado ? lidos.size : 0);
	const emLeitura = $derived(logado && (continuar > 0 || quantosLidos > 0));
	let aviso = $state('');

	// Confirmação única para terminar a leitura e apagar o áudio.
	let confirmacao = $state<{
		titulo: string;
		texto: string;
		rotulo: string;
		acao: () => void;
	} | null>(null);
	let folhaConfirmacao = $state<HTMLDialogElement | null>(null);
	function pedirConfirmacao(titulo: string, texto: string, rotulo: string, acao: () => void) {
		confirmacao = { titulo, texto, rotulo, acao };
		folhaConfirmacao?.showModal();
	}
	function confirmar() {
		const atual = confirmacao;
		confirmacao = null;
		folhaConfirmacao?.close();
		atual?.acao();
	}

	function terminarLeitura() {
		pedirConfirmacao(
			'Terminar a leitura?',
			`${data.obra.titulo} será dado como lido e a leitura recomeça do primeiro capítulo. Seus favoritos e notas continuam guardados.`,
			'Terminar',
			() => {
				concluirLeitura(data.obra.slug);
				lerLeitura();
				agendarSincronizacao();
				aviso = `Você terminou ${data.obra.titulo}. Ao abrir o livro de novo, a leitura recomeça do primeiro capítulo.`;
			}
		);
	}

	async function compartilhar() {
		const link = `${location.origin}${base}/biblioteca/${data.obra.slug}`;
		const texto = `Venha ler ${data.obra.titulo} na Biblioteca do Tabernáculo\n${link}`;
		try {
			if (navigator.share) await navigator.share({ text: texto });
			else {
				await navigator.clipboard.writeText(texto);
				aviso = 'Link copiado';
			}
		} catch (erro) {
			if (erro instanceof Error && erro.name === 'AbortError') return;
			try {
				await navigator.clipboard.writeText(texto);
				aviso = 'Link copiado';
			} catch {
				// Sem folha nem área de transferência, o sumário continua.
			}
		}
	}

	// Busca e filtros do sumário: revista busca por título; púlpitos por
	// nome ou número. Tema, ano e livro da Bíblia combinam, e a contagem
	// de cada folha já conta o recorte dos outros filtros, como no
	// Flutter (revista.dart e sermoes.dart).
	type Capitulo = PageData['capitulos'][number];
	let busca = $state('');
	let temaEscolhido = $state<string | null>(null);
	let anoEscolhido = $state<number | null>(null);
	let livroFiltrado = $state<string | null>(null);
	let folhaLivros = $state<HTMLDialogElement | null>(null);
	let folhaTemas = $state<HTMLDialogElement | null>(null);
	let folhaAnos = $state<HTMLDialogElement | null>(null);
	const comBuscaEFiltros = $derived(data.ehRevista || data.comMetadados);
	const filtrando = $derived(
		busca.trim() !== '' || temaEscolhido !== null || anoEscolhido !== null || livroFiltrado !== null
	);

	function passa(
		capitulo: Capitulo,
		sem: 'tema' | 'ano' | 'livro' | null = null
	): boolean {
		if (sem !== 'tema' && temaEscolhido !== null && capitulo.tema !== temaEscolhido) return false;
		if (sem !== 'ano' && anoEscolhido !== null && capitulo.ano !== anoEscolhido) return false;
		if (sem !== 'livro' && livroFiltrado !== null && capitulo.livro !== livroFiltrado) return false;
		const alvo = normalizar(busca.trim());
		if (!alvo) return true;
		if (normalizar(capitulo.titulo).includes(alvo)) return true;
		// Só dígitos também procura pelo número do sermão: "35" acha o 35
		// e os 350 a 359 enquanto se digita.
		return (
			capitulo.numeroDoSermao !== null &&
			/^\d+$/.test(alvo) &&
			String(capitulo.numeroDoSermao).startsWith(alvo)
		);
	}
	const capitulosVisiveis = $derived(data.capitulos.filter((c) => passa(c)));
	// Lista longa (3.225 sermões) entra aos poucos, como a virtualizada
	// do Flutter: montar tudo de uma vez trava a rolagem.
	let mostrarAte = $state(400);
	$effect(() => {
		void busca;
		void temaEscolhido;
		void anoEscolhido;
		void livroFiltrado;
		mostrarAte = 400;
	});
	const capitulosNaTela = $derived(capitulosVisiveis.slice(0, mostrarAte));

	function contagem(sem: 'tema' | 'ano' | 'livro', chave: (c: Capitulo) => string | number | null) {
		const mapa = new Map<string | number, number>();
		for (const capitulo of data.capitulos) {
			const valor = chave(capitulo);
			if (valor === null || valor === '') continue;
			if (!passa(capitulo, sem)) continue;
			mapa.set(valor, (mapa.get(valor) ?? 0) + 1);
		}
		return mapa;
	}
	const contagemPorLivro = $derived(contagem('livro', (c) => c.livro));
	const contagemPorTema = $derived(contagem('tema', (c) => c.tema));
	const contagemPorAno = $derived(contagem('ano', (c) => c.ano));
	const temas = $derived(
		[...new Set(data.capitulos.map((c) => c.tema).filter((t): t is string => !!t))].sort(
			(a, b) => normalizar(a).localeCompare(normalizar(b))
		)
	);
	// Na revista o intervalo é o da publicação inteira, 1865 a 1892, com
	// ano sem texto apagado; nos púlpitos, os anos já traduzidos.
	const anos = $derived(
		data.ehRevista
			? Array.from({ length: 1892 - 1865 + 1 }, (_, i) => 1865 + i)
			: [...new Set(data.capitulos.map((c) => c.ano).filter((a): a is number => a !== null))].sort(
					(a, b) => a - b
				)
	);
	const nomeFiltrado = $derived(canon.find((l) => l.slug === livroFiltrado)?.nome);
	function limparFiltros() {
		busca = '';
		temaEscolhido = null;
		anoEscolhido = null;
		livroFiltrado = null;
	}
	function detalhe(capitulo: Capitulo): string | null {
		const partes = [
			...(data.comMetadados && capitulo.numeroDoSermao !== null
				? [`Sermão ${capitulo.numeroDoSermao}`]
				: []),
			...(capitulo.ano !== null ? [String(capitulo.ano)] : []),
			...(capitulo.tema ? [capitulo.tema] : [])
		];
		return comBuscaEFiltros && partes.length ? partes.join(' · ') : null;
	}

	// Baixar o áudio da obra no navegador (Cache Storage, o mesmo do
	// player): só aparece se o áudio existe, com baixar, continuar,
	// parar, pronto e apagar, e estimativa pela amostra do primeiro
	// capítulo. Sem base de áudio ou sem Cache Storage, some.
	const audioBase = (import.meta.env.VITE_AUDIO_BASE_URL as string | undefined)?.replace(/\/$/, '');
	const pastaAudio = $derived(
		`biblioteca/${data.obra.pasta ?? data.obra.secao}/${data.obra.slug}`
	);
	let audioExiste = $state<boolean | null>(null);
	let baixados = $state(0);
	let baixando = $state(false);
	let bytesPorArquivo = $state<number | null>(null);
	let erroBaixar = $state('');
	let pararBaixar: AbortController | null = null;
	const totalAudio = $derived(data.capitulos.length);
	const pronto = $derived(totalAudio > 0 && baixados >= totalAudio);
	const estimativa = $derived.by(() => {
		if (bytesPorArquivo === null || totalAudio - baixados <= 0) return null;
		const mb = (bytesPorArquivo * (totalAudio - baixados)) / (1024 * 1024);
		return `~${mb.toFixed(1).replace('.', ',')} MB`;
	});
	const urlAudio = (numero: number) => `${audioBase}/${pastaAudio}/${numero}.mp3`;

	async function contarBaixados() {
		if (!audioBase || !('caches' in window)) return;
		try {
			const cache = await caches.open('tabernaculo-audios');
			const chaves = await cache.keys();
			const prefixo = `${audioBase}/${pastaAudio}/`;
			baixados = chaves.filter((r) => r.url.startsWith(prefixo)).length;
		} catch {
			// Sem cache legível, o botão volta ao estado de baixar.
		}
	}
	$effect(() => {
		if (!audioBase || !('caches' in window) || barrada) return;
		void contarBaixados();
		// Um HEAD no primeiro capítulo responde pela obra: os livros
		// ganham áudio inteiros.
		fetch(urlAudio(1), { method: 'HEAD' })
			.then((resposta) => {
				audioExiste = resposta.ok;
				const tamanho = Number(resposta.headers.get('content-length'));
				if (resposta.ok && tamanho > 0) bytesPorArquivo = tamanho;
			})
			.catch(() => (audioExiste = false));
	});
	async function baixarObra() {
		if (!audioBase || baixando) return;
		baixando = true;
		erroBaixar = '';
		pararBaixar = new AbortController();
		try {
			const cache = await caches.open('tabernaculo-audios');
			for (let numero = 1; numero <= totalAudio; numero++) {
				if (pararBaixar.signal.aborted) break;
				const url = urlAudio(numero);
				if (await cache.match(url)) continue;
				const resposta = await fetch(url, { signal: pararBaixar.signal });
				if (!resposta.ok) throw new Error(String(resposta.status));
				const tamanho = Number(resposta.headers.get('content-length'));
				if (tamanho > 0) bytesPorArquivo = tamanho;
				await cache.put(url, resposta);
				baixados++;
			}
		} catch (erro) {
			if (!(erro instanceof Error && erro.name === 'AbortError')) {
				erroBaixar = 'Não foi possível baixar todo o áudio. Tente de novo';
			}
		} finally {
			baixando = false;
			pararBaixar = null;
			void contarBaixados();
		}
	}
	function apagarAudio() {
		pedirConfirmacao(
			`Apagar o áudio de ${data.obra.titulo}?`,
			'O áudio sai do aparelho e volta a tocar só com internet. Dá para baixar de novo depois.',
			'Apagar',
			() => {
				void (async () => {
					const cache = await caches.open('tabernaculo-audios');
					const prefixo = `${audioBase}/${pastaAudio}/`;
					for (const pedido of await cache.keys()) {
						if (pedido.url.startsWith(prefixo)) await cache.delete(pedido);
					}
					baixados = 0;
				})();
			}
		);
	}
</script>

<svelte:head>
	<title>{barrada ? 'Biblioteca' : data.obra.titulo} | Biblioteca do Tabernáculo</title>
	{#if !barrada}
		<meta name="description" content={data.obra.subtitulo} />
		<meta property="og:title" content="{data.obra.titulo} | Tabernáculo" />
		<meta property="og:description" content={data.obra.subtitulo} />
		{#if data.obra.capa}<meta property="og:image" content="{base}{data.obra.capa}" />{/if}
	{/if}
</svelte:head>

<!-- AppBar da TelaDoLivro: título da obra, favoritos/notas e ajustes. -->
<Barra titulo={barrada ? 'Biblioteca' : data.obra.titulo} voltar="/biblioteca">
	{#if logado}
		<a class="acao-barra" href="{base}/notas?aba=biblioteca" aria-label="Favoritos e notas" title="Favoritos e notas">
			<Icone nome="bookmark" tamanho={24} />
		</a>
	{/if}
</Barra>

{#if barrada}
	<div class="pagina">
		{#if contaConhecida && gracaPassou}
			<section class="aviso-vazio">
				<span class="vazio-icone"><Icone nome="bookBookmark" tamanho={44} /></span>
				<h2>Livro não encontrado</h2>
				<p>Este livro não está na biblioteca</p>
			</section>
		{:else}
			<p class="carregando" aria-live="polite">Carregando…</p>
		{/if}
	</div>
{:else}
	<!-- TabernaculoSumarioDoLivro: cartão da obra, sp16, ação primária,
	     terminar e baixar terciários, sp20 e linhas de capítulo. -->
	<div class="pagina sumario">
		<div class="cartao-obra">
			{#if data.obra.capa}
				<Capa classe="capa" src="{base}{data.obra.capa}" slug={data.obra.slug} />
			{:else}
				<span class="capa capa-tipografica">{data.obra.titulo}</span>
			{/if}
			<div class="textos-obra">
				<h1>{data.obra.titulo}</h1>
				<p class="subtitulo-obra">{data.obra.subtitulo}</p>
				{#if quantosLidos > 0}
					<Celebracao disparo={quantosLidos}>
						<ProgressoFino fracao={data.capitulos.length ? quantosLidos / data.capitulos.length : 0} rotulo="{quantosLidos} de {data.capitulos.length} capítulos lidos" />
					</Celebracao>
					<p class="legenda-obra legenda-progresso"><NumeroQueConta valor={quantosLidos} formato={(n) => `${n} de ${data.capitulos.length} capítulos lidos`} /></p>
				{:else if emLeitura}
					<p class="legenda-obra">Leitura começada</p>
				{:else}
					<p class="legenda-obra">{data.capitulos.length} capítulos</p>
				{/if}
			</div>
			<button
				class="compartilhar"
				type="button"
				aria-label="Compartilhar {data.obra.titulo}"
				title="Compartilhar {data.obra.titulo}"
				onclick={compartilhar}
			>
				<Icone nome="shareNodes" tamanho={24} />
			</button>
		</div>

		<div class="acoes">
			<a class="botao botao-primario" href="{base}/biblioteca/{data.obra.slug}/{continuar || 1}">
				<Icone nome="bookOpenReader" tamanho={16} />
				{continuar ? 'Continuar de onde parei' : 'Começar a ler'}
			</a>
			{#if emLeitura}
				<button class="botao-quieto" type="button" onclick={terminarLeitura}>
					<Icone nome="flagCheckered" tamanho={16} />
					Terminar a leitura
				</button>
			{/if}
		</div>
		{#if aviso}<p class="aviso" aria-live="polite">{aviso}</p>{/if}

		{#if audioBase && ouvirAtivo && (audioExiste === true || baixados > 0 || baixando)}
			<div class="baixar">
				{#if baixando}
					<div class="baixando-linha">
						<div class="baixando-texto">
							<p>Baixando o áudio</p>
							<ProgressoFino fracao={totalAudio ? baixados / totalAudio : 0} rotulo="Baixando o áudio de {data.obra.titulo}" />
						</div>
						<button class="botao-quieto" type="button" onclick={() => pararBaixar?.abort()}>Parar</button>
					</div>
				{:else if pronto}
					<div class="baixando-linha">
						<span class="pronto-icone"><Icone nome="circleCheck" tamanho={16} /></span>
						<p class="baixando-texto">Áudio neste navegador, toca sem internet</p>
						<button class="botao-quieto" type="button" onclick={apagarAudio}>Apagar</button>
					</div>
				{:else}
					<button class="botao-quieto" type="button" disabled={audioExiste !== true} title={audioExiste === false ? 'Esta obra ainda não tem áudio para baixar' : 'Conferindo o áudio, aguarde'} onclick={baixarObra}>
						<Icone nome="download" tamanho={16} />
						{baixados > 0 ? `Continuar o download (${baixados} de ${totalAudio})` : 'Baixar o áudio'}{estimativa ? ` · ${estimativa}` : ''}
					</button>
				{/if}
				{#if erroBaixar}<p class="erro-baixar" aria-live="polite">{erroBaixar}</p>{/if}
			</div>
		{/if}

		{#if data.obra.slug === 'autobiografia'}
			<a class="cartao-linha-do-tempo" href="{base}/linha-do-tempo">
				<span class="linha-icone"><Icone nome="timeline" tamanho={24} /></span>
				<span class="linha-textos">
					<strong>Linha do tempo</strong>
					<span>Spurgeon, de 1834 a 1892</span>
				</span>
				<Icone nome="chevronRight" tamanho={14} />
			</a>
		{/if}

		{#if comBuscaEFiltros}
			<div class="busca-sumario">
				<div class="campo-busca">
					<span class="prefixo" aria-hidden="true"><Icone nome="magnifyingGlass" tamanho={24} /></span>
					<input
						class="campo"
						type="search"
						placeholder={data.ehRevista ? 'Buscar pelo título' : 'Buscar pelo nome ou número'}
						aria-label={data.ehRevista ? 'Buscar pelo título' : 'Buscar pelo nome ou número'}
						autocomplete="off"
						bind:value={busca}
					/>
					{#if busca}
						<button class="sufixo" type="button" aria-label="Limpar busca" title="Limpar busca" onclick={() => (busca = '')}>
							<Icone nome="xmark" tamanho={24} />
						</button>
					{/if}
				</div>
			</div>
		{/if}
		{#if data.comFiltro || comBuscaEFiltros}
			<div class="filtros">
				{#if data.comFiltro}
					<button class="botao" type="button" aria-haspopup="dialog" onclick={() => folhaLivros?.showModal()}>
						<Icone nome="filter" tamanho={14} />
						{nomeFiltrado ? `Texto-base em ${nomeFiltrado}` : 'Filtrar por livro da Bíblia'}
					</button>
				{/if}
				{#if comBuscaEFiltros}
					<button class="botao" type="button" aria-haspopup="dialog" onclick={() => folhaTemas?.showModal()}>
						<Icone nome="filter" tamanho={14} />
						{temaEscolhido ? `Tema: ${temaEscolhido}` : 'Filtrar por tema'}
					</button>
				{/if}
				{#if comBuscaEFiltros && anos.length > 0}
					<button class="botao" type="button" aria-haspopup="dialog" onclick={() => folhaAnos?.showModal()}>
						<Icone nome="calendarDays" tamanho={14} />
						{anoEscolhido ? `Ano: ${anoEscolhido}` : 'Filtrar por ano'}
					</button>
				{/if}
				{#if filtrando}
					<button class="botao-quieto" type="button" onclick={limparFiltros}>
						<Icone nome="xmark" tamanho={14} />
						Ver todos
					</button>
				{/if}
			</div>
		{/if}

		{#if capitulosVisiveis.length}
			{#key capitulosVisiveis.length}
			<ol class="lista" in:troca>
				{#each capitulosNaTela as capitulo (capitulo.numero)}
					{const lido = $derived(logado && lidos.has(capitulo.numero))}
					{const parouAqui = $derived(continuar === capitulo.numero)}
					{const detalheCapitulo = $derived(detalhe(capitulo))}
					<li>
						<a
							href="{base}/biblioteca/{data.obra.slug}/{capitulo.numero}"
							aria-label="Capítulo {capitulo.numero}, {capitulo.titulo}{detalheCapitulo ? `, ${detalheCapitulo}` : ''}{lido ? ', lido' : ''}{parouAqui ? ', parei aqui' : ''}"
						>
							<span class="numero">
								{#if lido}
									<span class="lido-icone"><Icone nome="circleCheck" tamanho={18} /></span>
								{:else}
									{capitulo.numero}
								{/if}
							</span>
							<span class="titulo-capitulo">
								{capitulo.titulo}
								{#if detalheCapitulo}<span class="detalhe-capitulo">{detalheCapitulo}</span>{/if}
							</span>
							{#if parouAqui}<span class="parei-aqui">Parei aqui</span>{/if}
						</a>
					</li>
				{/each}
			</ol>
			{/key}
			{#if capitulosNaTela.length < capitulosVisiveis.length}
				<p class="mostrar-mais">
					<button class="botao" type="button" onclick={() => (mostrarAte += 400)}>
						Mostrar mais ({capitulosVisiveis.length - capitulosNaTela.length} restantes)
					</button>
				</p>
			{/if}
		{:else if filtrando}
			<p class="sem-resultado" aria-live="polite">Nenhum capítulo com esses filtros. Toque em Limpar filtros ou apague a busca para ver todos.</p>
		{/if}
	</div>
{/if}

<!-- Folha dos 66 livros: bottom sheet de 75% sem sombra, fecha ao
     escolher; livro sem sermão no recorte fica apagado, com a contagem. -->
<dialog
	class="folha"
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
		<button
			type="button"
			class="chip"
			aria-pressed={livroFiltrado === null}
			onclick={() => {
				livroFiltrado = null;
				folhaLivros?.close();
			}}>Todos</button
		>
		{#each [{ chave: 'antigo', titulo: 'Antigo Testamento' }, { chave: 'novo', titulo: 'Novo Testamento' }] as testamento}
			<h3 class="titulo-secao">{testamento.titulo}</h3>
			<div class="chips">
				{#each canon.filter((l) => l.testamento === testamento.chave) as livro (livro.slug)}
					<button
						type="button"
						class="chip"
						disabled={(contagemPorLivro.get(livro.slug) ?? 0) === 0}
						aria-pressed={livroFiltrado === livro.slug}
						onclick={() => {
							livroFiltrado = livro.slug;
							folhaLivros?.close();
						}}
					>
						{(contagemPorLivro.get(livro.slug) ?? 0) === 0
							? livro.nome
							: `${livro.nome} · ${contagemPorLivro.get(livro.slug)}`}
					</button>
				{/each}
			</div>
		{/each}
	</div>
</dialog>

<dialog
	class="folha"
	bind:this={folhaTemas}
	aria-label="Filtrar por tema"
	onclick={(evento) => {
		if (evento.target === folhaTemas) folhaTemas?.close();
	}}
>
	<div class="alca" aria-hidden="true"></div>
	<h2 class="folha-titulo">Filtrar por tema</h2>
	<hr class="filete-metal filete-centrado" />
	<div class="folha-rolagem">
		<div class="chips">
			<button
				type="button"
				class="chip"
				aria-pressed={temaEscolhido === null}
				onclick={() => {
					temaEscolhido = null;
					folhaTemas?.close();
				}}>Todos</button
			>
			{#each temas as tema (tema)}
				<button
					type="button"
					class="chip"
					disabled={(contagemPorTema.get(tema) ?? 0) === 0}
					aria-pressed={temaEscolhido === tema}
					onclick={() => {
						temaEscolhido = tema;
						folhaTemas?.close();
					}}
				>
					{(contagemPorTema.get(tema) ?? 0) === 0 ? tema : `${tema} · ${contagemPorTema.get(tema)}`}
				</button>
			{/each}
		</div>
	</div>
</dialog>

<dialog
	class="folha"
	bind:this={folhaAnos}
	aria-label="Filtrar por ano"
	onclick={(evento) => {
		if (evento.target === folhaAnos) folhaAnos?.close();
	}}
>
	<div class="alca" aria-hidden="true"></div>
	<h2 class="folha-titulo">Filtrar por ano</h2>
	<hr class="filete-metal filete-centrado" />
	<div class="folha-rolagem">
		<div class="chips">
			<button
				type="button"
				class="chip"
				aria-pressed={anoEscolhido === null}
				onclick={() => {
					anoEscolhido = null;
					folhaAnos?.close();
				}}>Todos</button
			>
			{#each anos as ano (ano)}
				<button
					type="button"
					class="chip"
					disabled={(contagemPorAno.get(ano) ?? 0) === 0}
					aria-pressed={anoEscolhido === ano}
					onclick={() => {
						anoEscolhido = ano;
						folhaAnos?.close();
					}}
				>
					{(contagemPorAno.get(ano) ?? 0) === 0 ? ano : `${ano} · ${contagemPorAno.get(ano)}`}
				</button>
			{/each}
		</div>
	</div>
</dialog>

<dialog
	class="folha-confirmacao"
	bind:this={folhaConfirmacao}
	aria-label={confirmacao?.titulo ?? 'Confirmar'}
	onclick={(evento) => {
		if (evento.target === folhaConfirmacao) folhaConfirmacao?.close();
	}}
>
	{#if confirmacao}
		<h2>{confirmacao.titulo}</h2>
		<p>{confirmacao.texto}</p>
		<div class="confirmacao-acoes">
			<button class="botao-quieto" type="button" onclick={() => folhaConfirmacao?.close()}>
				Cancelar
			</button>
			<button class="botao botao-primario" type="button" onclick={confirmar}>
				{confirmacao.rotulo}
			</button>
		</div>
	{/if}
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
	.carregando {
		padding: 32px 16px;
		text-align: center;
		color: var(--texto-suave);
	}
	/* TabernaculoAvisoVazio: livro não encontrado na rota direta. */
	.aviso-vazio {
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
	.aviso-vazio h2 {
		margin-top: 16px;
		font-size: 19px;
		font-weight: 600;
		line-height: 1.25;
	}
	.aviso-vazio p {
		margin: 8px 0 0;
		font-size: 13px;
		line-height: 1.45;
		color: var(--texto-suave);
	}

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
		flex: 1;
		min-width: 0;
	}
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
	.legenda-progresso { margin-top: 6px; }
	.compartilhar {
		display: grid;
		place-items: center;
		width: 48px;
		height: 48px;
		margin: -8px -8px 0 0;
		border: 0;
		border-radius: 50%;
		background: transparent;
		color: var(--metal);
		cursor: pointer;
		flex: none;
	}
	.compartilhar:hover { background: rgb(from var(--metal) r g b / 0.05); }
	.compartilhar:active { background: rgb(from var(--metal) r g b / 0.16); }
	@media (min-width: 720px) {
		:global(.capa) { width: 109.2px; height: 145.6px; }
	}

	.acoes {
		display: flex;
		flex-wrap: wrap;
		align-items: center;
		gap: 8px;
		margin-top: 16px;
	}
	.aviso {
		margin: 12px 0 0;
		font-size: 15px;
		line-height: 1.5;
	}

	/* TabernaculoBaixarLivro: baixar, continuar, parar, pronto, apagar. */
	.baixar { margin-top: 8px; }
	.baixando-linha {
		display: flex;
		align-items: center;
		gap: 12px;
	}
	.baixando-texto {
		flex: 1;
		min-width: 0;
		margin: 0;
		font-size: 15px;
		line-height: 1.5;
	}
	.baixando-texto p { margin: 0; }
	.pronto-icone {
		display: grid;
		place-items: center;
		color: var(--metal);
	}
	.erro-baixar {
		margin: 8px 0 0;
		font-size: 13px;
		line-height: 1.45;
		color: var(--erro, var(--texto-suave));
	}

	/* TabernaculoCartaoDaLinhaDoTempo, só na Autobiografia. */
	.cartao-linha-do-tempo {
		display: flex;
		align-items: center;
		gap: 16px;
		margin-top: 16px;
		padding: 16px;
		border: 1px solid var(--borda);
		border-radius: 14px;
		background: var(--superficie);
		color: var(--texto);
		text-decoration: none;
	}
	.cartao-linha-do-tempo:hover {
		background-image: linear-gradient(rgb(from var(--metal) r g b / 0.05), rgb(from var(--metal) r g b / 0.05));
	}
	.linha-icone {
		display: grid;
		place-items: center;
		color: var(--metal);
	}
	.linha-textos {
		display: grid;
		flex: 1;
		min-width: 0;
		gap: 2px;
	}
	.linha-textos strong {
		font-size: 16px;
		font-weight: 600;
	}
	.linha-textos span {
		font-size: 13px;
		color: var(--texto-suave);
	}

	.busca-sumario { margin-top: 20px; }
	.campo-busca {
		position: relative;
		display: flex;
		align-items: center;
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
	.filtros {
		display: flex;
		flex-wrap: wrap;
		align-items: center;
		gap: 8px;
		margin-top: 20px;
	}
	.busca-sumario + .filtros { margin-top: 12px; }
	.filtros + .lista,
	.busca-sumario + .lista { margin-top: 12px; }

	/* Folhas de filtro: bottom sheet de 75% sem sombra, fecha ao escolher. */
	.folha {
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
	.folha::backdrop { background: rgb(0 0 0 / 0.54); }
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

	.folha-confirmacao {
		width: min(480px, calc(100% - 32px));
		margin: auto;
		padding: 20px;
		border: 1px solid var(--borda);
		border-radius: 14px;
		background: var(--superficie);
		color: var(--texto);
		box-shadow: none;
	}
	.folha-confirmacao::backdrop { background: rgb(0 0 0 / 0.54); }
	.folha-confirmacao h2 { font-size: 19px; }
	.folha-confirmacao p {
		margin: 12px 0 0;
		font-size: 15px;
		line-height: 1.5;
	}
	.confirmacao-acoes {
		display: flex;
		justify-content: flex-end;
		gap: 8px;
		margin-top: 20px;
	}

	/* TabernaculoLinhaDoCapitulo: número ou visto de lido, título,
	   detalhe menor e "Parei aqui" à direita. */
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
	.lido-icone {
		display: grid;
		place-items: center;
		color: var(--metal-claro);
	}
	.titulo-capitulo {
		flex: 1;
		min-width: 0;
		font-size: 17px;
		line-height: 1.5;
	}
	.detalhe-capitulo {
		display: block;
		font-size: 12px;
		line-height: 1.4;
		color: var(--texto-suave);
	}
	.parei-aqui {
		font-size: 12px;
		line-height: 1.4;
		color: var(--texto-suave);
		white-space: nowrap;
	}
	.mostrar-mais {
		margin: 16px 0 0;
		text-align: center;
	}
	.sem-resultado {
		margin: 20px 0 0;
		font-size: 15px;
		line-height: 1.5;
	}
</style>
