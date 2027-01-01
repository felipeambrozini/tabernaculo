<script lang="ts">
	// Arrastar para recarregar do app inteiro, no lugar do indicador azul
	// do Chrome: a candeia dos carregamentos (Candeia.svelte) desce com o
	// dedo, acende conforme o arrasto e, soltando depois do ponto, a
	// página recarrega. O brilho de overscroll do navegador fica desligado
	// no app.css, então quem aparece é só ela, na cor do tema.
	// Só no toque e só do topo da página, como o gesto do navegador:
	// campo de texto, diálogo aberto e arrasto de lado não entram.

	// Distância de arrasto (px) que arma a recarga ao soltar.
	const PONTO = 110;

	let deslocamento = $state(0);
	let arrastando = $state(false);
	let recarregando = $state(false);
	let voltando = $state(false);

	const progresso = $derived(Math.min(deslocamento / PONTO, 1));
	const armado = $derived(deslocamento >= PONTO);

	// Som de harpa de verdade, corda dedilhada gravada e embutida
	// (Felipe, 01/01/2027: o sintetizado parecia videogame antigo).
	let jaArmou = false;
	const harpa = 'data:audio/mpeg;base64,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LQTUfDmxNZcLhjWklPiyzLgldUxBTUUzLjEwMFVVVVVVVQEHYOIszkUYkJxiZv/7UsTrAQstLvoKrLBBd6qfWbSJqBVqqWdiy43KmjSirjcqaLEgeNAyKCyDQVFhZr/9QuzFmahdmLM/SqtmjX4pxVvFG0Cv/8XVTEFNRTMuMTAwVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVV//tSxO0DjJiO7i4xAYp4tJ8FphnpVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVMQU1FMy4xMDBVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVX/+1LEwgPICEjuR6TCAAAANIAAAARVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVUxBTUUzLjEwMFVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVf/7UsShg8AAAaQAAAAgAAA0gAAABFVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVTEFNRTMuMTAwVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVV//tSxKGDwAABpAAAACAAADSAAAAEVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVMQU1FMy4xMDBVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVX/+1LEoYPAAAGkAAAAIAAANIAAAARVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVUxBTUUzLjEwMFVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVf/7UsShg8AAAaQAAAAgAAA0gAAABFVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVV//tSxKGDwAABpAAAACAAADSAAAAEVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVU=';
	function somDaPedra() {
		try {
			const audio = new Audio(harpa);
			audio.volume = 0.8;
			void audio.play().catch(() => {});
		} catch {}
	}	let inicioX = 0;
	let inicioY = 0;
	let acompanhando = false;
	let engajado = false;

	function aoTocar(evento: TouchEvent) {
		if (recarregando || evento.touches.length !== 1) return;
		if (window.scrollY > 0) return;
		if (document.querySelector('dialog[open]')) return;
		const alvo = evento.target as HTMLElement | null;
		if (alvo?.closest('input, textarea, select, [contenteditable]')) return;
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
		if (deslocamento >= PONTO && !jaArmou) {
			jaArmou = true;
			somDaPedra();
		} else if (deslocamento < PONTO) {
			jaArmou = false;
		}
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

	// F5 e Ctrl+R fazem o mesmo som antes de recarregar.
	function aoTeclar(evento: KeyboardEvent) {
		const recarregar =
			evento.key === 'F5' || ((evento.ctrlKey || evento.metaKey) && evento.key.toLowerCase() === 'r');
		if (!recarregar || recarregando) return;
		evento.preventDefault();
		recarregando = true;
		somDaPedra();
		setTimeout(() => window.location.reload(), 650);
	}

	$effect(() => {
		window.addEventListener('keydown', aoTeclar);
		window.addEventListener('touchstart', aoTocar, { passive: true });
		window.addEventListener('touchmove', aoArrastar, { passive: false });
		window.addEventListener('touchend', aoSoltar);
		window.addEventListener('touchcancel', aoSoltar);
		return () => {
			window.removeEventListener('keydown', aoTeclar);
			window.removeEventListener('touchstart', aoTocar);
			window.removeEventListener('touchmove', aoArrastar);
			window.removeEventListener('touchend', aoSoltar);
			window.removeEventListener('touchcancel', aoSoltar);
		};
	});
</script>

{#if deslocamento > 0 || recarregando || voltando}
	<div
		class={{ arrastar: true, armado, recarregando, arrastando }}
		style="transform: translate(-50%, {Math.min(deslocamento * 0.55, 88) - 72}px)"
		aria-live="polite"
	>
		<span class="lamparina" style="transform: scale({0.65 + progresso * 0.45})">
			<img class="escura" src="/tabernaculo/lamparina-dark.webp" alt="" width="56" height="56" />
			<img class="clara" src="/tabernaculo/lamparina-light.webp" alt="" width="56" height="56" />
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
		box-shadow: 0 4px 16px var(--sombra);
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

	/* Lamparina ultrarrealista aprovada pelo Felipe em 01/01/2027, uma
	   por tema, já recortada em círculo para não mostrar quadrado. */
	.lamparina img {
		grid-area: 1 / 1;
		width: 56px;
		height: 56px;
		border-radius: 50%;
	}

	.lamparina .clara {
		display: none;
	}

	:global(:root[data-theme='claro']) .lamparina .clara {
		display: block;
	}

	:global(:root[data-theme='claro']) .lamparina .escura {
		display: none;
	}

	.arrastar.armado .lamparina,
	.arrastar.recarregando .lamparina {
		opacity: 1;
	}

	@media (prefers-reduced-motion: reduce) {
		.arrastar {
			transition: none;
		}
	}
</style>
