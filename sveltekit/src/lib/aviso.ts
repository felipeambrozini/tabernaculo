// Avisos (snackbar) compartilhados, como lib/funcoes/aviso.dart do
// Flutter: confirmação de 3s, erro e aviso automático com "Desfazer"
// de 8s. Quem desenha é o Aviso.svelte, montado uma vez no layout;
// aqui só o sinal, para qualquer tela avisar do mesmo jeito.

export const duracaoDeAviso = 3000;
export const duracaoDeErro = 8000;
export const duracaoDeAvisoAutomatico = 8000;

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
