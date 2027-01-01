<script lang="ts">
	import { base } from './base';
	import { buscarJson, resolverReferencia, type LivroCanon } from './dados';
	import Player from './Player.svelte';
	import Icone from '#lib/Icone.svelte';
	import AcoesDeLeitura from '#lib/AcoesDeLeitura.svelte';
	import Esqueleto from '#lib/Esqueleto.svelte';
	import Capa from '#lib/Capa.svelte';
	import { altura, troca } from '#lib/movimento.ts';
	import IntroducaoDeLivro from '#lib/IntroducaoDeLivro.svelte';
	import { observarUsuario } from '#lib/conta.ts';
	import { alternarDestaque, definirNotaDestaque, destaqueDe } from '#lib/estado.ts';
	import { observarRecursosDoApp, type Recursos } from '#lib/recursos.ts';
	import {
		linkDaReferencia,
		livrosDaReferencia,
		nomeNaReferencia,
		referenciaPorExtenso,
		trechosDaReferencia
	} from '#lib/referencias.ts';
	import { paresDaEpigrafe, textoDeCitacao, type ParDaEpigrafe } from '#lib/epigrafe.ts';
	import { compartilharCartao } from '#lib/cartao-imagem.ts';
	import { mostrarAviso, mostrarErro } from '#lib/aviso.ts';
	import { acompanharAudio } from '#lib/acompanhar-audio.ts';

	type Leitura = { referencia: string; versiculo: string; devocional: string };
	type ManhaNoite = { manha: Leitura; noite: Leitura };
	type Promessa = Leitura & { titulo: string };
	// c: comentário; v: referência do versículo (texto vem da Bíblia);
	// e: Escritura em tradução própria, com ou sem o v que a numera.
	type BlocoInterprete = { c?: string; v?: string; e?: string };
	type Interprete = { manha: { titulo: string; referencia: string; blocos: BlocoInterprete[] }; noite: { titulo: string; referencia: string; blocos: BlocoInterprete[] } };
	type Escolha = 'manha' | 'promessas' | 'noite';

	let {
		chave,
		titulo,
		leituraInicial,
		livroInicial,
		comData = false
	}: {
		chave: string;
		titulo: string;
		leituraInicial?: Escolha;
		livroInicial?: 'manha-e-noite' | 'interprete';
		/** Entrada com data no endereço: Manhã e Noite nasce aberto. */
		comData?: boolean;
	} = $props();

	// Alternador do Flutter: Manhã, Promessas de Deus, Noite, nesta ordem,
	// abrindo na leitura da hora, ou na que o link pediu (?leitura=).
	// svelte-ignore state_referenced_locally
	let escolha = $state<Escolha>(
		leituraInicial ?? (new Date().getHours() < 18 ? 'manha' : 'noite')
	);
	// Estado inicial dos blocos (devocional_controlador.dart): pela aba,
	// sem data e sem livro, os dois recolhidos; com data, Manhã e Noite
	// aberto; ?livro= abre o bloco dele e fecha o outro.
	// svelte-ignore state_referenced_locally
	let blocosAbertos = $state({
		manhaENoite:
			livroInicial === 'interprete' ? false : livroInicial === 'manha-e-noite' ? true : comData,
		interprete: livroInicial === 'interprete'
	});
	let recursos = $state<Recursos>({});
	$effect(() => observarRecursosDoApp((r) => (recursos = r)));

	// Acompanhamento do áudio do devocional (Felipe, 01/01/2027), o
	// mesmo do capítulo da Bíblia: ao iniciar desce ao início do
	// texto da leitura tocando e acompanha proporcional ao tempo.
	// Ações abertas por cima esperam, como a folha do versículo.
	$effect(() =>
		acompanharAudio({
			chaves: () => [
				`devocionais/manha_e_noite/manha/${chave}.mp3`,
				`devocionais/manha_e_noite/noite/${chave}.mp3`,
				`devocionais/promessas_de_deus/${chave}.mp3`,
				`devocionais/o_interprete/manha/${chave}.mp3`,
				`devocionais/o_interprete/noite/${chave}.mp3`
			],
			texto: (audio) =>
				document.querySelector(`[data-texto-do-audio="${CSS.escape(audio)}"]`),
			// Ao iniciar: desce para o cartão e depois para a
			// primeira linha do texto (Felipe, 01/01/2027).
			etapas: (audio) => {
				const cartao = document.querySelector(
					`[data-cartao-do-audio="${CSS.escape(audio)}"]`
				);
				const texto = document.querySelector(
					`[data-texto-do-audio="${CSS.escape(audio)}"]`
				);
				const primeiraLinha = texto?.querySelector('p, h3') ?? texto;
				return [cartao, primeiraLinha].filter(
					(elemento): elemento is Element => !!elemento
				);
			},
			bloqueado: () => acoesAbertas
		})
	);

	const ativa = (leitura: Escolha) =>
		recursos[
			leitura === 'manha' ? 'manhaAtivo' : leitura === 'noite' ? 'noiteAtivo' : 'promessasAtivo'
		] !== false;
	const leiturasAtivas = $derived(
		(['manha', 'promessas', 'noite'] as Escolha[]).filter(ativa)
	);
	const interpreteAtivo = $derived(recursos.interpreteAtivo !== false);
	// Intérprete desligado remove os blocos: introdução e cartão direto.
	const temBlocos = $derived(escolha !== 'promessas' && interpreteAtivo);

	// A URL acompanha chip e bloco, sem empilhar histórico: livro só
	// quando há blocos, nunca em Promessas.
	function sincronizarUrl() {
		const parametros = new URLSearchParams({ leitura: escolha });
		if (temBlocos) {
			if (blocosAbertos.interprete) parametros.set('livro', 'interprete');
			else if (blocosAbertos.manhaENoite) parametros.set('livro', 'manha-e-noite');
		}
		window.history.replaceState(null, '', `${window.location.pathname}?${parametros}`);
	}
	function trocarEscolha(nova: Escolha) {
		escolha = nova;
		sincronizarUrl();
	}
	function alternarBloco(bloco: 'manhaENoite' | 'interprete') {
		blocosAbertos[bloco] = !blocosAbertos[bloco];
		sincronizarUrl();
	}

	// Cada leitura carrega por si: a falha de Promessas não bloqueia
	// Manhã e Noite nem o Intérprete, e vice-versa.
	let manhaNoite = $state<ManhaNoite | null>(null);
	let erroManhaNoite = $state(false);
	let tentativaManhaNoite = $state(0);
	let promessa = $state<Promessa | null>(null);
	let erroPromessa = $state(false);
	let tentativaPromessa = $state(0);
	let interprete = $state<Interprete | null>(null);
	let erroInterprete = $state(false);
	let tentativaInterprete = $state(0);
	// Texto dos versículos do Intérprete, da Bíblia já servida em
	// /dados/biblia/<slug>/<capítulo>.json: chave "slug/capítulo/versículo".
	let versiculos = $state<Record<string, string>>({});
	let pares = $state<Record<string, ParDaEpigrafe[]>>({});

	$effect(() => {
		void tentativaManhaNoite;
		let vivo = true;
		erroManhaNoite = false;
		buscarJson<ManhaNoite>(`/dados/devocionais/manha_noite/${chave}.json`)
			.then(async (dados) => {
				if (!vivo) return;
				manhaNoite = dados;
				pares = {
					...pares,
					manha: await paresDaEpigrafe(dados.manha),
					noite: await paresDaEpigrafe(dados.noite)
				};
			})
			.catch(() => {
				if (vivo) erroManhaNoite = true;
			});
		return () => {
			vivo = false;
		};
	});
	$effect(() => {
		void tentativaPromessa;
		let vivo = true;
		erroPromessa = false;
		buscarJson<Promessa>(`/dados/devocionais/promessas/${chave}.json`)
			.then(async (dados) => {
				if (!vivo) return;
				promessa = dados;
				pares = { ...pares, promessas: await paresDaEpigrafe(dados) };
			})
			.catch(() => {
				if (vivo) erroPromessa = true;
			});
		return () => {
			vivo = false;
		};
	});
	$effect(() => {
		void tentativaInterprete;
		let vivo = true;
		erroInterprete = false;
		buscarJson<Interprete>(`/dados/devocionais/interprete/${chave}.json`)
			.then(async (dados) => {
				if (!vivo) return;
				interprete = dados;
				await carregarVersiculos(dados);
			})
			.catch(() => {
				if (vivo) erroInterprete = true;
			});
		return () => {
			vivo = false;
		};
	});

	// Um pedido por capítulo citado, dos dois períodos: trocar de Manhã
	// para Noite não espera rede de novo.
	async function carregarVersiculos(inter: Interprete) {
		const capitulos = new Map<string, { slug: string; capitulo: number }>();
		for (const periodo of ['manha', 'noite'] as const) {
			for (const bloco of inter[periodo].blocos) {
				if (!bloco.v || bloco.e) continue;
				const resolvida = resolverReferencia(bloco.v);
				if (resolvida) {
					capitulos.set(`${resolvida.livro.slug}/${resolvida.capitulo}`, {
						slug: resolvida.livro.slug,
						capitulo: resolvida.capitulo
					});
				}
			}
		}
		const textos: Record<string, string> = {};
		await Promise.all(
			[...capitulos.values()].map(async ({ slug, capitulo }) => {
				const dados = await buscarJson<{ versiculos: Record<string, string> }>(
					`/dados/biblia/${slug}/${capitulo}.json`
				).catch(() => null);
				if (!dados) return;
				for (const [numero, texto] of Object.entries(dados.versiculos)) {
					textos[`${slug}/${capitulo}/${numero}`] = texto;
				}
			})
		);
		versiculos = textos;
	}

	function textoDoVersiculo(referencia: string): string | undefined {
		const resolvida = resolverReferencia(referencia);
		return resolvida?.versiculo
			? versiculos[`${resolvida.livro.slug}/${resolvida.capitulo}/${resolvida.versiculo}`]
			: undefined;
	}

	// O link de Ler tudo do Intérprete pousa no bloco dele, não no topo.
	// svelte-ignore state_referenced_locally
	const pousarNoInterprete = livroInicial === 'interprete';
	$effect(() => {
		if (pousarNoInterprete && interprete) {
			document.getElementById('bloco-interprete')?.scrollIntoView({ block: 'start' });
		}
	});

	function paragrafos(texto: string): string[] {
		return texto.split(/\n{2,}/).map((p) => p.trim()).filter(Boolean);
	}

	// Devocional.texto do Flutter: linha em branco separa os blocos, e o
	// bloco com quebra simples é estrofe, desenhada centralizada.
	function blocosDeTexto(texto: string): { texto: string; estrofe: boolean }[] {
		return paragrafos(texto).map((bloco) => ({
			texto: bloco,
			estrofe: bloco.includes('\n')
		}));
	}

	// dataLonga do Flutter a partir da chave dia-mês: "30 de dezembro".
	const meses = [
		'janeiro', 'fevereiro', 'março', 'abril', 'maio', 'junho',
		'julho', 'agosto', 'setembro', 'outubro', 'novembro', 'dezembro'
	];
	const dataLonga = $derived.by(() => {
		const [dia, mes] = chave.split('-').map(Number);
		return dia && mes ? `${dia} de ${meses[mes - 1]}` : '';
	});

	const nomes: Record<Escolha, string> = {
		manha: 'Devocional da manhã',
		noite: 'Devocional da noite',
		promessas: 'Promessas de Deus'
	};
	const icones: Record<Escolha, 'solidSun' | 'solidMoon' | 'dove'> = {
		manha: 'solidSun',
		noite: 'solidMoon',
		promessas: 'dove'
	};

	function linkDaLeitura(leitura: Escolha, livro?: 'interprete'): string {
		const [dia, mes] = chave.split('-').map(Number);
		return `${window.location.origin}${base}/devocional/${mes}-${dia}?leitura=${leitura}${livro ? `&livro=${livro}` : ''}`;
	}

	// textoDoDevocional do Flutter: nome da leitura e data, título de
	// Promessas, citação, comentário e o link que reabre o dia certo.
	function textoDoDevocional(
		leitura: Escolha,
		dados: Leitura,
		tituloDaPromessa?: string
	): string {
		return [
			`${nomes[leitura]}\n${dataLonga}`,
			tituloDaPromessa,
			textoDeCitacao(pares[leitura] ?? []),
			dados.devocional,
			linkDaLeitura(leitura)
		]
			.filter(Boolean)
			.join('\n\n');
	}

	let logado = $state(false);
	let acoesAbertas = $state(false);
	let acaoAtual = $state<{
		titulo: string;
		texto: string;
		textoCompleto: string;
		link: string;
		cartao: { texto: string; referencia: string };
		slug: string;
		dia: number;
	} | null>(null);
	let versaoDestaques = $state(0);
	$effect(() => {
		let cancelar: (() => void) | undefined;
		observarUsuario((u) => (logado = u !== null)).then((fn) => (cancelar = fn));
		return () => cancelar?.();
	});

	function abrirAcoes(
		tituloCartao: string,
		leitura: Escolha,
		dados: Leitura,
		tituloDaPromessa?: string
	) {
		const [dia, mes] = chave.split('-').map(Number);
		acaoAtual = {
			titulo: tituloCartao,
			texto: textoDeCitacao(pares[leitura] ?? []) || dados.devocional,
			textoCompleto: textoDoDevocional(leitura, dados, tituloDaPromessa),
			link: linkDaLeitura(leitura),
			cartao: {
				texto: textoDeCitacao(pares[leitura] ?? []),
				referencia: `${nomes[leitura]}, ${dataLonga}`
			},
			slug: `devocional_${leitura}`,
			dia: mes * 100 + dia
		};
		acoesAbertas = true;
	}

	function destaqueAtual(slug: string) {
		void versaoDestaques;
		const [dia, mes] = chave.split('-').map(Number);
		return logado ? destaqueDe(slug, mes * 100 + dia, 0) : undefined;
	}

	// Compartilhar do Intérprete: cartão-imagem com o título, e o texto
	// com nome, data, título, passagens e o link do bloco dele.
	async function compartilharInterprete(periodo: 'manha' | 'noite') {
		if (!interprete) return;
		const leitura = interprete[periodo];
		const nome = `O Intérprete, ${periodo === 'manha' ? 'manhã' : 'noite'}`;
		const link = linkDaLeitura(periodo, 'interprete');
		const texto = [
			`${nome}\n${dataLonga}`,
			`${leitura.titulo}\n${referenciaPorExtenso(leitura.referencia)}`,
			link
		].join('\n\n');
		try {
			const resultado = await compartilharCartao({
				texto: `"${leitura.titulo}"`,
				referencia: `${nome}, ${dataLonga}`,
				link,
				textoParaAcompanhar: texto
			});
			if (resultado === 'copiado') mostrarAviso('Texto copiado');
		} catch (erro) {
			if (erro instanceof Error && erro.name === 'AbortError') return;
			mostrarErro('Não foi possível compartilhar. Copie o texto e envie pelo aplicativo que quiser.');
		}
	}

	// Introdução de cada livro citado na leitura, na ordem em que
	// aparecem, antes do cartão.
	const livrosDaLeitura = $derived.by<LivroCanon[]>(() => {
		const referencia =
			escolha === 'promessas' ? promessa?.referencia : manhaNoite?.[escolha].referencia;
		return referencia ? livrosDaReferencia(referencia) : [];
	});
	const livrosDoInterprete = $derived.by<LivroCanon[]>(() => {
		if (escolha === 'promessas' || !interprete) return [];
		return livrosDaReferencia(interprete[escolha].referencia);
	});

	// Cabeçalho de capítulo do Intérprete quando o capítulo muda.
	function cabecalhoDoBloco(blocos: BlocoInterprete[], indice: number): string | null {
		const atual = blocos[indice]?.v;
		if (!atual) return null;
		const resolvida = resolverReferencia(atual);
		if (!resolvida) return null;
		for (let i = indice - 1; i >= 0; i--) {
			const anterior = blocos[i]?.v;
			if (!anterior) continue;
			const outra = resolverReferencia(anterior);
			return outra && outra.livro.slug === resolvida.livro.slug && outra.capitulo === resolvida.capitulo
				? null
				: `${nomeNaReferencia(resolvida.livro)} ${resolvida.capitulo}`;
		}
		return `${nomeNaReferencia(resolvida.livro)} ${resolvida.capitulo}`;
	}
</script>

<svelte:head>
	<title>{titulo} | Tabernáculo</title>
	<meta name="description" content="Manhã e Noite e Promessas de Deus, de Charles Spurgeon, para {titulo}." />
	<meta property="og:title" content="{titulo} | Tabernáculo" />
</svelte:head>

{#snippet introducoes(livros: LivroCanon[])}
	{#each livros as livro (livro.slug)}
		<IntroducaoDeLivro {livro} />
	{/each}
{/snippet}

<!-- TabernaculoAssinaturaDeSpurgeon: tinta de uma cor só, tingida pelo
     tema (máscara no metal claro), para não sumir no pergaminho. -->
{#snippet assinatura()}
	<span
		class="assinatura"
		role="img"
		aria-label="Assinatura de Charles Spurgeon"
		style="--assinatura: url('{base}/capas/assinatura_spurgeon.webp')"
	></span>
{/snippet}

<!-- TabernaculoCartaoDeLeitura: capa e título com a epígrafe ao lado,
     uma linha por versículo-base, filete, voz, texto e assinatura. O
     texto favoritado ganha fundo e fio do metal, com a nota embaixo. -->
{#snippet cartaoDeLeitura(
	tituloCartao: string,
	capa: string,
	caminhoAudio: string,
	tituloAudio: string,
	leitura: Escolha,
	dados: Leitura,
	tituloDaPromessa?: string
)}
	{let destaque = $derived(destaqueAtual(`devocional_${leitura}`))}
	<section class="cartao cartao-leitura" aria-label={tituloCartao} data-cartao-do-audio={caminhoAudio}>
		<div class="leitura-topo">
			<Capa classe="capa-leitura" src="{base}/capas/{capa}" />
			<div class="leitura-cabecalho">
				<h2>{tituloCartao}</h2>
				{#each pares[leitura]?.length ? pares[leitura] : dados.referencia || dados.versiculo ? [{ referencia: dados.referencia, versiculo: dados.versiculo, href: '' }] : [] as par}
					<p class="epigrafe">
						{#if par.versiculo}<span class="epigrafe-texto">"{par.versiculo}"</span> {/if}{#if par.referencia}
							{#if par.href}<a
									class="epigrafe-referencia"
									href={par.href}
									aria-label="Abrir {par.referencia} na Bíblia">{par.referencia}</a
								>{:else}<span class="epigrafe-referencia">{par.referencia}</span>{/if}
						{/if}
					</p>
				{/each}
			</div>
		</div>
		<hr class="filete-metal leitura-filete" />
		<Player caminho={caminhoAudio} titulo={tituloAudio} />
		<div
			data-texto-do-audio={caminhoAudio}
			class={['texto', 'texto-acionavel', { favoritado: Boolean(destaque) }]}
			role="presentation"
			onclick={() => abrirAcoes(tituloCartao, leitura, dados, tituloDaPromessa)}
		>
			<!-- O texto segue texto para o leitor de tela; teclado e leitor
			     abrem as ações por este botão, e o clique sobe até o bloco. -->
			<button class="so-leitor" type="button" aria-label="Ações de {tituloCartao}"></button>
			{#each blocosDeTexto(dados.devocional) as bloco}
				<p class={{ estrofe: bloco.estrofe }}>{bloco.texto}</p>
			{/each}
			{#if destaque?.nota}
				<p class="nota-do-texto" in:altura>{destaque.nota}</p>
			{/if}
		</div>
		{@render assinatura()}
	</section>
{/snippet}

{#snippet leituraManhaNoite(periodo: 'manha' | 'noite')}
	{#if manhaNoite}
		{@render cartaoDeLeitura(
			`Devocional ${periodo === 'manha' ? 'da manhã' : 'da noite'}, ${dataLonga}`,
			'capa_manha_e_noite.webp',
			`devocionais/manha_e_noite/${periodo}/${chave}.mp3`,
			`Manhã e Noite, ${periodo === 'manha' ? 'manhã' : 'noite'}`,
			periodo,
			manhaNoite[periodo]
		)}
	{/if}
{/snippet}

<!-- TabernaculoCartaoDoInterprete: mesma gramática, passagens no lugar da
     epígrafe, versículos com o texto da Bíblia e comentários em caixa de
     citação sem fundo, assinatura e Compartilhar no fim. -->
{#snippet leituraInterprete(periodo: 'manha' | 'noite')}
	{#if interprete}
		{let leitura = $derived(interprete[periodo])}
		<section class="cartao cartao-leitura" aria-label={leitura.titulo} data-cartao-do-audio="devocionais/o_interprete/{periodo}/{chave}.mp3">
			<div class="leitura-topo">
				<Capa classe="capa-leitura" src="{base}/capas/capa_o_interprete.webp" />
				<div class="leitura-cabecalho">
					<h2>{leitura.titulo}</h2>
					<p class="passagens">
						{#each trechosDaReferencia(leitura.referencia) as passagem, indice}
							{#if indice > 0}<br />{/if}<a
								class="epigrafe-referencia"
								href={linkDaReferencia(passagem)}
								aria-label="Abrir {referenciaPorExtenso(passagem)} na Bíblia"
								>{referenciaPorExtenso(passagem)}</a
							>
						{/each}
					</p>
				</div>
			</div>
			<hr class="filete-metal leitura-filete" />
			<Player caminho="devocionais/o_interprete/{periodo}/{chave}.mp3" titulo="O Intérprete, {periodo === 'manha' ? 'manhã' : 'noite'}" />
			<div class="blocos-interprete" data-texto-do-audio="devocionais/o_interprete/{periodo}/{chave}.mp3">
				{#each leitura.blocos as bloco, indice}
					{#if cabecalhoDoBloco(leitura.blocos, indice)}
						<h3 class="capitulo-interprete">{cabecalhoDoBloco(leitura.blocos, indice)}</h3>
					{/if}
					{#if bloco.c}
						<div class="comentario" aria-label="Comentário de Spurgeon">
							{#each blocosDeTexto(bloco.c) as trecho}
								<p class={{ estrofe: trecho.estrofe }}>{trecho.texto}</p>
							{/each}
						</div>
					{:else if bloco.v}
						{let resolvida = $derived(resolverReferencia(bloco.v))}
						{let texto = $derived(bloco.e ?? textoDoVersiculo(bloco.v))}
						<p class="versiculo-interprete">
							{#if resolvida?.versiculo}<span class="numero-versiculo">{resolvida.versiculo} </span>{/if}{#if texto}{texto}{:else}<a
									href={linkDaReferencia(bloco.v)}
									>{referenciaPorExtenso(bloco.v)}</a
								>{/if}
						</p>
					{:else if bloco.e}
						<p class="versiculo-interprete">{bloco.e}</p>
					{/if}
				{/each}
			</div>
			{@render assinatura()}
			<div class="compartilhar">
				<button class="botao-quieto" type="button" onclick={() => compartilharInterprete(periodo)}>
					<Icone nome="arrowUpFromBracket" tamanho={16} />
					Compartilhar
				</button>
			</div>
		</section>
	{/if}
{/snippet}

{#snippet esperaOuErro(falhou: boolean, aoTentar: () => void)}
	<section class="cartao cartao-espera" aria-live="polite">
		{#if falhou}
			<p role="alert">Não foi possível carregar esta leitura</p>
			<div class="ler-tudo">
				<button class="botao-quieto" type="button" onclick={aoTentar}>Tentar de novo</button>
			</div>
		{:else}
			<Esqueleto tipo="leitura" />
		{/if}
	</section>
{/snippet}

{#if acaoAtual}
	{let atual = $derived(acaoAtual)}
	{let destaque = $derived.by(() => {
		void versaoDestaques;
		return logado ? destaqueDe(atual.slug, atual.dia, 0) : undefined;
	})}
	<AcoesDeLeitura
		bind:aberto={acoesAbertas}
		titulo={atual.titulo}
		texto={atual.texto}
		textoCompleto={atual.textoCompleto}
		link={atual.link}
		cartao={atual.cartao}
		{logado}
		favoritado={Boolean(destaque)}
		notaInicial={destaque?.nota ?? ''}
		aoFavoritar={() => { alternarDestaque(atual.slug, atual.dia, 0); versaoDestaques++; }}
		aoAnotar={(nota) => { definirNotaDestaque(atual.slug, atual.dia, 0, nota); versaoDestaques++; }}
	/>
{/if}

<!-- Alternador só com as leituras ativas, e some com uma ou nenhuma. -->
{#if leiturasAtivas.length > 1}
	<div class="alternador" role="group" aria-label="Leitura do dia">
		{#each leiturasAtivas as leitura}
			<button
				class="chip"
				type="button"
				aria-pressed={escolha === leitura}
				onclick={() => trocarEscolha(leitura)}
			>
				{leitura === 'manha' ? 'Manhã' : leitura === 'noite' ? 'Noite' : 'Promessas de Deus'}
			</button>
		{/each}
	</div>
{/if}

{#key escolha}
<div in:troca={{ y: 0 }}>
{#if !ativa(escolha)}
	<!-- Leitura desativada: aviso vazio, as outras continuam no alternador. -->
	<section class="cartao cartao-vazio" aria-label={nomes[escolha]}>
		<span class="vazio-icone"><Icone nome={icones[escolha]} tamanho={32} /></span>
		<h2>{nomes[escolha]}</h2>
		<p>Esta leitura está desativada temporariamente. As outras continuam no alternador acima.</p>
	</section>
{:else if escolha === 'promessas'}
	{#if promessa}
		{@render introducoes(livrosDaLeitura)}
		{@render cartaoDeLeitura(
			promessa.titulo,
			'capa_promessas_de_deus_dbf.webp',
			`devocionais/promessas_de_deus/${chave}.mp3`,
			'Promessas de Deus',
			'promessas',
			promessa,
			promessa.titulo
		)}
	{:else}
		{@render esperaOuErro(erroPromessa, () => tentativaPromessa++)}
	{/if}
{:else if !temBlocos}
	<!-- Intérprete desligado: introdução e cartão direto, sem blocos. -->
	{#if manhaNoite}
		{@render introducoes(livrosDaLeitura)}
		{@render leituraManhaNoite(escolha)}
	{:else}
		{@render esperaOuErro(erroManhaNoite, () => tentativaManhaNoite++)}
	{/if}
{:else}
	<!-- Manhã e Noite dividem a tela em dois blocos expansíveis
	     independentes: Manhã e Noite e O Intérprete, cada um com as
	     introduções dos livros da sua leitura antes do cartão, e a sua
	     própria espera e erro. -->
	<div class="bloco">
		<button class="bloco-cabecalho" type="button" aria-expanded={blocosAbertos.manhaENoite} onclick={() => alternarBloco('manhaENoite')}>
			<span class="bloco-icone"><Icone nome="solidSun" tamanho={24} /></span>
			<span class="bloco-titulo">Manhã e Noite</span>
			<span class={["chevron", { aberta: blocosAbertos.manhaENoite }]}>
				<Icone nome="chevronDown" tamanho={24} />
			</span>
		</button>
		{#if blocosAbertos.manhaENoite}
			<div transition:altura>
			{#if manhaNoite}
				{@render introducoes(livrosDaLeitura)}
				{@render leituraManhaNoite(escolha)}
			{:else}
				{@render esperaOuErro(erroManhaNoite, () => tentativaManhaNoite++)}
			{/if}
			</div>
		{/if}
	</div>

	<div class="bloco" id="bloco-interprete">
		<button class="bloco-cabecalho" type="button" aria-expanded={blocosAbertos.interprete} onclick={() => alternarBloco('interprete')}>
			<span class="bloco-icone"><Icone nome="bookOpen" tamanho={24} /></span>
			<span class="bloco-titulo">O Intérprete</span>
			<span class={["chevron", { aberta: blocosAbertos.interprete }]}>
				<Icone nome="chevronDown" tamanho={24} />
			</span>
		</button>
		{#if blocosAbertos.interprete}
			<div transition:altura>
			{#if interprete}
				{@render introducoes(livrosDoInterprete)}
				{@render leituraInterprete(escolha)}
			{:else}
				{@render esperaOuErro(erroInterprete, () => tentativaInterprete++)}
			{/if}
			</div>
		{/if}
	</div>
{/if}
</div>
{/key}

<style>
	/* TabernaculoAlternadorDeLeitura: Wrap centrado, respiro de 8, 16 até o
	   conteúdo. O chip visual do Material é mais baixo que o alvo de 48. */
	.alternador {
		display: flex;
		flex-wrap: wrap;
		justify-content: center;
		gap: 8px;
		margin: 0 0 16px;
	}
	.alternador .chip {
		min-height: 40px;
		padding: 8px 16px;
		white-space: nowrap;
	}

	/* TabernaculoSecaoExpansivel: sem cartão, tilePadding zero, ícone numa
	   caixa de 28, título headlineSmall, chevron do metal. */
	.bloco-cabecalho {
		display: flex;
		align-items: center;
		gap: 16px;
		width: 100%;
		min-height: 56px;
		padding: 0;
		border: 0;
		background: transparent;
		color: var(--metal);
		cursor: pointer;
		text-align: left;
	}
	.bloco-icone {
		flex: none;
		display: grid;
		place-items: center;
		width: 28px;
	}
	.bloco-titulo {
		flex: 1;
		font-family: 'Cinzel', serif;
		font-size: 19px;
		font-weight: 600;
		line-height: 1.25;
	}
	.chevron {
		flex: none;
		display: grid;
		place-items: center;
		color: var(--metal);
		transition: transform 0.22s ease-out;
	}
	.chevron.aberta {
		transform: rotate(180deg);
	}

	/* TabernaculoCartaoDeLeitura / DoInterprete: padding de 20. */
	/* Aviso vazio da leitura desativada. */
	.cartao-vazio {
		padding: 32px 20px;
		text-align: center;
	}
	.vazio-icone {
		display: grid;
		place-items: center;
		margin-bottom: 12px;
		color: var(--metal);
	}
	.cartao-vazio h2 {
		font-size: 19px;
	}
	.cartao-vazio p {
		margin: 8px auto 0;
		max-width: 420px;
		font-size: 15px;
		line-height: 1.6;
		color: var(--texto-suave);
	}

	.cartao-leitura {
		padding: 20px;
	}
	:global(.leitura-topo) {
		display: flex;
		align-items: flex-start;
		gap: 14px;
	}
	:global(.capa-leitura) {
		flex: none;
		height: 130px;
		aspect-ratio: 3 / 4;
		object-fit: cover;
		border-radius: 4px;
	}
	.leitura-cabecalho {
		flex: 1;
		min-width: 0;
	}
	.leitura-cabecalho h2 {
		font-size: 22px;
	}
	.epigrafe {
		margin: 10px 0 0;
	}
	.passagens {
		margin: 0;
	}
	.passagens .epigrafe-referencia {
		margin-left: 0;
	}
	.epigrafe-texto {
		font-size: calc(17px * var(--escala-leitura, 1));
		font-style: italic;
		line-height: 1.7;
		color: var(--metal-claro);
	}
	/* Referência da epígrafe: titleSmall na cor de destaque, caixa-alta. */
	/* Sublinhada sempre, como a _ReferenciaDaCitacao do Flutter: não depende
	   só da cor para parecer clicável. Sem letter-spacing. */
	.epigrafe-referencia {
		margin-left: 0.35em;
		font-size: 14px;
		font-weight: 600;
		line-height: 1.7;
		text-transform: uppercase;
		color: var(--metal-claro);
		text-decoration: underline;
	}
	span.epigrafe-referencia {
		text-decoration: none;
	}
	.leitura-filete {
		margin: 14px 0;
	}
	/* Recuo do TabernaculoParagrafoDeLivro: 10 à esquerda, 4 dos outros
	   lados, em volta do texto inteiro. */
	.texto {
		margin-top: 14px;
		padding: 4px 4px 4px 10px;
	}
	/* Favoritado: fundo mais alto e fio do metal à esquerda; a nota vai
	   embaixo, em itálico suave (TabernaculoParagrafoDeLivro). */
	.texto.favoritado {
		background: var(--superficie-alta);
		border-left: 3px solid var(--metal-claro);
		border-radius: 0 10px 10px 0;
	}
	.texto .nota-do-texto {
		margin: 0;
		font-size: 14px;
		font-style: italic;
		line-height: 1.55;
		color: var(--texto-suave);
	}
	.texto p {
		margin: 0 0 12px;
		font-size: 17px;
		line-height: 1.7;
		text-wrap: pretty;
		white-space: pre-line;
	}
	.texto p.estrofe,
	.comentario p.estrofe {
		text-align: center;
	}
	.assinatura {
		display: block;
		width: 80px;
		height: 40px;
		margin: 8px auto 0;
		background: var(--metal-claro);
		-webkit-mask-image: var(--assinatura);
		mask-image: var(--assinatura);
		-webkit-mask-size: contain;
		mask-size: contain;
		-webkit-mask-repeat: no-repeat;
		mask-repeat: no-repeat;
		-webkit-mask-position: center;
		mask-position: center;
	}
	.compartilhar {
		display: flex;
		align-items: center;
		justify-content: flex-end;
		gap: 8px;
		margin-top: 8px;
	}
	.ler-tudo {
		display: flex;
		justify-content: flex-end;
		margin-top: 10px;
	}
	.cartao-espera {
		padding: 20px;
	}
	.cartao-espera p {
		margin: 0;
		font-size: 15px;
		line-height: 1.6;
	}

	.blocos-interprete {
		margin-top: 14px;
	}
	.capitulo-interprete {
		margin: 0;
		padding: 8px 0;
		font-family: 'Montserrat', sans-serif;
		font-size: 14px;
		font-weight: 600;
		color: var(--metal);
	}
	/* Comentário: caixa de citação sem fundo, fio de 3 e recuo de 12. */
	.comentario {
		margin-bottom: 12px;
		padding-left: 12px;
		border-left: 3px solid var(--metal);
	}
	.comentario p {
		margin: 0 0 12px;
		font-size: calc(15px * var(--escala-leitura, 1));
		font-style: italic;
		line-height: 1.6;
		white-space: pre-line;
	}
	.comentario p:last-child {
		margin-bottom: 0;
	}
	.versiculo-interprete {
		margin: 0 0 12px;
		font-size: 17px;
		line-height: 1.7;
	}
	.versiculo-interprete a {
		color: var(--texto);
		text-decoration: none;
	}
	.versiculo-interprete a:hover {
		text-decoration: underline;
	}
	.numero-versiculo {
		font-size: calc(12px * var(--escala-rotulo));
		font-weight: 700;
		color: var(--metal);
	}

	@media (min-width: 720px) {
		:global(.capa-leitura) {
			height: 182px;
		}
	}
	@media (prefers-reduced-motion: reduce) {
		.chevron {
			transition: none;
		}
	}
	.texto-acionavel:has(> .so-leitor:focus-visible) {
		outline: 2px solid var(--metal);
		outline-offset: 2px;
	}
	.texto-acionavel {
		position: relative;
		transition: background-color 200ms cubic-bezier(0.33, 1, 0.68, 1), box-shadow 200ms cubic-bezier(0.33, 1, 0.68, 1); cursor: pointer; }
</style>
