// Acompanhamento de rolagem do áudio inteiro (capítulo da Bíblia e
// devocionais, Felipe, 01/01/2027): ao iniciar, a tela desce para o
// início do texto e dali desce na proporção do tempo decorrido sobre
// a duração total, mapeada na faixa do texto. Não é o trecho do mini
// player do versículo (trecho fica de fora). Rolar na mão pausa o
// acompanhamento até o próximo play, para a tela nunca brigar com o
// usuário. Movimento reduzido desliga a suavidade.
import { estadoDaVoz, observarVoz } from './voz.ts';

export type Acompanhamento = {
	/** Chaves de áudio que esta tela acompanha (o caminho do MP3). */
	chaves: () => string[];
	/** Elemento do texto da chave tocando, ou null se não está na tela. */
	texto: (chave: string) => Element | null;
	/** Início do texto para descer ao iniciar; sem ele, usa o texto. */
	inicio?: (chave: string) => Element | null;
	/** Folha ou diálogo aberto por cima: o acompanhamento espera. */
	bloqueado?: () => boolean;
	/** Duração reserva quando o MP3 transmitido não informa a dele. */
	duracaoReserva?: () => number;
};

export function acompanharAudio(opcoes: Acompanhamento): () => void {
	let pausado = false;
	let estavaTocando = false;
	let chaveAcompanhada = '';
	let quadro = 0;

	const pararQuadro = () => {
		if (quadro) cancelAnimationFrame(quadro);
		quadro = 0;
	};
	const bloqueado = () => opcoes.bloqueado?.() ?? false;
	const tocandoAqui = () => {
		const voz = estadoDaVoz();
		return !!voz.chave && !voz.trecho && voz.tocando && opcoes.chaves().includes(voz.chave)
			? voz
			: null;
	};

	// Rolar na mão pausa até o próximo play. Rolar dentro de folha ou
	// diálogo não é rolar o texto, e o toque no play gera touchmove
	// miúdo: só pausa se a tela andou mais de 8px desde o toque.
	let toqueY = 0;
	const manual = (evento: Event) => {
		if (evento.type === 'touchmove' && Math.abs(window.scrollY - toqueY) < 8) return;
		const alvo = evento.target as Element | null;
		if (bloqueado() || alvo?.closest?.('dialog')) return;
		pausado = true;
		pararQuadro();
	};
	const comecouToque = () => (toqueY = window.scrollY);
	const tecla = (evento: KeyboardEvent) => {
		if (['ArrowDown', 'ArrowUp', 'PageDown', 'PageUp', 'Home', 'End'].includes(evento.key))
			manual(evento);
	};
	window.addEventListener('wheel', manual, { passive: true });
	window.addEventListener('touchstart', comecouToque, { passive: true });
	window.addEventListener('touchmove', manual, { passive: true });
	window.addEventListener('keydown', tecla);

	// Laço próprio lendo a sessão a cada quadro: depender só do
	// timeupdate (4x por segundo, e nem sempre com duração finita em
	// MP3 transmitido) fazia a tela não descer em produção.
	const passo = () => {
		const voz = tocandoAqui();
		if (!voz?.chave || pausado || bloqueado()) {
			quadro = 0;
			return;
		}
		const duracao =
			Number.isFinite(voz.duracao) && voz.duracao > 0
				? voz.duracao
				: (opcoes.duracaoReserva?.() ?? 0);
		const texto = opcoes.texto(voz.chave);
		if (texto && duracao > 0) {
			const caixa = texto.getBoundingClientRect();
			const inicio = Math.max(0, caixa.top + window.scrollY - 72);
			const fim = Math.max(inicio, caixa.bottom + window.scrollY - window.innerHeight + 96);
			const fracao = Math.min(1, Math.max(0, voz.posicao / duracao));
			const destino = inicio + (fim - inicio) * fracao;
			const reduz = matchMedia('(prefers-reduced-motion: reduce)').matches;
			const y = reduz ? destino : window.scrollY + (destino - window.scrollY) * 0.08;
			if (Math.abs(y - window.scrollY) > 0.5) window.scrollTo(0, y);
		}
		quadro = requestAnimationFrame(passo);
	};

	const cancelarVoz = observarVoz(() => {
		const voz = tocandoAqui();
		// Trocar de áudio (outro capítulo, outra leitura) religa.
		if (voz?.chave && voz.chave !== chaveAcompanhada) {
			chaveAcompanhada = voz.chave;
			pausado = false;
			estavaTocando = false;
		}
		// Próximo play religa o acompanhamento que a rolagem manual pausou.
		if (voz?.chave && !estavaTocando) {
			pausado = false;
			// Ao iniciar o áudio, a tela desce para o início do texto e
			// dali acompanha. Retomar no meio não volta ao começo: o
			// acompanhamento já leva à posição do tempo decorrido.
			if (voz.posicao < 2) {
				const primeiro = opcoes.inicio?.(voz.chave) ?? opcoes.texto(voz.chave);
				if (primeiro) {
					const destino = Math.max(
						0,
						primeiro.getBoundingClientRect().top + window.scrollY - 72
					);
					window.scrollTo({
						top: destino,
						behavior: matchMedia('(prefers-reduced-motion: reduce)').matches
							? 'auto'
							: 'smooth'
					});
				}
			}
		}
		estavaTocando = !!voz;
		if (!voz || pausado || bloqueado()) {
			pararQuadro();
			return;
		}
		if (!quadro) quadro = requestAnimationFrame(passo);
	});

	return () => {
		cancelarVoz();
		window.removeEventListener('wheel', manual);
		window.removeEventListener('touchstart', comecouToque);
		window.removeEventListener('touchmove', manual);
		window.removeEventListener('keydown', tecla);
		pararQuadro();
	};
}
