<script lang="ts">
	// A folha de entrar do Flutter (folha_de_entrar.dart): título,
	// explicação e os provedores. Apple só aparece com o interruptor
	// loginAppleAtivo ligado no painel, como no Flutter: na web também
	// é popup, mas exige provedor configurado com conta paga, então o
	// padrão desligado deixa só o Google. Antes do primeiro login vem o
	// consentimento da nuvem (consentimento_da_nuvem.dart), com
	// "Concordar e entrar"; o login sai do mesmo gesto, para a janela do
	// provedor abrir dentro do toque. Quem já consentiu entra direto.
	import Icone from '#lib/Icone.svelte';
	import { base } from '#lib/base.ts';
	import { mostrarAviso, mostrarErro } from '#lib/aviso.ts';
	import {
		consentimentoDaNuvem,
		entrar,
		registrarConsentimentoDaNuvem,
		type ProvedorDeEntrada
	} from '#lib/conta.ts';
	import type { PedidoDeEntrada } from '#lib/entrar.ts';
	import { observarRecursosDoApp } from '#lib/recursos.ts';

	let folha: HTMLDialogElement | undefined = $state();
	let consentimento: HTMLDialogElement | undefined = $state();
	let depoisDeEntrar: (() => void) | undefined;
	let entrando = $state(false);
	let appleAtivo = $state(false);
	let provedorEscolhido = $state<ProvedorDeEntrada>('google');

	$effect(() => observarRecursosDoApp((r) => (appleAtivo = r.loginAppleAtivo === true)));

	$effect(() => {
		const ouvir = (evento: Event) => {
			depoisDeEntrar = (evento as CustomEvent<PedidoDeEntrada>).detail.depoisDeEntrar;
			if (!folha?.open) folha?.showModal();
		};
		window.addEventListener('tabernaculo:entrar', ouvir);
		return () => window.removeEventListener('tabernaculo:entrar', ouvir);
	});

	function sinalizarEntrando(valor: boolean) {
		entrando = valor;
		window.dispatchEvent(
			new CustomEvent<boolean>('tabernaculo:entrando', { detail: valor })
		);
	}

	function escolher(provedor: ProvedorDeEntrada) {
		if (entrando) return;
		provedorEscolhido = provedor;
		folha?.close();
		if (!consentimentoDaNuvem()) {
			consentimento?.showModal();
			return;
		}
		void entrarAgora(provedor);
	}

	function concordarEEntrar() {
		consentimento?.close();
		registrarConsentimentoDaNuvem();
		void entrarAgora(provedorEscolhido);
	}

	async function entrarAgora(provedor: ProvedorDeEntrada) {
		if (entrando) return;
		sinalizarEntrando(true);
		try {
			await entrar(provedor);
			depoisDeEntrar?.();
		} catch (erro) {
			const codigo = (erro as { code?: string } | null)?.code ?? '';
			if (
				codigo.includes('popup-closed') ||
				codigo.includes('cancelled') ||
				codigo.includes('canceled')
			) {
				mostrarAviso('Login cancelado');
			} else {
				mostrarErro(
					'Não foi possível entrar. Verifique se o navegador permite janelas deste site.'
				);
			}
		} finally {
			sinalizarEntrando(false);
			depoisDeEntrar = undefined;
		}
	}
</script>

<dialog
	class="folha-entrar"
	bind:this={folha}
	aria-label="Entrar na conta"
	onclick={(evento) => {
		if (evento.target === folha) folha?.close();
	}}
>
	<span class="alca" aria-hidden="true"></span>
	<h2>Entrar na conta</h2>
	<p>Sua conta guarda favoritos, notas e progresso para abrir em outros aparelhos.</p>
	<button class="botao provedor" type="button" disabled={entrando} onclick={() => escolher('google')}>
		<Icone nome="google" tamanho={16} />
		Entrar com Google
	</button>
	{#if appleAtivo}
		<button class="botao provedor" type="button" disabled={entrando} onclick={() => escolher('apple')}>
			<Icone nome="apple" tamanho={16} />
			Entrar com Apple
		</button>
	{/if}
</dialog>

<dialog
	class="dialogo"
	bind:this={consentimento}
	aria-label="Seus dados na nuvem"
	onclick={(evento) => {
		if (evento.target === consentimento) consentimento?.close();
	}}
>
	<h2>Seus dados na nuvem</h2>
	<p>
		Para guardar favoritos, notas e progresso entre aparelhos, o Tabernáculo salva uma cópia na
		nuvem do Firebase (Google), com servidores fora do Brasil. Esses dados podem revelar suas
		crenças religiosas, que a lei brasileira trata como dado sensível, então esta autorização é
		específica para isso.
	</p>
	<p>
		Seus dados não são vendidos nem usados para anúncio. Você pode retirar a autorização a qualquer
		momento no perfil, apagando a cópia da nuvem e a conta. Sem entrar, tudo continua funcionando
		neste aparelho, só não sincroniza.
	</p>
	<a class="ler-privacidade" href="{base}/privacidade">Ler a política de privacidade</a>
	<div class="acoes">
		<button class="botao-quieto" type="button" onclick={() => consentimento?.close()}>
			Cancelar
		</button>
		<button class="botao botao-primario" type="button" onclick={concordarEEntrar}>
			Concordar e entrar
		</button>
	</div>
</dialog>

<style>
	.folha-entrar {
		width: min(720px, 100%);
		margin: auto auto 0;
		padding: 8px 20px calc(20px + env(safe-area-inset-bottom));
		border: 0;
		border-radius: 14px 14px 0 0;
		background: var(--superficie);
		color: var(--texto);
		box-shadow: none;
		text-align: center;
	}
	.folha-entrar::backdrop,
	.dialogo::backdrop {
		background: rgb(0 0 0 / 0.54);
	}
	.alca {
		display: block;
		width: 32px;
		height: 4px;
		margin: 0 auto 12px;
		border-radius: 2px;
		background: rgb(from var(--texto-suave) r g b / 0.4);
	}
	h2 {
		font-size: 19px;
	}
	.folha-entrar p {
		margin: 8px 0 20px;
		font-size: 15px;
		line-height: 1.6;
	}
	.provedor {
		width: 100%;
		margin-top: 8px;
	}
	.provedor:first-of-type {
		margin-top: 0;
	}
	.provedor:disabled {
		opacity: 0.38;
		cursor: default;
	}
	.dialogo {
		width: min(560px, calc(100% - 48px));
		margin: auto;
		padding: 24px;
		border: 0;
		border-radius: 14px;
		background: var(--superficie);
		color: var(--texto);
		box-shadow: none;
	}
	.dialogo h2 {
		margin-bottom: 16px;
	}
	.dialogo p {
		margin: 0 0 16px;
		font-size: 15px;
		line-height: 1.6;
	}
	.ler-privacidade {
		display: inline-block;
		padding: 8px 12px;
		color: var(--metal-claro);
		font-size: 14px;
		font-weight: 600;
		text-decoration: none;
	}
	.acoes {
		display: flex;
		flex-wrap: wrap;
		justify-content: flex-end;
		gap: 8px;
		margin-top: 8px;
	}
</style>
