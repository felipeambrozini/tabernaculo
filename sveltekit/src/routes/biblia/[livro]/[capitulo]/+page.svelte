<script lang="ts">
	import { base } from '#lib/base.ts';
	import { buscarJson, canon, normalizar, type LivroCanon } from '#lib/dados.ts';
	import { alternarMarcacao, marcacoes, registrarUltimaLeitura } from '#lib/estado.ts';
	import { observarUsuario } from '#lib/conta.ts';
	import Icone from '#lib/Icone.svelte';
	import Player from '#lib/Player.svelte';
	import Ajustes from '#lib/Ajustes.svelte';
	import AcoesDeLeitura from '#lib/AcoesDeLeitura.svelte';
	import { observarRecursosDoApp } from '#lib/recursos.ts';
	import { lerPreferencias } from '#lib/preferencias.ts';
	import { goto } from '$app/navigation';
	import type { PageData } from './$types';

	let { data }: { data: PageData } = $props();
	let comentarios = $state<Record<string, string>>({});
	let versiculoSelecionado = $state<number | null>(null);
	let selecionados = $state<Set<number>>(new Set());
	let folhaAberta = $state(false);
	let relogioLongo: ReturnType<typeof setTimeout> | undefined;
	let nota = $state('');
	let marcados = $state<Set<number>>(new Set());
	let logado = $state(false);
	let comentarioAtivo = $state(true);
	let comentarioNoTexto = $state(false);
	$effect(() => {
		comentarioNoTexto = lerPreferencias().comentarioNoTexto;
		const ouvir = (e: Event) => (comentarioNoTexto = (e as CustomEvent).detail.comentarioNoTexto);
		window.addEventListener('tabernaculo:preferencias', ouvir);
		const parar = observarRecursosDoApp((r) => (comentarioAtivo = r.comentarioNoCapituloAtivo));
		return () => { window.removeEventListener('tabernaculo:preferencias', ouvir); parar(); };
	});
	let versiculoDestaque = $state(0);
	let versiculoFinalDestaque = $state(0);
	let tocarAoAbrir = $state(false);
	const primeiroVersiculo = $derived(Object.values(data.versiculos)[0] ?? '');

	// Introdução expansível no próprio capítulo (TabernaculoAberturaDeLivro):
	// recolhida por padrão, abre ali mesmo com a voz; a rota
	// /biblia/<livro>/introducao continua existindo para link direto.
	let introducaoAberta = $state(false);
	let introducao = $state<{
		sections: { heading: string; body: string }[];
		quote?: string;
		quoteSource?: string;
	} | null>(null);
	let introducaoFalhou = $state(false);

	async function alternarIntroducao() {
		introducaoAberta = !introducaoAberta;
		if (!introducaoAberta || introducao) return;
		try {
			introducao = await buscarJson(`/dados/biblia/introducoes/${data.livro.slug}.json`);
		} catch {
			introducaoFalhou = true;
		}
	}

	$effect(() => {
		// Comentários sempre junto do texto, sem interruptor: fio de 3 do
		// metal e bodySmall, como TabernaculoComentarioNoCapitulo.
		buscarJson<{ capitulos: Record<string, Record<string, string>> }>(
			`/dados/biblia/comentarios/${data.livro.slug}.json`
		)
			.then((dados) => (comentarios = dados.capitulos[String(data.capitulo)] ?? {}))
			.catch(() => (comentarios = {}));
		const parametros = new URLSearchParams(location.search);
		const faixa = (parametros.get('v') ?? parametros.get('versiculos') ?? '').split('-').map(Number);
		versiculoDestaque = faixa[0] || 0;
		versiculoFinalDestaque = faixa[1] >= versiculoDestaque ? faixa[1] : versiculoDestaque;
		tocarAoAbrir = parametros.get('tocar') === '1';
		registrarUltimaLeitura(data.livro.slug, data.capitulo);
		marcados = new Set(
			marcacoes()
				.filter((m) => m.livro === data.livro.slug && m.capitulo === data.capitulo)
				.map((m) => m.versiculo)
		);
		if (versiculoDestaque) {
			document.getElementById(`v${versiculoDestaque}`)?.scrollIntoView({ block: 'center' });
		}
		let cancelar: (() => void) | undefined;
		observarUsuario((u) => (logado = u !== null)).then((fn) => (cancelar = fn));
		return () => cancelar?.();
	});

	function atualizarMarcados() {
		marcados = new Set(
			marcacoes()
				.filter((m) => m.livro === data.livro.slug && m.capitulo === data.capitulo)
				.map((m) => m.versiculo)
		);
	}
	function selecionar(numero: string) {
		const versiculo = Number(numero);
		if (selecionados.size) {
			const proximos = new Set(selecionados);
			if (proximos.has(versiculo)) proximos.delete(versiculo);
			else proximos.add(versiculo);
			selecionados = proximos;
			return;
		}
		versiculoSelecionado = versiculo;
		nota =
			marcacoes().find(
				(m) => m.livro === data.livro.slug && m.capitulo === data.capitulo && m.versiculo === versiculo
			)?.nota ?? '';
		folhaAberta = true;
	}
	function comecarLongo(numero: string) {
		clearTimeout(relogioLongo);
		relogioLongo = setTimeout(() => {
			selecionados = new Set([Number(numero)]);
			folhaAberta = false;
		}, 550);
	}
	function cancelarLongo() { clearTimeout(relogioLongo); }
	function textoSelecionado(): string {
		const numeros = selecionados.size
			? [...selecionados].sort((a, b) => a - b)
			: versiculoSelecionado ? [versiculoSelecionado] : [];
		const referencia = numeros.length > 1
			? `${data.livro.nome} ${data.capitulo}:${numeros[0]}-${numeros[numeros.length - 1]}`
			: `${data.livro.nome} ${data.capitulo}:${numeros[0] ?? ''}`;
		return `${referencia}\n${numeros.map((n) => data.versiculos[String(n)] ?? '').join(' ')}`;
	}
	function favoritarSelecionado() {
		if (!versiculoSelecionado) return;
		alternarMarcacao({
			livro: data.livro.slug, capitulo: data.capitulo,
			versiculo: versiculoSelecionado, nota: nota.trim(), em: Date.now()
		});
		atualizarMarcados();
	}
	function anotarSelecionado(textoNota: string) {
		if (!versiculoSelecionado) return;
		nota = textoNota;
		const existente = marcacoes().find((m) => m.livro === data.livro.slug && m.capitulo === data.capitulo && m.versiculo === versiculoSelecionado);
		if (!existente || existente.nota !== textoNota) favoritarSelecionado();
	}
	async function copiarSelecionados() {
		try { await navigator.clipboard.writeText(textoSelecionado()); } catch {}
	}
	async function compartilharSelecionados() {
		const texto = textoSelecionado();
		try {
			if (navigator.share) await navigator.share({ title: `${data.livro.nome} ${data.capitulo}`, text: texto });
			else await navigator.clipboard.writeText(texto);
		} catch {}
	}

	function segmentos(numero: string, texto: string): { texto: string; divina: boolean }[] {
		const faixas = [...(data.falas[numero] ?? [])].sort((a, b) => a[0] - b[0]);
		if (!faixas.length) return [{ texto, divina: false }];
		const partes: { texto: string; divina: boolean }[] = [];
		let posicao = 0;
		for (const [inicio, fim] of faixas) {
			if (inicio > posicao) partes.push({ texto: texto.slice(posicao, inicio), divina: false });
			partes.push({ texto: texto.slice(inicio, fim), divina: true });
			posicao = Math.max(posicao, fim);
		}
		if (posicao < texto.length) partes.push({ texto: texto.slice(posicao), divina: false });
		return partes;
	}

	// Seletor em duas etapas que se substituem (TabernaculoSeletorDeLivro):
	// folha inferior de 75% da altura, abre já na grade do livro aberto,
	// título vira o nome do livro e "Todos os livros" volta à lista.
	const grupos = [
		{ nome: 'Pentateuco', ultimo: 'deuteronomio' },
		{ nome: 'Livros Históricos', ultimo: 'ester' },
		{ nome: 'Livros Poéticos', ultimo: 'cantares' },
		{ nome: 'Profetas Maiores', ultimo: 'daniel' },
		{ nome: 'Profetas Menores', ultimo: 'malaquias' },
		{ nome: 'Evangelhos', ultimo: 'joao' },
		{ nome: 'Histórico (Atos)', ultimo: 'atos' },
		{ nome: 'Epístolas Paulinas', ultimo: 'hebreus' },
		{ nome: 'Epístolas Gerais', ultimo: 'judas' },
		{ nome: 'Profético (Apocalipse)', ultimo: 'apocalipse' }
	];
	function livrosDoGrupo(indice: number): LivroCanon[] {
		const inicio = indice === 0 ? 0 : canon.findIndex((l) => l.slug === grupos[indice - 1].ultimo) + 1;
		const fim = canon.findIndex((l) => l.slug === grupos[indice].ultimo) + 1;
		return canon.slice(inicio, fim);
	}

	let folha = $state<HTMLDialogElement | null>(null);
	let escolhido = $state<LivroCanon | null>(null);
	let buscaDoSeletor = $state('');
	let grupo = $state<number | null>(null);

	const achados = $derived.by(() => {
		const termo = normalizar(buscaDoSeletor);
		if (!termo) return null;
		const baseDaBusca = grupo === null ? canon : livrosDoGrupo(grupo);
		return baseDaBusca.filter(
			(l) => normalizar(l.nome).includes(termo) || normalizar(l.abrev).includes(termo)
		);
	});

	function abrirSeletor() {
		escolhido = data.livro;
		buscaDoSeletor = '';
		grupo = null;
		folha?.showModal();
	}

	function irPara(livro: LivroCanon, capitulo: number) {
		folha?.close();
		goto(`${base}/biblia/${livro.slug}/${capitulo}`);
	}

	function escolherLivro(livro: LivroCanon) {
		// Livro de um capítulo só vai direto, sem grade de um número.
		if (livro.capitulos === 1) irPara(livro, 1);
		else escolhido = livro;
	}
	let toqueX = 0;
	let toqueY = 0;
	let ultimoScroll = 0;
	let mostrarTopo = $state(false);
	function aoTocar(evento: TouchEvent) {
		toqueX = evento.changedTouches[0]?.clientX ?? 0;
		toqueY = evento.changedTouches[0]?.clientY ?? 0;
	}
	function aoSoltar(evento: TouchEvent) {
		const dx = (evento.changedTouches[0]?.clientX ?? 0) - toqueX;
		const dy = (evento.changedTouches[0]?.clientY ?? 0) - toqueY;
		if (Math.abs(dx) < 70 || Math.abs(dx) < Math.abs(dy) * 1.5) return;
		const destino = dx < 0 ? data.proximo : data.anterior;
		if (destino) void goto(`${base}/biblia/${destino.livro}/${destino.capitulo}`);
	}
	function aoTeclar(evento: KeyboardEvent) {
		const alvo = evento.target as HTMLElement | null;
		if ((evento.ctrlKey || evento.metaKey) && evento.key.toLowerCase() === 'f') {
			evento.preventDefault();
			void goto(`${base}/busca?aba=biblia&voltar=/biblia/${data.livro.slug}/${data.capitulo}`);
			return;
		}
		if (alvo && ['INPUT', 'TEXTAREA', 'SELECT'].includes(alvo.tagName)) return;
		if (evento.key === 'ArrowRight' && data.proximo)
			void goto(`${base}/biblia/${data.proximo.livro}/${data.proximo.capitulo}`);
		if (evento.key === 'ArrowLeft' && data.anterior)
			void goto(`${base}/biblia/${data.anterior.livro}/${data.anterior.capitulo}`);
	}
	function aoRolar() {
		const atual = window.scrollY;
		mostrarTopo = atual > 900;
		window.dispatchEvent(
			new CustomEvent('tabernaculo:barras-ocultas', { detail: atual > 240 && atual > ultimoScroll + 8 })
		);
		if (Math.abs(atual - ultimoScroll) > 8) ultimoScroll = atual;
	}
	$effect(() => () => window.dispatchEvent(new CustomEvent('tabernaculo:barras-ocultas', { detail: false })));
</script>
<svelte:window onkeydown={aoTeclar} onscroll={aoRolar} />

<svelte:head>
	<title>{data.livro.nome} {data.capitulo} | Tabernáculo</title>
	<meta name="description" content={primeiroVersiculo} />
	<meta property="og:title" content="{data.livro.nome} {data.capitulo} | Tabernáculo" />
	<meta property="og:description" content={primeiroVersiculo} />
</svelte:head>

<!-- AppBar da TelaBiblia: título-seletor Cinzel 20 com chevronDown de 20
     a 8px, ações busca, favoritos/notas (só com conta) e ajustes. -->
<header class="barra-capitulo">
	<span class="lado"></span>
	<button
		class="titulo-seletor"
		type="button"
		title="Escolher livro e capítulo"
		aria-haspopup="dialog"
		onclick={abrirSeletor}
	>
		<span class="titulo-texto">{data.livro.nome} {data.capitulo}</span>
		<Icone nome="chevronDown" tamanho={20} />
	</button>
	<span class="lado acoes">
		<a class="acao-barra" href="{base}/busca" aria-label="Buscar" title="Buscar">
			<Icone nome="magnifyingGlass" tamanho={24} />
		</a>
		{#if logado}
			<a class="acao-barra" href="{base}/notas" aria-label="Favoritos e notas" title="Favoritos e notas">
				<Icone nome="bookmark" tamanho={24} />
			</a>
		{/if}
		<Ajustes />
	</span>
</header>

<!-- Folha do seletor: 75% da altura, sem sombra, alça de deslize. -->
<dialog
	class="folha-seletor"
	bind:this={folha}
	aria-label="Escolher livro e capítulo"
	onclick={(evento) => {
		if (evento.target === folha) folha?.close();
	}}
>
	<div class="folha-corpo">
		<div class="alca" aria-hidden="true"></div>
		<h2 class="folha-titulo" aria-live="polite">{escolhido ? escolhido.nome : 'Escolha o livro'}</h2>
		<hr class="filete-metal filete-folha" />
		{#if escolhido}
			<div class="todos-os-livros">
				<button class="botao-quieto" type="button" onclick={() => (escolhido = null)}>
					<Icone nome="arrowLeft" tamanho={16} />
					Todos os livros
				</button>
			</div>
			<div class="folha-rolagem">
				<div class="capitulos-grade">
					{#each Array.from({ length: escolhido.capitulos }, (_, i) => i + 1) as capitulo}
						<button
							type="button"
							class={{ atual: escolhido.slug === data.livro.slug && capitulo === data.capitulo }}
							aria-label="Capítulo {capitulo}"
							aria-current={escolhido.slug === data.livro.slug && capitulo === data.capitulo ? 'true' : undefined}
							onclick={() => escolhido && irPara(escolhido, capitulo)}>{capitulo}</button
						>
					{/each}
				</div>
			</div>
		{:else}
			<div class="busca-seletor">
				<span class="prefixo" aria-hidden="true"><Icone nome="magnifyingGlass" tamanho={24} /></span>
				<input
					class="campo"
					type="text"
					inputmode="search"
					placeholder="Buscar livro"
					aria-label="Buscar livro"
					autocomplete="off"
					bind:value={buscaDoSeletor}
				/>
			</div>
			<div class="folha-rolagem">
				<div class="fileira-grupos" role="group" aria-label="Filtrar por grupo">
					<button
						type="button"
						class="chip"
						aria-pressed={grupo === null}
						onclick={() => (grupo = null)}>Todos</button
					>
					{#each grupos as g, indice}
						<button
							type="button"
							class="chip"
							aria-pressed={grupo === indice}
							onclick={() => (grupo = indice)}>{g.nome}</button
						>
					{/each}
				</div>
				{#if achados}
					{#if achados.length}
						<div class="grade-livros achados">
							{#each achados as livro (livro.slug)}
								<button
									type="button"
									class="chip"
									aria-pressed={livro.slug === data.livro.slug}
									onclick={() => escolherLivro(livro)}>{livro.nome}</button
								>
							{/each}
						</div>
					{:else}
						<p class="sem-livro" aria-live="polite">
							Nenhum livro com "{buscaDoSeletor.trim()}"{#if grupo !== null}
								em {grupos[grupo].nome}{/if}
						</p>
						{#if grupo !== null}
							<button class="botao-quieto" type="button" onclick={() => (grupo = null)}>
								Buscar na Bíblia inteira
							</button>
						{/if}
					{/if}
				{:else if grupo !== null}
					<h3 class="titulo-secao">{grupos[grupo].nome}</h3>
					<div class="grade-livros">
						{#each livrosDoGrupo(grupo) as livro (livro.slug)}
							<button
								type="button"
								class="chip"
								aria-pressed={livro.slug === data.livro.slug}
								onclick={() => escolherLivro(livro)}>{livro.nome}</button
							>
						{/each}
					</div>
				{:else}
					{#each [{ chave: 'antigo', titulo: 'Antigo Testamento' }, { chave: 'novo', titulo: 'Novo Testamento' }] as testamento}
						<h3 class="titulo-secao">{testamento.titulo}</h3>
						<div class="grade-livros">
							{#each canon.filter((l) => l.testamento === testamento.chave) as livro (livro.slug)}
								<button
									type="button"
									class="chip"
									aria-pressed={livro.slug === data.livro.slug}
									onclick={() => escolherLivro(livro)}>{livro.nome}</button
								>
							{/each}
						</div>
					{/each}
				{/if}
			</div>
		{/if}
	</div>
</dialog>

<!-- TabernaculoLeitorDaBiblia: padding 20/8/20/32, cartão de abertura,
     título formal no capítulo 1, displayMedium, filete, voz, título do
     capítulo e versículos com o comentário inline. -->
<article class="pagina leitor">
	<div class="cartao-introducao">
		<button
			class="cabecalho-introducao"
			type="button"
			aria-expanded={introducaoAberta}
			onclick={alternarIntroducao}
		>
			<img class="capa capa-escura" src="{base}/capas/capa_biblia_spurgeon_dark.webp" alt="" />
			<img class="capa capa-clara" src="{base}/capas/capa_biblia_spurgeon_light.webp" alt="" />
			<span class="textos-introducao">
				<strong>{data.tituloIntroducao}</strong>
				<span class="subtitulo-introducao">Bíblia de Estudo Charles Haddon Spurgeon</span>
				<span class="aviso-introducao">Obra imaginada, escrita com inteligência artificial no estilo de Spurgeon</span>
			</span>
			<span class={{ chevron: true, aberto: introducaoAberta }} aria-hidden="true">
				<Icone nome="chevronDown" tamanho={24} />
			</span>
		</button>
		{#if introducaoAberta}
			<div class="corpo-introducao">
				<hr class="filete-metal filete-introducao" />
				<div class="voz-introducao">
					<Player
						caminho="biblia/introducoes/{data.livro.slug}.mp3"
						titulo="Introdução de {data.livro.nome}"
					/>
				</div>
				{#if introducao}
					{#each introducao.sections as secao}
						<section>
							<h2>{secao.heading}</h2>
							{#each secao.body.split(/\n{2,}/) as paragrafo}
								<p>{paragrafo}</p>
							{/each}
						</section>
					{/each}
					{#if introducao.quote}
						<blockquote class="cartao-frase">
							<p>"{introducao.quote}"</p>
							{#if introducao.quoteSource}
								<footer>Charles Spurgeon, {introducao.quoteSource}</footer>
							{/if}
						</blockquote>
					{/if}
				{:else if introducaoFalhou}
					<p class="falha-introducao">
						Não foi possível carregar a introdução aqui.
						<a href="{base}/biblia/{data.livro.slug}/introducao">Abrir a introdução</a>
					</p>
				{/if}
			</div>
		{/if}
	</div>

	{#if data.capitulo === 1}
		<p class="titulo-formal">{data.tituloFormal}</p>
	{/if}
	<h1 class="referencia">{data.livro.nome} {data.capitulo}</h1>
	<hr class="filete-metal filete-leitor" />
	<div class="voz">
		<Player
			caminho="biblia/{data.livro.slug}/{data.capitulo}.mp3"
			titulo="{data.livro.nome} {data.capitulo}"
			proximo={data.proximo ? `/biblia/${data.proximo.livro}/${data.proximo.capitulo}` : undefined}
			tocarAoAbrir={tocarAoAbrir}
		/>
	</div>
	{#if data.titulo}<p class="titulo-capitulo">{data.titulo}</p>{/if}

	<div class="versiculos">
		{#each Object.entries(data.versiculos) as [numero, texto] (numero)}
			<p
				id="v{numero}"
				class={{
					destaque: Number(numero) >= versiculoDestaque && Number(numero) <= versiculoFinalDestaque,
					marcado: logado && marcados.has(Number(numero)),
					selecionado: selecionados.has(Number(numero))
				}}
			>
				<button
					class="numero"
					type="button"
					aria-label="Ações de {data.livro.nome} {data.capitulo}:{numero}"
					onclick={() => selecionar(numero)}
					onpointerdown={() => comecarLongo(numero)}
					onpointerup={cancelarLongo}
					onpointerleave={cancelarLongo}
					oncontextmenu={(evento) => { evento.preventDefault(); selecionados = new Set([Number(numero)]); }}>{numero}</button
				>{#if logado && marcados.has(Number(numero))}<span class="marca" aria-hidden="true"
						><Icone nome="solidBookmark" tamanho={11} /></span
					>{/if}{#each segmentos(numero, texto) as parte}{#if parte.divina}<span class="fala-divina"
							>{parte.texto}</span
						>{:else}{parte.texto}{/if}{/each}
			</p>
			{#if comentarioAtivo && comentarioNoTexto && comentarios[numero]}
				<aside class="comentario" aria-label="Comentário no estilo de Spurgeon">
					<Player
						caminho="biblia/comentarios/{data.livro.slug}/{data.capitulo}-{numero}.mp3"
						titulo="{data.livro.nome} {data.capitulo}:{numero}, comentário"
					/>
					<p>{comentarios[numero]}</p>
				</aside>
			{/if}
		{/each}
	</div>

	<AcoesDeLeitura
		bind:aberto={folhaAberta}
		titulo={versiculoSelecionado ? `${data.livro.nome} ${data.capitulo}:${versiculoSelecionado}` : ''}
		texto={textoSelecionado()}
		link={versiculoSelecionado ? `${typeof location !== 'undefined' ? location.origin : ''}${base}/ler/${data.livro.slug}/${data.capitulo}?versiculos=${versiculoSelecionado}` : undefined}
		{logado}
		favoritado={versiculoSelecionado ? marcados.has(versiculoSelecionado) : false}
		notaInicial={nota}
		aoFavoritar={favoritarSelecionado}
		aoAnotar={anotarSelecionado}
	/>
	{#if selecionados.size}
		<div class="barra-selecao" role="toolbar" aria-label="Versículos selecionados">
			<span>{selecionados.size} selecionado{selecionados.size === 1 ? '' : 's'}</span>
			<button type="button" onclick={copiarSelecionados}>Copiar</button>
			<button type="button" onclick={compartilharSelecionados}>Compartilhar</button>
			<button type="button" aria-label="Limpar seleção" onclick={() => (selecionados = new Set())}>
				<Icone nome="xmark" tamanho={18} />
			</button>
		</div>
	{/if}

	{#if data.proximo}
		<p class="proximo">
			<a class="botao" href="{base}/biblia/{data.proximo.livro}/{data.proximo.capitulo}">
				<span>Próximo: {data.proximo.nome} {data.proximo.capitulo}</span>
				<Icone nome="arrowRight" tamanho={16} />
			</a>
		</p>
	{/if}

	{#if mostrarTopo}
		<button class="voltar-topo" type="button" aria-label="Voltar ao topo" title="Voltar ao topo" onclick={() => window.scrollTo({ top: 0, behavior: 'smooth' })}>
			<Icone nome="arrowUp" tamanho={20} />
		</button>
	{/if}
	<!-- TabernaculoBarraDeCapitulo: chevrons nas pontas, padding 12/4. -->
	<nav class="barra-de-capitulo" aria-label="Capítulos vizinhos">
		{#if data.anterior}
			<a
				class="chevron-capitulo"
				href="{base}/biblia/{data.anterior.livro}/{data.anterior.capitulo}"
				aria-label="Capítulo anterior: {data.anterior.nome} {data.anterior.capitulo}"
				title="Capítulo anterior"
			>
				<Icone nome="chevronLeft" tamanho={24} />
			</a>
		{:else}
			<span class="chevron-capitulo desligado" aria-hidden="true"
				><Icone nome="chevronLeft" tamanho={24} /></span
			>
		{/if}
		{#if data.proximo}
			<a
				class="chevron-capitulo"
				href="{base}/biblia/{data.proximo.livro}/{data.proximo.capitulo}"
				aria-label="Próximo capítulo: {data.proximo.nome} {data.proximo.capitulo}"
				title="Próximo capítulo"
			>
				<Icone nome="chevronRight" tamanho={24} />
			</a>
		{:else}
			<span class="chevron-capitulo desligado" aria-hidden="true"
				><Icone nome="chevronRight" tamanho={24} /></span
			>
		{/if}
	</nav>
</article>

<style>
	.barra-selecao {
		position: fixed; left: 50%; bottom: calc(92px + env(safe-area-inset-bottom)); z-index: 30;
		transform: translateX(-50%); display: flex; align-items: center; gap: 8px;
		padding: 8px 12px; border: 1px solid var(--divisor); border-radius: 999px;
		background: var(--superficie); box-shadow: 0 10px 30px rgb(0 0 0 / .3); white-space: nowrap;
	}
	.barra-selecao button { border:0; background:transparent; color:var(--metal-claro); font:inherit; cursor:pointer; }
	.barra-capitulo {
		position: sticky;
		top: 0;
		z-index: 9;
		display: grid;
		grid-template-columns: 1fr auto 1fr;
		align-items: center;
		min-height: 56px;
		padding: 0 8px;
		background: var(--fundo);
	}
	.acoes {
		display: flex;
		justify-content: flex-end;
	}
	.titulo-seletor {
		display: flex;
		align-items: center;
		gap: 8px;
		min-height: 48px;
		padding: 0 12px;
		border: 0;
		border-radius: 12px;
		background: transparent;
		color: var(--metal);
		cursor: pointer;
	}
	.titulo-seletor:hover { background: rgb(from var(--metal) r g b / 0.05); }
	.titulo-seletor:active { background: rgb(from var(--metal) r g b / 0.12); }
	.titulo-texto {
		font-family: 'Cinzel', serif;
		font-size: 20px;
		font-weight: 600;
		line-height: 1.25;
		white-space: nowrap;
		overflow: hidden;
		text-overflow: ellipsis;
	}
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

	/* Folha inferior do tema: surfaceContainer, topo arredondado de 14,
	   elevação 0, alça de deslize; aqui com 75% da altura da tela. */
	.folha-seletor {
		width: min(720px, 100%);
		height: 75dvh;
		max-height: 75dvh;
		margin: auto auto 0;
		padding: 0;
		border: 0;
		border-radius: 14px 14px 0 0;
		background: var(--superficie);
		color: var(--texto);
		box-shadow: none;
	}
	.folha-seletor::backdrop { background: rgb(0 0 0 / 0.54); }
	.folha-corpo {
		display: flex;
		flex-direction: column;
		height: 100%;
	}
	.alca {
		width: 32px;
		height: 4px;
		margin: 8px auto 0;
		border-radius: 2px;
		background: rgb(from var(--texto-suave) r g b / 0.4);
		flex: none;
	}
	/* headlineSmall centrado, sp12 no topo, filete a 8. */
	.folha-titulo {
		margin-top: 12px;
		font-size: 19px;
		text-align: center;
		padding: 0 16px;
	}
	.filete-folha { margin: 8px auto 0; }
	.todos-os-livros {
		padding: 8px;
		text-align: center;
		flex: none;
	}
	.folha-rolagem {
		overflow-y: auto;
		padding: 0 16px 16px;
		flex: 1;
	}
	.busca-seletor {
		position: relative;
		display: flex;
		align-items: center;
		margin: 10px 16px 4px;
		flex: none;
	}
	.busca-seletor .campo { padding-left: 48px; }
	.prefixo {
		position: absolute;
		left: 0;
		display: grid;
		place-items: center;
		width: 48px;
		color: var(--texto-suave);
		pointer-events: none;
	}
	/* Fileira dos grupos do cânon: rola de lado, chips com vão de 8. */
	.fileira-grupos {
		display: flex;
		gap: 8px;
		overflow-x: auto;
		padding: 10px 0 14px;
		scrollbar-width: thin;
	}
	.fileira-grupos .chip { flex: none; }
	.titulo-secao {
		padding: 12px 4px 8px;
		font-family: 'Montserrat', system-ui, sans-serif;
		font-size: 14px;
		font-weight: 600;
		color: var(--texto-suave);
	}
	.grade-livros {
		display: flex;
		flex-wrap: wrap;
		gap: 8px;
	}
	.grade-livros.achados { margin-top: 12px; }
	.sem-livro {
		padding: 24px 4px 8px;
		margin: 0;
		font-size: 15px;
		line-height: 1.5;
	}
	/* _GradeDeCapitulos: células de até 64 que esticam para fechar a
	   largura, quadradas, vão de 8, atual em metal cheio. */
	.capitulos-grade {
		display: grid;
		grid-template-columns: repeat(auto-fill, minmax(52px, 1fr));
		gap: 8px;
		padding-top: 8px;
	}
	.capitulos-grade button {
		display: grid;
		place-items: center;
		aspect-ratio: 1;
		border: 1px solid rgb(from var(--traco) r g b / 0.5);
		border-radius: 12px;
		background: var(--superficie-alta);
		color: var(--texto);
		font-size: 15px;
		cursor: pointer;
	}
	.capitulos-grade button:hover { background-image: linear-gradient(rgb(from var(--metal) r g b / 0.05), rgb(from var(--metal) r g b / 0.05)); }
	.capitulos-grade button:active { background-image: linear-gradient(rgb(from var(--metal) r g b / 0.12), rgb(from var(--metal) r g b / 0.12)); }
	.capitulos-grade button.atual {
		background: var(--metal);
		border-color: var(--metal);
		color: var(--sobre-botao);
		font-weight: 600;
	}

	.leitor { padding-inline: 20px; }

	/* TabernaculoAberturaDeLivro: cartão com margem inferior de 24,
	   cabeçalho tocável que expande a introdução ali mesmo. */
	.cartao-introducao {
		margin-bottom: 24px;
		border: 1px solid var(--borda);
		border-radius: 14px;
		background: var(--superficie);
	}
	.cabecalho-introducao {
		display: flex;
		align-items: center;
		gap: 14px;
		width: 100%;
		padding: 16px;
		border: 0;
		border-radius: 14px;
		background: transparent;
		color: var(--texto);
		text-align: left;
		cursor: pointer;
	}
	.cabecalho-introducao:hover { background: rgb(from var(--metal) r g b / 0.05); }
	.cabecalho-introducao:active { background: rgb(from var(--metal) r g b / 0.12); }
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
		display: grid;
		flex: 1;
		min-width: 0;
	}
	.textos-introducao strong {
		font-family: 'Cinzel', serif;
		font-size: 18px;
		font-weight: 600;
		line-height: 1.25;
		color: var(--metal);
	}
	.subtitulo-introducao {
		margin-top: 4px;
		font-size: 12px;
		line-height: 1.4;
		color: var(--texto-suave);
	}
	.aviso-introducao {
		margin-top: 4px;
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
	/* _IntroducaoAberta: padding 16/0/16/16, filete, voz, seções. */
	.corpo-introducao { padding: 0 16px 16px; }
	.filete-introducao { margin: 0 0 16px; }
	.voz-introducao { margin-bottom: 16px; }
	.voz-introducao :global(.player) { margin: 0; }
	.corpo-introducao section { margin-bottom: 12px; }
	.corpo-introducao section h2 {
		margin-bottom: 8px;
		font-size: 19px;
	}
	.corpo-introducao section p {
		margin: 0 0 10px;
		font-size: 15px;
		line-height: 1.7;
	}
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
	.falha-introducao {
		margin: 0;
		font-size: 15px;
		line-height: 1.5;
	}

	/* Título formal só no capítulo 1: bodySmall itálico, sp4 abaixo. */
	.titulo-formal {
		margin: 0 0 4px;
		font-size: 13px;
		font-style: italic;
		line-height: 1.45;
		color: var(--texto-suave);
	}
	/* displayMedium: Cinzel 28/700; filete a 8, voz a 14 do filete. */
	.referencia {
		font-size: 28px;
		font-weight: 700;
	}
	.filete-leitor { margin: 8px 0 14px; }
	.voz :global(.player) { margin: 0; }
	.titulo-capitulo {
		margin: 12px 0 0;
		font-size: 15px;
		font-style: italic;
		line-height: 1.5;
		color: var(--texto-suave);
	}
	.versiculos { margin-top: 16px; }

	/* TabernaculoLinhaDeVersiculo: padding 12/6, raio 12, bodyLarge
	   17/1,6, sem borda em repouso; o fio só entra no selecionado. */
	.versiculos p {
		margin: 0;
		padding: 12px 6px;
		border-radius: 12px;
		font-size: 17px;
		line-height: 1.6;
	}
	.versiculos p:hover { background: rgb(from var(--metal) r g b / 0.04); }
	.versiculos p.marcado { background: rgb(from var(--traco) r g b / 0.18); }
	.versiculos p.destaque { background: rgb(from var(--metal) r g b / 0.16); }
	.versiculos p.selecionado {
		background: var(--superficie-alta);
		box-shadow: inset 0 0 0 1.5px var(--metal);
	}
	.numero {
		padding: 0;
		margin-right: 6px;
		border: 0;
		background: none;
		color: var(--metal);
		font: inherit;
		font-size: 12px;
		font-weight: 700;
		line-height: 1.6;
		cursor: pointer;
	}
	.marca {
		display: inline-block;
		margin-right: 6px;
		color: var(--metal);
		vertical-align: middle;
	}
	.fala-divina { color: var(--carmim); }

	.painel-nota {
		margin: 0 6px 12px;
		padding: 12px;
		border-left: 3px solid var(--metal);
		border-radius: 10px;
		background: var(--superficie-alta);
	}
	.rotulo-nota {
		margin: 0 0 8px;
		font-size: 12px;
		font-weight: 700;
		line-height: 1.4;
		color: var(--metal);
	}
	.campo-nota {
		display: grid;
		gap: 4px;
		color: var(--texto-suave);
		font-size: 12px;
		line-height: 1.4;
	}
	.acoes-nota {
		display: flex;
		flex-wrap: wrap;
		gap: 8px;
		margin-top: 12px;
	}
	/* Comentário inline: caixa de citação sem fundo, fio de 3 do metal,
	   bodySmall 13/1,5 na cor de apoio, sp8 acima do versículo. */
	.comentario {
		margin: 8px 6px 12px;
		padding-left: 12px;
		border-left: 3px solid var(--metal);
	}
	.comentario :global(.player) { margin: 0 0 8px; }
	.comentario p {
		margin: 0;
		font-size: 13px;
		line-height: 1.5;
		color: var(--texto-suave);
	}

	.proximo {
		margin: 24px 0 0;
		text-align: center;
	}
	.barra-de-capitulo {
		display: flex;
		justify-content: space-between;
		margin: 8px -8px 0;
		padding: 4px 12px;
	}
	.chevron-capitulo {
		display: grid;
		place-items: center;
		width: 48px;
		height: 48px;
		border-radius: 50%;
		color: var(--metal);
		text-decoration: none;
	}
	a.chevron-capitulo:hover { background: rgb(from var(--metal) r g b / 0.05); }
	a.chevron-capitulo:active { background: rgb(from var(--metal) r g b / 0.16); }
	.chevron-capitulo.desligado {
		color: var(--texto);
		opacity: 0.38;
	}
.voltar-topo { position: fixed; right: 16px; bottom: 96px; z-index: 20; width: 44px; height: 44px; border-radius: 999px; border: 1px solid var(--outline-variant); background: var(--surface-container); color: var(--primary); box-shadow: var(--sombra); cursor: pointer; }
</style>
