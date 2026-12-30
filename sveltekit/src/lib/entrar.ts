// Abrir a folha de entrar (folha_de_entrar.dart + entrarNaConta do
// Flutter) de qualquer tela: o botão Entrar da Hoje e o convite para
// marcar sem conta. Quem desenha é o FolhaDeEntrar.svelte, montado uma
// vez no layout. [depoisDeEntrar] só roda se o login completou, para a
// ação que a pessoa queria (marcar o dia) concluir depois da conta.

export type PedidoDeEntrada = { depoisDeEntrar?: () => void };

export function abrirFolhaDeEntrar(depoisDeEntrar?: () => void): void {
	if (typeof window === 'undefined') return;
	window.dispatchEvent(
		new CustomEvent<PedidoDeEntrada>('tabernaculo:entrar', { detail: { depoisDeEntrar } })
	);
}
