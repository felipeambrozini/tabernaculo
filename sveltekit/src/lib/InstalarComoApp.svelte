<script lang="ts">
	// Os diálogos de instalar como app (item_de_instalar.dart), montados
	// uma vez no layout: primeiro a escolha do ícone, porque a janela do
	// Chrome não tem seletor; depois a janela do navegador, se ele
	// mandou convite, senão (ou se ela falhar) os passos pelo menu.
	// Quem chama é instalarComoApp() de instalacao.ts, pelo cartão da
	// Hoje, pelo item de Sobre e pelos convites da folha de ajustes.
	import { base } from '#lib/base.ts';
	import Icone from '#lib/Icone.svelte';
	import {
		aplicarIcone,
		iconeAtual,
		iconeSalvo,
		instalacaoDisponivel,
		limparContinuacao,
		passosParaInstalar,
		pedirInstalacao,
		querContinuarInstalacao,
		temConviteDoNavegador,
		type IconeDoApp
	} from '#lib/instalacao.ts';

	let dialogoIcone = $state<HTMLDialogElement | null>(null);
	let dialogoPassos = $state<HTMLDialogElement | null>(null);
	let escolhido = $state<IconeDoApp>('escuro');
	let aviso = $state('');
	let relogio: ReturnType<typeof setTimeout> | undefined;

	// A escolha do ícone, com prévia dos dois. Pré-seleciona a escolha
	// salva ou, sem ela, o tema atual do aplicativo (_escolherIcone).
	function abrirEscolha() {
		escolhido =
			iconeSalvo() ?? (document.documentElement.dataset.theme === 'claro' ? 'claro' : 'escuro');
		dialogoIcone?.showModal();
	}

	$effect(() => {
		const ouvir = () => abrirEscolha();
		window.addEventListener('tabernaculo:instalar', ouvir);
		// Reabre o passo de instalação depois da recarga da escolha do
		// ícone, uma vez só por carregamento da página
		// (agendarReaberturaDaInstalacao).
		if (instalacaoDisponivel() && querContinuarInstalacao()) {
			limparContinuacao();
			abrirEscolha();
		}
		return () => window.removeEventListener('tabernaculo:instalar', ouvir);
	});

	async function continuar() {
		dialogoIcone?.close();
		if (escolhido !== iconeAtual()) {
			// O manifesto da página ainda é o do outro ícone: guarda a
			// escolha e recarrega já com ele, voltando para este passo
			// (?instalar=1).
			aplicarIcone(escolhido);
			return;
		}
		if (!temConviteDoNavegador()) {
			dialogoPassos?.showModal();
			return;
		}
		try {
			const aceitou = await pedirInstalacao();
			if (aceitou) {
				aviso = 'Tabernáculo instalado';
				clearTimeout(relogio);
				// duracaoDeAviso do Flutter: 3 segundos.
				relogio = setTimeout(() => (aviso = ''), 3000);
			}
		} catch {
			// A janela do navegador não abriu: o toque não pode ficar sem
			// resposta, então cai no caminho pelo menu, que funciona igual.
			dialogoPassos?.showModal();
		}
	}
</script>

{#snippet opcaoDeIcone(rotulo: string, icone: IconeDoApp, imagem: string)}
	<button
		class={{ opcao: true, selecionada: escolhido === icone }}
		type="button"
		aria-pressed={escolhido === icone}
		aria-label="Ícone {rotulo.toLowerCase()}"
		onclick={() => (escolhido = icone)}
	>
		<img src="{base}/icons/{imagem}" alt="" width="72" height="72" />
		<span class="opcao-rotulo">
			{#if escolhido === icone}<Icone nome="check" tamanho={18} />{/if}
			{rotulo}
		</span>
	</button>
{/snippet}

<dialog
	class="dialogo"
	bind:this={dialogoIcone}
	aria-labelledby="instalar-icone-titulo"
	onclick={(evento) => {
		if (evento.target === dialogoIcone) dialogoIcone?.close();
	}}
>
	<h3 id="instalar-icone-titulo" class="dialogo-titulo">Instalar como app</h3>
	<hr class="filete64" />
	<p class="dialogo-linha">Escolha o ícone que fica na tela inicial.</p>
	<div class="opcoes">
		{@render opcaoDeIcone('Claro', 'claro', 'Icon-claro-192.png')}
		{@render opcaoDeIcone('Escuro', 'escuro', 'Icon-192.png')}
	</div>
	<div class="dialogo-acoes">
		<button class="botao-quieto" type="button" onclick={() => dialogoIcone?.close()}>
			Cancelar
		</button>
		<button class="botao botao-primario" type="button" onclick={continuar}>Continuar</button>
	</div>
</dialog>

<dialog
	class="dialogo"
	bind:this={dialogoPassos}
	aria-labelledby="instalar-passos-titulo"
	onclick={(evento) => {
		if (evento.target === dialogoPassos) dialogoPassos?.close();
	}}
>
	<h3 id="instalar-passos-titulo" class="dialogo-titulo">Instalar como app</h3>
	<hr class="filete64" />
	{#each passosParaInstalar() as passo (passo)}
		<p class="dialogo-linha">{passo}</p>
	{/each}
	<div class="dialogo-acoes">
		<button class="botao-quieto" type="button" onclick={() => dialogoPassos?.close()}>
			Entendi
		</button>
	</div>
</dialog>

{#if aviso}
	<p class="aviso-instalado" aria-live="polite">{aviso}</p>
{/if}

<style>
	/* AlertDialog do tema, como o diálogo de Sobre. */
	.dialogo {
		width: min(calc(100% - 48px), 560px);
		max-height: calc(100dvh - 48px);
		overflow-y: auto;
		padding: 24px;
		border: 1px solid var(--borda);
		border-radius: 14px;
		background: var(--superficie);
		color: var(--texto);
	}

	.dialogo::backdrop {
		background: rgb(0 0 0 / 0.55);
	}

	/* headlineSmall na cor do texto, como no _escolherIcone. */
	.dialogo-titulo {
		font-size: 19px;
		color: var(--texto);
	}

	/* TabernaculoFilete de 64. */
	.filete64 {
		width: 64px;
		height: 2px;
		border: 0;
		border-radius: 1px;
		background: linear-gradient(90deg, var(--metal), var(--traco));
		margin: 12px 0;
	}

	.dialogo-linha {
		margin: 0 0 8px;
		font-size: 15px;
		line-height: 1.5;
	}

	/* As duas prévias lado a lado, vão de 12 (sp12). */
	.opcoes {
		display: flex;
		gap: 12px;
		margin-top: 16px;
	}

	/* _OpcaoDeIcone: raio 12, respiro 12, alvo mínimo de 48, seleção
	   dita por borda, marca e semântica, não só pela cor. */
	.opcao {
		flex: 1;
		display: grid;
		justify-items: center;
		gap: 8px;
		min-height: 48px;
		padding: 12px;
		border: 1px solid var(--borda);
		border-radius: 12px;
		background: transparent;
		color: var(--texto);
		font: inherit;
		cursor: pointer;
		-webkit-tap-highlight-color: transparent;
	}

	.opcao.selecionada {
		border: 2px solid var(--metal);
		padding: 11px;
	}

	.opcao img {
		width: 72px;
		height: 72px;
		border-radius: 16px;
		object-fit: cover;
	}

	.opcao-rotulo {
		display: inline-flex;
		align-items: center;
		gap: 4px;
		font-size: 14px;
		font-weight: 600;
	}

	.opcao-rotulo :global(svg) {
		color: var(--metal);
	}

	.dialogo-acoes {
		display: flex;
		justify-content: flex-end;
		gap: 8px;
		margin-top: 16px;
	}

	/* Snackbar do aviso de instalado, sobre a barra de abas. */
	.aviso-instalado {
		position: fixed;
		left: 50%;
		bottom: 96px;
		transform: translateX(-50%);
		z-index: 1001;
		margin: 0;
		padding: 12px 20px;
		border: 1px solid var(--borda);
		border-radius: 12px;
		background: var(--superficie-alta);
		color: var(--texto);
		font-size: 15px;
		white-space: nowrap;
	}
</style>
