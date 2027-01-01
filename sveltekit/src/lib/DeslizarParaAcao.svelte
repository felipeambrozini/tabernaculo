<script lang="ts">
	// Deslizar para ação (Felipe, 01/01/2027): arrastar o item para a
	// esquerda revela a ação atrás, em carmim sobre couro. Ação
	// destrutiva só confirma premindo (microanimacoes.ts), soltou
	// antes nada acontece. Rolar na vertical continua livre
	// (touch-action: pan-y) e movimento reduzido tira a transição,
	// sem tirar o gesto nem o premir.
	import type { Snippet } from 'svelte';
	import Icone from '#lib/Icone.svelte';
	import { premirParaConfirmar } from '#lib/microanimacoes.ts';

	let {
		rotuloAcao,
		icone = 'trash',
		fundo = 'var(--fundo)',
		aoAgir,
		children
	}: {
		rotuloAcao: string;
		icone?: 'trash';
		/** Fundo opaco do conteúdo, igual ao da lista ou do cartão. */
		fundo?: string;
		aoAgir: () => void;
		children: Snippet;
	} = $props();

	const LARGURA_DA_ACAO = 84;
	let deslocamento = $state(0);
	let arrastando = $state(false);
	let inicioX = 0;
	let inicioY = 0;
	let base = 0;
	let horizontal = false;
	let mexeu = false;

	function aoApontar(evento: PointerEvent) {
		if (evento.pointerType === 'mouse' && evento.button !== 0) return;
		inicioX = evento.clientX;
		inicioY = evento.clientY;
		base = deslocamento;
		horizontal = false;
		mexeu = false;
	}
	function aoMover(evento: PointerEvent) {
		if (!evento.buttons && evento.pointerType === 'mouse') return;
		const dx = evento.clientX - inicioX;
		const dy = evento.clientY - inicioY;
		if (!horizontal) {
			if (Math.abs(dx) < 8 || Math.abs(dx) <= Math.abs(dy)) return;
			horizontal = true;
			arrastando = true;
			(evento.currentTarget as HTMLElement).setPointerCapture(evento.pointerId);
		}
		mexeu = true;
		deslocamento = Math.max(-LARGURA_DA_ACAO, Math.min(0, base + dx));
	}
	function aoSoltar() {
		if (!arrastando) return;
		arrastando = false;
		deslocamento = deslocamento < -LARGURA_DA_ACAO / 2 ? -LARGURA_DA_ACAO : 0;
	}
	function aoClicar(evento: MouseEvent) {
		// Arrastou, não clica: o toque que deslizou não abre o item.
		if (mexeu) {
			evento.preventDefault();
			evento.stopPropagation();
			mexeu = false;
		} else if (deslocamento !== 0) {
			evento.preventDefault();
			evento.stopPropagation();
			deslocamento = 0;
		}
	}
</script>

<div class="deslizar">
	<button
		class="acao"
		type="button"
		aria-label={rotuloAcao}
		title={rotuloAcao}
		tabindex={deslocamento !== 0 ? 0 : -1}
		onfocus={() => (deslocamento = -LARGURA_DA_ACAO)}
		{@attach premirParaConfirmar(() => {
			deslocamento = 0;
			aoAgir();
		})}
	>
		<Icone nome={icone} tamanho={20} />
	</button>
	<!-- svelte-ignore a11y_no_static_element_interactions: gesto é acréscimo, a ação também existe no botão de apagar do item -->
	<div
		class={{ conteudo: true, arrastando }}
		style="transform: translateX({deslocamento}px); background: {fundo}"
		onpointerdown={aoApontar}
		onpointermove={aoMover}
		onpointerup={aoSoltar}
		onpointercancel={aoSoltar}
		onclickcapture={aoClicar}
	>
		{@render children()}
	</div>
</div>

<style>
	.deslizar {
		position: relative;
		overflow: hidden;
		border-radius: inherit;
	}
	.acao {
		position: absolute;
		top: 0;
		right: 0;
		display: grid;
		place-items: center;
		width: 84px;
		height: 100%;
		border: 0;
		background: var(--carmim);
		color: var(--fundo);
		cursor: pointer;
		transition: transform 150ms ease-out, filter 150ms ease-out;
	}
	.acao:global(.premindo) {
		transform: scale(0.96);
		filter: brightness(1.25);
	}
	.conteudo {
		position: relative;
		touch-action: pan-y;
		transition: transform 200ms cubic-bezier(0.33, 1, 0.68, 1);
	}
	.conteudo.arrastando {
		transition: none;
	}
	@media (prefers-reduced-motion: reduce) {
		.conteudo,
		.acao {
			transition: none;
		}
	}
</style>
