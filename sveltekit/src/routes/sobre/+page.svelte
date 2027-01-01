<script lang="ts">
	import Barra from '#lib/Barra.svelte';
	import Icone from '#lib/Icone.svelte';
	import Player from '#lib/Player.svelte';
	import { base } from '#lib/base.ts';
	import { lerRecursos, observarUsuario } from '#lib/conta.ts';
	import { instalacaoDisponivel, instalarComoApp, observarInstalacao } from '#lib/instalacao.ts';

	// TelaSobre do Flutter (lib/telas/sobre.dart), seção por seção, na
	// mesma ordem: Ajuda e Conta e privacidade abertas; Fontes do texto,
	// A voz de Spurgeon (aberta por padrão), Sobre mim e Onde me
	// encontrar expansíveis. No PWA a versão não aparece.

	// Recursos.conversasNoAr e Recursos.ouvirTextos: nascem ligados e o
	// painel config/recursos pode desligar (config_admin.dart).
	let conversasNoAr = $state(true);
	let ouvirTextos = $state(true);
	let logado = $state(false);

	$effect(() => {
		lerRecursos()
			.then((recursos) => {
				if (typeof recursos.conversasAtivas === 'boolean') {
					conversasNoAr = recursos.conversasAtivas;
				}
				if (typeof recursos.ouvirTextosAtivo === 'boolean') {
					ouvirTextos = recursos.ouvirTextosAtivo;
				}
			})
			.catch(() => {});
		let cancelar: (() => void) | undefined;
		observarUsuario((u) => (logado = Boolean(u))).then((fn) => (cancelar = fn));
		return () => cancelar?.();
	});

	// As linhas do cartão "Como usar" da Hoje (linhas_de_ajuda.dart): as
	// de Conversas e de Ouvir só entram com a função no ar.
	const linhasDeAjuda = $derived([
		'Na Bíblia, deslize o dedo para virar o capítulo; com mouse e teclado, use as setas.',
		'O Devocional tem Manhã, Noite e Promessas de Deus. Até as 18h ele abre na Manhã, e depois na Noite.',
		'Na Hoje, toque em "Ler tudo" para abrir o texto inteiro no Devocional.',
		...(conversasNoAr
			? [
					'Na aba Conversas, o chat com Spurgeon e com Felipe: pergunte sobre a Palavra, peça uma aplicação, desabafe.'
				]
			: []),
		...(ouvirTextos
			? [
					'Nas telas de leitura, toque em Ouvir, ao lado do retrato de Spurgeon, para escutar o texto na voz dele. Enquanto o áudio toca, a barra de cima ganha um botão de parar.'
				]
			: []),
		'Com conta, abra a leitura pelo dia do Plano: quando você chega ao fim dos capítulos, o dia fica marcado como lido. Num dia com devocional, toque em Marcar como lido.'
	]);

	let dialogoAjuda = $state<HTMLDialogElement | null>(null);

	// "Relatar um problema" (abrir_whatsapp.dart): o número vem do
	// ambiente do deploy, como o --dart-define WHATSAPP_NUMERO do
	// Flutter; vazio esconde o item. No PWA não há versão, então a
	// mensagem vai só com a plataforma.
	const numeroWhatsapp = import.meta.env.VITE_WHATSAPP_NUMERO as string | undefined;
	const linkDoWhatsapp = $derived.by(() => {
		if (!numeroWhatsapp) return null;
		const digitos = numeroWhatsapp.replace(/\D/g, '');
		if (!digitos) return null;
		const completo = digitos.length === 10 || digitos.length === 11 ? `55${digitos}` : digitos;
		const mensagem = 'Tabernáculo: relatar um problema\n\nWeb\n\nDescreva o que aconteceu:\n';
		return `https://wa.me/${completo}?text=${encodeURIComponent(mensagem)}`;
	});

	// "Instalar como app" (item_de_instalar.dart): só na web, fora do
	// app já instalado. O toque abre a escolha do ícone e depois a
	// janela do navegador ou os passos pelo menu, no diálogo do layout.
	let podeInstalar = $state(false);

	$effect(() => {
		podeInstalar = instalacaoDisponivel();
		return observarInstalacao(() => (podeInstalar = instalacaoDisponivel()));
	});
</script>

<svelte:head>
	<title>Sobre | Tabernáculo</title>
	<meta name="description" content="Sobre o Tabernáculo: Bíblia, devocionais de Spurgeon, plano de leitura e biblioteca." />
</svelte:head>

<Barra titulo="Sobre" voltar="/hoje" />
<article class="pagina texto">
	<h2 class="display">Tabernáculo</h2>
	<hr class="filete64" />

	<h3 class="secao">Ajuda</h3>
	<button class="item" type="button" onclick={() => dialogoAjuda?.showModal()}>
		<span class="item-icone"><Icone nome="circleQuestion" tamanho={24} /></span>
		<span class="item-texto">
			<span class="item-titulo">Como usar</span>
			<span class="item-sub">O cartão da primeira visita, de novo</span>
		</span>
	</button>
	{#if linkDoWhatsapp}
		<a class="item" href={linkDoWhatsapp} target="_blank" rel="noreferrer">
			<span class="item-icone"><Icone nome="whatsapp" tamanho={24} /></span>
			<span class="item-texto">
				<span class="item-titulo">Relatar um problema</span>
				<span class="item-sub">Abre o WhatsApp para descrever o problema</span>
			</span>
		</a>
	{/if}
	{#if podeInstalar}
		<button class="item" type="button" onclick={instalarComoApp}>
			<span class="item-icone"><Icone nome="mobileScreen" tamanho={24} /></span>
			<span class="item-texto">
				<span class="item-titulo">Instalar como app</span>
				<span class="item-sub">Abre em janela própria, com ícone como os outros apps, sem passar por loja.</span>
			</span>
		</button>
	{/if}

	<h3 class="secao secao-espacada">Conta e privacidade</h3>
	<p class="paragrafo">
		{#if conversasNoAr}
			Quem entra guarda na nuvem os favoritos, as anotações, os dias lidos, os planos, o
			progresso dos livros, o capítulo onde a Bíblia parou, os horários dos lembretes e o
			histórico das conversas do chat, para não perder nada ao trocar de aparelho ou se o
			navegador limpar o armazenamento. Sobem também o e-mail e o identificador da conta, nunca o
			texto da Bíblia ou do devocional que você lê; o tamanho da letra e o tema continuam só no
			aparelho. Sem conta, a leitura é livre e nada do que é seu sai daqui.
		{:else}
			Quem entra guarda na nuvem os favoritos, as anotações, os dias lidos, os planos, o
			progresso dos livros, o capítulo onde a Bíblia parou e os horários dos lembretes, para não
			perder nada ao trocar de aparelho ou se o navegador limpar o armazenamento. Sobem também o
			e-mail e o identificador da conta, nunca o texto da Bíblia ou do devocional que você lê; o
			tamanho da letra e o tema continuam só no aparelho. Sem conta, a leitura é livre e nada do
			que é seu sai daqui.
		{/if}
	</p>
	<nav class="itens" aria-label="Conta e privacidade">
		<a class="item" href="{base}/privacidade">
			<span class="item-icone"><Icone nome="shieldHalved" tamanho={24} /></span>
			<span class="item-texto">
				<span class="item-titulo">Política de privacidade completa</span>
			</span>
		</a>
		<a class="item" href="{base}/termos">
			<span class="item-icone"><Icone nome="fileLines" tamanho={24} /></span>
			<span class="item-texto">
				<span class="item-titulo">Termos de serviço</span>
			</span>
		</a>
		<a class="item" href="{base}/licencas">
			<span class="item-icone"><Icone nome="scaleBalanced" tamanho={24} /></span>
			<span class="item-texto">
				<span class="item-titulo">Licenças de código aberto</span>
				<span class="item-sub">Fontes, ícones e bibliotecas do app</span>
			</span>
		</a>
	</nav>
	{#if logado}
		<p class="conta-no-perfil">A conta fica no perfil, aberto pelo seu avatar na Hoje</p>
	{/if}

	<details class="expansivel expansivel-primeira">
		<summary>
			<span class="expansivel-icone"><Icone nome="bookBible" tamanho={24} /></span>
			<span class="expansivel-titulo">Fontes do texto</span>
			<span class="expansivel-seta"><Icone nome="chevronDown" tamanho={24} /></span>
		</summary>
		<p class="paragrafo">
			A Bíblia daqui é uma tradução nova da King James 1611, feita a partir do inglês. O app traz
			também traduções próprias de dois devocionais de Charles H. Spurgeon: Morning and Evening e
			Faith's Checkbook. Os originais estão em domínio público.
		</p>
		<p class="paragrafo">
			A Bíblia de Estudo Charles Haddon Spurgeon é uma obra imaginada: a Bíblia de Estudo que ele
			poderia ter preparado no fim do ministério. As introduções aos livros e os comentários dos
			versículos foram escritos com inteligência artificial a partir da obra pública de Spurgeon,
			na voz dele, e não são textos que ele escreveu. Só as frases dele com fonte comprovada
			aparecem como citação, com a obra de origem.
		</p>
		<p class="paragrafo paragrafo-ultimo">
			As palavras de Deus em vermelho seguem os dados de falas e falantes do MACULA Quotation and
			Speaker Data, © 2023 Clear Bible, Inc. (CC BY 4.0), com dados da SIL e da Faith Comes By
			Hearing, adaptados ao texto em português.
		</p>
	</details>

	<details class="expansivel" open>
		<summary>
			<span class="expansivel-icone"><Icone nome="volumeHigh" tamanho={24} /></span>
			<span class="expansivel-titulo">A voz de Spurgeon</span>
			<span class="expansivel-seta"><Icone nome="chevronDown" tamanho={24} /></span>
		</summary>
		<p class="paragrafo">
			Nas telas de leitura, toque em Ouvir, ao lado do retrato de Spurgeon, para escutar o texto.
			O áudio vem gravado de antemão, numa voz inspirada na de Spurgeon, e soa mais natural que
			uma voz sintetizada na hora. Para ouvir sem internet, baixe a Bíblia, as introduções e os
			devocionais nos Ajustes, e cada livro da Biblioteca na página dele. A demonstração abaixo
			toca o Salmo 23.
		</p>
		<p class="amostra-rotulo">Ouça uma amostra:</p>
		<div class="amostra">
			<Player caminho="biblia/salmos/23.mp3" titulo="Salmos 23" />
		</div>
	</details>

	<details class="expansivel">
		<summary>
			<span class="expansivel-icone"><Icone nome="user" tamanho={24} /></span>
			<span class="expansivel-titulo">Sobre mim</span>
			<span class="expansivel-seta"><Icone nome="chevronDown" tamanho={24} /></span>
		</summary>
		<div class="autor">
			<span class="retrato-autor" aria-hidden="true">
				F
				<img
					src="{base}/capas/felipe.webp"
					alt=""
					onerror={(evento) => ((evento.currentTarget as HTMLImageElement).style.display = 'none')}
				/>
			</span>
			<span class="autor-texto">
				<span class="autor-nome">Felipe Ambrozini</span>
				<span class="autor-papel">Criador do app</span>
			</span>
		</div>
		<p class="paragrafo paragrafo-ultimo">
			Sou cristão, criador de conteúdo e desenvolvedor. Fiz este app para ler a Bíblia e os
			devocionais de Spurgeon todo dia, e depois abri para quem quiser usar também.
		</p>
	</details>

	<details class="expansivel">
		<summary>
			<span class="expansivel-icone"><Icone nome="shareNodes" tamanho={24} /></span>
			<span class="expansivel-titulo">Onde me encontrar</span>
			<span class="expansivel-seta"><Icone nome="chevronDown" tamanho={24} /></span>
		</summary>
		<nav aria-label="Onde me encontrar">
			<a
				class="item"
				href="https://www.youtube.com/@felipe_ambrozini"
				target="_blank"
				rel="noreferrer"
				aria-label="YouTube (abre fora do app)"
			>
				<span class="item-logo">
					<img
						src="{base}/capas/youtube.webp"
						alt=""
						onerror={(evento) => ((evento.currentTarget as HTMLImageElement).style.display = 'none')}
					/>
				</span>
				<span class="item-texto"><span class="item-titulo">YouTube</span></span>
			</a>
			<a
				class="item"
				href="https://www.instagram.com/felipe_ambrozini/"
				target="_blank"
				rel="noreferrer"
				aria-label="Instagram (abre fora do app)"
			>
				<span class="item-logo">
					<img
						src="{base}/capas/instagram.webp"
						alt=""
						onerror={(evento) => ((evento.currentTarget as HTMLImageElement).style.display = 'none')}
					/>
				</span>
				<span class="item-texto"><span class="item-titulo">Instagram</span></span>
			</a>
		</nav>
	</details>
</article>

<dialog class="dialogo" bind:this={dialogoAjuda} aria-labelledby="como-usar-titulo">
	<h3 id="como-usar-titulo" class="dialogo-titulo">Como usar</h3>
	<hr class="filete64 dialogo-filete" />
	{#each linhasDeAjuda as linha (linha)}
		<p class="dialogo-linha">{linha}</p>
	{/each}
	<div class="dialogo-acoes">
		<button class="botao-quieto" type="button" onclick={() => dialogoAjuda?.close()}>Entendi</button>
	</div>
</dialog>


<style>
	/* ListView da TelaSobre: respiro 20/16/20/40; os 80 a mais embaixo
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

	/* TabernaculoFilete de 64: 2px, gradiente primary para outline. */
	.filete64 {
		width: 64px;
		height: 2px;
		border: 0;
		border-radius: 1px;
		background: linear-gradient(90deg, var(--metal), var(--traco));
		margin: 8px 0 24px;
	}

	/* headlineSmall: Cinzel 19/600; 10 até o conteúdo da seção. */
	.secao {
		font-size: 19px;
		margin-bottom: 10px;
	}

	/* 32 entre Ajuda e Conta e privacidade, e até as expansíveis. */
	.secao-espacada {
		margin-top: 32px;
	}

	/* bodyLarge com height 1.7, como os parágrafos da tela; 16 depois. */
	.paragrafo {
		margin: 0 0 16px;
		font-size: 17px;
		line-height: 1.7;
	}

	.paragrafo-ultimo {
		margin-bottom: 16px;
	}

	/* ListTile sem contentPadding: ícone de 24 no primary, vão de 16,
	   título 16/600, subtítulo bodyMedium na cor de apoio, altura
	   mínima de 56. */
	.item {
		display: flex;
		align-items: center;
		gap: 16px;
		width: 100%;
		min-height: 56px;
		/* Respiro entre itens (sp8 da escala, Felipe 01/01/2027):
		   Como usar, Relatar um problema e Instalar como app
		   estavam grudados. */
		padding: 8px 0;
		border: 0;
		background: transparent;
		color: var(--texto);
		font: inherit;
		text-align: left;
		text-decoration: none;
		cursor: pointer;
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

	/* Logo oficial do canal, 26x26 (link_de_canal.dart). */
	.item-logo {
		display: grid;
		place-items: center;
		width: 26px;
		height: 26px;
		flex: none;
	}

	.item-logo img {
		width: 26px;
		height: 26px;
		object-fit: contain;
	}

	.item-texto {
		display: grid;
	}

	.item-titulo {
		display: block;
		font-size: 16px;
		font-weight: 600;
		line-height: 1.35;
	}

	.item-sub {
		display: block;
		font-size: 15px;
		line-height: 1.45;
		color: var(--texto-suave);
	}

	/* bodyMedium na cor de apoio, 8 acima. */
	.conta-no-perfil {
		margin: 8px 0 0;
		font-size: 15px;
		line-height: 1.45;
		color: var(--texto-suave);
	}

	/* TabernaculoSecaoExpansivel: ExpansionTile sem respiro lateral,
	   ícone de 24 numa caixa de 28, título headlineSmall e chevron no
	   primary que gira meia volta ao abrir. */
	.expansivel-primeira {
		margin-top: 32px;
	}

	.expansivel summary {
		display: flex;
		align-items: center;
		gap: 16px;
		min-height: 56px;
		cursor: pointer;
		list-style: none;
		-webkit-tap-highlight-color: transparent;
	}

	.expansivel summary::-webkit-details-marker {
		display: none;
	}

	.expansivel summary:hover {
		background: rgb(from var(--metal) r g b / 0.05);
	}

	.expansivel-icone {
		display: grid;
		place-items: center;
		width: 28px;
		flex: none;
		color: var(--metal);
	}

	.expansivel-titulo {
		flex: 1;
		font-family: 'Cinzel', serif;
		font-size: 19px;
		font-weight: 600;
		line-height: 1.25;
		color: var(--metal);
	}

	.expansivel-seta {
		display: grid;
		place-items: center;
		color: var(--metal);
		transition: transform 220ms cubic-bezier(0.33, 1, 0.68, 1);
	}

	.expansivel[open] .expansivel-seta {
		transform: rotate(180deg);
	}

	@media (prefers-reduced-motion: reduce) {
		.expansivel-seta {
			transition: none;
		}
	}

	/* labelLarge na cor de apoio; 10 até a pílula, 16 depois dela. */
	.amostra-rotulo {
		margin: 0 0 10px;
		font-size: 14px;
		font-weight: 600;
		color: var(--texto-suave);
	}

	.amostra {
		margin-bottom: 16px;
	}

	/* Sobre mim: retrato de 72 com anel de 1.5 e folga de 4
	   (retrato_de_persona.dart), vão de 14 até nome e papel; 12 até o
	   parágrafo. */
	.autor {
		display: flex;
		align-items: center;
		gap: 14px;
		margin-bottom: 12px;
	}

	.retrato-autor {
		position: relative;
		display: grid;
		place-items: center;
		width: 72px;
		height: 72px;
		flex: none;
		margin: 5.5px;
		border-radius: 50%;
		background: var(--superficie-alta);
		box-shadow: 0 0 0 4px var(--fundo), 0 0 0 5.5px var(--metal);
		font-family: 'Cinzel', serif;
		font-size: 30px;
		font-weight: 600;
		color: var(--metal);
	}

	.retrato-autor img {
		position: absolute;
		inset: 0;
		width: 100%;
		height: 100%;
		border-radius: 50%;
		object-fit: cover;
		object-position: top center;
	}

	.autor-texto {
		display: grid;
	}

	/* titleMedium 16/600; labelMedium 12 na cor de apoio, 2 entre eles. */
	.autor-nome {
		font-size: 16px;
		font-weight: 600;
		line-height: 1.35;
	}

	.autor-papel {
		margin-top: 2px;
		font-size: 12px;
		color: var(--texto-suave);
	}

	/* AlertDialog: título headlineSmall, filete de 64, linhas
	   bodyMedium com height 1.5 e vão de 8, Entendi à direita. */
	.dialogo {
		width: min(calc(100% - 48px), 560px);
		max-height: calc(100dvh - 48px);
		overflow-y: auto;
		padding: 24px;
		border: 1px solid var(--borda);
		border-radius: 14px;
		background: var(--superficie);
		color: var(--texto);
	}

	.dialogo::backdrop {
		background: rgb(0 0 0 / 0.55);
	}

	.dialogo-titulo {
		font-size: 19px;
	}

	.dialogo-filete {
		margin: 12px 0;
	}

	.dialogo-linha {
		margin: 0 0 8px;
		font-size: 15px;
		line-height: 1.5;
	}

	.dialogo-acoes {
		display: flex;
		justify-content: flex-end;
		margin-top: 16px;
	}
</style>
