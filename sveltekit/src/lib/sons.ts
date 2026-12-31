/**
 * O som do livro fechando, sintetizado aqui mesmo: o roçar das
 * páginas e da capa e o baque surdo do fecho. Só toca no deslize
 * para fora da borda, no primeiro ou no último capítulo da
 * Biblioteca, que devolve à estante sem concluir a leitura, e em
 * Gênesis 1 ou Apocalipse 22, que devolve à Hoje.
 * Com animações reduzidas não toca, como os sons do Flutter.
 */
export function livroFechando() {
	try {
		if (typeof window === 'undefined') return;
		if (matchMedia('(prefers-reduced-motion: reduce)').matches) return;
		const ctx = new AudioContext();
		const duracao = 0.5;
		const amostras = Math.floor(ctx.sampleRate * duracao);
		const buffer = ctx.createBuffer(1, amostras, ctx.sampleRate);
		const dados = buffer.getChannelData(0);
		let semente = 0x2f6e2b1;
		let filtrado = 0;
		for (let i = 0; i < amostras; i++) {
			const t = i / ctx.sampleRate;
			semente = (semente * 1103515245 + 12345) & 0x7fffffff;
			const ruido = semente / 0x3fffffff - 1;
			filtrado += 0.18 * (ruido - filtrado);
			const envelope = Math.sin(Math.PI * Math.min(1, t / 0.42));
			dados[i] = 0.5 * envelope * envelope * filtrado;
			if (t >= 0.34) {
				const tb = t - 0.34;
				dados[i] += 0.55 * Math.sin(2 * Math.PI * 82 * tb) * Math.exp(-28 * tb);
			}
		}
		const fonte = ctx.createBufferSource();
		fonte.buffer = buffer;
		const ganho = ctx.createGain();
		ganho.gain.value = 0.35;
		fonte.connect(ganho).connect(ctx.destination);
		fonte.onended = () => void ctx.close().catch(() => {});
		fonte.start();
	} catch {
		// Sem áudio, o livro fecha em silêncio: o som é enfeite do gesto.
	}
}


/**
 * O sino curto de conclusão ao fechar a leitura de um dia, semana,
 * livro ou plano (Sons.conclusao do Flutter): duas batidas suaves
 * subindo, mi e lá, a segunda 180 ms depois da primeira, volume baixo
 * e decaimento longo por baixo do próximo toque. Com animações
 * reduzidas não toca, como a celebração visual.
 */
export function sinoDeConclusao() {
	try {
		if (typeof window === 'undefined') return;
		if (matchMedia('(prefers-reduced-motion: reduce)').matches) return;
		const ctx = new AudioContext();
		const ganho = ctx.createGain();
		ganho.gain.value = 0.35;
		ganho.connect(ctx.destination);
		const batidas = [
			{ inicio: 0, frequencia: 659.25, forca: 0.55 },
			{ inicio: 0.18, frequencia: 880, forca: 0.75 }
		];
		for (const batida of batidas) {
			const comeco = ctx.currentTime + batida.inicio;
			for (const [multiplo, peso] of [
				[1, 1],
				[2, 0.45],
				[3, 0.18]
			] as const) {
				const oscilador = ctx.createOscillator();
				const envelope = ctx.createGain();
				oscilador.frequency.value = batida.frequencia * multiplo;
				envelope.gain.setValueAtTime(batida.forca * peso * 0.5, comeco);
				envelope.gain.exponentialRampToValueAtTime(0.0001, comeco + 1.1);
				oscilador.connect(envelope).connect(ganho);
				oscilador.start(comeco);
				oscilador.stop(comeco + 1.1);
			}
		}
		setTimeout(() => void ctx.close().catch(() => {}), 1400);
	} catch {
		// Sem áudio, a conclusão fica em silêncio: o som é enfeite da ação.
	}
}
