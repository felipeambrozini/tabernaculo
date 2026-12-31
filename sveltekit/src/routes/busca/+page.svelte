<script lang="ts">
	import Barra from '#lib/Barra.svelte';
	import { altura, troca } from '#lib/movimento.ts';
	import Icone from '#lib/Icone.svelte';
	import Esqueleto from '#lib/Esqueleto.svelte';
	import { base } from '#lib/base.ts';
	import { buscarJson, catalogo, livroPorSlug, normalizar, resolverReferencia } from '#lib/dados.ts';
	import { observarRecursosDoApp } from '#lib/recursos.ts';
	import { page } from '$app/state';

	type VersiculoBusca = [string, number, number, string];
	type Aba = 'biblia' | 'devocionais' | 'biblioteca';
	type Item = { titulo: string; detalhe: string; trecho: string; href: string };
	type AchadoDev = Item & { leitura: string; interprete: boolean; chave: string; temas: string[] };

	let termo = $state('');
	let termoBuscado = $state('');
	let aba = $state<Aba>('biblia');
	let origem = $state('/biblia');
	let bibliotecaAtiva = $state(true);
	let campo: HTMLInputElement | undefined = $state();

	// Busca conjunta (BuscaControlador): um termo atende as três abas,
	// trocar de aba preserva os resultados já achados e a Biblioteca só
	// lê os livros com a aba à vista.
	let resultados = $state<VersiculoBusca[]>([]);
	let totalBiblia = $state(0);
	let achadosDev = $state<AchadoDev[]>([]);
	let achadosBiblio = $state<Item[]>([]);
	let buscando = $state(false);
	let buscandoBiblio = $state(false);
	let erros = $state<Record<Aba, boolean>>({ biblia: false, devocionais: false, biblioteca: false });
	let aviso = $state('');
	let termoNaBiblioteca = '';
	let indice: VersiculoBusca[] | null = null;
	let indiceDev: [string, number, string, string, string, string[]][] | null = null;
	let documentosBib: [number, number, number][] | null = null;
	const pedacosBib = new Map<number, Record<string, number[]>>();
	const capitulosBib = new Map<string, { titulo?: string; paragrafos?: string[] }>();
	let relogio: ReturnType<typeof setTimeout> | undefined;
	let geracao = 0;

	// Filtros dos devocionais (aba_devocionais.dart): data e leitura,
	// mais o tema, no mesmo funil e folha da Biblioteca. O tema vem do
	// campo temas de cada leitura nos JSON dos três devocionais.
	let filtroData = $state('');
	let filtroLeitura = $state<string | null>(null);
	let filtroTema = $state('todos');
	let folhaTemas: HTMLDialogElement | undefined = $state();
	const temasDev = [
		'Fé e confiança', 'Oração', 'Graça e salvação', 'Cristo', 'Espírito Santo',
		'Santidade', 'Arrependimento', 'Aflição e consolo', 'Perseverança',
		'Tentação e pecado', 'Amor de Deus', 'Providência', 'Morte e eternidade',
		'Céu', 'Igreja e comunhão', 'Serviço e ministério', 'Gratidão e louvor',
		'Humildade', 'Alegria', 'Paz e descanso', 'Palavra de Deus', 'Família',
		'Evangelismo', 'Vida cristã'
	];

	$effect(() => observarRecursosDoApp((r) => (bibliotecaAtiva = r.bibliotecaAtiva !== false)));
	$effect(() => {
		const parametros = page.url.searchParams;
		const abaPedida = parametros.get('aba');
		if (abaPedida === 'devocionais' || abaPedida === 'biblioteca' || abaPedida === 'biblia') {
			aba = abaPedida;
		}
		const voltar = parametros.get('voltar');
		if (voltar?.startsWith('/')) origem = voltar;
		// Autofocus só com teclado/mouse (focarABusca): no toque o
		// teclado cobriria a lista antes de qualquer intenção de digitar.
		if (parametros.get('teclado') === '1' || window.matchMedia('(pointer: fine)').matches) {
			campo?.focus();
		}
	});
	$effect(() => {
		if (!bibliotecaAtiva && aba === 'biblioteca') aba = 'biblia';
	});

	const referencia = $derived.by(() => {
		if (aba !== 'biblia' || !/\d/.test(termoBuscado)) return null;
		return resolverReferencia(termoBuscado);
	});

	function aoDigitar() {
		aviso = '';
		clearTimeout(relogio);
		relogio = setTimeout(() => buscar(false), 400);
	}

	function limpar() {
		clearTimeout(relogio);
		geracao++;
		termo = '';
		termoBuscado = '';
		resultados = [];
		achadosDev = [];
		achadosBiblio = [];
		totalBiblia = 0;
		termoNaBiblioteca = '';
		buscando = false;
		buscandoBiblio = false;
		erros = { biblia: false, devocionais: false, biblioteca: false };
		aviso = '';
		campo?.focus();
	}

	function trocarAba(nova: Aba) {
		aba = nova;
		if (nova === 'biblioteca') void buscarNaBiblioteca();
	}

	function expressaoDePalavra(alvo: string, global = false): RegExp {
		const escapado = alvo.replace(/[.*+?^${}()|[\]\\]/g, '\\$&').replace(/\s+/g, '\\s+');
		return new RegExp(`(?<![\\p{L}\\p{N}_])${escapado}(?![\\p{L}\\p{N}_])`, global ? 'giu' : 'iu');
	}
	function trechoEmVolta(texto: string, expressao: RegExp): string | null {
		const plano = normalizar(texto);
		const achado = expressao.exec(plano);
		if (!achado) return null;
		let de = Math.max(0, achado.index - 40);
		if (de > 0) {
			const espaco = texto.indexOf(' ', de);
			if (espaco >= 0 && espaco < achado.index) de = espaco + 1;
		}
		return `${de > 0 ? '... ' : ''}${texto.slice(de, de + 400).replace(/\s+/g, ' ')}`;
	}
	const meses = ['janeiro','fevereiro','março','abril','maio','junho','julho','agosto','setembro','outubro','novembro','dezembro'];

	async function buscar(avisar: boolean) {
		clearTimeout(relogio);
		const digitado = termo.trim();
		if (digitado.length < 3 && !(aba === 'devocionais' && filtroTema !== 'todos')) {
			if (avisar) aviso = 'Escreva ao menos três letras para buscar.';
			else {
				termoBuscado = '';
				resultados = [];
				achadosDev = [];
				achadosBiblio = [];
				termoNaBiblioteca = '';
				buscando = false;
				buscandoBiblio = false;
			}
			return;
		}
		aviso = '';
		termoBuscado = digitado;
		const minha = ++geracao;
		const expressao = digitado.length >= 3 ? expressaoDePalavra(normalizar(digitado)) : null;
		erros = { biblia: false, devocionais: false, biblioteca: false };
		achadosBiblio = [];
		termoNaBiblioteca = '';
		buscandoBiblio = bibliotecaAtiva;
		buscando = true;

		const biblia = (async () => {
			try {
				indice ??= await buscarJson<VersiculoBusca[]>('/dados/busca-biblia.json');
				if (minha !== geracao) return;
				const achados = expressao ? indice.filter(([, , , texto]) => expressao.test(normalizar(texto))) : [];
				totalBiblia = achados.length;
				resultados = achados.slice(0, 300);
			} catch {
				if (minha === geracao) erros = { ...erros, biblia: true };
			}
		})();
		const devocionais = (async () => {
			try {
				indiceDev ??= await buscarJson<[string, number, string, string, string, string[]][]>('/dados/busca-devocionais.json');
				if (minha !== geracao) return;
				const achados: AchadoDev[] = [];
				for (const [leitura, interprete, chave, titulo, texto, temas] of indiceDev) {
					const noTexto = expressao ? trechoEmVolta(texto, expressao) : null;
					if (expressao && !noTexto && !expressao.test(normalizar(titulo))) continue;
					const [dia, mes] = chave.split('-').map(Number);
					const nome = interprete
						? `O Intérprete da ${leitura === 'manha' ? 'manhã' : 'noite'}`
						: leitura === 'promessas'
							? 'Promessas de Deus'
							: leitura === 'manha'
								? 'Manhã'
								: 'Noite';
					achados.push({
						leitura,
						interprete: interprete === 1,
						chave,
						temas: temas ?? [],
						titulo: `${nome} · ${dia} de ${meses[mes - 1]}`,
						detalhe: titulo,
						trecho: noTexto ?? texto.slice(0, 400).replace(/\s+/g, ' '),
						href: `${base}/devocional/${mes}-${dia}?leitura=${leitura}${interprete ? '&livro=interprete' : ''}`
					});
				}
				achadosDev = achados;
			} catch {
				if (minha === geracao) erros = { ...erros, devocionais: true };
			}
		})();
		if (aba === 'biblioteca') void buscarNaBiblioteca();
		await Promise.all([biblia, devocionais]);
		if (minha === geracao) buscando = false;
	}

	async function buscarNaBiblioteca() {
		if (!bibliotecaAtiva || !termoBuscado || termoBuscado === termoNaBiblioteca) return;
		termoNaBiblioteca = termoBuscado;
		const minha = geracao;
		const busca = normalizar(termoBuscado);
		const expressao = expressaoDePalavra(busca);
		buscandoBiblio = true;
		erros = { ...erros, biblioteca: false };
		try {
			documentosBib ??= (
				await buscarJson<{ documentos: [number, number, number][] }>('/dados/busca-biblioteca-documentos.json')
			).documentos;
			const palavras = [...new Set(busca.split(/[^\p{L}\p{N}_]+/u).filter((p) => p.length >= 3))];
			if (!palavras.length) throw new Error('termo curto');
			const pedacoDe = (termoPalavra: string) => {
				let hash = 0;
				for (const letra of termoPalavra) hash = (hash * 31 + letra.codePointAt(0)!) >>> 0;
				return hash % 16;
			};
			const listas: number[][] = [];
			for (const palavra of palavras) {
				const pedaco = pedacoDe(palavra);
				if (!pedacosBib.has(pedaco)) {
					pedacosBib.set(
						pedaco,
						await buscarJson<Record<string, number[]>>(`/dados/busca-biblioteca-termos-${pedaco}.json`)
					);
				}
				listas.push(pedacosBib.get(pedaco)?.[palavra] ?? []);
			}
			if (minha !== geracao) return;
			const [primeira, ...resto] = listas.sort((a, b) => a.length - b.length);
			const conjuntos = resto.map((lista) => new Set(lista));
			const candidatos = (primeira ?? []).filter((id) => conjuntos.every((c) => c.has(id)));
			// A frase confirma antes do corte de 300: candidato com as
			// palavras soltas não ocupa lugar de quem tem a expressão.
			const achados: Item[] = [];
			for (const id of candidatos) {
				if (achados.length >= 300) break;
				const [obraIndice, numero, paragrafo] = documentosBib[id];
				const obra = catalogo[obraIndice];
				if (!obra) continue;
				const { slug, titulo, secao } = obra;
				const chaveCapitulo = `${secao}/${slug}/${numero}`;
				try {
					if (!capitulosBib.has(chaveCapitulo)) {
						capitulosBib.set(
							chaveCapitulo,
							await buscarJson<{ titulo?: string; paragrafos?: string[] }>(
								`/dados/biblioteca/${secao}/${slug}/${numero}.json`
							)
						);
					}
				} catch {
					// Parcial: os achados dos outros livros continuam valendo.
					if (minha === geracao) erros = { ...erros, biblioteca: true };
					continue;
				}
				if (minha !== geracao) return;
				const texto = capitulosBib.get(chaveCapitulo)?.paragrafos?.[paragrafo - 1] ?? '';
				const trecho = trechoEmVolta(texto, expressao);
				if (!trecho) continue;
				achados.push({
					titulo,
					detalhe: capitulosBib.get(chaveCapitulo)?.titulo || `Capítulo ${numero}`,
					trecho,
					href: `${base}/consultar/${slug}/${numero}?paragrafo=${paragrafo}`
				});
				achadosBiblio = [...achados];
			}
			achadosBiblio = achados;
		} catch {
			if (minha === geracao) {
				erros = { ...erros, biblioteca: true };
				termoNaBiblioteca = '';
			}
		} finally {
			if (minha === geracao) buscandoBiblio = false;
		}
	}

	// destacar() do Flutter: palavra inteira, sem acento, secondary/700.
	function segmentos(texto: string): { texto: string; forte: boolean }[] {
		const alvo = normalizar(termoBuscado);
		if (!alvo) return [{ texto, forte: false }];
		const plano = normalizar(texto);
		const expressao = expressaoDePalavra(alvo, true);
		const partes: { texto: string; forte: boolean }[] = [];
		let posicao = 0;
		for (const achado of plano.matchAll(expressao)) {
			if (achado.index > posicao) partes.push({ texto: texto.slice(posicao, achado.index), forte: false });
			partes.push({ texto: texto.slice(achado.index, achado.index + achado[0].length), forte: true });
			posicao = achado.index + achado[0].length;
		}
		if (posicao < texto.length) partes.push({ texto: texto.slice(posicao), forte: false });
		return partes.length ? partes : [{ texto, forte: false }];
	}

	function casaComData(chave: string, digitado: string): boolean {
		const partes = digitado.split(/[-/.]/);
		if (partes.length < 2) return chave.includes(digitado);
		const [dia, mes] = chave.split('-').map(Number);
		const diaPedido = Number.parseInt(partes[0], 10);
		const mesPedido = Number.parseInt(partes[1], 10);
		return (
			(Number.isNaN(diaPedido) || diaPedido === dia) &&
			(Number.isNaN(mesPedido) || mesPedido === 0 || mesPedido === mes)
		);
	}
	const devFiltrados = $derived(
		achadosDev.filter((a) => {
			if (filtroTema !== 'todos' && !a.temas.includes(filtroTema)) return false;
			if (filtroLeitura === 'interprete') {
				if (!a.interprete) return false;
			} else if (filtroLeitura === 'manha_noite') {
				if (a.interprete || a.leitura === 'promessas') return false;
			} else if (filtroLeitura && (a.interprete || a.leitura !== filtroLeitura)) return false;
			if (filtroData && !casaComData(a.chave, filtroData)) return false;
			return true;
		})
	);

	const vazios = {
		biblia: { icone: 'magnifyingGlass', titulo: 'Busque um versículo', detalhe: 'A busca ignora acentos e maiúsculas' },
		devocionais: { icone: 'bookOpen', titulo: 'Busque nos devocionais', detalhe: 'Manhã e Noite, Promessas de Deus e O Intérprete, na voz de Spurgeon' },
		biblioteca: { icone: 'bookBookmark', titulo: 'Busque nos livros', detalhe: 'O texto inteiro dos livros de Spurgeon' }
	} as const;
	function escolherTema(nome: string) {
		filtroTema = nome;
		folhaTemas?.close();
		if (nome !== 'todos' || termo.trim().length >= 3) void buscar(false);
	}
	const chipsDev = [
		{ valor: null, rotulo: 'Todas' },
		{ valor: 'manha_noite', rotulo: 'Manhã e Noite' },
		{ valor: 'promessas', rotulo: 'Promessas de Deus' },
		{ valor: 'interprete', rotulo: 'O Intérprete' }
	] as const;
</script>

<svelte:head>
	<title>Busca | Tabernáculo</title>
	<meta name="description" content="Busca no texto da Bíblia e por referência no Tabernáculo." />
</svelte:head>

<Barra titulo="Buscar" voltar={origem} />
<nav class="abas-busca" aria-label="Onde buscar">
	<button type="button" class={{ ativa: aba === 'biblia' }} aria-pressed={aba === 'biblia'} onclick={() => trocarAba('biblia')}>Bíblia</button>
	<button type="button" class={{ ativa: aba === 'devocionais' }} aria-pressed={aba === 'devocionais'} onclick={() => trocarAba('devocionais')}>Devocionais</button>
	{#if bibliotecaAtiva}
		<button type="button" class={{ ativa: aba === 'biblioteca' }} aria-pressed={aba === 'biblioteca'} onclick={() => trocarAba('biblioteca')}>Biblioteca</button>
	{/if}
</nav>

<div class="pagina busca-pagina">
	<form onsubmit={(evento) => { evento.preventDefault(); buscar(true); }}>
		<div class="campo-busca">
			<span class="prefixo" aria-hidden="true"><Icone nome="magnifyingGlass" tamanho={24} /></span>
			<input
				id="termo"
				class="campo"
				type="search"
				placeholder="Palavra, expressão ou referência"
				aria-label="Palavra, expressão ou referência"
				autocomplete="off"
				bind:this={campo}
				bind:value={termo}
				oninput={aoDigitar}
			/>
			<span class="sufixos">
			{#if termo}
				<button class="sufixo" type="button" in:troca={{ x: 8, y: 0 }} aria-label="Limpar busca" title="Limpar busca" onclick={limpar}>
					<Icone nome="xmark" tamanho={24} />
				</button>
			{/if}
			<button class="sufixo" type="submit" aria-label="Buscar" title="Buscar">
				<Icone nome="arrowRight" tamanho={24} />
			</button>
			</span>
		</div>
	</form>

	{#if aviso}
		<p class="aviso" role="status">{aviso}</p>
	{/if}

	{#if aba === 'devocionais' && !termoBuscado && filtroTema === 'todos'}
		<div class="atalho-tema">
			<button class="botao" type="button" onclick={() => folhaTemas?.showModal()}>
				<Icone nome="filter" tamanho={20} /> Filtrar por tema
			</button>
		</div>
	{/if}

	{#if !termoBuscado && !(aba === 'devocionais' && filtroTema !== 'todos')}
		<div class="aviso-vazio">
			<span class="icone-vazio" aria-hidden="true"><Icone nome={vazios[aba].icone} tamanho={44} /></span>
			<h2>{vazios[aba].titulo}</h2>
			<p>{vazios[aba].detalhe}</p>
		</div>
	{:else if erros[aba] && !(aba === 'biblioteca' && achadosBiblio.length)}
		<div class="aviso-vazio">
			<span class="icone-vazio" aria-hidden="true"><Icone nome="plugCircleXmark" tamanho={44} /></span>
			<h2>A busca falhou. Tente de novo.</h2>
			<p><button class="botao botao-primario" type="button" onclick={() => { termoNaBiblioteca = ''; buscar(true); }}>Tentar de novo</button></p>
		</div>
	{:else if aba === 'devocionais'}
		<p class="contagem" aria-live="polite">
			<span>{devFiltrados.length} {devFiltrados.length === 1 ? 'resultado' : 'resultados'}</span>
			{#if buscando}<span class="esqueleto" aria-label="Buscando"></span>{/if}
		</p>
		<div class="filtro-data">
			<span class="prefixo-data" aria-hidden="true"><Icone nome="calendarDays" tamanho={16} /></span>
			<input
				class="campo"
				type="text"
				inputmode="numeric"
				placeholder="Data (dia/mês)"
				aria-label="Data (dia/mês)"
				bind:value={filtroData}
			/>
		</div>
		<div class="linha-filtros">
		<div class="chips" role="group" aria-label="Filtrar por leitura">
			{#each chipsDev as chip (chip.rotulo)}
				<button
					type="button"
					class="chip-filtro"
					aria-pressed={filtroLeitura === chip.valor}
					onclick={() => (filtroLeitura = chip.valor)}
				>
					{chip.rotulo}
				</button>
			{/each}
		</div>
		<button
			class="botao-filtro"
			type="button"
			aria-label={filtroTema === 'todos' ? 'Filtrar por tema' : `Tema: ${filtroTema}`}
			title={filtroTema === 'todos' ? 'Filtrar por tema' : `Tema: ${filtroTema}`}
			aria-haspopup="dialog"
			onclick={() => folhaTemas?.showModal()}
		>
			<Icone nome="filter" tamanho={24} />
		</button>
		</div>
		{#if filtroTema !== 'todos'}
			<div class="tema-escolhido">
				<p aria-live="polite">{filtroTema}, {devFiltrados.length} {devFiltrados.length === 1 ? 'leitura' : 'leituras'}</p>
				<button class="botao-quieto" type="button" onclick={() => escolherTema('todos')}>Ver todos</button>
			</div>
		{/if}
		{#if devFiltrados.length}
			<ol class="resultados" in:troca>
				{#each devFiltrados as item (item.href + item.titulo)}
					<li>
						<a href={item.href}>
							<strong>{item.titulo}</strong>
							{#if item.detalhe}<span class="detalhe-resultado">{item.detalhe}</span>{/if}
							<span class="trecho">{#each segmentos(item.trecho) as parte}{#if parte.forte}<mark>{parte.texto}</mark>{:else}{parte.texto}{/if}{/each}</span>
						</a>
					</li>
				{/each}
			</ol>
		{:else if !buscando}
			<div class="aviso-vazio">
				<span class="icone-vazio" aria-hidden="true"><Icone nome="magnifyingGlassMinus" tamanho={44} /></span>
				<h2>Nada encontrado</h2>
				<p>
					{#if filtroLeitura && filtroData}
						Nenhum devocional com "{termoBuscado}" nesse filtro. Toque em Todas ou apague a data.
					{:else if filtroLeitura}
						Nenhum devocional com "{termoBuscado}" nesta leitura. Toque em Todas para ver as outras.
					{:else if filtroData}
						Nenhum devocional com "{termoBuscado}" nesta data. Apague a data para ver os outros dias.
					{:else}
						Nenhum devocional com "{termoBuscado}"
					{/if}
				</p>
			</div>
		{/if}
	{:else if aba === 'biblioteca' && buscandoBiblio && !achadosBiblio.length}
		<Esqueleto tipo="biblioteca" />
	{:else if (aba === 'biblia' && (referencia || resultados.length || buscando)) || (aba === 'biblioteca' && (achadosBiblio.length || buscandoBiblio))}
		<!-- Só a referência, sem nenhum versículo com o termo: o "Ir para"
		     é a resposta, e "0 resultados" em cima dele o desmentia. -->
		{#if !(aba === 'biblia' && referencia && !resultados.length && !buscando)}
		<p class="contagem" aria-live="polite">
			<span>
				{#if aba === 'biblia'}
					{resultados.length >= 300 ? 'Primeiros 300 resultados; há mais' : `${totalBiblia} ${totalBiblia === 1 ? 'resultado' : 'resultados'}`}
				{:else}
					{achadosBiblio.length >= 300 ? 'Primeiros 300 resultados; há mais' : `${achadosBiblio.length} ${achadosBiblio.length === 1 ? 'resultado' : 'resultados'}`}
				{/if}
			</span>
			{#if buscando || buscandoBiblio}<span class="esqueleto" aria-label="Buscando"></span>{/if}
		</p>
		{/if}
		{#if aba === 'biblioteca' && erros.biblioteca}
			<p class="parcial" role="alert">
				<span>Alguns livros não carregaram</span>
				<button class="botao-quieto" type="button" onclick={() => { termoNaBiblioteca = ''; achadosBiblio = []; buscarNaBiblioteca(); }}>Tentar de novo</button>
			</p>
		{/if}
		<ol class="resultados" in:troca>
			{#if aba === 'biblia' && referencia}
				<li>
					<a
						class="referencia"
						href="{base}/biblia/{referencia.livro.slug}/{referencia.capitulo}{referencia.versiculo
							? `?v=${referencia.versiculo}${referencia.versiculoFinal ? `-${referencia.versiculoFinal}` : ''}`
							: ''}"
					>
						<Icone nome="arrowRight" tamanho={18} />
						<span>
							Ir para {referencia.livro.nome}
							{referencia.capitulo}{referencia.versiculo ? `:${referencia.versiculo}${referencia.versiculoFinal ? `-${referencia.versiculoFinal}` : ''}` : ''}
						</span>
					</a>
				</li>
			{/if}
			{#if aba === 'biblioteca'}
				{#each achadosBiblio as item (item.href + item.trecho)}
					<li>
						<a href={item.href}>
							<strong>{item.titulo}</strong>
							<span class="detalhe-resultado">{item.detalhe}</span>
							<span class="trecho">{#each segmentos(item.trecho) as parte}{#if parte.forte}<mark>{parte.texto}</mark>{:else}{parte.texto}{/if}{/each}</span>
						</a>
					</li>
				{/each}
			{:else}
				{#each resultados as [slug, capitulo, versiculo, texto] (slug + capitulo + ':' + versiculo)}
					<li>
						<a href="{base}/biblia/{slug}/{capitulo}?v={versiculo}">
							<strong>{livroPorSlug(slug)?.nome} {capitulo}:{versiculo}</strong>
							<span class="trecho">{#each segmentos(texto) as parte}{#if parte.forte}<mark>{parte.texto}</mark>{:else}{parte.texto}{/if}{/each}</span>
						</a>
					</li>
				{/each}
			{/if}
		</ol>
	{:else}
		<div class="aviso-vazio">
			<span class="icone-vazio" aria-hidden="true"><Icone nome="magnifyingGlassMinus" tamanho={44} /></span>
			<h2>Nada encontrado</h2>
			<p>{aba === 'biblioteca' ? `Nenhum trecho com "${termoBuscado}" nos livros` : `Nenhum versículo com "${termoBuscado}"`}</p>
		</div>
	{/if}
</div>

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
	<div class="chips-folha">
		<button type="button" class="chip" aria-pressed={filtroTema === 'todos'} onclick={() => escolherTema('todos')}>Todos</button>
		{#each temasDev as nome}
			<button type="button" class="chip" aria-pressed={filtroTema === nome} onclick={() => escolherTema(nome)}>{nome}</button>
		{/each}
	</div>
</dialog>

<style>
	/* TabBar do tema: 14/600, escolhido na cor secondary, indicador no
	   metal, divisor embaixo, abas centradas com padding de 16. */
	.abas-busca {
		position: sticky;
		top: 56px;
		z-index: 9;
		display: flex;
		justify-content: center;
		overflow-x: auto;
		background: var(--fundo);
		border-bottom: 1px solid var(--divisor);
	}
	.abas-busca button {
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
	}
	.abas-busca button:hover { background: rgb(from var(--metal) r g b / 0.05); }
	.abas-busca button:active { background: rgb(from var(--metal) r g b / 0.12); }
	.abas-busca .ativa {
		color: var(--metal-claro);
		box-shadow: inset 0 -2px 0 var(--metal);
	}

	.busca-pagina { padding-top: 0; }
	.detalhe-resultado { display:block; color:var(--texto-suave); font-size:13px; font-style:italic; margin:2px 0 4px; }
	.filtro-data { position:relative; margin:0 0 8px; }
	.filtro-data .campo { padding-left:48px; }
	.prefixo-data { position:absolute; left:0; display:grid; place-items:center; width:48px; height:100%; color:var(--texto-suave); pointer-events:none; }
	.chips { display:flex; flex-wrap:wrap; gap:8px; margin:0 0 12px; }
	.linha-filtros { display:flex; align-items:flex-start; gap:8px; }
	.linha-filtros .chips { flex:1; }
	.botao-filtro { flex:none; display:grid; place-items:center; width:48px; height:48px; border:0; border-radius:50%; background:transparent; color:var(--metal); cursor:pointer; }
	.tema-escolhido { display:flex; align-items:center; justify-content:space-between; gap:12px; margin:0 0 12px; }
	.tema-escolhido p { margin:0; color:var(--texto-suave); }
	.atalho-tema { display:flex; justify-content:center; margin-top:16px; }
	.folha-temas { width:min(100%, 560px); margin:auto auto 0; border:0; border-radius:14px 14px 0 0; padding:12px 20px 24px; background:var(--superficie); color:var(--texto); }
	.folha-temas::backdrop { background:rgb(0 0 0 / 0.54); }
	.chips-folha { display:flex; flex-wrap:wrap; gap:8px; }
	.chip-filtro { min-height:40px; padding:0 14px; border:1px solid var(--borda); border-radius:14px; background:transparent; color:var(--texto); font:inherit; font-size:14px; cursor:pointer; }
	.chip-filtro[aria-pressed='true'] { background:var(--metal); border-color:var(--metal); color:var(--sobre-botao); font-weight:600; }
	.parcial { display:flex; align-items:center; gap:12px; margin:0 0 8px; font-size:14px; }
	.parcial span { flex:1; }
	/* Campo da busca com padding de 16 em volta. */
	form { margin: 16px 0; }
	.campo-busca {
		position: relative;
		display: flex;
		align-items: center;
	}
	.campo-busca .campo {
		padding-left: 48px;
		padding-right: 96px;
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
	/* Limpar e Buscar lado a lado sobre os 96px livres do campo. */
	.sufixos {
		position: absolute;
		right: 0;
		display: flex;
	}
	.sufixo {
		display: grid;
		place-items: center;
		width: 48px;
		height: 48px;
		border: 0;
		border-radius: 50%;
		background: transparent;
		color: var(--metal);
		cursor: pointer;
	}
	.sufixo:hover { background: rgb(from var(--metal) r g b / 0.05); }
	.sufixo:active { background: rgb(from var(--metal) r g b / 0.16); }

	.aviso {
		margin: 0 0 8px;
		font-size: 14px;
		font-weight: 600;
		color: var(--metal-claro);
	}

	/* TabernaculoAvisoVazio: ícone 44 no traço, sp16, headlineSmall,
	   sp8, bodySmall, tudo centrado com padding de 32, no meio da
	   altura que sobra abaixo da barra, das abas e do campo. */
	.aviso-vazio {
		display: grid;
		place-content: center;
		justify-items: center;
		min-height: calc(100dvh - 232px - env(safe-area-inset-top));
		padding: 32px;
		text-align: center;
	}
	.icone-vazio {
		display: grid;
		place-items: center;
		color: var(--traco);
	}
	.aviso-vazio h2 {
		margin-top: 16px;
		font-size: 19px;
	}
	.aviso-vazio p {
		margin: 8px 0 0;
		font-size: 13px;
		line-height: 1.45;
		color: var(--texto-suave);
	}

	/* Contagem: titleSmall com padding 16/0/16/8, e a barra de
	   esqueleto ao lado enquanto busca (contagem_de_achados.dart). */
	.contagem {
		display: flex;
		align-items: center;
		gap: 10px;
		margin: 0 0 8px;
		font-size: 14px;
		font-weight: 600;
		color: var(--texto-suave);
	}
	.esqueleto {
		width: 36px;
		height: 8px;
		border-radius: 3px;
		background: linear-gradient(
			90deg,
			var(--superficie-alta),
			rgb(from var(--metal) r g b / 0.28),
			var(--superficie-alta)
		);
		background-size: 200% 100%;
		animation: brilho 1.2s ease-in-out infinite;
	}
	@keyframes brilho {
		from { background-position: 100% 0; }
		to { background-position: -100% 0; }
	}
	@media (prefers-reduced-motion: reduce) {
		.esqueleto { animation: none; }
	}

	/* Cartão de referência (cartao_de_referencia.dart): seta de 18,
	   vão de 10, titleSmall no primary, padding 10/4, alvo de 48 e
	   hover metal de raio 8. */
	.resultados a.referencia {
		display: flex;
		align-items: center;
		gap: 10px;
		min-height: 48px;
		padding: 10px 4px;
		border-radius: 8px;
		color: var(--metal);
		font-size: 14px;
		font-weight: 600;
	}

	/* Lista com Divider de altura 18 entre os itens. */
	.resultados {
		list-style: none;
		margin: 0;
		padding: 0;
	}
	.resultados li { padding: 9px 0; }
	.resultados li:first-child { padding-top: 0; }
	.resultados li:not(:last-child) { border-bottom: 1px solid var(--divisor); }

	/* TabernaculoItemDeAchado: padding 4, título titleSmall na cor
	   secondary, sp4, trecho bodyMedium/1,5 em até 4 linhas. */
	.resultados a {
		display: grid;
		gap: 4px;
		padding: 4px;
		border-radius: 12px;
		color: var(--texto);
		text-decoration: none;
	}
	.resultados a:hover {
		background: rgb(from var(--metal) r g b / 0.05);
		box-shadow: inset 0 0 0 1px rgb(from var(--metal) r g b / 0.65);
	}
	.resultados a:active {
		background: rgb(from var(--metal) r g b / 0.12);
		box-shadow: inset 0 0 0 1px rgb(from var(--metal) r g b / 0.9);
	}
	.resultados strong {
		font-size: 14px;
		font-weight: 600;
		line-height: 1.4;
		color: var(--metal-claro);
	}
	.trecho {
		display: -webkit-box;
		-webkit-box-orient: vertical;
		-webkit-line-clamp: 4;
		line-clamp: 4;
		overflow: hidden;
		font-size: 15px;
		line-height: 1.5;
	}
	.trecho mark {
		background: transparent;
		color: var(--metal-claro);
		font-weight: 700;
	}
</style>
