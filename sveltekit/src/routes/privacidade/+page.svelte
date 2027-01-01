<script lang="ts">
	import Barra from '#lib/Barra.svelte';
	import { contaConfigurada, lerRecursos } from '#lib/conta.ts';

	// Igual ao Flutter (privacidade.dart): com o chat fora do ar no painel
	// (config/recursos, conversasAtivas), as seções que falam dele ficam de
	// fora e "Com conta"/"Apagar seus dados" usam a variante sem chat. O
	// padrão é ligado, como no ConfigAdmin: só um false explícito esconde.
	let chat = $state(true);

	$effect(() => {
		if (!contaConfigurada) return;
		lerRecursos()
			.then((recursos) => {
				chat = recursos.conversasAtivas !== false;
			})
			.catch(() => {});
	});

	// E-mail de contato do ambiente do deploy, como o EMAIL_DE_CONTATO por
	// --dart-define no Flutter: sem ele, vale o texto que manda para Sobre.
	const emailDeContato = (import.meta.env.VITE_EMAIL_DE_CONTATO as string | undefined) ?? '';
</script>
<svelte:head>
	<title>Política de privacidade | Tabernáculo</title>
	<meta name="description" content="Privacidade e dados pessoais no Tabernáculo." />
</svelte:head>

<Barra titulo="Política de privacidade" voltar="/hoje" />
<article class="pagina texto">
	<h2 class="display">Política de privacidade</h2>
	<hr class="filete64" />
	<p>
		Este aplicativo não tem anúncio e não vende nem compartilha dados com
		terceiros para fins de publicidade. Também não usa Analytics nem
		serviço de terceiros de monitoramento: os únicos relatórios que saem
		do aplicativo são os de erro e as denúncias descritos abaixo. Os de
		erro não levam nada do que você digita; a denúncia leva a pergunta, a
		resposta e o detalhe que você enviar. O que segue é a lista completa
		do que é guardado, onde e por quê.
	</p>
	<p class="nesta-pagina">Nesta página</p>
	<nav class="indice" aria-label="Nesta página">
		<a href="#sem-conta">Sem conta</a>
		<a href="#com-conta">Com conta</a>
		<a href="#base-legal">Base legal e consentimento</a>
		<a href="#planos">Planos de leitura compartilhados</a>
		<a href="#lembretes">Lembretes diários</a>
		{#if chat}
			<a href="#chat">Chat com inteligência artificial</a>
			<a href="#denuncias">Denúncias de resposta</a>
		{/if}
		<a href="#voz">Leitura em voz alta</a>
		<a href="#app-genuino">Verificação de app genuíno</a>
		<a href="#erros">Relatórios de erro</a>
		<a href="#onde-e-quanto">Onde os dados ficam e por quanto tempo</a>
		<a href="#apagar">Apagar seus dados</a>
		<a href="#direitos">Seus direitos</a>
		<a href="#menores">Menores de idade</a>
		<a href="#contato">Contato</a>
	</nav>

	<section class="secao" id="sem-conta">
		<h3>Sem conta</h3>
		<p>
			Ler não exige conta. Sem ela, as preferências do aparelho, como o
			tema e o tamanho do texto, ficam no aparelho ou no navegador
			(armazenamento local), e nada disso sai daqui. Guardar o cronograma,
			os planos, o progresso dos livros, os favoritos e as notas exige uma
			conta Google ou Apple.
		</p>
	</section>

	<section class="secao" id="com-conta">
		<h3>Com conta</h3>
		{#if chat}
			<p>
				Com a conta, ficam na nuvem do projeto (Firebase), além do e-mail
				e do identificador da conta: favoritos, anotações, o cronograma,
				os planos, o progresso dos livros da Biblioteca, o capítulo onde a
				Bíblia parou, os horários dos lembretes, o histórico das conversas
				do chat com IA, quais mensagens grátis você já usou e se tirou a
				aba Conversas do menu.
			</p>
		{:else}
			<p>
				Com a conta, ficam na nuvem do projeto (Firebase), além do e-mail
				e do identificador da conta: favoritos, anotações, o cronograma,
				os planos, o progresso dos livros da Biblioteca, o capítulo onde a
				Bíblia parou e os horários dos lembretes.
			</p>
		{/if}
		<p>
			O avatar mostra a foto que o provedor envia ou a inicial do nome, sem
			upload próprio. Nunca sobe o texto da Bíblia ou do devocional que
			você lê. Das datas, sobem só as que o app guarda: quando cada nota e
			cada plano mudaram, quando cada plano foi concluído e quando você
			parou na Bíblia.
		</p>
		<p>
			Com a conta aberta, uma cópia fica também no aparelho. Ao sair, os
			dados ficam na conta, saem do aparelho e voltam quando você entra de
			novo.
		</p>
	</section>

	<section class="secao" id="base-legal">
		<h3>Base legal e consentimento</h3>
		<p>
			Favoritos, anotações, progresso e conversas dizem respeito à sua fé
			e, por isso, são dados pessoais sensíveis pela Lei Geral de Proteção
			de Dados (LGPD). Eles só vão para a nuvem com o seu consentimento,
			pedido em destaque antes do primeiro login neste aparelho (LGPD,
			art. 11, I). Ao concordar, o aplicativo grava na sua conta a data e
			a hora do aceite, a versão dos textos aceitos e a finalidade aceita:
			sincronizar esses dados entre os aparelhos da conta. Esse registro
			comprova o consentimento e fica guardado enquanto a conta existir.
			Você pode retirar o consentimento quando quiser, apagando a cópia da
			nuvem como descrito em Apagar seus dados.
		</p>
	</section>

	<section class="secao" id="planos">
		<h3>Planos de leitura compartilhados</h3>
		<p>
			Um plano criado para ser compartilhado por link mostra o progresso de
			cada participante aos demais participantes do mesmo plano. Participar
			de um plano exige uma conta Google ou Apple. Quem criou o plano pode
			excluí-lo para todos; quem só participa pode sair dele, afetando
			apenas o próprio progresso.
		</p>
	</section>

	<section class="secao" id="lembretes">
		<h3>Lembretes diários</h3>
		<p>
			Quem liga o lembrete diário guarda na nuvem um identificador da
			instalação do aplicativo, os horários escolhidos e o fuso horário do
			aparelho, sem ligação com a sua conta. Eles servem só para o Firebase
			Cloud Messaging, do Google, entregar a notificação na hora certa.
			Desligar o lembrete apaga esse registro. Apagar a conta também
			apaga o registro de lembrete do aparelho onde a conta foi apagada,
			quando esse registro está identificado nele; o lembrete de outro
			aparelho continua até ser desligado lá.
		</p>
	</section>

	{#if chat}
		<section class="secao" id="chat">
			<h3>Chat com inteligência artificial</h3>
			<p>
				As mensagens enviadas às personas Charles Spurgeon e Felipe
				Ambrozini são processadas pela API Gemini do Google para gerar a
				resposta, e cada pergunta leva junto as últimas falas da conversa.
				O app usa o plano pago da API: segundo os termos do Google, nele o
				conteúdo enviado não é usado para treinar nem melhorar os produtos
				do Google, e fica registrado por tempo limitado só para detectar
				abuso. Mesmo assim, não escreva no chat informações que você não
				queira compartilhar. O chat é destinado a maiores de 18 anos; a
				declaração de idade fica neste aparelho e não sobe para a nuvem. O
				histórico de cada conversa é salvo no aparelho e, para quem tem
				conta, também na nuvem descrita acima. Para controlar a mensagem
				grátis de cada persona, o servidor guarda uma reserva temporária
				ligada ao identificador da conta, com o instante em que a
				mensagem foi reservada; ela sai quando a resposta termina e
				também quando a conta é apagada.
			</p>
		</section>

		<section class="secao" id="denuncias">
			<h3>Denúncias de resposta</h3>
			<p>
				Ao tocar em "Denunciar resposta" numa mensagem gerada pela
				inteligência artificial, a pergunta, a resposta, o motivo
				escolhido, o detalhe que você escrever, a versão do aplicativo e o
				identificador da sua conta vão para o desenvolvedor revisar. Seu
				e-mail e seu nome não entram no texto da denúncia, mas o
				identificador da conta permite ligá-la a você; ela não aparece
				para outros usuários e serve só para corrigir o conteúdo e o
				funcionamento do chat. Apagar a conta não apaga uma denúncia já
				enviada: ela fica guardada, com o identificador da conta que a
				enviou, até o desenvolvedor revisá-la; depois da revisão, ela é
				apagada.
			</p>
		</section>
	{/if}

	<section class="secao" id="voz">
		<h3>Leitura em voz alta</h3>
		<p>
			O áudio de cada capítulo, devocional e introdução é gravado com
			antecedência e servido pronto: nenhum texto é enviado a um serviço de
			voz na hora de tocar. Quem baixa uma categoria para ouvir sem
			internet (em Ajustes) guarda esses arquivos de áudio no próprio
			aparelho, e pode apagá-los a qualquer momento na mesma tela.
		</p>
	</section>

	<section class="secao" id="app-genuino">
		<h3>Verificação de app genuíno</h3>
		<p>
			O aplicativo usa o Firebase App Check para confirmar que os pedidos à
			nuvem vêm de uma instalação genuína do próprio aplicativo, e não de
			um script externo. Essa verificação não identifica pessoas, só a
			instalação. Na web, ela usa o reCAPTCHA v3 do Google, que analisa
			sinais do navegador e pode gravar um cookie próprio; esse uso segue a
			Política de Privacidade e os Termos de Serviço do Google.
		</p>
	</section>

	<section class="secao" id="erros">
		<h3>Relatórios de erro</h3>
		<p>
			Quando o aplicativo aberto no navegador, na versão publicada,
			encontra uma falha, ele pode enviar um relatório técnico para o
			Firebase: a mensagem do erro, a pilha, o arquivo e a linha, o caminho
			da página, a versão do aplicativo e a plataforma. Não vão o texto que
			você digitou, o histórico de conversa, o e-mail nem o identificador
			da conta; a URL é reduzida ao caminho, sem parâmetros. Os relatórios
			iguais são agrupados e usados só para encontrar e corrigir falhas.
			Não há registro de páginas visitadas, de tempo de uso nem de toques.
		</p>
	</section>

	<section class="secao" id="onde-e-quanto">
		<h3>Onde os dados ficam e por quanto tempo</h3>
		<p>
			Os dados da nuvem ficam no Firebase, serviço do Google que pode
			guardá-los em servidores fora do Brasil, sob os termos de proteção de
			dados que o Google oferece a quem usa o serviço (LGPD, art. 33). Os
			dados da conta ficam guardados enquanto a conta existir no
			aplicativo e saem quando você apaga a cópia da nuvem. Ninguém além de
			você tem acesso a eles, a não ser o progresso que você mesmo
			compartilha num plano. Os relatórios de erro e as denúncias ficam no
			mesmo projeto e são lidos só pelo mantenedor, para corrigir falhas e
			conteúdo. Cada relatório de erro é apagado automaticamente 90 dias
			depois da última vez que a falha aconteceu; a denúncia é apagada
			depois de revisada, e apagar a conta não a apaga antes disso.
		</p>
	</section>

	<section class="secao" id="apagar">
		<h3>Apagar seus dados</h3>
		{#if chat}
			<p>
				Quem tem conta pode apagá-la no perfil, aberto pelo avatar na
				Hoje: o botão apaga favoritos, anotações, progresso, planos e
				conversas da nuvem e do aparelho ou navegador, tira você dos
				planos compartilhados, apaga a reserva temporária das conversas e
				o registro de lembrete deste aparelho, quando ele está
				identificado aqui, e apaga a própria conta. As denúncias de
				resposta já enviadas são a exceção: elas ficam guardadas até
				serem revisadas e apagadas, como descrito em Denúncias de
				resposta.
			</p>
		{:else}
			<p>
				Quem tem conta pode apagá-la no perfil, aberto pelo avatar na
				Hoje: o botão apaga favoritos, anotações, progresso e planos da
				nuvem e do aparelho ou navegador, tira você dos planos
				compartilhados, apaga o registro de lembrete deste aparelho,
				quando ele está identificado aqui, e apaga a própria conta.
			</p>
		{/if}
		<p>
			As preferências do aparelho, como o tema, e os áudios baixados ficam
			até você limpar os dados do aplicativo ou do site pelo próprio
			sistema ou navegador.
		</p>
	</section>

	<section class="secao" id="direitos">
		<h3>Seus direitos</h3>
		<p>
			Pela LGPD (art. 18), você pode pedir a confirmação de que seus dados
			são tratados, o acesso a eles, a correção, a portabilidade, a
			eliminação, a informação sobre com quem são compartilhados e a
			revogação do consentimento. Boa parte disso você faz sozinho no
			aplicativo: exportar a cópia de segurança e apagar a cópia da nuvem.
			O resto, peça pelo contato abaixo. Você também pode reclamar à
			Autoridade Nacional de Proteção de Dados (ANPD).
		</p>
	</section>

	<section class="secao" id="menores">
		<h3>Menores de idade</h3>
		<p>
			O aplicativo não é dirigido a crianças. Menores de 18 anos devem
			usá-lo com o acompanhamento dos pais ou responsáveis, e o chat com
			inteligência artificial é só para maiores de 18 anos.
		</p>
	</section>

	<section class="secao" id="contato">
		<h3>Contato</h3>
		{#if emailDeContato}
			<p>
				O responsável pelos dados descritos aqui é Felipe Ambrozini, que
				mantém o aplicativo. Para dúvidas sobre esta política ou para pedir
				acesso, correção ou exclusão dos seus dados, escreva para
				<a href="mailto:{emailDeContato}">{emailDeContato}</a>.
			</p>
		{:else}
			<p>
				O responsável pelos dados descritos aqui é Felipe Ambrozini, que
				mantém o aplicativo. Dúvidas sobre esta política podem ser
				enviadas pelos canais listados em Sobre.
			</p>
		{/if}
	</section>
</article>

<style>
	/* SingleChildScrollView da Privacidade: respiro 20/16/20/40; os 80
	   a mais embaixo são a barra de abas fixa, que no Flutter fica fora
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

	/* "Nesta página": labelLarge (14/600) no secondary, 4 acima do índice. */
	.nesta-pagina {
		margin: 0 0 4px;
		font-size: 14px;
		font-weight: 600;
		line-height: 1.4;
		color: var(--metal-claro);
	}

	/* Índice: Wrap com vão de 4 de TabernaculoBotaoTerciario (TextButton,
	   labelLarge no primary), rolando até a seção como o _rolarAte. */
	.indice {
		display: flex;
		flex-wrap: wrap;
		gap: 4px;
	}

	.indice a {
		display: inline-flex;
		align-items: center;
		min-height: 48px;
		padding: 8px 12px;
		border-radius: 999px;
		font-size: 14px;
		font-weight: 600;
		line-height: 1.4;
		color: var(--metal);
		text-decoration: none;
		-webkit-tap-highlight-color: transparent;
	}

	.indice a:hover {
		background: rgb(from var(--metal) r g b / 0.05);
	}

	.indice a:active {
		background: rgb(from var(--metal) r g b / 0.12);
	}

	/* TabernaculoSecaoDeTexto: 32 acima, headlineSmall (Cinzel 19/600 no
	   primary), 10 até o corpo. A margem de rolagem livra a Barra fixa. */
	.secao {
		padding-top: 32px;
		scroll-margin-top: calc(56px + env(safe-area-inset-top));
	}

	.secao h3 {
		margin: 0 0 10px;
		font-size: 19px;
		font-weight: 600;
		line-height: 1.3;
	}

	.secao p {
		margin: 0;
	}

	/* O \n\n do texto único do Flutter vira parágrafo: o vão é a linha em
	   branco, uma linha do corpo (17 x 1.7). */
	.secao p + p {
		margin-top: calc(17px * 1.7);
	}

	.secao a {
		color: var(--metal-claro);
	}
</style>
