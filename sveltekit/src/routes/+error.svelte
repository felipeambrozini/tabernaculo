<script lang="ts">
	// Rota desconhecida volta para a Hoje, como no Flutter. Se o erro
	// nasceu na própria Hoje, redirecionar de novo só repetia o erro em
	// ciclo e a tela ficava eternamente em "Redirecionando…": aí fica o
	// aviso com o botão de tentar de novo.
	import { base } from '#lib/base.ts';
	import Candeia from '#lib/Candeia.svelte';
	import { goto } from '$app/navigation';
	import { page } from '$app/state';

	const naHoje = $derived(page.url.pathname === `${base}/hoje` || page.url.pathname === '/hoje');
	$effect(() => {
		if (!naHoje) void goto(`${base}/hoje`, { replaceState: true });
	});
</script>

<div class="espera">
	<Candeia />
	{#if naHoje}
		<p role="alert">Não foi possível abrir o Tabernáculo agora.</p>
		<button class="botao" type="button" onclick={() => location.reload()}>Tentar de novo</button>
	{:else}
		<p>Redirecionando…</p>
	{/if}
</div>

<style>
	.espera {
		display: grid;
		place-items: center;
		gap: 16px;
		padding: 48px 20px;
		text-align: center;
	}
	.espera p {
		margin: 0;
	}
</style>
