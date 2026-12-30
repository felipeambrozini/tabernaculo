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
