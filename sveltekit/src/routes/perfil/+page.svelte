<script lang="ts">
	import Barra from '#lib/Barra.svelte';
	import Icone from '#lib/Icone.svelte';
	import { base } from '#lib/base.ts';
	import { consentimentoDaNuvem, entrar, observarUsuario, registrarConsentimentoDaNuvem, sair, sincronizar, type Usuario } from '#lib/conta.ts';
	import { planoAnualPorChave } from '#lib/dados.ts';
	import { planoAnualDoAno } from '#lib/estado.ts';
	import Lembretes from '#lib/Lembretes.svelte';

	let usuario = $state<Usuario | null>(null);
	// O painel admin só existe para o dono (Recursos.adminNaWeb do
	// Flutter): fora disso nem a entrada aparece.
	const ehAdmin = $derived(usuario?.email?.trim().toLowerCase() === 'felipe.anegrini@gmail.com');
	let verificandoConta = $state(true);
	let consentiu = $state(consentimentoDaNuvem());
	const ano = new Date().getFullYear();
	let tituloPlanoAnual = $state(planoAnualPorChave(planoAnualDoAno(ano)).titulo);
	let estado = $state('');
	let ocupado = $state(false);
	// Três modos (ModoDoTema do Flutter): Automático segue o sistema e
	// é o padrão; Claro e Escuro fixam a paleta.
	type ModoDoTema = 'sistema' | 'claro' | 'escuro';
	let tema = $state<ModoDoTema>('sistema');
	$effect(() => {
		const modo = document.documentElement.dataset.modoTema;
		tema = modo === 'claro' || modo === 'escuro' ? modo : 'sistema';
	});
	function escolherTema(modo: ModoDoTema) {
		tema = modo;
		const raiz = document.documentElement;
		raiz.dataset.modoTema = modo;
		raiz.dataset.theme =
			modo === 'sistema'
				? window.matchMedia('(prefers-color-scheme: light)').matches
					? 'claro'
					: 'escuro'
				: modo;
		localStorage.setItem('tabernaculo-tema', modo);
		document
			.querySelector('meta[name="theme-color"]')
			?.setAttribute('content', raiz.dataset.theme === 'claro' ? '#F7F1E3' : '#2E1B10');
	}

	$effect(() => {
		let cancelar: (() => void) | undefined;
		observarUsuario((atual) => {
			usuario = atual;
			verificandoConta = false;
			consentiu = consentimentoDaNuvem();
			tituloPlanoAnual = planoAnualPorChave(planoAnualDoAno(ano)).titulo;
		}).then((fn) => (cancelar = fn));
		return () => cancelar?.();
	});

	async function agir(acao: () => Promise<void>, sucesso: string) {
		ocupado = true;
		estado = '';
		try {
			await acao();
			estado = sucesso;
		} catch {
			estado = 'Não deu para concluir. Confira a conexão e tente de novo.';
		} finally {
			ocupado = false;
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
	<!-- Sem conta, a tela inteira é o cartão de entrar centrado
	     (perfil.dart + cartao_de_entrar.dart). -->
	<div class="entrar-centro">
		<section class="cartao cartao-entrar">
			<h2>Entre para ver seu perfil</h2>
			<p>
				Seu cronograma de anos anteriores, os planos concluídos, os favoritos e as notas ficam na
				conta.
			</p>
			<button
				class="botao botao-primario"
				type="button"
				disabled={ocupado}
				onclick={() => agir(entrar, 'Conta conectada.')}
			>
				<Icone nome="rightToBracket" tamanho={16} />
				Entrar
			</button>
			{#if estado}<p class="erro-entrar" role="alert">{estado}</p>{/if}
		</section>
	</div>
{:else}
<div class="pagina">
	<!-- Cabecalho do perfil (perfil.dart): avatar de 72, vao 14,
	     nome headlineMedium, e-mail bodySmall, filete de 64. -->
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
				<h2>{usuario.nome ?? 'Sua conta'}</h2>
				{#if usuario.email}<span class="email">{usuario.email}</span>{/if}
			</span>
		</div>
		<hr class="filete-metal filete-64" />
	</header>

	<section class="secao" aria-label="Conta">
		<h3 class="secao-titulo">Conta</h3>
		<!-- Interruptor (interruptor.dart): titulo, explicacao e o
		     switch a direita, sem respiro lateral. -->
		<label class="interruptor">
			<span class="interruptor-texto">
				<span class="interruptor-titulo">Sincronizar entre aparelhos</span>
				<span class="interruptor-sub">
					Concordo em sincronizar favoritos, anotações, progresso e conversas
					entre os aparelhos da minha conta.
				</span>
			</span>
			<input type="checkbox" role="switch" bind:checked={consentiu} onchange={() => { if (consentiu) registrarConsentimentoDaNuvem(); }} />
		</label>
		<div class="acoes">
			<button
				class="botao botao-primario"
				type="button"
				disabled={ocupado || !consentiu}
				onclick={() => agir(() => sincronizar(usuario!.uid, consentiu), 'Sincronizado.')}
			>
				Sincronizar agora
			</button>
		</div>
		<button
			class="item-menu"
			type="button"
			disabled={ocupado}
			onclick={() => agir(sair, 'Você saiu da conta.')}
		>
			<span class="item-icone"><Icone nome="rightFromBracket" tamanho={20} /></span>
			<span class="item-texto"><span class="item-titulo">Sair</span></span>
		</button>
	</section>

	<section class="secao" aria-label="Aparência">
		<h3 class="secao-titulo">Aparência</h3>
		<div class="acoes">
			<button class="chip" type="button" aria-pressed={tema === 'sistema'} onclick={() => escolherTema('sistema')}>Automático</button>
			<button class="chip" type="button" aria-pressed={tema === 'claro'} onclick={() => escolherTema('claro')}>Claro</button>
			<button class="chip" type="button" aria-pressed={tema === 'escuro'} onclick={() => escolherTema('escuro')}>Escuro</button>
		</div>
	</section>

	<section class="secao" aria-label="Lembretes">
		<h3 class="secao-titulo">Lembretes</h3>
		<!-- A mesma seção da folha de ajustes: interruptor, horários na
		     ordem Leitura, Manhã e Noite, Promessas e O Intérprete, e o
		     relógio para alterar a hora. -->
		<Lembretes />
	</section>

	{#if estado}<p class="estado" aria-live="polite">{estado}</p>{/if}

	<nav class="secao" aria-label="Seus dados">
		<h3 class="secao-titulo">Seus dados</h3>
		<a class="item-menu" href="{base}/notas">
			<span class="item-icone"><Icone nome="bookmark" tamanho={20} /></span>
			<span class="item-texto">
				<span class="item-titulo">Favoritos e notas</span>
				<span class="item-sub">Versículos marcados neste aparelho</span>
			</span>
			<span class="item-seta"><Icone nome="angleRight" tamanho={16} /></span>
		</a>
		<a class="item-menu" href="{base}/meus-planos">
			<span class="item-icone"><Icone nome="calendarPlus" tamanho={20} /></span>
			<span class="item-texto">
				<span class="item-titulo">Meus planos</span>
				<span class="item-sub">Planos personalizados de leitura</span>
			</span>
			<span class="item-seta"><Icone nome="angleRight" tamanho={16} /></span>
		</a>
		<a class="item-menu" href="{base}/historico">
			<span class="item-icone"><Icone nome="listUl" tamanho={20} /></span>
			<span class="item-texto">
				<span class="item-titulo">Histórico</span>
				<span class="item-sub">Última leitura e progresso</span>
			</span>
			<span class="item-seta"><Icone nome="angleRight" tamanho={16} /></span>
		</a>
		<a class="item-menu" href="{base}/linha-do-tempo">
			<span class="item-icone"><Icone nome="timeline" tamanho={20} /></span>
			<span class="item-texto">
				<span class="item-titulo">Linha do tempo</span>
				<span class="item-sub">A vida de Spurgeon</span>
			</span>
			<span class="item-seta"><Icone nome="angleRight" tamanho={16} /></span>
		</a>
		<a class="item-menu" href="{base}/sobre">
			<span class="item-icone"><Icone nome="circleInfo" tamanho={20} /></span>
			<span class="item-texto">
				<span class="item-titulo">Sobre</span>
				<span class="item-sub">Privacidade, termos e perguntas frequentes</span>
			</span>
			<span class="item-seta"><Icone nome="angleRight" tamanho={16} /></span>
		</a>
		<a class="item-menu" href="{base}/plano">
			<span class="item-icone"><Icone nome="calendarDays" tamanho={20} /></span>
			<span class="item-texto">
				<span class="item-titulo">Plano anual</span>
				<span class="item-sub">{tituloPlanoAnual}</span>
			</span>
			<span class="item-seta"><Icone nome="angleRight" tamanho={16} /></span>
		</a>
		{#if ehAdmin}
			<a class="item-menu" href="{base}/admin">
				<span class="item-icone"><Icone nome="screwdriverWrench" tamanho={20} /></span>
				<span class="item-texto">
					<span class="item-titulo">Administração</span>
					<span class="item-sub">Recursos e acessos ao chat</span>
				</span>
				<span class="item-seta"><Icone nome="angleRight" tamanho={16} /></span>
			</a>
		{/if}
	</nav>
</div>
{/if}

<style>
	/* Perfil (perfil.dart): lista 20/16/20/40, secoes com vao de 32. */
	.pagina {
		padding: 16px 20px 112px;
	}

	.erro-entrar {
		margin: 12px 0 0;
		font-size: 14px;
		color: var(--carmim);
	}

	.identidade {
		display: flex;
		align-items: center;
		gap: 14px;
	}
	.avatar { overflow: hidden; }
	.avatar img { width: 100%; height: 100%; object-fit: cover; }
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
	.estado {
		margin: 16px 0 0;
		font-size: 15px;
		color: var(--texto-suave);
	}

	.interruptor {
		display: flex;
		align-items: center;
		gap: 16px;
		min-height: 56px;
		padding: 8px 0;
		cursor: pointer;
	}
	.interruptor-texto {
		flex: 1;
		display: grid;
	}
	.interruptor-titulo {
		font-size: 16px;
		line-height: 1.45;
	}
	.interruptor-sub {
		font-size: 14px;
		line-height: 1.45;
		color: var(--texto-suave);
	}
	/* Switch do Material: trilho 52x32, escolhido no metal. */
	.interruptor input {
		appearance: none;
		flex: none;
		width: 52px;
		height: 32px;
		margin: 0;
		border: 2px solid var(--texto-suave);
		border-radius: 16px;
		background: var(--superficie-alta);
		position: relative;
		cursor: pointer;
		transition: background-color 0.14s ease-out, border-color 0.14s ease-out;
	}
	.interruptor input::after {
		content: '';
		position: absolute;
		top: 50%;
		left: 6px;
		width: 16px;
		height: 16px;
		border-radius: 50%;
		background: var(--texto-suave);
		transform: translateY(-50%);
		transition: left 0.14s ease-out, width 0.14s ease-out, height 0.14s ease-out,
			background-color 0.14s ease-out;
	}
	.interruptor input:checked {
		border-color: var(--metal);
		background: var(--metal);
	}
	.interruptor input:checked::after {
		left: 24px;
		width: 24px;
		height: 24px;
		background: var(--sobre-botao);
	}
	.interruptor input:focus-visible {
		outline: 2px solid var(--metal);
		outline-offset: 2px;
	}

	.acoes {
		display: flex;
		flex-wrap: wrap;
		gap: 8px;
		margin: 8px 0;
	}
	.botao:disabled {
		opacity: 0.38;
		cursor: default;
	}

	/* Item de menu / ListTile: sem respiro lateral, icone no metal,
	   titulo 16, subtitulo 14 na cor de apoio, seta de 16. */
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
	.item-menu:disabled {
		opacity: 0.38;
		cursor: default;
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

	@media (prefers-reduced-motion: reduce) {
		.interruptor input,
		.interruptor input::after {
			transition: none;
		}
	}
</style>
