<script lang="ts">
	import Barra from '#lib/Barra.svelte';
	import Icone from '#lib/Icone.svelte';
	import { base } from '#lib/base.ts';
	import { contaConfigurada, lerRecursos } from '#lib/conta.ts';

	// Igual ao Flutter (faq.dart): com o chat fora do ar no painel
	// (config/recursos, conversasAtivas), as perguntas que falam dele saem
	// e as respostas usam a variante sem chat. O padrão é ligado, como no
	// ConfigAdmin: só um false explícito esconde.
	let chat = $state(true);

	$effect(() => {
		if (!contaConfigurada) return;
		lerRecursos()
			.then((recursos) => {
				chat = recursos.conversasAtivas !== false;
			})
			.catch(() => {});
	});

	// O que abre sem internet muda com a plataforma: no Android o texto vem
	// nos assets do app; na web ele fica guardado no navegador. O áudio toca
	// offline o que foi baixado, inclusive na web. (faq.dart, _semInternet)
	const semInternet =
		'No Android, a Bíblia, os devocionais e os livros da Biblioteca vêm dentro do aplicativo e abrem sem internet. No site, a Bíblia, as introduções e os devocionais ficam guardados no navegador logo depois da primeira visita. Os comentários e os livros você baixa nos Ajustes, em Textos offline. A leitura em voz alta toca sem internet o que você baixar: a Bíblia, as introduções e os devocionais nos Ajustes, e cada livro da Biblioteca na página dele.';
</script>
<svelte:head>
	<title>Perguntas frequentes | Tabernáculo</title>
	<meta name="description" content="Perguntas frequentes sobre o Tabernáculo." />
</svelte:head>

<Barra titulo="Perguntas frequentes" voltar="/hoje" />
<article class="pagina texto">
	<h2 class="display">Perguntas frequentes</h2>
	<hr class="filete64" />

	<details class="pergunta">
		<summary>
			<span>O aplicativo é gratuito?</span>
			<span class="chevron"><Icone nome="chevronDown" tamanho={24} /></span>
		</summary>
		<p>{#if chat}Sim. A Bíblia, os dois devocionais de Spurgeon, a Biblioteca, o cronograma de leitura e a leitura em voz alta não têm custo nem anúncio. O chat com IA dá a cada conta uma mensagem grátis para cada persona.{:else}Sim, por completo. A Bíblia, os dois devocionais de Spurgeon, a Biblioteca, o cronograma de leitura e a leitura em voz alta não têm custo nem anúncio.{/if}</p>
	</details>

	<details class="pergunta">
		<summary>
			<span>Por que essa tradução da Bíblia?</span>
			<span class="chevron"><Icone nome="chevronDown" tamanho={24} /></span>
		</summary>
		<p>É uma tradução própria da King James 1611, feita a partir do inglês, que está em domínio público. Ela mantém os 31.102 versículos do original e só existe neste aplicativo.</p>
	</details>

	<details class="pergunta">
		<summary>
			<span>Funciona sem internet?</span>
			<span class="chevron"><Icone nome="chevronDown" tamanho={24} /></span>
		</summary>
		<p>{semInternet} {#if chat}O chat com IA e a sincronização da conta precisam de conexão.{:else}A sincronização da conta precisa de conexão.{/if}</p>
	</details>

	<details class="pergunta">
		<summary>
			<span>Preciso de uma conta para usar?</span>
			<span class="chevron"><Icone nome="chevronDown" tamanho={24} /></span>
		</summary>
		<p>{#if chat}Para ler, não. A Bíblia, os devocionais, a Biblioteca e a leitura do dia no cronograma abrem sem conta. Para guardar, sim: marcar os dias lidos, criar ou participar de um plano, guardar o progresso dos livros, os favoritos e as notas e conversar no chat exigem uma conta, que guarda tudo isso na nuvem.{:else}Para ler, não. A Bíblia, os devocionais, a Biblioteca e a leitura do dia no cronograma abrem sem conta. Para guardar, sim: marcar os dias lidos, criar ou participar de um plano, guardar o progresso dos livros, os favoritos e as notas exigem uma conta, que guarda tudo isso na nuvem.{/if}</p>
	</details>

	<details class="pergunta">
		<summary>
			<span>Quais são os planos de leitura de um ano?</span>
			<span class="chevron"><Icone nome="chevronDown" tamanho={24} /></span>
		</summary>
		<p>São três, para ler a Bíblia inteira em um ano: o Cronograma do Tabernáculo, a Bíblia Em Ordem Cronológica, na ordem dos acontecimentos, e Gênesis a Apocalipse em Um Ano, na ordem dos livros. A escolha é feita no primeiro login, ao criar a conta, e de novo na primeira vez que você entra no app em 1º de janeiro. O plano escolhido aparece na Hoje e na aba Plano e fica valendo até 31 de dezembro. Em ano bissexto cada plano tem a versão de 366 dias.</p>
	</details>

	<details class="pergunta">
		<summary>
			<span>O aplicativo tem anúncio ou rastreia meu uso?</span>
			<span class="chevron"><Icone nome="chevronDown" tamanho={24} /></span>
		</summary>
		<p>Não. Não há anúncio, não há ferramenta de análise de uso e nenhum dado é vendido ou compartilhado com terceiros para fins de publicidade. Os detalhes completos estão na política de privacidade.</p>
	</details>

	<details class="pergunta">
		<summary>
			<span>Em quais aparelhos o aplicativo funciona?</span>
			<span class="chevron"><Icone nome="chevronDown" tamanho={24} /></span>
		</summary>
		<p>Em qualquer navegador, no celular, no tablet ou no computador. Para abrir direto da tela inicial, entre em Sobre pelo navegador e toque em Instalar como app. O aplicativo para Android ainda está em teste, com um grupo de convidados.</p>
	</details>

	{#if chat}
	<details class="pergunta">
		<summary>
			<span>Como funciona o chat com inteligência artificial?</span>
			<span class="chevron"><Icone nome="chevronDown" tamanho={24} /></span>
		</summary>
		<p>São duas personas: Charles Spurgeon e Felipe Ambrozini, o criador do aplicativo. As respostas são geradas por inteligência artificial, e o histórico fica salvo para reler depois. Cada conta tem uma mensagem grátis para cada persona. Para continuar, fale com o Felipe pelo link que aparece no fim da conversa. O chat é só para maiores de 18 anos.</p>
	</details>
	{/if}

	<details class="pergunta">
		<summary>
			<span>Posso apagar meus dados?</span>
			<span class="chevron"><Icone nome="chevronDown" tamanho={24} /></span>
		</summary>
		<p>Sim. Quem tem conta abre o perfil pelo seu avatar na Hoje e toca em Apagar conta e dados: saem a conta, a cópia na nuvem e a cópia deste aparelho. Sem conta, o que fica no aparelho ou no navegador sai limpando os dados do aplicativo ou do site.</p>
	</details>

	<a class="item" href="{base}/privacidade">
		<span class="item-icone"><Icone nome="shieldHalved" tamanho={24} /></span>
		<span class="item-texto">
			<span class="item-titulo">Política de privacidade completa</span>
			<span class="item-subtitulo">O que é guardado, onde e por quê</span>
		</span>
	</a>
</article>

<style>
	/* ListView da TelaFAQ: respiro 20/16/20/40; os 80 a mais embaixo
	   são a barra de abas fixa, que no Flutter fica fora do corpo. */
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

	/* TabernaculoPergunta: ExpansionTile sem padding lateral, título
	   titleMedium (Montserrat 16/600, não Cinzel), chevron no primary
	   girando meia volta, fio do divisor embaixo, resposta bodyLarge
	   com height 1.7 e 12 de respiro no fim. */
	.pergunta {
		border-bottom: 1px solid var(--divisor);
	}

	.pergunta summary {
		display: flex;
		align-items: center;
		justify-content: space-between;
		gap: 16px;
		min-height: 56px;
		font-size: 16px;
		font-weight: 600;
		line-height: 1.35;
		color: var(--texto);
		cursor: pointer;
		list-style: none;
		-webkit-tap-highlight-color: transparent;
	}

	.pergunta summary::-webkit-details-marker {
		display: none;
	}

	.pergunta summary:hover {
		background: rgb(from var(--metal) r g b / 0.05);
	}

	.pergunta summary:active {
		background: rgb(from var(--metal) r g b / 0.12);
	}

	.chevron {
		display: grid;
		place-items: center;
		flex: none;
		color: var(--metal);
		transition: transform 220ms cubic-bezier(0.33, 1, 0.68, 1);
	}

	.pergunta[open] .chevron {
		transform: rotate(180deg);
	}

	.pergunta p {
		margin: 0;
		padding-bottom: 12px;
		font-size: 17px;
		line-height: 1.7;
	}

	/* ListTile do fim da tela, 16 depois das perguntas: ícone de 24 no
	   primary, vão de 16, título 16/600 e subtítulo 15 no apoio. */
	.item {
		display: flex;
		align-items: center;
		gap: 16px;
		min-height: 72px;
		margin-top: 16px;
		color: var(--texto);
		text-decoration: none;
		-webkit-tap-highlight-color: transparent;
	}

	.item:hover {
		background: rgb(from var(--metal) r g b / 0.05);
	}

	.item:active {
		background: rgb(from var(--metal) r g b / 0.12);
	}

	.item-icone {
		display: grid;
		place-items: center;
		width: 24px;
		flex: none;
		color: var(--metal);
	}

	.item-titulo {
		display: block;
		font-size: 16px;
		font-weight: 600;
		line-height: 1.35;
	}

	.item-subtitulo {
		display: block;
		font-size: 15px;
		line-height: 1.4;
		color: var(--texto-suave);
	}

	@media (prefers-reduced-motion: reduce) {
		.chevron {
			transition: none;
		}
	}
</style>
