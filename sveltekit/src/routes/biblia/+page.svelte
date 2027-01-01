<script lang="ts">
	import { base } from '#lib/base.ts';
	import { canon, livroPorSlug } from '#lib/dados.ts';
	import { goto } from '$app/navigation';
	import { puxarContaAntesDeAbrir } from '#lib/conta.ts';

	// A Bíblia abre no leitor, como no app: último capítulo lido, ou
	// Gênesis 1 na primeira vez (TelaBiblia). Escolher livro e capítulo
	// mora no título da barra do capítulo, que abre a folha do seletor.
	$effect(() => {
		let vivo = true;
		void (async () => {
		// A conta desce antes de escolher o capítulo: senão a Bíblia
		// abria no capítulo velho deste aparelho e a leitura mais
		// nova do outro (site ou PWA) nunca aparecia aqui.
		await puxarContaAntesDeAbrir();
		if (!vivo) return;
		let livro = canon[0];
		let capitulo = 1;
		try {
			const ultima = JSON.parse(localStorage.getItem('tabernaculo:ultima-leitura') ?? 'null') as {
				livro?: string;
				capitulo?: number;
			} | null;
			const achado = ultima?.livro ? livroPorSlug(ultima.livro) : undefined;
			if (achado && ultima?.capitulo && ultima.capitulo >= 1 && ultima.capitulo <= achado.capitulos) {
				livro = achado;
				capitulo = ultima.capitulo;
			}
		} catch {
			// Sem leitura guardada legível, Gênesis 1.
		}
		goto(`${base}/biblia/${livro.slug}/${capitulo}`, { replaceState: true });
		})();
		return () => {
			vivo = false;
		};
	});
</script>

<svelte:head>
	<title>Bíblia | Tabernáculo</title>
	<meta name="description" content="A Bíblia completa em tradução autoral da King James 1611, livro por livro e capítulo por capítulo." />
	<meta property="og:title" content="Bíblia | Tabernáculo" />
</svelte:head>

<!-- Sem JavaScript, o caminho continua existindo, mas com JavaScript
     ele não pisca na tela antes do redirecionamento. -->
<noscript>
	<p class="abrindo"><a href="{base}/biblia/genesis/1">Abrir a Bíblia em Gênesis 1</a></p>
</noscript>

<style>
	.abrindo {
		padding: 24px 16px;
		text-align: center;
		font-size: 15px;
	}
</style>
