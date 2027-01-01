// Abertura do app.html: a animação inteira leva 1,5s (o nome surge aos
// 1,1s e termina aos 1,5s), mas a v2 monta rápido e o primeiro quadro a
// cortava antes de dar para ver. Quem usa escolhe na folha de ajustes
// quando ela fica até o fim: sempre, só na primeira vez do dia (o
// padrão, comportamento de antes) ou nunca. Nas saídas rápidas ela sai
// no primeiro quadro, como antes. Quem pede menos movimento nunca
// espera, em nenhum modo: as peças já nascem no lugar, e segurar a tela
// seria só espera, sem animação para ver.
export const chaveDaAbertura = 'tabernaculo:abertura-dia:v2';
export const duracaoDaAberturaCompleta = 1500;

// A escolha mora fora do prefixo `tabernaculo:`, como o tema
// (`tabernaculo-tema`): é preferência do aparelho, e a limpeza do Sair
// em conta.ts apaga o prefixo inteiro menos as exceções nomeadas lá.
export const chaveDoModoDaAbertura = 'tabernaculo-abertura';

export type ModoDaAbertura = 'sempre' | 'primeira-do-dia' | 'nunca';

export const modosDaAbertura: { modo: ModoDaAbertura; rotulo: string }[] = [
	{ modo: 'sempre', rotulo: 'Sempre' },
	{ modo: 'primeira-do-dia', rotulo: 'Primeira do dia' },
	{ modo: 'nunca', rotulo: 'Nunca' }
];

/** O modo gravado; sem escolha (ou valor torto), a primeira do dia. */
export function modoDaAbertura(cru: string | null): ModoDaAbertura {
	return cru === 'sempre' || cru === 'nunca' ? cru : 'primeira-do-dia';
}

export function diaLocal(agora: Date): string {
	const ano = agora.getFullYear();
	const mes = String(agora.getMonth() + 1).padStart(2, '0');
	const dia = String(agora.getDate()).padStart(2, '0');
	return `${ano}-${mes}-${dia}`;
}

// Quanto falta esperar antes de esmaecer a abertura. Zero é a saída
// rápida de sempre: modo nunca, já viu hoje no modo primeira do dia,
// pediu menos movimento, ou o carregamento já passou da animação
// inteira.
export function esperaDaAbertura(
	modo: ModoDaAbertura,
	ultimoDiaVisto: string | null,
	hoje: string,
	decorridoMs: number,
	menosMovimento: boolean
): number {
	if (menosMovimento || modo === 'nunca') return 0;
	if (modo === 'primeira-do-dia' && ultimoDiaVisto === hoje) return 0;
	return Math.max(0, duracaoDaAberturaCompleta - decorridoMs);
}

// Duração da abertura (Felipe, 01/01/2027): 10s inteiros ou 1,5s,
// escolha do aparelho abaixo do modo, na folha de ajustes.
export const chaveDaDuracaoDaAbertura = 'tabernaculo-abertura-duracao';

// Última aba acessada, guardada no aparelho (Felipe, 01/01/2027):
// depois da abertura curta o app volta para ela, com o esqueleto da
// tela enquanto carrega. Só a primeira abertura do dia, depois da
// longa de 10s, vai para Hoje.
export const chaveDaUltimaAba = 'tabernaculo-ultima-aba';
export const abasDoApp = ['/hoje', '/biblia', '/plano', '/devocional', '/biblioteca', '/conversas'] as const;

export function abaDaRota(rota: string): string | null {
	if (rota === '/meus-planos' || rota.startsWith('/meus-planos/')) return '/plano';
	return abasDoApp.find((aba) => rota === aba || rota.startsWith(`${aba}/`)) ?? null;
}

export function destinoDepoisDaAbertura(
	primeiraDoDiaComLonga: boolean,
	ultimaAba: string | null,
	rotaInicial: string
): string | null {
	// Link direto para uma tela manda nela, sem desvio.
	if (rotaInicial !== '/' && rotaInicial !== '/hoje') return null;
	if (primeiraDoDiaComLonga) return rotaInicial === '/hoje' ? null : '/hoje';
	const ultima = ultimaAba && (abasDoApp as readonly string[]).includes(ultimaAba) ? ultimaAba : null;
	return ultima && ultima !== '/hoje' ? ultima : null;
}
