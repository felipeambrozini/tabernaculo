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

	// Som da construção: pedra assentando e o sino da candeia acesa,
	// o mesmo par de notas da conclusão de leitura. Toca ao armar o
	// gesto e ao soltar para recarregar.
	let jaArmou = false;
	function somDaPedra() {
		try {
			const ctx = new AudioContext();
			const agora = ctx.currentTime;
			// Pedra: ruído grave curto, como bloco assentando.
			const ruido = ctx.createBuffer(1, ctx.sampleRate * 0.18, ctx.sampleRate);
			const dados = ruido.getChannelData(0);
			for (let i = 0; i < dados.length; i++) {
				dados[i] = (Math.random() * 2 - 1) * (1 - i / dados.length);
			}
			const fonte = ctx.createBufferSource();
			fonte.buffer = ruido;
			const filtro = ctx.createBiquadFilter();
			filtro.type = 'lowpass';
			filtro.frequency.value = 420;
			const ganhoPedra = ctx.createGain();
			ganhoPedra.gain.setValueAtTime(0.5, agora);
			ganhoPedra.gain.exponentialRampToValueAtTime(0.001, agora + 0.18);
			fonte.connect(filtro).connect(ganhoPedra).connect(ctx.destination);
			fonte.start(agora);
			// Sino: E5 e A5, como o da leitura concluída.
			for (const [frequencia, atraso] of [
				[659.25, 0.05],
				[880, 0.16]
			] as const) {
				const osc = ctx.createOscillator();
				osc.frequency.value = frequencia;
				const ganho = ctx.createGain();
				ganho.gain.setValueAtTime(0.0001, agora + atraso);
				ganho.gain.exponentialRampToValueAtTime(0.22, agora + atraso + 0.02);
				ganho.gain.exponentialRampToValueAtTime(0.0001, agora + atraso + 0.7);
				osc.connect(ganho).connect(ctx.destination);
				osc.start(agora + atraso);
				osc.stop(agora + atraso + 0.75);
			}
		} catch {}
	}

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
