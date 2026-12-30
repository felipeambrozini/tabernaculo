<script lang="ts">
	// Botão Entrar (botao_entrar.dart): abre a folha global de entrar e,
	// enquanto o login acontece, mostra o giro no lugar do ícone.
	import Icone from '#lib/Icone.svelte';
	import { abrirFolhaDeEntrar } from '#lib/entrar.ts';

	let entrando = $state(false);

	$effect(() => {
		const ouvir = (evento: Event) => {
			entrando = (evento as CustomEvent<boolean>).detail;
		};
		window.addEventListener('tabernaculo:entrando', ouvir);
		return () => window.removeEventListener('tabernaculo:entrando', ouvir);
	});
</script>

<button
	class="botao botao-primario"
	type="button"
	disabled={entrando}
	aria-busy={entrando}
	onclick={() => abrirFolhaDeEntrar()}
>
	{#if entrando}
		<span class="giro" role="status" aria-label="Entrando"></span>
	{:else}
		<Icone nome="rightToBracket" tamanho={16} />
	{/if}
	Entrar
</button>

<style>
	.giro {
		flex: none;
		width: 18px;
		height: 18px;
		border: 2px solid rgb(from currentColor r g b / 0.35);
		border-top-color: currentColor;
		border-radius: 50%;
		animation: girar 0.8s linear infinite;
	}
	@keyframes girar {
		to {
			transform: rotate(360deg);
		}
	}
	@media (prefers-reduced-motion: reduce) {
		.giro {
			animation-duration: 2s;
		}
	}
</style>
