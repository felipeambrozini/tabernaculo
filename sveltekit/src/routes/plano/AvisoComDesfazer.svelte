<script lang="ts">
	import Icone from '#lib/Icone.svelte';

	// Aviso curto com ação (mostrarAviso do Flutter): 8s na tela, com
	// Desfazer a um toque; quem chama agenda o fechamento com
	// fecharDepois, que não fecha para teclado e leitor de tela.
	let {
		texto,
		rotuloDaAcao = 'Desfazer',
		aoAgir,
		aoFechar
	}: {
		texto: string;
		rotuloDaAcao?: string;
		aoAgir: () => void;
		aoFechar: () => void;
	} = $props();
</script>

<aside class="aviso" role="status">
	<p>{texto}</p>
	<button class="botao-quieto" type="button" onclick={aoAgir}>{rotuloDaAcao}</button>
	<button class="fechar" type="button" aria-label="Fechar aviso" onclick={aoFechar}>
		<Icone nome="xmark" tamanho={16} />
	</button>
</aside>

<style>
	.aviso {
		position: fixed;
		left: 16px;
		right: 16px;
		bottom: calc(96px + env(safe-area-inset-bottom));
		z-index: 11;
		display: flex;
		align-items: center;
		gap: 8px;
		width: min(calc(100% - 32px), 688px);
		margin: 0 auto;
		padding: 8px 8px 8px 16px;
		border: 1px solid var(--traco);
		border-radius: 12px;
		background: var(--superficie-alta);
		color: var(--texto);
		font-size: 14px;
	}
	.aviso p {
		flex: 1;
		margin: 0;
	}
	.fechar {
		display: grid;
		place-items: center;
		width: 48px;
		height: 48px;
		border: 0;
		border-radius: 12px;
		background: transparent;
		color: var(--metal);
		cursor: pointer;
	}
	.fechar:hover {
		background: rgb(from var(--metal) r g b / 0.05);
	}
</style>
