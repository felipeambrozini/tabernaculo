<script lang="ts">
	// Contador que rola (Felipe, 01/01/2027): cada dígito do número
	// (dias lidos, capítulos lidos, porcentagem quando houver) rola
	// numa coluna 0 a 9 até o valor novo, em 300 ms. A abertura já
	// mostra o valor final, sem rolar desde zero, e com animações
	// reduzidas a troca é na hora. O leitor de tela ouve só o valor
	// final, nunca os passos da rolagem.
	let {
		valor,
		formato
	}: {
		valor: number;
		formato?: (valor: number) => string;
	} = $props();

	const texto = $derived(formato ? formato(valor) : String(valor));
	const caracteres = $derived([...texto]);
</script>

<span class="contador" aria-label={texto}>
	<span class="visual" aria-hidden="true">
		{#each caracteres as caractere, indice (indice)}
			{#if /\d/.test(caractere)}
				<span class="digito">
					<span class="coluna" style="transform: translateY(-{caractere}em)">
						{#each [0, 1, 2, 3, 4, 5, 6, 7, 8, 9] as numero (numero)}
							<span>{numero}</span>
						{/each}
					</span>
				</span>
			{:else}
				<span>{caractere === ' ' ? ' ' : caractere}</span>
			{/if}
		{/each}
	</span>
</span>

<style>
	.contador {
		font-variant-numeric: tabular-nums;
	}
	.visual {
		display: inline-flex;
		align-items: baseline;
		white-space: pre;
	}
	.digito {
		display: inline-block;
		height: 1em;
		overflow: hidden;
		line-height: 1;
		vertical-align: baseline;
	}
	.coluna {
		display: flex;
		flex-direction: column;
		transition: transform 300ms cubic-bezier(0.33, 1, 0.68, 1);
	}
	.coluna > span {
		height: 1em;
		line-height: 1;
	}
	@media (prefers-reduced-motion: reduce) {
		.coluna {
			transition: none;
		}
	}
</style>
