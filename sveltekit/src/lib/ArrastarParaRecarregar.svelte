<script lang="ts">
	// Arrastar para recarregar do app inteiro, no lugar do indicador azul
	// do Chrome: a candeia dos carregamentos (Candeia.svelte) desce com o
	// dedo, acende conforme o arrasto e, soltando depois do ponto, a
	// página recarrega. O brilho de overscroll do navegador fica desligado
	// no app.css, então quem aparece é só ela, na cor do tema.
	// Só no toque e só do topo da página, como o gesto do navegador:
	// campo de texto, diálogo aberto e arrasto de lado não entram.
	import Candeia from '#lib/Candeia.svelte';

	// Distância de arrasto (px) que arma a recarga ao soltar.
	const PONTO = 110;

	let deslocamento = $state(0);
	let arrastando = $state(false);
	let recarregando = $state(false);
	let voltando = $state(false);

	const progresso = $derived(Math.min(deslocamento / PONTO, 1));
	const armado = $derived(deslocamento >= PONTO);

	let inicioX = 0;
	let inicioY = 0;
	let acompanhando = false;
	let engajado = false;

	function aoTocar(evento: TouchEvent) {
		if (recarregando || evento.touches.length !== 1) return;
		if (window.scrollY > 0) return;
		if (document.querySelector('dialog[open]')) return;
		const alvo = evento.target as HTMLElement | null;
		if (alvo?.closest('input, textarea, select, [contenteditable]')) return;
		// Véu que não é <dialog> (consentimento, escolha de plano, folhas
		// em div): o gesto é da tela de baixo e não pode recarregar por
		// cima dele.
		if (alvo?.closest('.veu, [role="alertdialog"], [aria-modal="true"]')) return;
		// Rolagem interna (lista dentro de folha, régua, carrossel): quem
		// rola é ela, mesmo com a página no topo.
		for (let elemento = alvo; elemento && elemento !== document.body; elemento = elemento.parentElement) {
			const estilo = getComputedStyle(elemento);
			if (
				(estilo.overflowY === 'auto' || estilo.overflowY === 'scroll') &&
				elemento.scrollHeight > elemento.clientHeight
			) {
				return;
			}
		}
		inicioX = evento.touches[0].clientX;
		inicioY = evento.touches[0].clientY;
		acompanhando = true;
		engajado = false;
	}

	function aoArrastar(evento: TouchEvent) {
		if (!acompanhando || recarregando || evento.touches.length !== 1) return;
		const dx = evento.touches[0].clientX - inicioX;
		const dy = evento.touches[0].clientY - inicioY;
		if (!engajado) {
			// Arrasto de lado (virar capítulo, régua de meses) não é
			// recarregar: solta o acompanhamento e deixa o gesto seguir.
			if (Math.abs(dx) > 12 && Math.abs(dx) >= Math.abs(dy)) {
				acompanhando = false;
				return;
			}
			if (dy < 12) return;
			engajado = true;
			arrastando = true;
		}
		// Segura a página: sem isto o navegador rola ou recarrega do
		// jeito dele por baixo da candeia.
		evento.preventDefault();
		deslocamento = Math.max(dy, 0);
	}

	function aoSoltar() {
		if (!acompanhando) return;
		acompanhando = false;
		arrastando = false;
		if (engajado && deslocamento >= PONTO) {
			recarregando = true;
			deslocamento = PONTO;
			// Um respiro para a candeia aparecer acesa antes de recarregar.
			setTimeout(() => window.location.reload(), 180);
			return;
		}
		engajado = false;
		voltando = true;
		deslocamento = 0;
		setTimeout(() => (voltando = false), 200);
	}

	$effect(() => {
		window.addEventListener('touchstart', aoTocar, { passive: true });
		window.addEventListener('touchmove', aoArrastar, { passive: false });
		window.addEventListener('touchend', aoSoltar);
		window.addEventListener('touchcancel', aoSoltar);
		return () => {
			window.removeEventListener('touchstart', aoTocar);
			window.removeEventListener('touchmove', aoArrastar);
			window.removeEventListener('touchend', aoSoltar);
			window.removeEventListener('touchcancel', aoSoltar);
		};
	});
</script>

{#if deslocamento > 0 || recarregando || voltando}
	<div
		class="arrastar"
		class:armado
		class:recarregando
		class:arrastando
		style="transform: translate(-50%, {Math.min(deslocamento * 0.55, 88) - 72}px)"
		aria-live="polite"
	>
		<span class="lamparina" style="transform: scale({0.65 + progresso * 0.45})">
			<Candeia />
		</span>
		<span class="so-leitor">
			{recarregando ? 'Recarregando' : armado ? 'Solte para recarregar' : 'Arraste para recarregar'}
		</span>
	</div>
{/if}

<style>
	/* A candeia desce do topo num medalhão da superfície do tema, com o
	   fio do metal: nada do azul do indicador do Chrome. */
	.arrastar {
		position: fixed;
		top: calc(env(safe-area-inset-top) + 8px);
		left: 50%;
		z-index: 1000;
		display: grid;
		place-items: center;
		width: 56px;
		height: 56px;
		border: 1px solid var(--borda);
		border-radius: 50%;
		background: var(--superficie);
		box-shadow: 0 4px 16px rgb(0 0 0 / 0.35);
		pointer-events: none;
		transition: transform 0.18s ease-out;
	}

	/* Durante o arrasto ela segue o dedo sem atraso; ao soltar, volta
	   ou fica acesa com a transição. */
	.arrastar.arrastando {
		transition: none;
	}

	.arrastar.armado {
		border-color: var(--metal);
	}

	.lamparina {
		display: grid;
		place-items: center;
		opacity: 0.45;
	}

	.arrastar.armado .lamparina,
	.arrastar.recarregando .lamparina {
		opacity: 1;
	}

	.so-leitor {
		position: absolute;
		width: 1px;
		height: 1px;
		overflow: hidden;
		clip-path: inset(50%);
		white-space: nowrap;
	}

	@media (prefers-reduced-motion: reduce) {
		.arrastar {
			transition: none;
		}
	}
</style>
