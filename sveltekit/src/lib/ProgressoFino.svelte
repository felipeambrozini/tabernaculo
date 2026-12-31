<script lang="ts">
	// Fio fino de progresso do metal (TabernaculoProgressoFino): anda até
	// o valor novo em 300 ms em vez de pular, em toda tela que o mostra.
	let {
		fracao,
		rotulo,
		altura = 6,
		largura
	}: {
		/** De 0 a 1. */
		fracao: number;
		rotulo: string;
		altura?: number;
		largura?: string;
	} = $props();

	const porcentagem = $derived(Math.min(100, Math.max(0, fracao * 100)));
</script>

<span
	class="progresso-fino"
	style="height: {altura}px; {largura ? `width: ${largura};` : ''}"
	role="progressbar"
	aria-label={rotulo}
	aria-valuemin="0"
	aria-valuemax="100"
	aria-valuenow={Math.round(porcentagem)}
>
	<span style="width: {porcentagem}%"></span>
</span>

<style>
	.progresso-fino {
		display: block;
		overflow: hidden;
		border-radius: 3px;
		background: rgb(from var(--metal) r g b / 0.18);
	}
	.progresso-fino > span {
		display: block;
		height: 100%;
		border-radius: 3px;
		background: var(--metal);
		transition: width 300ms cubic-bezier(0.33, 1, 0.68, 1);
	}
</style>
