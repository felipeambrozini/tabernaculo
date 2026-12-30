<script lang="ts">
	// Esqueleto com shimmer enquanto o conteúdo baixa, o mesmo desenho do
	// TabernaculoEsqueleto do Flutter (lib/widgets/movimento.dart):
	// linhas na cor do cartão alto com o brilho do metal a 28% correndo
	// por 1,2s em seis ciclos e depois assentando, última linha a 55%.
	// Com animações reduzidas o brilho fica parado no meio.
	import Candeia from '#lib/Candeia.svelte';

	let {
		linhas = 4,
		alturaDaLinha = 16,
		espaco = 12,
		tipo = 'linhas'
	}: {
		linhas?: number;
		alturaDaLinha?: number;
		espaco?: number;
		tipo?: 'linhas' | 'leitura' | 'biblioteca';
	} = $props();
</script>

{#snippet fileiras(total: number, altura: number, gap: number)}
	<div class="fileiras" style="gap: {gap}px" aria-hidden="true">
		{#each Array.from({ length: total }, (_, i) => i) as i (i)}
			<div
				class="linha"
				style="height: {altura}px; width: {i === total - 1 && total > 1 ? '55%' : '100%'}"
			></div>
		{/each}
	</div>
{/snippet}

{#if tipo === 'leitura'}
	<!-- Esqueleto de leitura (Bíblia e Devocional): título, referência e
	     parágrafos no formato do texto, com a candeia da espera por cima. -->
	<div class="leitura" role="status" aria-label="Carregando">
		<div class="leitura-corpo" aria-hidden="true">
			<div style="width: 62%">{@render fileiras(1, 24, 0)}</div>
			<div style="width: 38%; margin-top: 12px">{@render fileiras(1, 14, 0)}</div>
			<div style="margin-top: 24px">{@render fileiras(5, 15, 12)}</div>
			<div style="margin-top: 24px">{@render fileiras(4, 15, 12)}</div>
			<div style="margin-top: 24px">{@render fileiras(5, 15, 12)}</div>
		</div>
		<div class="candeia-centro"><Candeia /></div>
	</div>
{:else if tipo === 'biblioteca'}
	<!-- Esqueleto da estante: busca e cartões com capa e linhas. -->
	<div class="biblioteca" role="status" aria-label="Carregando">
		<div aria-hidden="true">
			{@render fileiras(1, 48, 0)}
			{#each [0, 1, 2] as i (i)}
				<div class="cartao-esqueleto">
					<div style="width: 56px; flex: none">{@render fileiras(1, 84, 0)}</div>
					<div style="flex: 1">{@render fileiras(3, 16, 12)}</div>
				</div>
			{/each}
		</div>
	</div>
{:else}
	<div role="status" aria-label="Carregando">{@render fileiras(linhas, alturaDaLinha, espaco)}</div>
{/if}

<style>
	.fileiras {
		display: flex;
		flex-direction: column;
	}
	.linha {
		border-radius: 3px;
		background: linear-gradient(
			90deg,
			var(--superficie-alta) 25%,
			color-mix(in srgb, var(--metal) 28%, var(--superficie-alta)) 50%,
			var(--superficie-alta) 75%
		);
		background-size: 200% 100%;
		background-position: 100% 0;
		animation: brilho 1.2s linear 6;
	}
	@keyframes brilho {
		from {
			background-position: 100% 0;
		}
		to {
			background-position: -100% 0;
		}
	}
	@media (prefers-reduced-motion: reduce) {
		.linha {
			animation: none;
			background-position: 50% 0;
		}
	}
	.leitura {
		position: relative;
		overflow: hidden;
	}
	.leitura-corpo {
		padding: 24px 32px 32px;
	}
	.candeia-centro {
		position: absolute;
		inset: 0;
		display: grid;
		place-items: center;
	}
	.biblioteca {
		padding: 12px 16px 32px;
		overflow: hidden;
	}
	.cartao-esqueleto {
		display: flex;
		gap: 14px;
		margin-top: 12px;
		padding: 16px;
		border: 1px solid var(--borda);
		border-radius: 14px;
		background: var(--superficie);
	}
</style>
