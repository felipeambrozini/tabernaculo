<script lang="ts">
	import Barra from '#lib/Barra.svelte';
	import Icone from '#lib/Icone.svelte';
	import { base } from '#lib/base.ts';
	import { cronogramaDoPlano, planoAnualPorChave } from '#lib/dados.ts';
	import { chaveDeLeitura, diaFoiLido, planoAnualDoAno } from '#lib/estado.ts';
	import type { PageProps } from './$types';

	// Cronograma de um ano que passou (cronograma_do_ano.dart): o mesmo
	// calendário da aba Plano, só para consulta. Os dias lidos aparecem
	// marcados, nenhum toque muda nada, e abrir a leitura continua
	// valendo pelo rótulo do dia.
	let { data }: PageProps = $props();
	const ano = $derived(data.ano);
	const chavePlano = $derived(planoAnualDoAno(ano));
	const planoAnual = $derived(planoAnualPorChave(chavePlano));
	const dias = $derived(cronogramaDoPlano(chavePlano, ano));
	const meses = [
		'Janeiro', 'Fevereiro', 'Março', 'Abril', 'Maio', 'Junho',
		'Julho', 'Agosto', 'Setembro', 'Outubro', 'Novembro', 'Dezembro'
	];
	let mes = $state(1);
	const diasDoMes = $derived(
		dias.filter((dia) => Number.parseInt(dia.date.split('-')[1], 10) === mes)
	);
	const lidosNoMes = $derived(
		diasDoMes.filter((dia) => diaFoiLido(chaveDeLeitura(ano, dia.date, chavePlano))).length
	);
</script>

<svelte:head>
	<title>Cronograma de {ano} | Tabernáculo</title>
	<meta name="description" content="Cronograma de leitura de {ano} do Tabernáculo." />
</svelte:head>

<Barra titulo="Cronograma de {ano}" voltar="/perfil" />
<div class="pagina">
	<p class="plano-titulo">{planoAnual.titulo}</p>
	<p class="plano-descricao">{planoAnual.descricao}</p>

	<div class="meses" role="tablist" aria-label="Meses">
		{#each meses as nome, indice (nome)}
			<button
				class="chip"
				type="button"
				role="tab"
				aria-selected={mes === indice + 1}
				onclick={() => (mes = indice + 1)}
			>
				{nome}
			</button>
		{/each}
	</div>

	<p class="contagem">{lidosNoMes} de {diasDoMes.length} dias concluídos em {meses[mes - 1]}</p>
	<ul class="dias">
		{#each diasDoMes as dia (dia.date)}
			{const lido = $derived(diaFoiLido(chaveDeLeitura(ano, dia.date, chavePlano)))}
			{const primeira = $derived(dia.ranges[0])}
			<li class="dia">
				<span class={{ marca: true, lido }} aria-hidden="true">
					{#if lido}<Icone nome="check" tamanho={14} />{/if}
				</span>
				{#if primeira}
					<a
						class={{ rotulo: true, lido }}
						href="{base}/ler/{primeira.book}/{primeira.fromChapter}"
						aria-label="Dia {Number.parseInt(dia.date.split('-')[0], 10)}, {dia.label}{lido
							? ', lido'
							: ''}"
					>
						{dia.label}
					</a>
				{:else}
					<span class={{ rotulo: true, lido }}>{dia.label}</span>
				{/if}
			</li>
		{/each}
	</ul>
</div>

<style>
	.pagina {
		padding: 12px 16px 112px;
	}
	.plano-titulo {
		margin: 0;
		font-size: 14px;
		font-weight: 600;
	}
	.plano-descricao {
		margin: 4px 0 0;
		font-size: 13px;
		line-height: 1.45;
		color: var(--texto-suave);
	}
	.meses {
		display: flex;
		gap: 8px;
		margin: 8px -16px 0;
		padding: 8px 12px;
		overflow-x: auto;
		scrollbar-width: none;
	}
	.meses::-webkit-scrollbar {
		display: none;
	}
	.meses .chip {
		flex: none;
	}
	.contagem {
		margin: 8px 0;
		font-size: 14px;
		color: var(--texto-suave);
	}
	.dias {
		display: grid;
		margin: 0;
		padding: 0;
		list-style: none;
	}
	.dia {
		display: flex;
		align-items: center;
		gap: 12px;
		min-height: 48px;
		border-bottom: 1px solid var(--divisor);
	}
	.marca {
		flex: none;
		display: grid;
		place-items: center;
		width: 24px;
		height: 24px;
		border: 1px solid var(--divisor);
		border-radius: 50%;
		color: var(--sobre-botao);
	}
	.marca.lido {
		border-color: var(--metal);
		background: var(--metal);
	}
	.rotulo {
		flex: 1;
		font-size: 15px;
		line-height: 1.45;
		color: inherit;
		text-decoration: none;
	}
	.rotulo.lido {
		color: var(--texto-suave);
	}
</style>
