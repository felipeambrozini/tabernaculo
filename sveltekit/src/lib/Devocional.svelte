<script lang="ts">
	import { base } from './base';
	import { buscarJson, resolverReferencia, type LivroCanon } from './dados';
	import Player from './Player.svelte';
	import Icone from '#lib/Icone.svelte';
	import AcoesDeLeitura from '#lib/AcoesDeLeitura.svelte';
	import Esqueleto from '#lib/Esqueleto.svelte';
	import { observarUsuario } from '#lib/conta.ts';
	import { alternarDestaque, definirNotaDestaque, destaqueDe } from '#lib/estado.ts';
	import { observarRecursosDoApp, type Recursos } from '#lib/recursos.ts';

	type Leitura = { referencia: string; versiculo: string; devocional: string };
	type ManhaNoite = { manha: Leitura; noite: Leitura };
	type Promessa = Leitura & { titulo: string };
	// c: comentário; v: referência do versículo (texto vem da Bíblia);
	// e: Escritura em tradução própria, com ou sem o v que a numera.
	type BlocoInterprete = { c?: string; v?: string; e?: string };
	type Interprete = { manha: { titulo: string; referencia: string; blocos: BlocoInterprete[] }; noite: { titulo: string; referencia: string; blocos: BlocoInterprete[] } };
	type Introducao = {
		quote?: string;
		quoteSource?: string;
		sections: { heading: string; body: string }[];
	};
	type Escolha = 'manha' | 'promessas' | 'noite';

	let {
		chave,
		titulo,
		leituraInicial,
		livroInicial
	}: {
		chave: string;
		titulo: string;
		leituraInicial?: Escolha;
		livroInicial?: 'manha-e-noite' | 'interprete';
	} = $props();
	let manhaNoite = $state<ManhaNoite | null>(null);
	let promessa = $state<Promessa | null>(null);
	let interprete = $state<Interprete | null>(null);
	let erro = $state('');
	let carregando = $state(true);
	// Alternador do Flutter: Manhã, Promessas de Deus, Noite, nesta ordem,
	// abrindo na leitura da hora, ou na que o link pediu (?leitura=).
	// svelte-ignore state_referenced_locally
	let escolha = $state<Escolha>(
		leituraInicial ?? (new Date().getHours() < 18 ? 'manha' : 'noite')
	);
	// Blocos independentes, como os ExpansionTile do Flutter: os dois
	// abertos, os dois fechados, ou um de cada. O link (?livro=interprete)
	// abre o bloco dele e fecha o outro, como o livroInicial de lá.
	// svelte-ignore state_referenced_locally
	let blocosAbertos = $state({
		manhaENoite: livroInicial !== 'interprete',
		interprete: livroInicial === 'interprete'
	});
	// Texto dos versículos do Intérprete, da Bíblia já servida em
	// /dados/biblia/<slug>/<capítulo>.json: chave "slug/capítulo/versículo".
	let versiculos = $state<Record<string, string>>({});
	let avisoCompartilhar = $state('');
	let introducoes = $state<Record<string, Introducao | null>>({});
	let introducaoAberta = $state<string | null>(null);
	let logado = $state(false);
	let acoesAbertas = $state(false);
	let acaoAtual = $state<{ titulo: string; texto: string; link: string; slug: string; dia: number } | null>(null);
	let versaoDestaques = $state(0);
	let recursos = $state<Recursos>({});
	$effect(() => observarRecursosDoApp((r) => (recursos = r)));
	$effect(() => {
		let cancelar: (() => void) | undefined;
		observarUsuario((u) => (logado = u !== null)).then((fn) => (cancelar = fn));
		return () => cancelar?.();
	});
	function abrirAcoes(titulo: string, leitura: Leitura, nomeLeitura: string, slug: string) {
		const [dia, mes] = chave.split('-').map(Number);
		const link = `${window.location.origin}${base}/devocional/${mes}-${dia}?leitura=${slug.replace('devocional_', '')}`;
			acaoAtual = {
				titulo,
				texto: `${nomeLeitura}, ${dataLonga}\n\n${leitura.versiculo ? `"${leitura.versiculo}" ${referenciaPorExtenso(leitura.referencia)}\n\n` : ''}${leitura.devocional}`,
				link,
				slug,
				dia: mes * 100 + dia
		};
		acoesAbertas = true;
	}

	let tentativa = $state(0);
	$effect(() => {
		void tentativa;
		manhaNoite = null;
		promessa = null;
		interprete = null;
		versiculos = {};
		erro = '';
		carregando = true;
		let vivo = true;
		Promise.all([
			buscarJson<ManhaNoite>(`/dados/devocionais/manha_noite/${chave}.json`),
			buscarJson<Promessa>(`/dados/devocionais/promessas/${chave}.json`),
			buscarJson<Interprete>(`/dados/devocionais/interprete/${chave}.json`).catch(() => null)
		])
			.then(async ([mn, pr, inter]) => {
				if (!vivo) return;
				manhaNoite = mn;
				promessa = pr;
				interprete = inter;
				carregando = false;
				if (inter) await carregarVersiculos(inter);
			})
			.catch(() => {
				if (!vivo) return;
				carregando = false;
				erro = 'Não foi possível carregar o devocional desta data.';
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
	$effect(() => {
		if (livroInicial === 'interprete' && !carregando) {
			document.getElementById('bloco-interprete')?.scrollIntoView({ block: 'start' });
		}
	});

	function linkDaReferencia(referencia: string): string {
		const resolvida = resolverReferencia(referencia);
		return resolvida
			? `${base}/biblia/${resolvida.livro.slug}/${resolvida.capitulo}${resolvida.versiculo ? `?v=${resolvida.versiculo}` : ''}`
			: `${base}/biblia`;
	}

	// nomeNaReferencia do Flutter: um salmo citado é "Salmo 23:1", no
	// singular; o livro continua Salmos.
	function nomeNaReferencia(nome: string): string {
		return nome === 'Salmos' ? 'Salmo' : nome;
	}

	// Referência por extenso: o nome inteiro do livro no lugar de sigla ou
	// slug, mantendo capítulo, versículo e faixa como vieram. Passagem que
	// o canon não resolve segue como veio.
	function referenciaPorExtenso(referencia: string): string {
		return referencia
			.split('; ')
			.map((passagem) => {
				const resolvida = resolverReferencia(passagem);
				if (!resolvida) return passagem;
				const resto = passagem.match(/\d+:\d.*$/)?.[0] ?? String(resolvida.capitulo);
				return `${nomeNaReferencia(resolvida.livro.nome)} ${resto}`;
			})
			.join('; ');
	}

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

	// Compartilhar do Intérprete: título, passagens e o link que reabre a
	// leitura no bloco dele, sem o texto inteiro.
	async function compartilharInterprete(periodo: 'manha' | 'noite') {
		if (!interprete) return;
		const leitura = interprete[periodo];
		const nome = `O Intérprete, ${periodo === 'manha' ? 'manhã' : 'noite'}`;
		const link = `${window.location.origin}${base}/devocional/${chave.split('-').reverse().join('-')}?leitura=${periodo}&livro=interprete`;
		const texto = [
			`${nome}\n${dataLonga}`,
			`${leitura.titulo}\n${referenciaPorExtenso(leitura.referencia)}`,
			link
		].join('\n\n');
		try {
			if (navigator.share) {
				await navigator.share({ title: nome, text: texto, url: link });
				avisoCompartilhar = '';
			} else {
				await navigator.clipboard.writeText(texto);
				avisoCompartilhar = 'Texto copiado';
			}
		} catch {
			avisoCompartilhar = 'Não foi possível compartilhar';
		}
	}

	// Introdução de Spurgeon ao livro do versículo, recolhida por padrão,
	// como a abertura de livro do Flutter.
	async function alternarIntroducao(slug: string) {
		if (introducaoAberta === slug) {
			introducaoAberta = null;
			return;
		}
		introducaoAberta = slug;
		if (!(slug in introducoes)) {
			introducoes[slug] = await buscarJson<Introducao>(
				`/dados/biblia/introducoes/${slug}.json`
			).catch(() => null);
		}
	}

	const livroDaEscolha = $derived.by(() => {
		const referencia =
			escolha === 'promessas'
				? promessa?.referencia
				: manhaNoite?.[escolha].referencia;
		return referencia ? resolverReferencia(referencia)?.livro : undefined;
	});
	const livroDoInterprete = $derived.by(() => {
		if (escolha === 'promessas' || !interprete) return undefined;
		return resolverReferencia(interprete[escolha].referencia)?.livro;
	});

	// dataLonga do Flutter a partir da chave dia-mês: "30 de dezembro".
	const meses = [
		'janeiro', 'fevereiro', 'março', 'abril', 'maio', 'junho',
		'julho', 'agosto', 'setembro', 'outubro', 'novembro', 'dezembro'
	];
	const dataLonga = $derived.by(() => {
		const [dia, mes] = chave.split('-').map(Number);
		return dia && mes ? `${dia} de ${meses[mes - 1]}` : '';
	});

	// Título formal de cada livro (lib/dados/canon.dart), para o cabeçalho da
	// introdução sair como no Flutter: "Introdução ao Livro de Josué".
	const titulosFormais: Record<string, string> = {
		'genesis': 'O Primeiro Livro de Moisés, chamado Gênesis',
		'exodo': 'O Segundo Livro de Moisés, chamado Êxodo',
		'levitico': 'O Terceiro Livro de Moisés, chamado Levítico',
		'numeros': 'O Quarto Livro de Moisés, chamado Números',
		'deuteronomio': 'O Quinto Livro de Moisés, chamado Deuteronômio',
		'josue': 'O Livro de Josué',
		'juizes': 'O Livro de Juízes',
		'rute': 'O Livro de Rute',
		'1samuel': 'O Primeiro Livro de Samuel',
		'2samuel': 'O Segundo Livro de Samuel',
		'1reis': 'O Primeiro Livro de Reis',
		'2reis': 'O Segundo Livro de Reis',
		'1cronicas': 'O Primeiro Livro das Crônicas',
		'2cronicas': 'O Segundo Livro das Crônicas',
		'esdras': 'O Livro de Esdras',
		'neemias': 'O Livro de Neemias',
		'ester': 'O Livro de Ester',
		'jo': 'O Livro de Jó',
		'salmos': 'O Livro de Salmos',
		'proverbios': 'O Livro de Provérbios',
		'eclesiastes': 'O Livro de Eclesiastes',
		'cantares': 'Cantares de Salomão',
		'isaias': 'O Livro de Isaías',
		'jeremias': 'O Livro de Jeremias',
		'lamentacoes': 'As Lamentações de Jeremias',
		'ezequiel': 'O Livro de Ezequiel',
		'daniel': 'O Livro de Daniel',
		'oseias': 'O Livro de Oseias',
		'joel': 'O Livro de Joel',
		'amos': 'O Livro de Amós',
		'obadias': 'O Livro de Obadias',
		'jonas': 'O Livro de Jonas',
		'miqueias': 'O Livro de Miqueias',
		'naum': 'O Livro de Naum',
		'habacuque': 'O Livro de Habacuque',
		'sofonias': 'O Livro de Sofonias',
		'ageu': 'O Livro de Ageu',
		'zacarias': 'O Livro de Zacarias',
		'malaquias': 'O Livro de Malaquias',
		'mateus': 'O Evangelho Segundo Mateus',
		'marcos': 'O Evangelho Segundo Marcos',
		'lucas': 'O Evangelho Segundo Lucas',
		'joao': 'O Evangelho Segundo João',
		'atos': 'Os Atos dos Apóstolos',
		'romanos': 'A Carta do Apóstolo Paulo aos Romanos',
		'1corintios': 'Primeira Carta do Apóstolo Paulo aos Coríntios',
		'2corintios': 'A Segunda Carta do Apóstolo Paulo aos Coríntios',
		'galatas': 'A Carta do Apóstolo Paulo aos Gálatas',
		'efesios': 'A Carta do Apóstolo Paulo aos Efésios',
		'filipenses': 'A Carta do Apóstolo Paulo aos Filipenses',
		'colossenses': 'A Carta do Apóstolo Paulo aos Colossenses',
		'1tessalonicenses': 'A Primeira Carta do Apóstolo Paulo aos Tessalonicenses',
		'2tessalonicenses': 'A Segunda Carta do Apóstolo Paulo aos Tessalonicenses',
		'1timoteo': 'A Primeira Carta do Apóstolo Paulo a Timóteo',
		'2timoteo': 'A Segunda Carta do Apóstolo Paulo a Timóteo',
		'tito': 'A Carta de Paulo a Tito',
		'filemom': 'A Carta de Paulo a Filemom',
		'hebreus': 'A Carta aos Hebreus',
		'tiago': 'A Carta de Tiago',
		'1pedro': 'A Primeira Carta de Pedro',
		'2pedro': 'A Segunda Carta de Pedro',
		'1joao': 'A Primeira Carta de João',
		'2joao': 'A Segunda Carta de João',
		'3joao': 'A Terceira Carta de João',
		'judas': 'A Carta de Judas',
		'apocalipse': 'O Apocalipse de João',
	};
	function tituloDaIntroducao(livro: LivroCanon): string {
		const formal = titulosFormais[livro.slug] ?? livro.nome;
		const contracoes: Record<string, string> = {
			'O ': 'ao ',
			'A ': 'à ',
			'Os ': 'aos ',
			'As ': 'às '
		};
		for (const [artigo, contracao] of Object.entries(contracoes)) {
			if (formal.startsWith(artigo)) {
				return `Introdução ${contracao}${formal.slice(artigo.length)}`;
			}
		}
		const semArtigo: Record<string, string> = { cantares: 'aos ', '1corintios': 'à ' };
		return `Introdução ${semArtigo[livro.slug] ?? ''}${formal}`;
	}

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
				: `${nomeNaReferencia(resolvida.livro.nome)} ${resolvida.capitulo}`;
		}
		return `${nomeNaReferencia(resolvida.livro.nome)} ${resolvida.capitulo}`;
	}
</script>

<svelte:head>
	<title>{titulo} | Tabernáculo</title>
	<meta name="description" content="Manhã e Noite e Promessas de Deus, de Charles Spurgeon, para {titulo}." />
	<meta property="og:title" content="{titulo} | Tabernáculo" />
</svelte:head>

<!-- TabernaculoAberturaDeLivro: capa da Bíblia de Estudo à esquerda, título
     formal, obra e aviso curto, chevron à direita; aberta, filete, voz,
     seções e o cartão da frase no fim. -->
{#snippet introducao(livro: LivroCanon | undefined)}
	{#if livro}
		<section class="cartao introducao" aria-label={tituloDaIntroducao(livro)}>
			<button
				class="introducao-cabecalho"
				type="button"
				aria-expanded={introducaoAberta === livro.slug}
				onclick={() => alternarIntroducao(livro.slug)}
			>
				<img class="capa-introducao capa-escura" src="{base}/capas/capa_biblia_spurgeon_dark.webp" alt="" />
				<img class="capa-introducao capa-clara" src="{base}/capas/capa_biblia_spurgeon_light.webp" alt="" />
				<span class="introducao-textos">
					<span class="introducao-titulo">{tituloDaIntroducao(livro)}</span>
					<span class="introducao-obra">Bíblia de Estudo Charles Haddon Spurgeon</span>
					<span class="introducao-aviso">Obra imaginada, escrita com inteligência artificial no estilo de Spurgeon</span>
				</span>
				<span class={["chevron", { aberta: introducaoAberta === livro.slug }]}>
					<Icone nome="chevronDown" tamanho={24} />
				</span>
			</button>
			{#if introducaoAberta === livro.slug}
				{#if introducoes[livro.slug]}
					{let intro = $derived(introducoes[livro.slug])}
					<div class="introducao-corpo">
						<hr class="filete-metal" />
						<Player caminho="biblia/introducoes/{livro.slug}.mp3" titulo="Introdução de {livro.nome}" />
						<div class="introducao-secoes">
							{#each intro?.sections ?? [] as secao}
								<section class="introducao-secao">
									<h3>{secao.heading}</h3>
									{#each paragrafos(secao.body) as paragrafo}
										<p>{paragrafo}</p>
									{/each}
								</section>
							{/each}
							{#if intro?.quote}
								<blockquote class="cartao-da-frase">
									<p>"{intro.quote}"</p>
									{#if intro.quoteSource}<footer>Charles Spurgeon, {intro.quoteSource}</footer>{/if}
								</blockquote>
							{/if}
						</div>
					</div>
				{:else}
					<div class="introducao-espera"><Esqueleto linhas={3} /></div>
				{/if}
			{/if}
		</section>
	{/if}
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
     filete, voz, texto e assinatura. -->
{#snippet cartaoDeLeitura(
	tituloCartao: string,
	capa: string,
	caminhoAudio: string,
	tituloAudio: string,
	leitura: Leitura
)}
	<section class="cartao cartao-leitura" aria-label={tituloCartao}>
		<div class="leitura-topo">
			<img class="capa-leitura" src="{base}/capas/{capa}" alt="" />
			<div class="leitura-cabecalho">
				<h2>{tituloCartao}</h2>
				{#if leitura.versiculo || leitura.referencia}
					<p class="epigrafe">
						{#if leitura.versiculo}<span class="epigrafe-texto">"{leitura.versiculo}" </span>{/if}{#if leitura.referencia}<a class="epigrafe-referencia" href={linkDaReferencia(leitura.referencia)} aria-label="Abrir {referenciaPorExtenso(leitura.referencia)} na Bíblia">{referenciaPorExtenso(leitura.referencia)}</a>{/if}
					</p>
				{/if}
			</div>
		</div>
		<hr class="filete-metal leitura-filete" />
		<Player caminho={caminhoAudio} titulo={tituloAudio} />
		<div
			class="texto texto-acionavel"
			role="button"
			tabindex="0"
			aria-label="Ações de {tituloCartao}"
			onclick={() => abrirAcoes(tituloCartao, leitura, tituloAudio, caminhoAudio.includes('promessas') ? 'devocional_promessas' : caminhoAudio.includes('/noite/') ? 'devocional_noite' : 'devocional_manha')}
			onkeydown={(evento) => { if (evento.key === 'Enter' || evento.key === ' ') { evento.preventDefault(); abrirAcoes(tituloCartao, leitura, tituloAudio, caminhoAudio.includes('promessas') ? 'devocional_promessas' : caminhoAudio.includes('/noite/') ? 'devocional_noite' : 'devocional_manha'); } }}
		>
			{#each blocosDeTexto(leitura.devocional) as bloco}
				<p class={{ estrofe: bloco.estrofe }}>{bloco.texto}</p>
			{/each}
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
		<section class="cartao cartao-leitura" aria-label={leitura.titulo}>
			<div class="leitura-topo">
				<img class="capa-leitura" src="{base}/capas/capa_o_interprete.webp" alt="" />
				<div class="leitura-cabecalho">
					<h2>{leitura.titulo}</h2>
					<p class="passagens">
						{#each leitura.referencia.split('; ') as passagem, indice}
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
			<div class="blocos-interprete">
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
				{#if avisoCompartilhar}<span class="aviso-compartilhar" aria-live="polite">{avisoCompartilhar}</span>{/if}
				<button class="botao-quieto" type="button" onclick={() => compartilharInterprete(periodo)}>
					<Icone nome="arrowUpFromBracket" tamanho={16} />
					Compartilhar
				</button>
			</div>
		</section>
	{/if}
{/snippet}

{#if acaoAtual}
	{let atual = $derived(acaoAtual)}
	{let destaque = $derived.by(() => { void versaoDestaques; return logado ? destaqueDe(atual.slug, atual.dia, 0) : undefined; })}
	<AcoesDeLeitura
		bind:aberto={acoesAbertas}
		titulo={atual.titulo}
		texto={atual.texto}
		link={atual.link}
		{logado}
		favoritado={Boolean(destaque)}
		notaInicial={destaque?.nota ?? ''}
		aoFavoritar={() => { alternarDestaque(atual.slug, atual.dia, 0); versaoDestaques++; }}
		aoAnotar={(nota) => { definirNotaDestaque(atual.slug, atual.dia, 0, nota); versaoDestaques++; }}
	/>
{/if}

<!-- Os chips ficam sempre, como no Flutter: carregando e erro trocam só o
     conteúdo abaixo deles, no cartão, com Tentar de novo no erro. -->
<div class="alternador" role="group" aria-label="Leitura do dia">
	{#if recursos.manhaAtivo !== false}<button class="chip" type="button" aria-pressed={escolha === 'manha'} onclick={() => (escolha = 'manha')}>Manhã</button>{/if}
	{#if recursos.promessasAtivo !== false}<button class="chip" type="button" aria-pressed={escolha === 'promessas'} onclick={() => (escolha = 'promessas')}>Promessas de Deus</button>{/if}
	{#if recursos.noiteAtivo !== false}<button class="chip" type="button" aria-pressed={escolha === 'noite'} onclick={() => (escolha = 'noite')}>Noite</button>{/if}
</div>

{#snippet cartaoDeEspera()}
	<section class="cartao cartao-espera" aria-live="polite">
		{#if erro}
			<p role="alert">{erro}</p>
			<button class="botao-quieto" type="button" onclick={() => tentativa++}>Tentar de novo</button>
		{:else}
			<Esqueleto tipo="leitura" />
		{/if}
	</section>
{/snippet}

{#if carregando || erro || !manhaNoite || !promessa}
	{@render cartaoDeEspera()}
{:else if escolha === 'promessas'}
	{@render introducao(livroDaEscolha)}
	{@render cartaoDeLeitura(
		promessa.titulo,
		'capa_promessas_de_deus.webp',
		`devocionais/promessas_de_deus/${chave}.mp3`,
		'Promessas de Deus',
		promessa
	)}
{:else}
	<!-- Manhã e Noite dividem a tela em dois blocos expansíveis independentes,
	     como no Flutter: Manhã e Noite e O Intérprete, cada um com a
	     introdução do livro da sua leitura antes do cartão. -->
	<div class="bloco">
		<button class="bloco-cabecalho" type="button" aria-expanded={blocosAbertos.manhaENoite} onclick={() => (blocosAbertos.manhaENoite = !blocosAbertos.manhaENoite)}>
			<span class="bloco-icone"><Icone nome="sun" tamanho={24} /></span>
			<span class="bloco-titulo">Manhã e Noite</span>
			<span class={["chevron", { aberta: blocosAbertos.manhaENoite }]}>
				<Icone nome="chevronDown" tamanho={24} />
			</span>
		</button>
		{#if blocosAbertos.manhaENoite}
			{@render introducao(livroDaEscolha)}
			{@render leituraManhaNoite(escolha)}
		{/if}
	</div>

	<div class="bloco" id="bloco-interprete">
		<button class="bloco-cabecalho" type="button" aria-expanded={blocosAbertos.interprete} onclick={() => (blocosAbertos.interprete = !blocosAbertos.interprete)}>
			<span class="bloco-icone"><Icone nome="bookOpen" tamanho={24} /></span>
			<span class="bloco-titulo">O Intérprete</span>
			<span class={["chevron", { aberta: blocosAbertos.interprete }]}>
				<Icone nome="chevronDown" tamanho={24} />
			</span>
		</button>
		{#if blocosAbertos.interprete}
			{#if interprete}
				{@render introducao(livroDoInterprete)}
				{@render leituraInterprete(escolha)}
			{:else}
				<section class="cartao cartao-espera">
					<p role="alert">Não foi possível carregar O Intérprete desta data.</p>
					<button class="botao-quieto" type="button" onclick={() => tentativa++}>Tentar de novo</button>
				</section>
			{/if}
		{/if}
	</div>
{/if}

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

	/* TabernaculoAberturaDeLivro: cartão com respiro de 24 embaixo. */
	.introducao {
		margin-bottom: 24px;
		padding: 0;
		overflow: hidden;
	}
	.introducao-cabecalho {
		display: flex;
		align-items: center;
		gap: 14px;
		width: 100%;
		padding: 16px;
		border: 0;
		border-radius: 14px;
		background: transparent;
		cursor: pointer;
		text-align: left;
	}
	.introducao-cabecalho:hover {
		background: rgb(from var(--metal) r g b / 0.05);
	}
	/* alturaCapa: 104, e 1,4x a partir de 720 de largura. */
	.capa-introducao {
		flex: none;
		height: 104px;
		aspect-ratio: 3 / 4;
		object-fit: cover;
		border-radius: 3px;
	}
	.capa-clara {
		display: none;
	}
	:global(:root[data-theme='claro']) .capa-clara {
		display: block;
	}
	:global(:root[data-theme='claro']) .capa-escura {
		display: none;
	}
	.introducao-textos {
		flex: 1;
		min-width: 0;
		display: grid;
		gap: 4px;
	}
	.introducao-titulo {
		font-family: 'Cinzel', serif;
		font-size: 18px;
		font-weight: 600;
		line-height: 1.25;
		color: var(--metal);
	}
	.introducao-obra {
		font-size: 12px;
		line-height: 1.4;
		color: var(--texto-suave);
	}
	.introducao-aviso {
		font-size: 13px;
		line-height: 1.45;
		color: var(--texto-suave);
	}
	.introducao-corpo {
		padding: 0 16px 16px;
	}
	.introducao-corpo .filete-metal {
		margin: 0 0 16px;
	}
	.introducao-secoes {
		margin-top: 16px;
	}
	.introducao-secao {
		margin-bottom: 12px;
	}
	.introducao-secao h3 {
		font-size: 19px;
		margin: 0 0 8px;
	}
	.introducao-secao p {
		margin: 0 0 10px;
		font-size: 15px;
		line-height: 1.7;
	}
	.introducao-espera {
		margin: 0;
		padding: 0 16px 16px;
		font-size: 15px;
	}
	/* _CartaoDaFrase sobre TabernaculoCaixaDeCitacao com fundo. */
	.cartao-da-frase {
		margin: 0;
		padding: 14px;
		background: var(--superficie-alta);
		border-left: 3px solid var(--metal);
		border-radius: 10px;
	}
	.cartao-da-frase p {
		margin: 0 0 8px;
		font-size: 15px;
		font-style: italic;
		line-height: 1.6;
		color: var(--metal-claro);
	}
	.cartao-da-frase footer {
		font-size: 12px;
		line-height: 1.4;
		color: var(--texto-suave);
	}

	/* TabernaculoCartaoDeLeitura / DoInterprete: padding de 20. */
	.cartao-leitura {
		padding: 20px;
	}
	.leitura-topo {
		display: flex;
		align-items: flex-start;
		gap: 14px;
	}
	.capa-leitura {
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
	.epigrafe-texto {
		font-size: 17px;
		font-style: italic;
		line-height: 1.7;
		color: var(--metal-claro);
	}
	/* Referência da epígrafe: titleSmall na cor de destaque, caixa-alta. */
	/* Sublinhada sempre, como a _ReferenciaDaCitacao do Flutter: não depende
	   só da cor para parecer clicável. Sem letter-spacing. */
	.epigrafe-referencia {
		font-size: 14px;
		font-weight: 600;
		line-height: 1.7;
		text-transform: uppercase;
		color: var(--metal-claro);
		text-decoration: underline;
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
	.aviso-compartilhar {
		font-size: 13px;
		color: var(--texto-suave);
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
		font-size: 15px;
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
		font-size: 12px;
		font-weight: 700;
		color: var(--metal);
	}

	@media (min-width: 720px) {
		.capa-introducao {
			height: 146px;
		}
		.capa-leitura {
			height: 182px;
		}
	}
	@media (prefers-reduced-motion: reduce) {
		.chevron {
			transition: none;
		}
	}
	.texto-acionavel { cursor: pointer; }
</style>
