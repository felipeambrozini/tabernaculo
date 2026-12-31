<script lang="ts">
	// Diálogo de confirmação dos planos (confirmar do Flutter): título,
	// consequência e a ação; Cancelar sempre presente.
	let {
		aberto,
		titulo,
		conteudo,
		rotuloDaAcao,
		rotuloExtra = '',
		aoConfirmar,
		aoExtra,
		aoCancelar
	}: {
		aberto: boolean;
		titulo: string;
		conteudo: string;
		rotuloDaAcao: string;
		rotuloExtra?: string;
		aoConfirmar: () => void;
		aoExtra?: () => void;
		aoCancelar: () => void;
	} = $props();

	let dialogo = $state<HTMLDialogElement | null>(null);
	$effect(() => {
		if (!dialogo) return;
		if (aberto && !dialogo.open) dialogo.showModal();
		if (!aberto && dialogo.open) dialogo.close();
	});
</script>

<dialog
	bind:this={dialogo}
	class="dialogo"
	aria-label={titulo}
	onclose={() => {
		// Um close atrasado não cancela o diálogo que já reabriu.
		if (aberto && !dialogo?.open) aoCancelar();
	}}
>
	<h2>{titulo}</h2>
	<p>{conteudo}</p>
	<div class="acoes">
		<button class="botao-quieto" type="button" onclick={aoCancelar}>Cancelar</button>
		{#if rotuloExtra && aoExtra}
			<button class="botao-quieto" type="button" onclick={aoExtra}>{rotuloExtra}</button>
		{/if}
		<button class="botao botao-primario" type="button" onclick={aoConfirmar}>
			{rotuloDaAcao}
		</button>
	</div>
</dialog>

<style>
	.dialogo {
		width: min(calc(100% - 32px), 420px);
		padding: 20px;
		border: 1px solid var(--traco);
		border-radius: 14px;
		background: var(--superficie-alta);
		color: var(--texto);
	}
	.dialogo::backdrop {
		background: rgb(0 0 0 / 0.55);
	}
	.dialogo h2 {
		margin: 0 0 10px;
		font-size: 20px;
	}
	.dialogo p {
		margin: 0;
		font-size: 15px;
		line-height: 1.5;
		color: var(--texto-suave);
	}
	.acoes {
		display: flex;
		flex-wrap: wrap;
		justify-content: flex-end;
		gap: 8px;
		margin-top: 20px;
	}
</style>
