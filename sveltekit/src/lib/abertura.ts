// Abertura do app.html: a animação inteira leva 1,5s (o nome surge aos
// 1,1s e termina aos 1,5s), mas a v2 monta rápido e o primeiro quadro a
// cortava antes de dar para ver. Na primeira vez do dia ela fica
// exatamente até o fim, sem respiração depois do nome; nas próximas sai no
// primeiro quadro, como antes. Quem pede menos movimento nunca espera:
// as peças já nascem no lugar.
export const chaveDaAbertura = 'tabernaculo:abertura-dia:v2';
export const duracaoDaAberturaCompleta = 1500;

export function diaLocal(agora: Date): string {
	const ano = agora.getFullYear();
	const mes = String(agora.getMonth() + 1).padStart(2, '0');
	const dia = String(agora.getDate()).padStart(2, '0');
	return `${ano}-${mes}-${dia}`;
}

// Quanto falta esperar antes de esmaecer a abertura. Zero é a saída
// rápida de sempre: já viu hoje, pediu menos movimento, ou o
// carregamento já passou da animação inteira.
export function esperaDaAbertura(
	ultimoDiaVisto: string | null,
	hoje: string,
	decorridoMs: number,
	menosMovimento: boolean
): number {
	if (menosMovimento || ultimoDiaVisto === hoje) return 0;
	return Math.max(0, duracaoDaAberturaCompleta - decorridoMs);
}
