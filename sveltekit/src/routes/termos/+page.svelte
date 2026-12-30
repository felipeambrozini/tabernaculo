<script lang="ts">
	import Barra from '#lib/Barra.svelte';
</script>
<svelte:head>
	<title>Termos de serviço | Tabernáculo</title>
	<meta name="description" content="Termos de uso do Tabernáculo." />
</svelte:head>

<Barra titulo="Termos de serviço" voltar="/hoje" />
<article class="pagina texto">
	<h2 class="display">Termos de serviço</h2>
	<hr class="filete64" />
	<p>
		O Tabernáculo é oferecido gratuitamente para leitura pessoal da
		Bíblia, dos devocionais e das obras de Charles Spurgeon aqui
		traduzidas.
	</p>
	<p>
		As respostas das Conversas são geradas por inteligência artificial e
		não substituem a leitura da Bíblia, o aconselhamento pastoral nem
		ajuda profissional. Em crise, procure ajuda humana: CVV 188, gratuito
		a qualquer hora, ou 192 em perigo imediato.
	</p>
	<p>
		Não use o aplicativo para fins ilícitos nem tente acessar dados de
		outras contas. O serviço pode mudar ou ser interrompido para
		manutenção.
	</p>
</article>

<style>
	/* SingleChildScrollView dos Termos: respiro 20/16/20/40; os 80 a
	   mais embaixo são a barra de abas fixa, que no Flutter fica fora
	   do corpo. */
	.texto {
		padding: 16px 20px 120px;
	}

	/* displayMedium: Cinzel 28/700 no primary. */
	.display {
		font-size: 28px;
		font-weight: 700;
		line-height: 1.25;
	}

	/* TabernaculoFilete de 64: 2px, gradiente primary para outline,
	   8 acima e 16 abaixo nesta tela. */
	.filete64 {
		width: 64px;
		height: 2px;
		border: 0;
		border-radius: 1px;
		background: linear-gradient(90deg, var(--metal), var(--traco));
		margin: 8px 0 16px;
	}

	/* bodyLarge com height 1.7, como o texto corrido da tela. */
	p {
		margin: 0 0 16px;
		font-size: 17px;
		line-height: 1.7;
	}
</style>
