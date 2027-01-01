<script lang="ts">
	import AvisoComDesfazer from '../../../plano/AvisoComDesfazer.svelte';
	import { fecharDepois } from '#lib/aviso.ts';
	import Barra from '#lib/Barra.svelte';
	import Celebracao from '#lib/Celebracao.svelte';
	import MarcaDeLido from '#lib/MarcaDeLido.svelte';
	import { altura, pulsoDaReferencia } from '#lib/movimento.ts';
	import { livroFechando } from '#lib/sons.ts';
	import Icone from '#lib/Icone.svelte';
	import AcoesDeLeitura from '#lib/AcoesDeLeitura.svelte';
	import Player from '#lib/Player.svelte';
	import { acompanharAudio } from '#lib/acompanhar-audio.ts';
	import { base } from '#lib/base.ts';
	import { agendarSincronizacao, observarUsuario } from '#lib/conta.ts';
	import { observarRecursosDoApp } from '#lib/recursos.ts';
	import {
		alternarDestaque,
		definirNotaDestaque,
		destaques as lerDestaques,
		type Destaque
	} from '#lib/estado.ts';
	import {
		alternarLido,
		concluirLeitura,
		definirLido,
		desmarcarDiaDoPlano,
		foiLido,
		fracaoDe,
		marcarDiasDaBibliotecaConcluidos,
		posicaoDe,
		registrarPosicao,
		type DiaDePlanoConcluido
	} from '../../leitura.ts';
	import { beforeNavigate, goto } from '$app/navigation';
	import { podeVoltar } from '#lib/voltar.ts';
	import { page } from '$app/state';
	import type { PageData } from './$types';

	let { data }: { data: PageData } = $props();

	const slug = $derived(data.obra.slug);
	const ehUltimo = $derived(data.capitulo >= data.obra.capitulos);
	const consulta = $derived(page.url.searchParams.get('consulta') === '1');
	const paragrafoDestaque = $derived(Number(page.url.searchParams.get('paragrafo')) || 0);

	// Origem da consulta (introdução que citou o sermão), guardada no
	// clique da citação: a seta volta para ela e o voltar do sistema
	// também, mesmo sem tela embaixo na pilha.
	let origemDaConsulta = $state('');
	$effect(() => {
		try {
			const guardado = JSON.parse(
				sessionStorage.getItem('tabernaculo:consulta-origem') ?? '{}'
			) as { origem?: string; destino?: string };
			// Só vale para a obra citada: origem velha de outra consulta
			// não desvia o voltar de um sermão aberto pela busca.
			if (
				guardado.origem &&
				guardado.destino?.includes(`/biblioteca/${slug}/`) &&
				/^\/(biblia|devocional)(\/|\?|$)/.test(guardado.origem)
			)
				origemDaConsulta = guardado.origem;
		} catch {}
	});

	// O voltar do sistema fecha o livro e cai no sumário, sempre: sem
	// isto, aberto pelo "Continuar leitura" da Hoje, o voltar devolvia
	// à Hoje e o livro continuava aberto na memória da aba Biblioteca.
	// Na consulta, o voltar devolve a quem abriu: a decisão lê a URL
	// de origem (from), não o estado derivado, que no popstate pode
	// já apontar para o destino e perder o ?consulta=1.
	beforeNavigate(({ type, from, cancel }) => {
		if (type !== 'popstate') return;
		if (from?.url.searchParams.get('consulta') === '1') {
			if (!podeVoltar() && origemDaConsulta) {
				cancel();
				void goto(`${base}${origemDaConsulta}`, { replaceState: true });
			}
			return;
		}
		cancel();
		void goto(`${base}/biblioteca/${slug}`, { replaceState: true });
	});

	// Conta e portão dos extras: obra em inglês só com recursosExtras ou
	// dono, senão não encontrado, como na rota direta do Flutter. Sem
	// conta não há posição, lido nem terminar: o capítulo abre no começo.
	let logado = $state(false);
	let ehDono = $state(false);
	let contaConhecida = $state(false);
	let extrasLigados = $state(false);
	let gracaPassou = $state(false);
	const extras = $derived(extrasLigados || ehDono);
	const barrada = $derived(data.obra.ingles === true && !extras);
	let encerrado = false;
	let rolagemRestaurada = false;

	let lido = $state(false);
	let aviso = $state('');
	let diasMarcados = $state<DiaDePlanoConcluido[]>([]);

	// Destaques do capítulo: capítulo e parágrafo a partir de 0, o
	// formato que a conta sincroniza com o Flutter.
	let destaques = $state<Destaque[]>([]);
	function lerDestaquesDoCapitulo() {
		destaques = lerDestaques().filter(
			(d) => d.slug === slug && d.capitulo === data.capitulo - 1
		);
	}
	const destaqueDe = (paragrafo: number) =>
		logado ? destaques.find((d) => d.paragrafo === paragrafo) : undefined;

	// Assinatura de Spurgeon no último parágrafo vira imagem, salvo se
	// favoritada ou anotada, quando segue texto para a nota abrir.
	const assinatura = $derived.by(() => {
		const paragrafos = data.paragrafos;
		if (paragrafos.length <= 1) return -1;
		const ultimo = paragrafos[paragrafos.length - 1].trim();
		return /^(?:C\.\s*H\.\s*Spurgeon|Charles\s+(?:Haddon\s+|H\.\s*)?Spurgeon)\.?$/i.test(ultimo)
			? paragrafos.length - 1
			: -1;
	});
	const assinaturaComoImagem = $derived(
		assinatura >= 0 && !(logado && destaqueDe(assinatura))
	);

	$effect(() => {
		const relogio = setTimeout(() => (gracaPassou = true), 1500);
		let cancelar: (() => void) | undefined;
		observarUsuario((u) => {
			logado = u !== null;
			ehDono = u?.email?.trim().toLowerCase() === 'felipe.anegrini@gmail.com';
			contaConhecida = true;
		}).then((fn) => (cancelar = fn));
		const pararRecursos = observarRecursosDoApp((recursos) => {
			extrasLigados = recursos.recursosExtrasAtivo === true;
		});
		lerDestaquesDoCapitulo();
		const aoMudar = () => {
			lerDestaquesDoCapitulo();
			if (logado) lido = foiLido(slug, data.capitulo);
		};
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

	// Conta e portão chegam depois da primeira pintura: iniciar espera
	// os dois, como o controlador do Flutter espera a sessão restaurar.
	$effect(() => {
		if (logado && !barrada) iniciar();
	});

	// Ao abrir com conta: marca o capítulo como o atual e devolve a
	// rolagem ao ponto em que parou nele. Parágrafo pedido pelo link
	// vence a fração guardada. Consulta não grava nada.
	function iniciar() {
		if (barrada || consulta || !logado || encerrado) return;
		lido = foiLido(slug, data.capitulo);
		const mesmaPosicao = posicaoDe(slug) === data.capitulo;
		const fracao = mesmaPosicao ? fracaoDe(slug, data.capitulo) : 0;
		registrarPosicao(slug, data.capitulo, fracao);
		agendarSincronizacao();
		if (rolagemRestaurada) return;
		rolagemRestaurada = true;
		requestAnimationFrame(() => {
			if (paragrafoDestaque) {
				document
					.getElementById(`p${paragrafoDestaque}`)
					?.scrollIntoView({ block: 'center' });
			} else if (fracao > 0) {
				const fim = document.documentElement.scrollHeight - innerHeight;
				if (fim > 0) scrollTo(0, Math.min(fracao * fim, fim));
			}
		});
	}
	$effect(() => {
		// Parágrafo do link também rola sem conta.
		if (!logado && paragrafoDestaque) {
			requestAnimationFrame(() =>
				document.getElementById(`p${paragrafoDestaque}`)?.scrollIntoView({ block: 'center' })
			);
		}
	});

	// Guardar a fração quando a rolagem para e marcar lido ao chegar ao
	// fim, só com conta e fora da consulta.
	let relogioRolagem: ReturnType<typeof setTimeout> | undefined;
	function aoRolar() {
		if (barrada || consulta || !logado || encerrado) return;
		clearTimeout(relogioRolagem);
		relogioRolagem = setTimeout(() => {
			const fim = document.documentElement.scrollHeight - innerHeight;
			const fracao = fim <= 0 ? 0 : Math.min(1, Math.max(0, scrollY / fim));
			registrarPosicao(slug, data.capitulo, fracao);
			if (fracao >= 0.98) marcarLidoAoChegarAoFim();
		}, 250);
	}
	function marcarLidoAoChegarAoFim() {
		if (!logado || consulta || lido) return;
		definirLido(slug, data.capitulo, true);
		lido = true;
		agendarSincronizacao();
		diasMarcados = marcarDiasDaBibliotecaConcluidos(slug, data.capitulo);
		aviso = diasMarcados.length
			? `Dia ${diasMarcados[0].dia} de ${diasMarcados[0].titulo} marcado como lido`
			: 'Capítulo marcado como lido';
	}
	function alternarLidoCapitulo() {
		if (!logado || consulta) return;
		lido = alternarLido(slug, data.capitulo);
		agendarSincronizacao();
		if (lido) {
			diasMarcados = marcarDiasDaBibliotecaConcluidos(slug, data.capitulo);
			if (diasMarcados.length) {
				aviso = `Dia ${diasMarcados[0].dia} de ${diasMarcados[0].titulo} marcado como lido`;
			}
		} else {
			diasMarcados = [];
			aviso = '';
		}
	}
	function desfazerDias() {
		for (const dia of diasMarcados) desmarcarDiaDoPlano(dia.planoId, dia.dia);
		diasMarcados = [];
		aviso = '';
		agendarSincronizacao();
	}

	// Terminar a leitura: confirmação, zera posição e lidos, volta à
	// estante. Sem conta ou em consulta, o fim só devolve ao sumário.
	let folhaConfirmacao = $state<HTMLDialogElement | null>(null);
	function terminarLeitura() {
		if (consulta || !logado) {
			void goto(`${base}/biblioteca/${slug}`);
			return;
		}
		folhaConfirmacao?.showModal();
	}
	function confirmarTerminar() {
		folhaConfirmacao?.close();
		encerrado = true;
		concluirLeitura(slug);
		agendarSincronizacao();
		void goto(`${base}/biblioteca`);
	}

	// Troca de capítulo: deslize com Desfazer, setas do teclado e a barra
	// de chevrons. Deslizar para fora da borda, no primeiro ou no último
	// capítulo, fecha o livro: som de livro fechando (só aqui) e volta
	// à Biblioteca, sem concluir nem zerar a leitura. Pelo teclado,
	// depois do último termina a leitura e antes do primeiro, nada.
	let avisoDeslize = $state('');
	function rotaDoCapitulo(capitulo: number) {
		return `${base}/biblioteca/${slug}/${capitulo}${consulta ? '?consulta=1' : ''}`;
	}
	function passar(passo: number, deslizando = false) {
		if (barrada) return;
		const destino = data.capitulo + passo;
		if (destino < 1 || destino > data.obra.capitulos) {
			if (deslizando) {
				livroFechando();
				void goto(`${base}/biblioteca`);
			} else if (destino > data.obra.capitulos) {
				terminarLeitura();
			}
			return;
		}
		if (deslizando) {
			// O aviso com Desfazer mora na página que entra, pela sessão:
			// o deslize é o único jeito de trocar no toque, e um acidente
			// não pode custar o lugar.
			sessionStorage.setItem(
				'tabernaculo:desfazer-capitulo',
				JSON.stringify({ de: data.capitulo, slug })
			);
		}
		void goto(rotaDoCapitulo(destino), { replaceState: deslizando });
	}
	$effect(() => {
		// Outro capítulo: o aviso do anterior sai, mesmo se esperava o X.
		void data.capitulo;
		avisoDeslize = '';
		try {
			const cru = sessionStorage.getItem('tabernaculo:desfazer-capitulo');
			if (!cru) return;
			sessionStorage.removeItem('tabernaculo:desfazer-capitulo');
			const guardado = JSON.parse(cru) as { de?: number; slug?: string };
			if (guardado.slug === slug && guardado.de && guardado.de !== data.capitulo) {
				avisoDeslize = data.titulo;
				desfazerPara = guardado.de;
				const relogio = fecharDepois(() => (avisoDeslize = ''));
				return () => clearTimeout(relogio);
			}
		} catch {
			// Sem sessão legível, a troca segue sem o aviso.
		}
	});
	let desfazerPara = $state(0);
	let toqueX = 0;
	let toqueY = 0;
	function aoTocar(evento: TouchEvent) {
		toqueX = evento.changedTouches[0]?.clientX ?? 0;
		toqueY = evento.changedTouches[0]?.clientY ?? 0;
	}
	function aoSoltar(evento: TouchEvent) {
		if (folhaAberta) return;
		const dx = (evento.changedTouches[0]?.clientX ?? 0) - toqueX;
		const dy = (evento.changedTouches[0]?.clientY ?? 0) - toqueY;
		if (Math.abs(dx) < 70 || Math.abs(dx) < Math.abs(dy) * 1.5) return;
		passar(dx < 0 ? 1 : -1, true);
	}
	function aoTeclar(evento: KeyboardEvent) {
		const alvo = evento.target as HTMLElement | null;
		if (alvo && ['INPUT', 'TEXTAREA', 'SELECT'].includes(alvo.tagName)) return;
		if (folhaAberta) return;
		if (evento.key === 'ArrowRight') passar(1);
		if (evento.key === 'ArrowLeft') passar(-1);
	}

	async function compartilharCapitulo() {
		const link = `${location.origin}${base}/biblioteca/${slug}/${data.capitulo}`;
		const texto = `Venha ler ${data.titulo}, de ${data.obra.titulo}, na Biblioteca do Tabernáculo\n${link}`;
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
				// Sem folha nem área de transferência, a leitura continua.
			}
		}
	}

	// Tocar no parágrafo abre Copiar, Anotar e Favoritar. Sem conta, a
	// folha tem só o que não pede conta; com nota, não oferece
	// desfavoritar, porque a nota prende o favorito.
	let folhaAberta = $state(false);
	// Acompanhamento do áudio do capítulo do livro (Felipe, 01/01/2027),
	// o mesmo da Bíblia e dos devocionais: desce ao começo do texto ao
	// iniciar e acompanha proporcional ao tempo. Folha aberta espera.
	$effect(() =>
		acompanharAudio({
			chaves: () => [
				`biblioteca/${data.obra.pasta ?? data.obra.secao}/${slug}/${data.capitulo}.mp3`
			],
			texto: () => document.querySelector('article.capitulo .texto'),
			// Ao iniciar, desce para a primeira linha do livro.
			inicio: () =>
				document.querySelector('article.capitulo .texto p') ??
				document.querySelector('article.capitulo .texto'),
			bloqueado: () => folhaAberta
		})
	);
	let paragrafoAberto = $state(0);
	function abrirAcoes(paragrafo: number) {
		// Seleção de texto em andamento não vira toque no parágrafo.
		if (getSelection()?.toString().trim()) return;
		paragrafoAberto = paragrafo;
		folhaAberta = true;
	}
	const destaqueAberto = $derived(destaqueDe(paragrafoAberto));
</script>

<svelte:window onkeydown={aoTeclar} onscroll={aoRolar} />

<svelte:head>
	<title>{barrada ? 'Biblioteca' : `${data.titulo} | ${data.obra.titulo}`}</title>
	{#if !barrada}
		<meta name="description" content={data.paragrafos[0]?.slice(0, 180)} />
		<meta property="og:title" content="{data.titulo} | {data.obra.titulo}" />
	{/if}
</svelte:head>

<!-- AppBar do capítulo aberto: título da obra, capítulos (listUl),
     favoritos/notas e ajustes. -->
<Barra titulo={barrada ? 'Biblioteca' : data.obra.titulo} voltar={consulta && origemDaConsulta ? origemDaConsulta : `/biblioteca/${slug}`}>
	<a class="acao-barra" href="{base}/biblioteca/{slug}" aria-label="Capítulos" title="Capítulos">
		<Icone nome="listUl" tamanho={24} />
	</a>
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
				<h2>Capítulo não encontrado</h2>
				<p>Este livro não está na biblioteca</p>
			</section>
		{:else}
			<p class="carregando" aria-live="polite">Carregando…</p>
		{/if}
	</div>
{:else}
	<!-- TabernaculoCapituloAberto: padding 16/8/16/32, obra e capítulo em
	     labelMedium, headlineMedium, filete a 14, voz a 16, parágrafos
	     bodyLarge/1,7 com sp12 abaixo. -->
	<article class="pagina capitulo" ontouchstart={aoTocar} ontouchend={aoSoltar}>
		<div class="cabeca">
			<div class="contextos">
				<p class="contexto">{data.obra.titulo}</p>
				<p class="contexto">Capítulo {data.capitulo} de {data.obra.capitulos}</p>
			</div>
			<button
				class="acao-barra"
				type="button"
				aria-label="Compartilhar capítulo: {data.titulo}"
				title="Compartilhar capítulo: {data.titulo}"
				onclick={compartilharCapitulo}
			>
				<Icone nome="shareNodes" tamanho={24} />
			</button>
		</div>
		<h1>{data.titulo}</h1>
		<hr class="filete-metal filete-capitulo" />
		<div class="voz">
			<Player caminho="biblioteca/{data.obra.pasta ?? data.obra.secao}/{slug}/{data.capitulo}.mp3" titulo="{data.obra.titulo}, capítulo {data.capitulo}" />
		</div>

		<div class="texto">
			{#each data.paragrafos as paragrafo, indice}
				{#if !(assinaturaComoImagem && indice === assinatura)}
					{const destaque = $derived(destaqueDe(indice))}
					<div
						id="p{indice + 1}"
						class={{ paragrafo: true, grifado: !!destaque, destino: paragrafoDestaque === indice + 1 }}
						{@attach pulsoDaReferencia(paragrafoDestaque === indice + 1 ? paragrafoDestaque : null)}
						role="presentation"
						onclick={() => abrirAcoes(indice)}
					>
						<p>{paragrafo}</p>
						<!-- O parágrafo segue texto para o leitor de tela; teclado e
						     leitor abrem as ações por este botão, e o clique sobe. -->
						<button
							class="so-leitor"
							type="button"
							aria-label="{destaque ? 'Ações do parágrafo favorito' : 'Ações do parágrafo'} {indice + 1}"
						></button>
						{#if destaque?.nota}<p class="nota" in:altura>{destaque.nota}</p>{/if}
					</div>
				{/if}
			{/each}
			{#if assinaturaComoImagem}
				<span
					class="assinatura"
					role="img"
					aria-label="Assinatura de Charles Spurgeon"
					style="--assinatura: url('{base}/capas/assinatura_spurgeon.webp')"
				></span>
			{/if}
		</div>

		{#if !ehUltimo}
			<p class="proximo">
				<button class="botao botao-primario" type="button" onclick={() => passar(1)}>
					<Icone nome="chevronRight" tamanho={16} />
					Próximo capítulo
				</button>
			</p>
		{:else if logado && !consulta}
			<p class="proximo">
				<button class="botao botao-primario" type="button" onclick={terminarLeitura}>
					<Icone nome="flagCheckered" tamanho={16} />
					Terminar a leitura
				</button>
			</p>
		{/if}
		{#if logado && !consulta}
			<p class="marcar-lido">
				<Celebracao disparo={lido}>
				<button class="botao-quieto" type="button" aria-pressed={lido} onclick={alternarLidoCapitulo}>
					<MarcaDeLido {lido} />
					{lido ? 'Capítulo lido' : 'Marcar como lido'}
				</button>
				</Celebracao>
			</p>
		{/if}
		{#if aviso}
			<p class="aviso" aria-live="polite">
				{aviso}
				{#if diasMarcados.length}
					<button class="botao-quieto" type="button" onclick={desfazerDias}>Desfazer</button>
				{/if}
			</p>
		{/if}

		<!-- TabernaculoBarraDeCapitulo: chevrons nas pontas, padding 12/4.
		     No último, avançar termina a leitura. -->
		<nav class="barra-de-capitulo" aria-label="Capítulos vizinhos">
			{#if data.capitulo > 1}
				<button class="chevron-capitulo" type="button" aria-label="Capítulo anterior" title="Capítulo anterior" onclick={() => passar(-1)}>
					<Icone nome="chevronLeft" tamanho={24} />
				</button>
			{:else}
				<span class="chevron-capitulo desligado" aria-hidden="true"><Icone nome="chevronLeft" tamanho={24} /></span>
			{/if}
			<button
				class="chevron-capitulo"
				type="button"
				aria-label={ehUltimo ? 'Terminar a leitura' : 'Próximo capítulo'}
				title={ehUltimo ? 'Terminar a leitura' : 'Próximo capítulo'}
				onclick={() => passar(1)}
			>
				<Icone nome="chevronRight" tamanho={24} />
			</button>
		</nav>
	</article>

	{#if avisoDeslize}
		<AvisoComDesfazer
			texto={avisoDeslize}
			aoAgir={() => {
				avisoDeslize = '';
				void goto(rotaDoCapitulo(desfazerPara));
			}}
			aoFechar={() => (avisoDeslize = '')}
		/>
	{/if}
{/if}

<AcoesDeLeitura
	bind:aberto={folhaAberta}
	titulo="{data.titulo}, parágrafo {paragrafoAberto + 1}"
	texto={data.paragrafos[paragrafoAberto] ?? ''}
	link="{typeof location !== 'undefined' ? location.origin : ''}{base}/biblioteca/{slug}/{data.capitulo}"
	{logado}
	favoritado={!!destaqueAberto}
	notaInicial={destaqueAberto?.nota ?? ''}
	aoFavoritar={destaqueAberto?.nota
		? undefined
		: () => {
				alternarDestaque(slug, data.capitulo - 1, paragrafoAberto);
				lerDestaquesDoCapitulo();
				agendarSincronizacao();
			}}
	aoAnotar={(nota) => {
		definirNotaDestaque(slug, data.capitulo - 1, paragrafoAberto, nota);
		lerDestaquesDoCapitulo();
		agendarSincronizacao();
	}}
/>

<dialog
	class="folha-confirmacao"
	bind:this={folhaConfirmacao}
	aria-label="Terminar a leitura?"
	onclick={(evento) => {
		if (evento.target === folhaConfirmacao) folhaConfirmacao?.close();
	}}
>
	<h2>Terminar a leitura?</h2>
	<p>
		{data.obra.titulo} será dado como lido e a leitura recomeça do primeiro capítulo. Seus
		favoritos e notas continuam guardados.
	</p>
	<div class="confirmacao-acoes">
		<button class="botao-quieto" type="button" onclick={() => folhaConfirmacao?.close()}>
			Cancelar
		</button>
		<button class="botao botao-primario" type="button" onclick={confirmarTerminar}>
			Terminar
		</button>
	</div>
</dialog>

<style>
	.acao-barra {
		display: grid;
		place-items: center;
		width: 48px;
		height: 48px;
		border: 0;
		border-radius: 50%;
		background: transparent;
		color: var(--metal);
		text-decoration: none;
		cursor: pointer;
		flex: none;
	}
	.acao-barra:hover { background: rgb(from var(--metal) r g b / 0.05); }
	.acao-barra:active { background: rgb(from var(--metal) r g b / 0.16); }

	.carregando {
		padding: 32px 16px;
		text-align: center;
		color: var(--texto-suave);
	}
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

	.capitulo { padding-top: 8px; }
	.cabeca {
		display: flex;
		align-items: flex-start;
		gap: 8px;
	}
	.contextos {
		flex: 1;
		min-width: 0;
	}
	.contexto {
		margin: 0;
		font-size: 12px;
		line-height: 1.4;
		color: var(--texto-suave);
	}
	.capitulo h1 { margin-top: 4px; }
	.filete-capitulo { margin: 14px 0 16px; }
	.voz :global(.player) { margin: 0; }

	.texto { margin-top: 16px; }
	/* TabernaculoParagrafoDeLivro: faixa do grifo sempre reservada, para
	   o texto não pular quando o favorito liga. */
	.paragrafo {
		transition: background-color 200ms cubic-bezier(0.33, 1, 0.68, 1), box-shadow 200ms cubic-bezier(0.33, 1, 0.68, 1);
		position: relative;
		margin: 0 0 12px;
		padding: 4px 4px 4px 10px;
		border-left: 3px solid transparent;
		border-radius: 0 8px 8px 0;
		cursor: pointer;
		-webkit-tap-highlight-color: transparent;
	}
	.paragrafo:hover { background: rgb(from var(--metal) r g b / 0.04); }
	.paragrafo:has(> .so-leitor:focus-visible) {
		outline: 2px solid var(--metal);
		outline-offset: 2px;
	}
	.paragrafo.grifado {
		background: var(--superficie-alta);
		border-left-color: var(--metal-claro);
	}
	.paragrafo.destino { background: rgb(from var(--metal) r g b / 0.14); }
	.paragrafo p {
		margin: 0;
		font-size: 17px;
		line-height: 1.7;
		text-wrap: pretty;
		white-space: pre-line;
	}
	.paragrafo .nota {
		margin-top: 8px;
		font-size: 15px;
		font-style: italic;
		line-height: 1.55;
		color: var(--texto-suave);
	}
	/* TabernaculoAssinaturaDeSpurgeon: máscara no metal claro. */
	.assinatura {
		display: block;
		width: 80px;
		height: 40px;
		margin: 20px auto 0;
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

	.proximo {
		margin: 16px 0 0;
		text-align: center;
	}
	.marcar-lido {
		margin: 8px 0 0;
		text-align: center;
	}
	.aviso {
		display: flex;
		align-items: center;
		justify-content: center;
		gap: 8px;
		margin: 12px 0 0;
		font-size: 15px;
		line-height: 1.5;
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
		border: 0;
		border-radius: 50%;
		background: transparent;
		color: var(--metal);
		cursor: pointer;
	}
	button.chevron-capitulo:hover { background: rgb(from var(--metal) r g b / 0.05); }
	button.chevron-capitulo:active { background: rgb(from var(--metal) r g b / 0.16); }
	.chevron-capitulo.desligado {
		color: var(--texto);
		opacity: 0.38;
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
</style>
