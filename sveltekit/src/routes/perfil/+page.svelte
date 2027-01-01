<script lang="ts">
	import { goto } from '$app/navigation';
	import Barra from '#lib/Barra.svelte';
	import ProgressoFino from '#lib/ProgressoFino.svelte';
	import NumeroQueConta from '#lib/NumeroQueConta.svelte';
	import Celebracao from '#lib/Celebracao.svelte';
	import Icone from '#lib/Icone.svelte';
	import Entrar from '#lib/Entrar.svelte';
	import { mostrarAviso, mostrarErro } from '#lib/aviso.ts';
	import { base } from '#lib/base.ts';
	import versaoJson from '#lib/gerado/versao.json';
	const versao = versaoJson.versao;
	import {
		apagarConta,
		observarUsuario,
		sair,
		zerarDiasDoPlanoCompartilhado,
		type Usuario
	} from '#lib/conta.ts';
	import { ehBissexto, obraPorSlug, planoAnualPorChave } from '#lib/dados.ts';
	import {
		copiaPlanosLocal,
		destaques,
		diasLidos,
		diasLidosNoAno,
		marcacoes,
		planoAnualDoAno,
		salvarPlanos,
		type CopiaPlanos,
		type PlanoDoUsuario
	} from '#lib/estado.ts';
	import {
		diasMontadosDoPlano,
		listaDosLivros,
		planoDeJesus,
		planoEstaConcluido,
		recomecarPlanoNaCopia,
		totalDeCapitulosDoPlano
	} from '#lib/planos.ts';

	// Perfil (perfil.dart): quem está na conta, cronograma de anos
	// anteriores, planos concluídos, favoritos e notas, e a conta (Sair
	// e Apagar). Tema, lembretes e Sobre moram nos Ajustes, não aqui.
	let usuario = $state<Usuario | null>(null);
	let verificandoConta = $state(true);
	let saindo = $state(false);
	let apagando = $state(false);
	let copia = $state<CopiaPlanos>({
		planos: [],
		planos_lidos: {},
		planos_concluidos: {},
		planos_recomecados: {}
	});
	let anos = $state<number[]>([]);
	let favoritos = $state(0);
	let notas = $state(0);
	const anoAtual = new Date().getFullYear();

	function carregar() {
		copia = copiaPlanosLocal();
		const encontrados = new Set<number>();
		for (const chave of diasLidos()) {
			const data = chave.includes(':') ? chave.split(':').at(-1)! : chave;
			const ano = Number.parseInt(data.split('-')[0], 10);
			if (Number.isInteger(ano) && ano < anoAtual) encontrados.add(ano);
		}
		anos = [...encontrados].sort((a, b) => b - a);
		// Contagem das três origens (contarFavoritosENotas): marcações da
		// Bíblia e destaques conhecidos de Devocional/Biblioteca; destaque
		// com nota conta também como nota.
		const destaquesConhecidos = destaques().filter(
			(d) =>
				['devocional_manha', 'devocional_noite', 'devocional_promessas'].includes(d.slug) ||
				obraPorSlug(d.slug)
		);
		const marcacoesAtuais = marcacoes();
		favoritos = marcacoesAtuais.length + destaquesConhecidos.length;
		notas =
			marcacoesAtuais.filter((m) => m.nota?.trim()).length +
			destaquesConhecidos.filter((d) => d.nota.trim()).length;
	}

	$effect(() => {
		let cancelar: (() => void) | undefined;
		observarUsuario((atual) => {
			usuario = atual;
			verificandoConta = false;
			if (atual) carregar();
		}).then((fn) => (cancelar = fn));
		const aoSincronizar = () => carregar();
		window.addEventListener('tabernaculo:sincronia-terminou', aoSincronizar);
		return () => {
			cancelar?.();
			window.removeEventListener('tabernaculo:sincronia-terminou', aoSincronizar);
		};
	});

	const concluidos = $derived(
		[planoDeJesus, ...copia.planos]
			.filter((plano) => planoEstaConcluido(plano, copia.planos_lidos[plano.id]))
			.sort((a, b) => {
				const dataA = copia.planos_concluidos[a.id];
				const dataB = copia.planos_concluidos[b.id];
				if (!dataA) return dataB ? 1 : 0;
				if (!dataB) return -1;
				return dataB - dataA;
			})
	);

	function dataNumerica(ms: number): string {
		const data = new Date(ms);
		return `${String(data.getDate()).padStart(2, '0')}/${String(data.getMonth() + 1).padStart(2, '0')}/${data.getFullYear()}`;
	}

	// Confirmação destrutiva (confirmar do aviso.dart).
	let dialogoConfirmar = $state<HTMLDialogElement | null>(null);
	let confirmarTitulo = $state('');
	let confirmarConteudo = $state('');
	let confirmarRotulo = $state('');
	let resolverConfirmacao: ((v: boolean) => void) | null = null;
	function confirmar(titulo: string, conteudo: string, rotulo: string): Promise<boolean> {
		confirmarTitulo = titulo;
		confirmarConteudo = conteudo;
		confirmarRotulo = rotulo;
		dialogoConfirmar?.showModal();
		return new Promise((resolve) => (resolverConfirmacao = resolve));
	}
	function responderConfirmacao(valor: boolean) {
		dialogoConfirmar?.close();
		resolverConfirmacao?.(valor);
		resolverConfirmacao = null;
	}
	function avisar(texto: string, erro = false) {
		if (erro) mostrarErro(texto);
		else mostrarAviso(texto);
	}

	async function fazerDeNovo(plano: PlanoDoUsuario) {
		const confirmou = await confirmar(
			'Fazer o plano de novo?',
			'Seu progresso volta a zero.',
			'Fazer de novo'
		);
		if (!confirmou) return;
		// Compartilhado: a nuvem vem antes, senão o documento devolveria
		// os dias pelo espelho local.
		if (plano.compartilhado) {
			try {
				await zerarDiasDoPlanoCompartilhado(plano.id);
			} catch {
				avisar('Não foi possível guardar. Verifique a conexão e tente de novo.', true);
				return;
			}
		}
		const nova = copiaPlanosLocal();
		recomecarPlanoNaCopia(nova, plano.id);
		salvarPlanos(nova);
		copia = nova;
	}

	// Sair confirma, salva na conta antes (o item diz que está salvando)
	// e volta para a Hoje (sair_da_conta.dart + perfil.dart).
	async function sairDaConta() {
		if (saindo || apagando) return;
		const confirmou = await confirmar(
			'Sair da conta?',
			'Favoritos, notas e progresso ficam guardados na sua conta e voltam quando você entrar de novo.',
			'Sair'
		);
		if (!confirmou) return;
		saindo = true;
		try {
			const guardou = await sair();
			avisar(
				guardou
					? 'Você saiu da conta'
					: 'Você saiu, mas nem tudo foi guardado na conta. Seus dados ficaram neste aparelho'
			);
			await goto(`${base}/hoje`);
		} catch {
			avisar('Não foi possível sair agora. Tente de novo', true);
		} finally {
			saindo = false;
		}
	}

	// Apagar conta e dados é a retirada do consentimento: sem
	// interruptor decorativo, retirar é apagar cópia e conta.
	async function apagarContaEDados() {
		if (saindo || apagando) return;
		const confirmou = await confirmar(
			'Apagar conta e dados?',
			'Sua conta no Tabernáculo será apagada, com o que ela guarda na nuvem e neste navegador: favoritos, anotações, progresso, leituras da Biblioteca e conversas. Você sai de todos os planos compartilhados e da conta, e o lembrete deste aparelho é desligado. Denúncias de resposta já enviadas ficam guardadas até serem revisadas e apagadas. Sua conta do Google ou da Apple não é tocada. O provedor pode pedir que você entre de novo para confirmar. Essa ação não pode ser desfeita.',
			'Apagar conta'
		);
		if (!confirmou) return;
		apagando = true;
		try {
			await apagarConta();
			avisar('Conta e dados apagados');
			await goto(`${base}/hoje`);
		} catch {
			avisar('Não foi possível apagar agora. Tente de novo', true);
		} finally {
			apagando = false;
		}
	}
</script>

<svelte:head>
	<title>Perfil | Tabernáculo</title>
	<meta name="description" content="Conta e sincronização do Tabernáculo." />
</svelte:head>

<Barra titulo="Perfil" voltar="/hoje" />
{#if verificandoConta}
	<p class="verificando-conta" role="status">
		<Icone nome="hourglassStart" tamanho={16} />
		Verificando sua conta
	</p>
{:else if !usuario}
	<div class="entrar-centro">
		<section class="cartao cartao-entrar">
			<h2>Entre para ver seu perfil</h2>
			<p>
				Seu cronograma de anos anteriores, os planos concluídos, os favoritos e as notas ficam na
				conta.
			</p>
			<Entrar />
		</section>
	</div>
{:else}
	<div class="pagina">
		<header class="cabecalho">
			<div class="identidade">
				<span class="avatar" aria-hidden="true">
					{#if usuario.foto}
						<img src={usuario.foto} alt="" />
					{:else}
						{(usuario.nome ?? '?').trim().charAt(0).toUpperCase() || '?'}
					{/if}
				</span>
				<span class="identidade-texto">
					<h2>{usuario.nome?.trim() || 'Sua conta'}</h2>
					{#if usuario.email}<span class="email">{usuario.email}</span>{/if}
				</span>
			</div>
			<hr class="filete-metal filete-64" />
		</header>

		{#if anos.length}
			<section class="secao" aria-label="Cronograma">
				<h3 class="secao-titulo">Cronograma</h3>
				{#each anos as ano (ano)}
					<a class="item-menu" href="{base}/perfil/cronograma/{ano}">
						<span class="item-texto">
							<span class="item-titulo">
								{ano} · {diasLidosNoAno(ano, planoAnualDoAno(ano))} de {ehBissexto(ano)
									? 366
									: 365} dias
							</span>
							<span class="item-sub">{planoAnualPorChave(planoAnualDoAno(ano)).titulo}</span>
						</span>
						<span class="item-seta"><Icone nome="angleRight" tamanho={16} /></span>
					</a>
				{/each}
			</section>
		{/if}

		{#if concluidos.length}
			<section class="secao" aria-label="Planos concluídos">
				<h3 class="secao-titulo">Planos concluídos</h3>
				{#each concluidos as plano (plano.id)}
					{const totalDeDias = $derived(diasMontadosDoPlano(plano).length)}
					{const lidos = $derived((copia.planos_lidos[plano.id] ?? []).length)}
					<article class="cartao cartao-plano">
						<h4>
							<a href="{base}/plano/{encodeURIComponent(plano.id)}">{plano.titulo}</a>
						</h4>
						<p class="livros">{listaDosLivros(plano.livros, plano.origem === 'biblioteca' ? 'biblioteca' : 'biblia')}</p>
						<p class="meta">{plano.dias} dias · {totalDeCapitulosDoPlano(plano)} capítulos</p>
						<p class="lidos"><NumeroQueConta valor={lidos} formato={(n) => `${n} de ${totalDeDias} dias lidos`} /></p>
						<Celebracao disparo={lidos}><ProgressoFino fracao={totalDeDias ? lidos / totalDeDias : 0} rotulo="Progresso de {plano.titulo}" altura={8} /></Celebracao>
						<div class="rodape-concluido">
							{#if copia.planos_concluidos[plano.id]}
								<span>Concluído em {dataNumerica(copia.planos_concluidos[plano.id])}</span>
							{:else}
								<span></span>
							{/if}
							<button class="botao-quieto" type="button" onclick={() => fazerDeNovo(plano)}>
								<Icone nome="arrowRotateLeft" tamanho={16} />
								Fazer de novo
							</button>
						</div>
					</article>
				{/each}
			</section>
		{/if}

		<section class="secao" aria-label="Favoritos e notas">
			<h3 class="secao-titulo">Favoritos e notas</h3>
			{#if favoritos === 0}
				<p class="vazio">Nenhum favorito nem nota ainda</p>
			{:else}
				<p
					class="contagem"
					aria-label="{favoritos} {favoritos === 1 ? 'favorito' : 'favoritos'}, {notas} {notas ===
					1
						? 'nota'
						: 'notas'}"
				>
					Favoritos {favoritos} · Notas {notas}
				</p>
				<a class="item-menu" href="{base}/notas?aba=todas">
					<span class="item-texto"><span class="item-titulo">Ver favoritos e notas</span></span>
					<span class="item-seta"><Icone nome="angleRight" tamanho={16} /></span>
				</a>
			{/if}
		</section>

		<section class="secao" aria-label="Conta">
			<h3 class="secao-titulo">Conta</h3>
			<button
				class="item-menu"
				type="button"
				aria-label={saindo ? 'Sair, salvando na conta' : 'Sair'}
				onclick={sairDaConta}
			>
				<span class="item-icone">
					<Icone nome={saindo ? 'hourglassHalf' : 'rightFromBracket'} tamanho={20} />
				</span>
				<span class="item-texto">
					<span class="item-titulo">Sair</span>
					{#if saindo}<span class="item-sub" role="status">Salvando na conta antes de sair</span>{/if}
				</span>
			</button>
			<button
				class="item-menu"
				type="button"
				aria-label="Apagar conta e dados. Apaga sua conta no app e tudo o que ela guarda, na nuvem e neste navegador."
				onclick={apagarContaEDados}
			>
				<span class="item-icone"><Icone nome="trash" tamanho={20} /></span>
				<span class="item-texto">
					<span class="item-titulo">Apagar conta e dados</span>
					<span class="item-sub">
						Apaga sua conta no app e tudo o que ela guarda, na nuvem e neste navegador.
					</span>
				</span>
			</button>
		</section>
	</div>
{/if}

<p class="versao-app">Tabernáculo {versao}</p>

<dialog
	class="dialogo"
	bind:this={dialogoConfirmar}
	aria-labelledby="confirmar-titulo"
	onclose={() => responderConfirmacao(false)}
>
	<h2 id="confirmar-titulo">{confirmarTitulo}</h2>
	<p>{confirmarConteudo}</p>
	<div class="dialogo-acoes">
		<button class="botao-quieto" type="button" onclick={() => responderConfirmacao(false)}>
			Cancelar
		</button>
		<button class="botao botao-primario" type="button" onclick={() => responderConfirmacao(true)}>
			{confirmarRotulo}
		</button>
	</div>
</dialog>

<style>
	.pagina {
		padding: 16px 20px 112px;
	}
	.identidade {
		display: flex;
		align-items: center;
		gap: 14px;
	}
	.avatar {
		flex: none;
		display: grid;
		place-items: center;
		width: 72px;
		height: 72px;
		border-radius: 50%;
		background: var(--superficie-alta);
		font-family: 'Cinzel', serif;
		font-size: 22px;
		font-weight: 600;
		color: var(--metal);
		overflow: hidden;
	}
	.avatar img {
		width: 100%;
		height: 100%;
		object-fit: cover;
	}
	.identidade-texto {
		display: grid;
		min-width: 0;
	}
	.identidade-texto h2 {
		font-size: 22px;
	}
	.email {
		margin-top: 4px;
		font-size: 13px;
		color: var(--texto-suave);
		overflow-wrap: anywhere;
	}
	.filete-64 {
		width: 64px;
		margin: 14px 0 0;
	}
	.secao {
		margin-top: 32px;
	}
	.secao-titulo {
		margin-bottom: 10px;
		font-size: 19px;
	}
	.vazio {
		margin: 0;
		font-size: 15px;
		color: var(--texto-suave);
	}
	.contagem {
		margin: 0;
		font-size: 17px;
	}
	.item-menu {
		display: flex;
		align-items: center;
		gap: 16px;
		width: 100%;
		min-height: 56px;
		padding: 8px 0;
		border: 0;
		border-radius: 12px;
		background: transparent;
		color: var(--texto);
		text-align: left;
		text-decoration: none;
		cursor: pointer;
	}
	.item-menu:hover {
		background: rgb(from var(--metal) r g b / 0.05);
	}
	.item-menu:active {
		background: rgb(from var(--metal) r g b / 0.12);
	}
	.item-icone {
		flex: none;
		display: grid;
		place-items: center;
		width: 24px;
		color: var(--metal);
	}
	.item-texto {
		flex: 1;
		display: grid;
		min-width: 0;
	}
	.item-titulo {
		font-size: 16px;
		line-height: 1.45;
	}
	.item-sub {
		font-size: 14px;
		line-height: 1.45;
		color: var(--texto-suave);
	}
	.item-seta {
		flex: none;
		color: var(--texto-suave);
	}

	/* Cartão de plano concluído (cartao_de_plano.dart + rodapé). */
	.cartao-plano {
		margin-bottom: 10px;
		padding: 16px;
	}
	.cartao-plano h4 {
		font-size: 18px;
	}
	.cartao-plano h4 a {
		color: inherit;
		text-decoration: none;
	}
	.livros,
	.meta,
	.lidos {
		margin: 4px 0 0;
		font-size: 14px;
		line-height: 1.45;
		color: var(--texto-suave);
	}
	.rodape-concluido {
		display: flex;
		align-items: center;
		justify-content: space-between;
		gap: 12px;
		margin-top: 8px;
		font-size: 12px;
		color: var(--texto-suave);
	}

	.versao-app {
		margin: 24px 0 0;
		text-align: center;
		font-size: 13px;
		color: var(--texto-suave);
	}
	.dialogo {
		width: min(calc(100% - 40px), 560px);
		max-height: calc(100dvh - 40px);
		overflow: auto;
		padding: 24px;
		border: 1px solid var(--divisor);
		border-radius: 20px;
		background: var(--superficie);
		color: var(--texto);
		box-shadow: 0 18px 50px var(--sombra);
	}
	.dialogo::backdrop {
		background: rgb(0 0 0 / 0.5);
	}
	.dialogo h2 {
		margin: 0 0 16px;
		font-size: 24px;
		line-height: 1.25;
	}
	.dialogo p {
		margin: 0 0 14px;
		line-height: 1.55;
	}
	.dialogo-acoes {
		display: flex;
		justify-content: flex-end;
		gap: 8px;
		margin-top: 18px;
	}
</style>
