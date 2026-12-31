// Avisos (snackbar) compartilhados, como lib/funcoes/aviso.dart do
// Flutter: confirmação de 3s, erro e aviso automático com "Desfazer"
// de 8s. Quem desenha é o Aviso.svelte, montado uma vez no layout;
// aqui só o sinal, para qualquer tela avisar do mesmo jeito.

export const duracaoDeAviso = 3000;
export const duracaoDeErro = 8000;
export const duracaoDeAvisoAutomatico = 8000;

// Quem age por teclado ou leitor de tela leva mais tempo para chegar ao
// "Desfazer" (WCAG 2.2.1). O navegador não conta que há leitor de tela,
// mas o clique dele e o do teclado chegam sem ponteiro de verdade: vale
// o último clique da pessoa.
let semPonteiro = false;
export function cliqueSemPonteiro(evento: Pick<PointerEvent, 'detail' | 'buttons' | 'pointerType'>): boolean {
	// O TalkBack manda um clique "de toque" ainda com o botão apertado.
	if (evento.pointerType) return evento.buttons === 1;
	return evento.detail === 0;
}
if (typeof window !== 'undefined') {
	window.addEventListener(
		'click',
		(evento) => {
			if (evento.isTrusted) semPonteiro = cliqueSemPonteiro(evento as PointerEvent);
		},
		true
	);
}
export function acessoSemPonteiro(): boolean {
	return semPonteiro;
}

/** Fecha o aviso com ação no prazo; sem ponteiro, ele espera o X. */
export function fecharDepois(
	fechar: () => void,
	prazo = duracaoDeAvisoAutomatico
): ReturnType<typeof setTimeout> | undefined {
	return semPonteiro ? undefined : setTimeout(fechar, prazo);
}

export type Aviso = {
	id: number;
	texto: string;
	rotuloDeAcao?: string;
	aoAgir?: () => void;
	duracao: number;
};

export function mostrarAviso(
	texto: string,
	opcoes: { rotuloDeAcao?: string; aoAgir?: () => void; duracao?: number } = {}
): void {
	if (typeof window === 'undefined') return;
	window.dispatchEvent(
		new CustomEvent<Aviso>('tabernaculo:aviso', {
			detail: { id: Date.now() + Math.random(), texto, duracao: duracaoDeAviso, ...opcoes }
		})
	);
}

export function mostrarErro(
	texto: string,
	opcoes: { rotuloDeAcao?: string; aoAgir?: () => void; duracao?: number } = {}
): void {
	mostrarAviso(texto, { duracao: duracaoDeErro, ...opcoes });
}
