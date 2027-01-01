<script lang="ts">
	// O snackbar do Flutter (snackBarTheme + _mostrarNo): tom mais alto,
	// fio do metal cheio, raio de 12, texto e ação na mesma linha.
	// Pilha de avisos (Felipe, 01/01/2027): até três empilhados acima
	// da barra de abas, cada um com o seu prazo, saindo na ordem em
	// que chegaram; o quarto espera a vez. Com ação e sem ponteiro
	// (teclado ou leitor de tela), espera o X ou a troca de tela.
	import Icone from '#lib/Icone.svelte';
	import { acessoSemPonteiro, fecharDepois, type Aviso } from '#lib/aviso.ts';
	import { afterNavigate } from '$app/navigation';
	import { troca } from '#lib/movimento.ts';
	import { flip } from 'svelte/animate';
	import { duracaoDoMovimento } from '#lib/movimento.ts';

	const MAXIMO_NA_PILHA = 3;
	let pilha = $state<Aviso[]>([]);
	const esperando: Aviso[] = [];
	const relogios = new Map<number, ReturnType<typeof setTimeout>>();

	function mostrar(aviso: Aviso) {
		pilha = [...pilha, aviso];
		const relogio = aviso.rotuloDeAcao
			? fecharDepois(() => fechar(aviso.id), aviso.duracao)
			: setTimeout(() => fechar(aviso.id), aviso.duracao);
		if (relogio) relogios.set(aviso.id, relogio);
	}
	function fechar(id: number) {
		clearTimeout(relogios.get(id));
		relogios.delete(id);
		pilha = pilha.filter((aviso) => aviso.id !== id);
		const proximo = esperando.shift();
		if (proximo) mostrar(proximo);
	}

	$effect(() => {
		const ouvir = (evento: Event) => {
			const aviso = (evento as CustomEvent<Aviso>).detail;
			if (pilha.length >= MAXIMO_NA_PILHA) esperando.push(aviso);
			else mostrar(aviso);
		};
		window.addEventListener('tabernaculo:aviso', ouvir);
		return () => {
			window.removeEventListener('tabernaculo:aviso', ouvir);
			for (const relogio of relogios.values()) clearTimeout(relogio);
		};
	});

	afterNavigate(() => {
		if (acessoSemPonteiro()) {
			for (const aviso of pilha.filter((a) => a.rotuloDeAcao)) fechar(aviso.id);
		}
	});

	function agir(aviso: Aviso) {
		fechar(aviso.id);
		aviso.aoAgir?.();
	}
</script>

{#if pilha.length}
	<div class="pilha">
		{#each pilha as aviso (aviso.id)}
			<div
				class="aviso"
				role="status"
				aria-live="polite"
				animate:flip={{ duration: duracaoDoMovimento(200) }}
				in:troca={{ milissegundos: 200 }}
				out:troca={{ milissegundos: 180 }}
			>
				<span class="texto">{aviso.texto}</span>
				{#if aviso.rotuloDeAcao}
					<button class="acao" type="button" onclick={() => agir(aviso)}>{aviso.rotuloDeAcao}</button>
				{/if}
				<button class="fechar" type="button" aria-label="Fechar" title="Fechar" onclick={() => fechar(aviso.id)}>
					<Icone nome="xmark" tamanho={16} />
				</button>
			</div>
		{/each}
	</div>
{/if}

<style>
	.pilha {
		position: fixed;
		left: 50%;
		transform: translateX(-50%);
		bottom: calc(88px + env(safe-area-inset-bottom));
		z-index: 120;
		display: flex;
		flex-direction: column-reverse;
		align-items: center;
		gap: 8px;
		width: max-content;
		max-width: min(688px, calc(100vw - 32px));
		pointer-events: none;
	}
	.aviso {
		display: flex;
		align-items: center;
		gap: 4px;
		max-width: 100%;
		padding: 4px 8px 4px 16px;
		border: 1px solid var(--traco);
		border-radius: 12px;
		background: var(--superficie-alta);
		color: var(--texto);
		font-size: 14px;
		line-height: 1.45;
		pointer-events: auto;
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
</style>
