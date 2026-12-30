<script lang="ts">
	import { base } from '#lib/base.ts';
	import Barra from '#lib/Barra.svelte';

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
	<details>
		<summary>Font Awesome Free</summary>
		<p>
			Ícones Font Awesome Free, de Fonticons, Inc., sob CC BY 4.0
			(https://creativecommons.org/licenses/by/4.0/); fontes sob SIL
			OFL 1.1 e código sob MIT.
		</p>
	</details>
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
	pre {
		white-space: pre-wrap;
		font-size: 13px;
		line-height: 1.6;
	}
</style>
