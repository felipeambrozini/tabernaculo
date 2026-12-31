<script lang="ts">
	// O snackbar do Flutter (snackBarTheme + _mostrarNo): tom mais alto,
	// fio do metal cheio, raio de 12, texto e ação na mesma linha. Um
	// aviso novo substitui o anterior; o prazo fecha sozinho, sem
	// depender da ação. Com ação e sem ponteiro (teclado ou leitor de
	// tela), espera o X ou a troca de tela. Fica acima da barra de abas.
	import Icone from '#lib/Icone.svelte';
	import { acessoSemPonteiro, fecharDepois, type Aviso } from '#lib/aviso.ts';
	import { afterNavigate } from '$app/navigation';
	import { troca } from '#lib/movimento.ts';

	let aviso = $state<Aviso | null>(null);
	let relogio: ReturnType<typeof setTimeout> | undefined;

	$effect(() => {
		const ouvir = (evento: Event) => {
			aviso = (evento as CustomEvent<Aviso>).detail;
			clearTimeout(relogio);
			relogio = aviso.rotuloDeAcao
				? fecharDepois(() => (aviso = null), aviso.duracao)
				: setTimeout(() => (aviso = null), aviso.duracao);
		};
		window.addEventListener('tabernaculo:aviso', ouvir);
		return () => {
			window.removeEventListener('tabernaculo:aviso', ouvir);
			clearTimeout(relogio);
		};
	});

	afterNavigate(() => {
		if (aviso?.rotuloDeAcao && acessoSemPonteiro()) aviso = null;
	});

	function agir() {
		const atual = aviso;
		aviso = null;
		clearTimeout(relogio);
		atual?.aoAgir?.();
	}
</script>

{#if aviso}
	{#key aviso.id}
	<div
		class="aviso"
		role="status"
		aria-live="polite"
		in:troca={{ milissegundos: 200, base: 'translateX(-50%)' }}
		out:troca={{ milissegundos: 180, base: 'translateX(-50%)' }}
	>
		<span class="texto">{aviso.texto}</span>
		{#if aviso.rotuloDeAcao}
			<button class="acao" type="button" onclick={agir}>{aviso.rotuloDeAcao}</button>
		{/if}
		<button class="fechar" type="button" aria-label="Fechar" title="Fechar" onclick={() => (aviso = null)}>
			<Icone nome="xmark" tamanho={16} />
		</button>
	</div>
	{/key}
{/if}

<style>
	.aviso {
		position: fixed;
		left: 50%;
		transform: translateX(-50%);
		bottom: calc(88px + env(safe-area-inset-bottom));
		z-index: 120;
		display: flex;
		align-items: center;
		gap: 4px;
		width: max-content;
		max-width: min(688px, calc(100vw - 32px));
		padding: 4px 8px 4px 16px;
		border: 1px solid var(--traco);
		border-radius: 12px;
		background: var(--superficie-alta);
		color: var(--texto);
		font-size: 14px;
		line-height: 1.45;
	}
	@keyframes aviso-entra {
		from { opacity: 0; transform: translate(-50%, 8px); }
		to { opacity: 1; transform: translate(-50%, 0); }
	}
	.texto {
		flex: 1;
		min-width: 0;
		padding: 6px 0;
	}
	.acao {
		flex: none;
		min-height: 40px;
		padding: 8px 12px;
		border: 0;
		border-radius: 12px;
		background: transparent;
		color: var(--metal-claro);
		font-size: 14px;
		font-weight: 600;
		cursor: pointer;
	}
	.acao:hover { background: rgb(from var(--metal) r g b / 0.08); }
	.acao:active { background: rgb(from var(--metal) r g b / 0.16); }
	.fechar {
		position: relative;
		flex: none;
		display: grid;
		place-items: center;
		width: 40px;
		height: 40px;
		border: 0;
		border-radius: 999px;
		background: transparent;
		color: var(--metal-claro);
		cursor: pointer;
	}
	/* Alvo de 44 sem mudar o desenho de 40 (Fitts). */
	.fechar::after {
		content: '';
		position: absolute;
		inset: -2px;
	}
	.fechar:active { background: rgb(from var(--metal) r g b / 0.16); }
	.fechar:hover { background: rgb(from var(--metal) r g b / 0.08); }
	@media (prefers-reduced-motion: reduce) {
		.aviso { animation: none; }
	}
</style>
