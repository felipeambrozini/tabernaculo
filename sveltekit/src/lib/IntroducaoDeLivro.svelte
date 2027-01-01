<script lang="ts">
	// TabernaculoAberturaDeLivro do Flutter, num lugar só para o
	// Devocional, o capítulo da Bíblia e a rota da introdução: capa da
	// Bíblia de Estudo, título formal, obra e aviso curto, recolhida
	// por padrão; aberta, filete, voz, seções com citações clicáveis e
	// o cartão da frase no fim, inteiro clicável quando há destino.
	// Na rota da introdução ela já nasce aberta e sem chevron.
	import { base } from '#lib/base.ts';
	import {
		buscarJson,
		obraParaAbrir,
		tituloDaIntroducao,
		type LivroCanon
	} from '#lib/dados.ts';
	import { trechosComCitacoes } from '#lib/citacoes.ts';
	import { observarRecursosDoApp, type Recursos } from '#lib/recursos.ts';
	import Icone from '#lib/Icone.svelte';
	import Capa from '#lib/Capa.svelte';
	import { altura, troca } from '#lib/movimento.ts';
	import Player from '#lib/Player.svelte';
	import Esqueleto from '#lib/Esqueleto.svelte';
	import { acompanharAudio } from '#lib/acompanhar-audio.ts';

	type Introducao = {
		quote?: string;
		quoteAttributed?: boolean;
		quoteSource?: string;
		quoteWork?: string;
		quoteChapter?: number;
		quoteReading?: string;
		quoteDay?: string;
		sections: { heading: string; body: string }[];
	};

	let {
		livro,
		sempreAberta = false
	}: { livro: LivroCanon; sempreAberta?: boolean } = $props();

	// Aberta sobrevive à ida e volta: abrir um sermão citado e voltar
	// encontra a introdução como estava, na mesma rolagem.
	// svelte-ignore state_referenced_locally
	const chaveAberta = `tabernaculo:introducao-aberta:${livro.slug}`;
	// svelte-ignore state_referenced_locally
	const chaveRolagem = `tabernaculo:introducao-rolagem:${livro.slug}`;
	// svelte-ignore state_referenced_locally
	let aberta = $state(
		sempreAberta ||
			(typeof sessionStorage !== 'undefined' && sessionStorage.getItem(chaveAberta) === '1')
	);
	$effect(() => {
		try {
			if (aberta) sessionStorage.setItem(chaveAberta, '1');
			else sessionStorage.removeItem(chaveAberta);
		} catch {}
	});
	function guardarRolagem(destino = '') {
		try {
			sessionStorage.setItem(chaveRolagem, String(window.scrollY));
			// Origem da consulta: a seta do capítulo aberto volta para
			// cá mesmo sem tela embaixo na pilha (documento novo, PWA
			// reaberto), em vez de cair no sumário da obra.
			const caminho = location.pathname.replace(base, '') || '/';
			sessionStorage.setItem(
				'tabernaculo:consulta-origem',
				JSON.stringify({ origem: `${caminho}${location.search}`, destino })
			);
		} catch {}
	}
	$effect(() => {
		if (!introducao) return;
		try {
			const salva = Number(sessionStorage.getItem(chaveRolagem));
			if (salva > 0) {
				sessionStorage.removeItem(chaveRolagem);
				// O corpo expande com transição de altura: rolar no
				// primeiro quadro corta a posição na página ainda
				// curta. Tenta até a altura existir.
				let tentativas = 0;
				const tentar = () => {
					window.scrollTo(0, salva);
					tentativas++;
					const alcancavel =
						document.documentElement.scrollHeight - window.innerHeight >= salva - 1;
					if (!alcancavel && tentativas < 20) setTimeout(tentar, 50);
				};
				requestAnimationFrame(tentar);
			}
		} catch {}
	});
	// Acompanhamento de rolagem do áudio da introdução (Felipe,
	// 01/01/2027), mesmo padrão de Devocionais e Biblioteca: ao
	// iniciar desce para a primeira linha e vai descendo na proporção
	// do tempo. Rolar na mão pausa, movimento reduzido sem suavidade.
	const secoes = () =>
		document.querySelector(`[data-introducao="${livro.slug}"]`);
	$effect(() =>
		acompanharAudio({
			chaves: () => [`biblia/introducoes/${livro.slug}.mp3`],
			texto: secoes,
			inicio: () => secoes()?.querySelector('p') ?? secoes()
		})
	);
	let introducao = $state<Introducao | null>(null);
	let falhou = $state(false);
	let tentativa = $state(0);
	let recursos = $state<Recursos>({});
	$effect(() => observarRecursosDoApp((r) => (recursos = r)));

	$effect(() => {
		void tentativa;
		if (!aberta || introducao) return;
		let vivo = true;
		falhou = false;
		buscarJson<Introducao>(`/dados/biblia/introducoes/${livro.slug}.json`)
			.then((dados) => {
				if (vivo) introducao = dados;
			})
			.catch(() => {
				if (vivo) falhou = true;
			});
		return () => {
			vivo = false;
		};
	});

	function paragrafos(texto: string): string[] {
		return texto.split(/\n{2,}/).map((p) => p.trim()).filter(Boolean);
	}

	const meses = [
		'janeiro', 'fevereiro', 'março', 'abril', 'maio', 'junho',
		'julho', 'agosto', 'setembro', 'outubro', 'novembro', 'dezembro'
	];

	// Para onde o cartão da frase leva, se o JSON declara um destino que
	// existe: o capítulo de uma obra da estante, ou a leitura de um dia
	// do devocional. Obra ainda em inglês só atrás dos recursos extras.
	const destinoDaFrase = $derived.by(() => {
		if (!introducao?.quote) return null;
		const encontrada = introducao.quoteWork
			? obraParaAbrir(introducao.quoteWork)
			: undefined;
		const obra =
			encontrada && (!encontrada.ingles || recursos.recursosExtrasAtivo)
				? encontrada
				: undefined;
		const capitulo = introducao.quoteChapter;
		if (obra && capitulo != null && capitulo >= 1) {
			if (obra.capitulos > 0 && capitulo > obra.capitulos) return null;
			return {
				href: `${base}/biblioteca/${obra.slug}/${capitulo}?consulta=1`,
				rotulo: 'Abrir na Biblioteca',
				aviso: `Abre ${obra.titulo}, capítulo ${capitulo}, na Biblioteca`
			};
		}
		const leitura = introducao.quoteReading;
		const [dia, mes] = (introducao.quoteDay ?? '').split('-').map(Number);
		if (!leitura || !dia || !mes) return null;
		const nome =
			leitura === 'promessas'
				? 'Promessas de Deus'
				: leitura === 'noite'
					? 'Devocional da noite'
					: 'Devocional da manhã';
		return {
			href: `${base}/devocional/${mes}-${dia}?leitura=${leitura}`,
			rotulo: 'Abrir no Devocional',
			aviso: `Abre a leitura de ${dia} de ${meses[mes - 1]} (${nome}), no Devocional`
		};
	});

	const atribuicao = $derived(
		introducao?.quoteAttributed && introducao.quoteSource
			? `Charles H. Spurgeon, ${introducao.quoteSource}`
			: 'Escrito na voz de Spurgeon; sem citação comprovada'
	);
</script>

<section class="cartao introducao" aria-label={tituloDaIntroducao(livro)}>
	{#snippet cabecalho()}
		<Capa classe="capa-introducao capa-escura" src="{base}/capas/capa_biblia_spurgeon_dark.webp" raio={3} />
		<Capa classe="capa-introducao capa-clara" src="{base}/capas/capa_biblia_spurgeon_light.webp" raio={3} />
		<span class="introducao-textos">
			<span class="introducao-titulo">{tituloDaIntroducao(livro)}</span>
			<span class="introducao-obra">Bíblia de Estudo Charles Haddon Spurgeon</span>
			<span class="introducao-aviso">Obra imaginada, escrita com inteligência artificial no estilo de Spurgeon</span>
		</span>
		{#if !sempreAberta}
			<span class={['chevron', { aberta }]}>
				<Icone nome="chevronDown" tamanho={24} />
			</span>
		{/if}
	{/snippet}
	{#if sempreAberta}
		<div class="introducao-cabecalho">{@render cabecalho()}</div>
	{:else}
		<button
			class="introducao-cabecalho"
			type="button"
			aria-expanded={aberta}
			onclick={() => (aberta = !aberta)}
		>
			{@render cabecalho()}
		</button>
	{/if}
	{#if aberta}
		{#if introducao}
			<div class="introducao-corpo" transition:altura={{ milissegundos: sempreAberta ? 0 : 200 }}>
				<hr class="filete-metal" />
				<Player caminho="biblia/introducoes/{livro.slug}.mp3" titulo="Introdução de {livro.nome}" />
				<div class="introducao-secoes" data-introducao={livro.slug}>
					{#each introducao.sections as secao}
						<section class="introducao-secao">
							<h3>{secao.heading}</h3>
							{#each paragrafos(secao.body) as paragrafo}
								<p>
									{#each trechosComCitacoes(paragrafo, recursos.recursosExtrasAtivo === true) as trecho}
										{#if trecho.href}<a
												class={{ 'citacao-obra': true, destacada: secao.heading.startsWith('Spurgeon em') }}
												href={trecho.href}
												onclick={() => guardarRolagem(trecho.href)}
												aria-label={trecho.rotulo}>{trecho.texto}</a
											>{:else}{trecho.texto}{/if}
									{/each}
								</p>
							{/each}
						</section>
					{/each}
					{#if introducao.quote}
						{#snippet frase()}
							<p>"{introducao?.quote}"</p>
							<footer>{atribuicao}</footer>
						{/snippet}
						{#if destinoDaFrase}
							<a
								class="cartao-da-frase clicavel"
								href={destinoDaFrase.href}
								onclick={() => guardarRolagem(destinoDaFrase.href)}
								aria-label={destinoDaFrase.rotulo}
								title={destinoDaFrase.aviso}
							>
								{@render frase()}
							</a>
						{:else}
							<blockquote class="cartao-da-frase">{@render frase()}</blockquote>
						{/if}
					{/if}
				</div>
			</div>
		{:else if falhou}
			<div class="introducao-espera">
				<p role="alert">Não foi possível carregar a introdução.</p>
				<button class="botao-quieto" type="button" onclick={() => tentativa++}>Tentar de novo</button>
			</div>
		{:else}
			<div class="introducao-espera"><Esqueleto linhas={3} /></div>
		{/if}
	{/if}
</section>

<style>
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
	div.introducao-cabecalho {
		cursor: default;
	}
	button.introducao-cabecalho:hover {
		background: rgb(from var(--metal) r g b / 0.05);
	}
	/* alturaCapa: 104, e 1,4x a partir de 720 de largura. */
	:global(.capa-introducao) {
		flex: none;
		height: 104px;
		aspect-ratio: 3 / 4;
		object-fit: cover;
		border-radius: 3px;
	}
	:global(.capa-clara) {
		display: none;
	}
	:global(:root[data-theme='claro']) :global(.capa-clara) {
		display: block;
	}
	:global(:root[data-theme='claro'] .capa-escura) {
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
		font-size: calc(15px * var(--escala-leitura, 1));
		line-height: 1.7;
	}
	/* Citação sublinhada sempre, como o TabernaculoLinkNoTexto: em
	   "Spurgeon em" na cor primária, nas outras seções na do texto. */
	.citacao-obra {
		color: inherit;
		text-decoration: underline;
	}
	/* Clique sem contorno, que virava uma barra ao lado do link;
	   teclado ganha contorno discreto na cor do tema. */
	.citacao-obra:focus:not(:focus-visible) {
		outline: none;
	}
	.citacao-obra:focus-visible {
		outline: 1px solid var(--metal);
		outline-offset: 2px;
	}
	.citacao-obra.destacada {
		color: var(--metal);
		text-decoration-color: var(--metal);
	}
	.introducao-espera {
		margin: 0;
		padding: 0 16px 16px;
		font-size: 15px;
	}
	/* _CartaoDaFrase sobre TabernaculoCaixaDeCitacao com fundo. */
	.cartao-da-frase {
		hanging-punctuation: first last;
		display: block;
		margin: 0;
		padding: 14px;
		background: var(--superficie-alta);
		border-left: 3px solid var(--metal);
		border-radius: 10px;
		color: inherit;
		text-decoration: none;
	}
	.cartao-da-frase.clicavel:hover {
		background: rgb(from var(--metal) r g b / 0.08);
	}
	.cartao-da-frase.clicavel:focus-visible {
		outline: 2px solid rgb(from var(--metal) r g b / 0.5);
		outline-offset: 2px;
	}
	.cartao-da-frase p {
		margin: 0 0 8px;
		font-size: calc(15px * var(--escala-leitura, 1));
		font-style: italic;
		line-height: 1.6;
		color: var(--metal-claro);
	}
	.cartao-da-frase footer {
		font-size: 12px;
		line-height: 1.4;
		color: var(--texto-suave);
	}
	@media (min-width: 720px) {
		:global(.capa-introducao) {
			height: 146px;
		}
	}
	@media (prefers-reduced-motion: reduce) {
		.chevron {
			transition: none;
		}
	}
</style>
