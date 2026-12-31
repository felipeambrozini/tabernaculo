// A gramática comum do movimento do Tabernáculo (DESIGN.md, Movimento),
// a mesma dos blocos do Flutter em lib/widgets/movimento.dart: curto,
// easeOutCubic, sem quique, e tudo parado com animações reduzidas.
// As telas compõem estes blocos em vez de inventar duração e curva próprias.
import { cubicOut } from 'svelte/easing';
import type { TransitionConfig } from 'svelte/transition';

export const curvaDoMovimento = 'cubic-bezier(0.33, 1, 0.68, 1)';

/** A pessoa pediu menos movimento no aparelho. */
export function reduzMovimento(): boolean {
	return (
		typeof window !== 'undefined' &&
		window.matchMedia('(prefers-reduced-motion: reduce)').matches
	);
}

/** Duração pedida, ou zero quando a pessoa reduziu as animações. */
export function duracaoDoMovimento(milissegundos: number): number {
	return reduzMovimento() ? 0 : milissegundos;
}

type OpcoesDeTroca = {
	milissegundos?: number;
	/** Deslocamento de entrada, em px: o conteúdo novo chega dele ao lugar. */
	x?: number;
	y?: number;
	/** Transform que o elemento já tem e a troca precisa preservar. */
	base?: string;
};

/**
 * Troca de conteúdo no mesmo lugar (TabernaculoTroca): o que entra
 * esmaece subindo um pouco, na direção pedida. Usar com {#key} no estado
 * ou na troca de ramo, para o conteúdo novo montar e animar.
 */
export function troca(_no: Element, opcoes: OpcoesDeTroca = {}): TransitionConfig {
	const { milissegundos = 200, x = 0, y = 8, base = '' } = opcoes;
	return {
		duration: duracaoDoMovimento(milissegundos),
		easing: cubicOut,
		css: (t, u) =>
			`opacity: ${t}; transform: ${base} translate(${x * u}px, ${y * u}px);`
	};
}

/**
 * Altura animada (TabernaculoAltura): o conteúdo aparece e some sem
 * empurrar o texto de uma vez, com o fade junto. Para expansões, barra
 * de seleção, pensando e erro do chat, nota nova.
 */
export function altura(no: HTMLElement, opcoes: { milissegundos?: number } = {}): TransitionConfig {
	const estilo = getComputedStyle(no);
	const alturaFinal = no.offsetHeight;
	const margemCima = parseFloat(estilo.marginTop);
	const margemBaixo = parseFloat(estilo.marginBottom);
	const respiroCima = parseFloat(estilo.paddingTop);
	const respiroBaixo = parseFloat(estilo.paddingBottom);
	return {
		duration: duracaoDoMovimento(opcoes.milissegundos ?? 200),
		easing: cubicOut,
		css: (t, u) =>
			`overflow: hidden; opacity: ${t}; height: ${t * alturaFinal}px;` +
			`margin-top: ${t * margemCima}px; margin-bottom: ${t * margemBaixo}px;` +
			`padding-top: ${t * respiroCima}px; padding-bottom: ${t * respiroBaixo}px;` +
			`transform: translateY(${8 * u}px);`
	};
}

/**
 * Pulso único da referência de destino (linha_de_versiculo.dart): o
 * versículo ou parágrafo pedido acende no metal uma vez, em 300 ms, e
 * assenta no destaque normal. Mudar a referência pulsa de novo; redesenhar
 * a mesma não. O attachment recebe a chave do destino, ou nulo fora dele.
 */
export function pulsoDaReferencia(chave: string | number | null) {
	return (no: HTMLElement) => {
		if (chave != null && !reduzMovimento()) {
			no.classList.remove('pulso-referencia');
			// Reinicia a animação mesmo quando o destino muda sem remontar.
			void no.offsetWidth;
			no.classList.add('pulso-referencia');
		}
		return () => no.classList.remove('pulso-referencia');
	};
}

/** Só conclui de verdade celebra: abrir já concluído e desmarcar não. */
export function deveCelebrar(
	anterior: string | number | boolean | null | undefined,
	atual: string | number | boolean | null | undefined
): boolean {
	if (atual == null || atual === false) return false;
	if (typeof atual === 'number' && typeof anterior === 'number') return atual > anterior;
	if (typeof atual === 'boolean') return anterior === false;
	return anterior !== undefined && anterior !== atual;
}

/** Duração do typewriter da resposta: curta revela rápido, longa tem teto. */
export function duracaoDoTypewriter(caracteres: number): number {
	return Math.min(3500, Math.max(600, caracteres * 14));
}

const ordemDasAbas = ['/hoje', '/biblia', '/devocional', '/biblioteca', '/plano', '/conversas'];

function abaDe(caminho: string): number {
	return ordemDasAbas.findIndex(
		(aba) => caminho === aba || caminho.startsWith(`${aba}/`)
	);
}

function profundidade(caminho: string): number {
	return caminho.split('/').filter(Boolean).length;
}

/** Capítulo virando não é troca de tela: a página fica parada sob o dedo. */
export function ehViradaDeCapitulo(de: string, para: string): boolean {
	const capitulo = /^\/(biblia|biblioteca|consultar|ler)\/[^/]+\/[^/]+\/?$/;
	if (!capitulo.test(de) || !capitulo.test(para)) return false;
	return de.split('/')[1] === para.split('/')[1];
}

/**
 * Direção da troca de tela (rota e aba com fade direcional): aba segue a
 * ordem da barra, tela mais funda entra da direita, voltar e tela mais
 * rasa entram da esquerda.
 */
export function sentidoDaRota(de: string, para: string, tipo: string): 'ida' | 'volta' {
	if (tipo === 'popstate') return 'volta';
	const abaDeOrigem = abaDe(de);
	const abaDeDestino = abaDe(para);
	if (abaDeOrigem >= 0 && abaDeDestino >= 0 && abaDeOrigem !== abaDeDestino) {
		return abaDeDestino > abaDeOrigem ? 'ida' : 'volta';
	}
	return profundidade(para) >= profundidade(de) ? 'ida' : 'volta';
}
