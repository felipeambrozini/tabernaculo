<script lang="ts">
	// Rota desconhecida ou inválida cai na seção dela, como no Flutter
	// (errorBuilder e redirects): Bíblia inválida na aba Bíblia,
	// Biblioteca na estante, devocional no de hoje, o resto na Hoje.
	// Sem piscar "Redirecionando": a tela fica vazia até a troca, como o
	// SizedBox.shrink do go_router. Se o erro nasceu na própria Hoje,
	// fica o aviso com tentar de novo, sem ciclo.
	import { base } from '#lib/base.ts';
	import Candeia from '#lib/Candeia.svelte';
	import { goto } from '$app/navigation';
	import { page } from '$app/state';

	const caminho = $derived.by(() => {
		const bruto = page.url.pathname;
		return base && bruto.startsWith(base) ? bruto.slice(base.length) : bruto;
	});
	const naHoje = $derived(caminho === '/hoje');
	const destino = $derived.by(() => {
		if (caminho.startsWith('/biblia/') || caminho.startsWith('/ler/')) return '/biblia';
		if (caminho.startsWith('/biblioteca/') || caminho.startsWith('/consultar/')) return '/biblioteca';
		if (caminho.startsWith('/devocional/')) return '/devocional';
		if (caminho.startsWith('/plano/') || caminho.startsWith('/meus-planos')) return '/plano';
		if (caminho.startsWith('/perfil/')) return '/perfil';
		return '/hoje';
	});
	$effect(() => {
		if (!naHoje) void goto(`${base}${destino}`, { replaceState: true });
	});
</script>

{#if naHoje}
	<div class="espera">
		<Candeia />
		<p role="alert">Não foi possível abrir o Tabernáculo agora.</p>
		<button class="botao" type="button" onclick={() => location.reload()}>Tentar de novo</button>
	</div>
{/if}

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
