<script lang="ts">
	import { page } from '$app/state';
	import { base } from '#lib/base.ts';
	import {
		agendarSincronizacao,
		boasVindasPendentes,
		consentimentoDaNuvem,
		consentimentoJaNaConta,
		marcarBoasVindasVistas,
		observarUsuario,
		pedirPermissaoDeLembretes,
		registrarConsentimentoDaNuvem,
		sair,
		sincronizar,
		type Usuario
	} from '#lib/conta.ts';
	import { planosAnuais, type ChavePlanoAnual } from '#lib/dados.ts';
	import {
		definirPlanoAnual,
		planoAnualDoAno,
		temEscolhaDoPlanoAnual
	} from '#lib/estado.ts';
	import { modalSemSaida } from '#lib/dialogo.ts';
	import Icone from '#lib/Icone.svelte';
	import MarcaDeLido from '#lib/MarcaDeLido.svelte';
	import { goto } from '$app/navigation';
	import {
		gravarCadastroDeLembretes,
		lerCadastroDeLembretes,
		rearmarLembretes
	} from '#lib/lembretes.ts';

	let usuario = $state<Usuario | null>(null);
	let verificando = $state(true);
	let pedindoConsentimento = $state(false);
	let mostrandoBoasVindas = $state(false);
	let noPlanoDoLink = $state(false);
	let escolhendoPlano = $state(false);
	let pedindoNotificacoes = $state(false);
	let escolhido = $state<ChavePlanoAnual>('tabernaculo');
	let ocupado = $state(false);
	const ano = new Date().getFullYear();

	async function conferir(atual: Usuario | null) {
		usuario = atual;
		verificando = false;
		pedindoConsentimento = false;
		mostrandoBoasVindas = false;
		escolhendoPlano = false;
		if (!atual) return;
		if (!consentimentoDaNuvem() && !(await consentimentoJaNaConta(atual.uid))) {
			if (usuario?.uid !== atual.uid) return;
			pedindoConsentimento = true;
			return;
		}
		await sincronizar(atual.uid, true).catch(() => {});
		if (usuario?.uid !== atual.uid) return;
		await importarLembretesDaConta();
		void proximoPortao();
	}

	// Depois do consentimento: boas-vindas só da conta recém-criada, no
	// primeiro login (apresenta A Vida de Jesus), e só então a escolha
	// do plano anual. Conta antiga nunca as vê de novo, nem em aparelho
	// novo: quem arma a pendência é a criação da conta, em conta.ts, e
	// não a ausência da marca local neste aparelho. Marca como visto
	// antes de mostrar: fechar de qualquer jeito não traz de volta.
	async function proximoPortao() {
		// Escolha feita em outro aparelho (PWA) desce na sincronia:
		// confere a conta de novo antes de pedir a escolha aqui.
		if (usuario && temEscolhaDoPlanoAnual(ano) === false) {
			await sincronizar(usuario.uid, true).catch(() => {});
		}
		if (usuario && boasVindasPendentes(usuario.uid)) {
			marcarBoasVindasVistas(usuario.uid);
			const caminho = location.pathname;
			noPlanoDoLink =
				caminho.includes('/plano/') && !caminho.endsWith('/plano/jesus');
			mostrandoBoasVindas = true;
			return;
		}
		if (!temEscolhaDoPlanoAnual(ano)) {
			escolhido = planoAnualDoAno(ano - 1);
			escolhendoPlano = true;
		}
	}

	// Conta com lembretes ligados: os horários descem na sincronia e o
	// cadastro deste aparelho ativa logo após o login (Felipe,
	// 31/12/2026). Permissão ainda não dada pede um toque: o navegador
	// não aceita o pedido sem gesto da pessoa.
	async function importarLembretesDaConta() {
		const cadastro = lerCadastroDeLembretes();
		if (!cadastro.ativo || !('Notification' in window)) return;
		if (Notification.permission === 'granted') {
			await rearmarLembretes().catch(() => {});
		} else if (Notification.permission === 'default') {
			pedindoNotificacoes = true;
		}
	}

	async function ativarNotificacoes() {
		ocupado = true;
		try {
			if (await pedirPermissaoDeLembretes()) {
				// Ativar aqui liga de verdade: sem gravar ativo, as
				// configurações mostravam desligado (Felipe, 01/01/2027).
				gravarCadastroDeLembretes({ ...lerCadastroDeLembretes(), ativo: true });
				window.dispatchEvent(new CustomEvent('tabernaculo:lembretes-importados'));
				await rearmarLembretes();
			}
		} catch {
		} finally {
			ocupado = false;
			pedindoNotificacoes = false;
		}
	}

	function fecharBoasVindas(verPlano: boolean) {
		mostrandoBoasVindas = false;
		if (verPlano) {
			void goto(`${base}/plano/jesus`);
			return;
		}
		void proximoPortao();
	}

	$effect(() => {
		let cancelar: (() => void) | undefined;
		observarUsuario((atual) => void conferir(atual)).then((fn) => (cancelar = fn));
		const aoMudar = () => agendarSincronizacao();
		window.addEventListener('tabernaculo:estado-pessoal', aoMudar);
		// Voltar ao app puxa a conta: leitura feita no site aparece no
		// PWA sem precisar fechar e abrir de novo.
		const aoVoltar = () => {
			if (document.visibilityState === 'visible') agendarSincronizacao();
			// Esconder ou fechar sai na hora, sem esperar o debounce:
			// a última leitura feita agora sobe antes de o app morrer.
			else agendarSincronizacao(true);
		};
		const aoFechar = () => agendarSincronizacao(true);
		document.addEventListener('visibilitychange', aoVoltar);
		window.addEventListener('focus', aoVoltar);
		window.addEventListener('pagehide', aoFechar);
		return () => {
			cancelar?.();
			window.removeEventListener('tabernaculo:estado-pessoal', aoMudar);
			document.removeEventListener('visibilitychange', aoVoltar);
			window.removeEventListener('focus', aoVoltar);
			window.removeEventListener('pagehide', aoFechar);
		};
	});

	// O link da política sai de dentro do consentimento: nela o diálogo
	// recolhe para dar para ler, e volta ao sair da página.
	const lendoPolitica = $derived(page.url.pathname.replace(/\/$/, '') === `${base}/privacidade`);

	async function concordar() {
		if (!usuario || ocupado) return;
		ocupado = true;
		registrarConsentimentoDaNuvem();
		pedindoConsentimento = false;
		try {
			await sincronizar(usuario.uid, true);
		} catch {
			// A próxima abertura ou mudança tenta de novo, como no Flutter.
		} finally {
			ocupado = false;
		}
		await importarLembretesDaConta();
		void proximoPortao();
	}

	async function recusar() {
		if (ocupado) return;
		ocupado = true;
		try {
			await sair();
		} finally {
			ocupado = false;
			pedindoConsentimento = false;
		}
	}

	function confirmarPlano() {
		definirPlanoAnual(ano, escolhido);
		// Sobe na hora, sem esperar o debounce: fechar o PWA logo
		// depois de escolher não pode perder a escolha para o site.
		if (usuario) void sincronizar(usuario.uid, true).catch(() => {});
		escolhendoPlano = false;
		// O lembrete de leitura segue o plano anual: reagenda com a
		// escolha nova (escolha_do_plano_anual.dart).
		void rearmarLembretes();
		// Hoje e Plano leem a escolha ao montar; recarregar a rota atual
		// troca a leitura sem deixar a tela antiga por baixo do diálogo.
		window.dispatchEvent(new CustomEvent('tabernaculo:plano-anual'));
	}
</script>

{#if !verificando && pedindoConsentimento && !lendoPolitica}
	<dialog class="dialogo" role="alertdialog" {@attach modalSemSaida} aria-labelledby="consentimento-titulo">
		<!-- svelte-ignore a11y_autofocus -->
		<h2 tabindex="-1" autofocus id="consentimento-titulo">Seus dados na nuvem</h2>
		<p>
			Favoritos, anotações, dias de leitura e conversas do chat falam da sua fé, e a lei os
			trata como dados pessoais sensíveis.
		</p>
		<p>
			Com a sua conta, eles ficam guardados na nuvem do aplicativo (Firebase, do Google, que
			pode usar servidores fora do Brasil), só para sincronizar entre os seus aparelhos. Nada
			disso é vendido nem usado para anúncio. Ao concordar, você consente com esse uso.
		</p>
		<p>
			Você pode retirar o consentimento quando quiser, apagando a cópia da nuvem no seu perfil,
			aberto pelo seu avatar na Hoje.
		</p>
		<a class="link" href="{base}/privacidade">Ler a política de privacidade</a>
		<div class="acoes">
			<button class="botao-quieto" type="button" disabled={ocupado} onclick={recusar}>
				Sair da conta
			</button>
			<button class="botao botao-primario" type="button" disabled={ocupado} onclick={concordar}>
				Concordar
			</button>
		</div>
	</dialog>
{:else if !verificando && !pedindoConsentimento && pedindoNotificacoes}
	<dialog class="dialogo" role="alertdialog" {@attach modalSemSaida} aria-labelledby="notificacoes-titulo">
		<!-- svelte-ignore a11y_autofocus -->
		<h2 tabindex="-1" autofocus id="notificacoes-titulo">Seus lembretes</h2>
		<p>
			Sua conta tem os lembretes ligados, com os horários que você configurou. Ative as
			notificações para recebê-los neste aparelho também.
		</p>
		<div class="acoes">
			<button
				class="botao-quieto"
				type="button"
				disabled={ocupado}
				onclick={() => (pedindoNotificacoes = false)}
			>
				Agora não
			</button>
			<button
				class="botao botao-primario"
				type="button"
				disabled={ocupado}
				onclick={ativarNotificacoes}
			>
				Ativar notificações
			</button>
		</div>
	</dialog>
{:else if !verificando && mostrandoBoasVindas}
	<dialog class="dialogo" role="alertdialog" {@attach modalSemSaida} aria-labelledby="boas-vindas-titulo">
		<!-- svelte-ignore a11y_autofocus -->
		<h2 tabindex="-1" autofocus id="boas-vindas-titulo">Boas-vindas ao Tabernáculo</h2>
		<p>
			Sua conta já vem com o plano "A Vida de Jesus em 30 dias": os quatro evangelhos em
			harmonia, um trecho por dia.
		</p>
		<p>
			Você o encontra na aba Plano, em Meus Planos. Ele é fixo: não pode ser alterado nem
			excluído.
		</p>
		<div class="acoes">
			{#if noPlanoDoLink}
				<button class="botao botao-primario" type="button" onclick={() => fecharBoasVindas(false)}>
					Entendi
				</button>
			{:else}
				<button class="botao-quieto" type="button" onclick={() => fecharBoasVindas(false)}>
					Depois
				</button>
				<button class="botao botao-primario" type="button" onclick={() => fecharBoasVindas(true)}>
					Ver o plano
				</button>
			{/if}
		</div>
	</dialog>
{:else if !verificando && escolhendoPlano}
	<dialog class="dialogo" role="alertdialog" {@attach modalSemSaida} aria-labelledby="plano-titulo">
		<!-- svelte-ignore a11y_autofocus -->
		<h2 tabindex="-1" autofocus id="plano-titulo">Seu plano de leitura de {ano}</h2>
		<p>
			Sua conta vem com três planos para ler a Bíblia inteira em um ano. Escolha o seu: ele
			aparece na Hoje e na aba Plano e fica valendo até 31 de dezembro.
		</p>
		<div class="opcoes">
			{#each planosAnuais as plano (plano.chave)}
				<button
					class={{ opcao: true, selecionada: escolhido === plano.chave }}
					type="button"
					aria-pressed={escolhido === plano.chave}
					onclick={() => (escolhido = plano.chave)}
				>
					<MarcaDeLido lido={escolhido === plano.chave} tamanho={20} />
					<span>
						<strong>{plano.titulo}</strong>
						<small>{plano.descricao}</small>
					</span>
				</button>
			{/each}
		</div>
		<p class="nota">
			Em 1º de janeiro o app pergunta de novo qual plano você vai fazer no ano que começa.
		</p>
		<div class="acoes">
			<button class="botao botao-primario" type="button" onclick={confirmarPlano}>
				Escolher este
			</button>
		</div>
	</dialog>
{/if}

<style>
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
	.dialogo::backdrop { background: rgb(0 0 0 / 0.55); }
	.dialogo h2:focus { outline: none; }
	.dialogo h2 {
		margin: 0 0 16px;
		font-family: Cinzel, serif;
		font-size: 24px;
		line-height: 1.25;
	}
	.dialogo p {
		margin: 0 0 14px;
		line-height: 1.55;
	}
	.link {
		display: inline-block;
		margin: 2px 0 8px;
		color: var(--metal-claro);
	}
	.opcoes {
		display: grid;
		gap: 10px;
		margin: 16px 0 12px;
	}
	.opcao {
		display: flex;
		gap: 12px;
		align-items: flex-start;
		width: 100%;
		padding: 12px;
		border: 1px solid var(--divisor);
		border-radius: 12px;
		background: transparent;
		color: var(--texto);
		text-align: left;
		cursor: pointer;
	}
	.opcao.selecionada {
		border: 2px solid var(--metal);
		padding: 11px;
		background: rgb(from var(--metal) r g b / 0.14);
	}
	.opcao strong,
	.opcao small {
		display: block;
	}
	.opcao small,
	.nota {
		margin-top: 4px;
		color: var(--texto-suave);
		font-size: 13px;
		line-height: 1.45;
	}
	.acoes {
		display: flex;
		justify-content: flex-end;
		gap: 8px;
		margin-top: 18px;
	}
</style>
