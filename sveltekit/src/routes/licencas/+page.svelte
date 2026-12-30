<script lang="ts">
	import { base } from '#lib/base.ts';
	import Barra from '#lib/Barra.svelte';
	import licencas from '../../lib/licencas-geradas.json';

	// Pacotes de produção com a licença de cada um, gerados do
	// package-lock por scripts/gerar-licencas.mjs: a LicensePage do
	// Flutter lista os pacotes do pub, aqui os do npm.
	const pacotes = licencas.pacotes;
	const textos = licencas.textos;

	// Igual à LicensePage do Flutter (Sobre → Licenças de código
	// aberto): as fontes empacotadas com o aviso de copyright de cada
	// uma e o texto da SIL Open Font License 1.1, de
	// assets/licencas/OFL.txt (ver lib/dados/licencas.dart).
	const fontes = [
		{
			nome: 'Cinzel',
			copyright:
				'Copyright 2020 The Cinzel Project Authors (https://github.com/NDISCOVER/Cinzel)'
		},
		{
			nome: 'Montserrat',
			copyright:
				'Copyright 2011 The Montserrat Project Authors (https://github.com/JulietaUla/Montserrat)'
		}
	];

	let ofl = $state('');
	$effect(() => {
		fetch(`${base}/licencas/OFL.txt`)
			.then((r) => (r.ok ? r.text() : ''))
			.then((texto) => (ofl = texto))
			.catch(() => {});
	});
</script>

<svelte:head>
	<title>Licenças de código aberto | Tabernáculo</title>
	<meta name="description" content="Licenças das fontes e bibliotecas do Tabernáculo." />
</svelte:head>

<Barra titulo="Licenças de código aberto" voltar="/sobre" />
<article class="pagina texto">
	<h2 class="display">Licenças de código aberto</h2>
	<hr class="filete64" />
	{#each fontes as fonte (fonte.nome)}
		<details>
			<summary>{fonte.nome}</summary>
			<p>{fonte.copyright}</p>
			{#if ofl}<pre>{ofl}</pre>{/if}
		</details>
	{/each}
	{#each pacotes as pacote (pacote.nome + pacote.versao)}
		<details>
			<summary>{pacote.nome}</summary>
			<p class="pacote-meta">
				{#if pacote.versao}Versão {pacote.versao}{/if}
				{#if pacote.versao && pacote.licenca} · {/if}
				{#if pacote.licenca}{pacote.licenca}{/if}
			</p>
			{#if pacote.texto >= 0}<pre>{textos[pacote.texto]}</pre>{/if}
		</details>
	{/each}
</article>

<style>
	.texto {
		padding: 16px 20px 120px;
	}
	.display {
		font-size: 28px;
		font-weight: 700;
		line-height: 1.25;
	}
	.filete64 {
		width: 64px;
		height: 2px;
		border: 0;
		border-radius: 1px;
		background: linear-gradient(90deg, var(--metal), var(--traco));
		margin: 8px 0 16px;
	}
	details {
		margin: 0 0 16px;
	}
	summary {
		font-family: Cinzel, serif;
		font-size: 19px;
		font-weight: 600;
		cursor: pointer;
	}
	p {
		margin: 10px 0 16px;
		font-size: 17px;
		line-height: 1.7;
	}
	.pacote-meta {
		font-size: 14px;
		color: var(--texto-suave);
	}
	pre {
		white-space: pre-wrap;
		font-size: 13px;
		line-height: 1.6;
	}
</style>
