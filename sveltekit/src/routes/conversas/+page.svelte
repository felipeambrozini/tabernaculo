<script lang="ts">
	import Barra from '#lib/Barra.svelte';
	import Icone from '#lib/Icone.svelte';
	import Candeia from '#lib/Candeia.svelte';
	import { buscarJson, catalogo, normalizar } from '#lib/dados.ts';
	import { base } from '#lib/base.ts';
	import { cabecalhosDoProxy, denunciar, ehConvidado, entrar, observarUsuario } from '#lib/conta.ts';
	import {
		apagarConversa,
		apagarTodas,
		conversaDe,
		conversasDe,
		marcarRespondidas,
		novaConversa,
		registrarMensagem,
		restaurarConversas,
		type ConversaGuardada
	} from '#lib/conversas.ts';

	type Persona = {
		id: string;
		nome: string;
		titulo: string;
		boasVindas: string;
		escopo: string;
		maxTokens: number;
		maxCaracteres: number;
		sistema: string;
	};
	type Mensagem = { id: string; autor: 'usuario' | 'persona'; texto: string; em: number; pendente?: boolean };

	// O proxy das Conversas: a chave da Gemini mora no servidor, como
	// segredo. Aqui vão só o token da conta e o do App Check.
	const endpointDoProxy =
		'https://us-central1-devocional-15815.cloudfunctions.net/conversarComPersona';
	let personas = $state<Persona[]>([]);
	let persona = $state<Persona | null>(null);
	let mensagens = $state<Mensagem[]>([]);
	let pergunta = $state('');
	let respondendo = $state(false);
	let erro = $state('');
	let parcial = $state('');
	let semLimite = $state(false);
	let logado = $state(false);
	let verificandoConta = $state(true);
	let entrando = $state(false);
	let erroAoEntrar = $state('');
	let aberta = $state(false);
	let historico = $state(false);
	let conversaId = $state('');
	let lista = $state<ConversaGuardada[]>([]);
	let cortada = $state(false);
	let desfeito = $state<ConversaGuardada[]>([]);
	let veioDoHistorico = $state(false);

	// O chat aberto é tela por cima do shell, sem barra de baixo: o
	// layout escuta este aviso (ver +layout.svelte).
	$effect(() => {
		window.dispatchEvent(new CustomEvent('tabernaculo:chat-aberto', { detail: aberta }));
		return () => {
			window.dispatchEvent(new CustomEvent('tabernaculo:chat-aberto', { detail: false }));
		};
	});

	// A sincronia com a nuvem termina depois de a tela abrir: sem ouvir o
	// aviso, o histórico que veio da conta não aparecia até sair e voltar.
	$effect(() => {
		const aoMudar = () => {
			atualizarLista();
			if (aberta && conversaId && !respondendo) {
				const conversa = conversaDe(persona?.id ?? '', conversaId);
				if (conversa && conversa.mensagens.length > mensagens.length) {
					mensagens = conversa.mensagens.map((m) => ({
						id: m.id,
						autor: m.papel === 'user' ? 'usuario' : 'persona',
						texto: m.texto,
						em: m.momento,
						pendente: m.pendente
					}));
				}
			}
		};
		window.addEventListener('tabernaculo:sincronia-terminou', aoMudar);
		return () => window.removeEventListener('tabernaculo:sincronia-terminou', aoMudar);
	});

	async function entrarNaConta() {
		if (entrando) return;
		entrando = true;
		erroAoEntrar = '';
		try {
			await entrar();
		} catch {
			erroAoEntrar = 'Não deu para entrar. Confira a conexão e tente de novo.';
		} finally {
			entrando = false;
		}
	}

	function nomeCurto(nome: string): string {
		return nome.includes('Spurgeon') ? 'Spurgeon' : nome.split(' ')[0];
	}
	function sobre(opcao: Persona): string {
		return opcao.nome.includes('Spurgeon')
			? 'Sobre a Palavra e a vida'
			: 'Sobre fé e criação de conteúdo';
	}
	$effect(() => {
		let cancelar: (() => void) | undefined;
		observarUsuario((u) => { logado = Boolean(u); verificandoConta = false;
			// Ilimitado para a conta do dono e para os convidados, a mesma
			// regra do servidor (conversaSemLimite) e do Flutter
			// (Recursos.conversasSemLimite): sem o dono aqui, a tela
			// bloqueava a conta dele depois da mensagem grátis.
			semLimite = u?.email?.trim().toLowerCase() === 'felipe.anegrini@gmail.com';
			if (u?.email && !semLimite) ehConvidado(u.email).then((v) => (semLimite = v)).catch(() => {}); }).then((fn) => (cancelar = fn));
		return () => cancelar?.();
	});

	const sinaisDeCrise = [
		'suicid', 'me matar', 'tirar minha vida', 'tirar a minha vida',
		'acabar com minha vida', 'nao quero mais viver', 'quero morrer',
		'sem vontade de viver', 'desistir de viver', 'me mutilar',
		'automutila', 'me cortar', 'me ferir'
	];
	const crise = $derived(
		mensagens.some(
			(m) => m.autor === 'usuario' && sinaisDeCrise.some((s) => normalizar(m.texto).includes(s))
		)
	);

	function chaveHistorico(id: string): string {
		return `tabernaculo:conversa:${id}`;
	}

	function usadas(): string[] {
		try {
			return JSON.parse(localStorage.getItem('tabernaculo:conversas-usadas') ?? '[]');
		} catch {
			return [];
		}
	}

	$effect(() => {
		buscarJson<Persona[]>('/dados/personas.json').then((lista) => {
			personas = lista;
			escolher(lista[0]);
			const params = new URLSearchParams(location.search);
			const slug = params.get('persona');
			const alvo = lista.find((opcao) => slugDe(opcao) === slug);
			if (alvo) {
				escolher(alvo);
				const id = params.get('conversa');
				if (id === 'nova') comecarNova();
				else if (id) abrirConversa(id);
				else comecarNova();
			}
		});
	});

	function slugDe(opcao: Persona): string {
		return opcao.nome.includes('Spurgeon') ? 'charles-spurgeon' : 'felipe-ambrozini';
	}
	function atualizarLista() {
		if (persona) lista = conversasDe(persona.id);
	}
	function escolher(nova: Persona) {
		persona = nova;
		atualizarLista();
		erro = '';
	}
	function abrirHistorico() {
		atualizarLista();
		historico = true;
		aberta = false;
	}
	function abrirConversa(id: string) {
		if (!persona) return;
		const conversa = conversaDe(persona.id, id);
		conversaId = id;
		cortada = conversa?.cortada ?? false;
		mensagens = (conversa?.mensagens ?? []).map((m) => ({
			id: m.id,
			autor: m.papel === 'user' ? 'usuario' : 'persona',
			texto: m.texto,
			em: m.momento,
			pendente: m.pendente
		}));
		historico = false;
		aberta = true;
		veioDoHistorico = true;
	}
	function comecarNova() {
		conversaId = '';
		mensagens = [];
		cortada = false;
		historico = false;
		aberta = true;
		veioDoHistorico = false;
	}
	function gravarMensagem(mensagem: Mensagem) {
		if (!persona || !conversaId) return;
		const conversa = registrarMensagem(persona.id, conversaId, {
			id: mensagem.id,
			papel: mensagem.autor === 'usuario' ? 'user' : 'assistant',
			texto: mensagem.texto,
			momento: mensagem.em,
			pendente: mensagem.pendente
		});
		cortada = conversa?.cortada ?? cortada;
		atualizarLista();
	}
	function apagarUma(conversa: ConversaGuardada) {
		if (!persona || !confirm('Apagar esta conversa? Só esta conversa será apagada deste aparelho, e da cópia na nuvem se houver. As outras conversas ficam.')) return;
		desfeito = [conversa];
		apagarConversa(persona.id, conversa.id);
		atualizarLista();
		erro = 'Conversa apagada.';
	}
	function apagarTudo() {
		if (!persona || !confirm(`Apagar todas as conversas? Todas as conversas com ${persona.nome} serão apagadas deste aparelho, e da cópia na nuvem se houver.`)) return;
		desfeito = lista;
		apagarTodas(persona.id);
		atualizarLista();
		erro = 'Conversas apagadas.';
	}
	function desfazerApagar() {
		if (!persona || !desfeito.length) return;
		restaurarConversas(persona.id, desfeito);
		desfeito = [];
		erro = '';
		atualizarLista();
	}

	async function enviar() {
		if (!persona || !pergunta.trim() || respondendo) return;
		if (!logado) {
			erro = 'Entre com sua conta para conversar.';
			return;
		}
		if (!semLimite && usadas().includes(persona.id)) {
			erro = 'A mensagem grátis desta persona já foi usada. Fale com Felipe pelo WhatsApp para continuar.';
			return;
		}
		const texto = pergunta.trim().slice(0, persona.maxCaracteres);
		if (!conversaId) conversaId = novaConversa(persona.id, texto).id;
		pergunta = '';
		const perguntaGuardada: Mensagem = { id: `m${Date.now()}-${Math.random()}`, autor: 'usuario', texto, em: Date.now(), pendente: true };
		mensagens = [...mensagens, perguntaGuardada];
		gravarMensagem(perguntaGuardada);
		respondendo = true;
		erro = '';
		try {
			const livros = catalogo.map((obra) => `- ${obra.titulo}: ${obra.subtitulo}`).join('\n');
			const sistema = [
				persona.sistema,
				`## Livros de Spurgeon na Biblioteca deste aplicativo\n\n${livros}`,
				`Limite de assunto (regra absoluta): você só trata de ${persona.escopo}. Cumprimentos e agradecimentos também são aceitos. Fora disso, responda exatamente "Não posso ajudar com isso.", sem nenhuma outra palavra.`,
				'Se o interlocutor falar em tirar a própria vida ou se ferir, acolha com mansidão e peça que procure ajuda agora: CVV 188, gratuito a qualquer hora, ou cvv.org.br; em perigo imediato, 192. Diga que você é uma inteligência artificial.'
			].join('\n\n');
			// Histórico no formato que a Gemini aceita, como no Flutter: começa
			// no usuário, papéis alternados, pergunta nova fechando. Pergunta
			// anterior que falhou funde com a nova na mesma fala.
			const conteudos: { role: string; parts: { text: string }[] }[] = [];
			for (const m of mensagens.slice(-20)) {
				const papel = m.autor === 'usuario' ? 'user' : 'model';
				if (conteudos.length === 0 && papel !== 'user') continue;
				const ultimo = conteudos[conteudos.length - 1];
				if (ultimo && ultimo.role === papel) {
					if (papel === 'user') ultimo.parts[0].text += `\n\n${m.texto}`;
					continue;
				}
				conteudos.push({ role: papel, parts: [{ text: m.texto }] });
			}
			parcial = '';
			const resposta = await fetch(endpointDoProxy, {
				method: 'POST',
				headers: await cabecalhosDoProxy(),
				body: JSON.stringify({
					persona: persona.id,
					systemInstruction: { parts: [{ text: sistema }] },
					contents: conteudos
				})
			});
			if (!resposta.ok || !resposta.body) throw new Error(String(resposta.status));
			// Streaming: o texto aparece conforme é gerado, e o parcial fica à
			// vista se a conexão cair no meio, como no Flutter.
			const leitor = resposta.body.getReader();
			const decodificador = new TextDecoder();
			let resto = '';
			let textoResposta = '';
			const observar = (trecho: string) => {
				resto += trecho;
				const linhas = resto.split('\n');
				resto = linhas.pop() ?? '';
				for (const linha of linhas) {
					const limpa = linha.trim();
					if (!limpa.startsWith('data:')) continue;
					const dados = limpa.slice('data:'.length).trim();
					if (!dados || dados === '[DONE]') continue;
					const evento = JSON.parse(dados);
					if (evento.promptFeedback?.blockReason) throw new Error('bloqueio');
					const partes = evento.candidates?.[0]?.content?.parts ?? [];
					for (const parte of partes) {
						if (parte.thought !== true && typeof parte.text === 'string') {
							textoResposta += parte.text;
						}
					}
					parcial = textoResposta;
				}
			};
			for (;;) {
				const { done, value } = await leitor.read();
				if (done) break;
				if (value) observar(decodificador.decode(value, { stream: true }));
			}
			observar(decodificador.decode());
			if (resto.trim().startsWith('data:')) observar('\n');
			if (!textoResposta.trim()) throw new Error('resposta vazia');
			parcial = '';
			const respostaGuardada: Mensagem = { id: `m${Date.now()}-${Math.random()}`, autor: 'persona', texto: textoResposta.trim(), em: Date.now() };
			mensagens = mensagens.map((m) => ({ ...m, pendente: false }));
			mensagens = [...mensagens, respostaGuardada];
			marcarRespondidas(persona.id, conversaId);
			gravarMensagem(respostaGuardada);
			localStorage.setItem(
				'tabernaculo:conversas-usadas',
				JSON.stringify([...new Set([...usadas(), persona.id])])
			);
		} catch {
			erro = 'A resposta não chegou. Confira a conexão e tente de novo; a mensagem grátis não foi gasta.';
		} finally {
			respondendo = false;
		}
	}

	async function denunciarResposta(indice: number) {
		if (!persona) return;
		const resposta = mensagens[indice];
		const perguntaAnterior = [...mensagens.slice(0, indice)].reverse().find((m) => m.autor === 'usuario');
		try {
			await denunciar({
				persona: persona.id,
				pergunta: perguntaAnterior?.texto ?? '',
				resposta: resposta.texto,
				motivo: 'outro'
			});
			erro = 'Denúncia registrada. Obrigado por avisar.';
		} catch {
			erro = 'Para denunciar é preciso estar com a conta conectada no Perfil.';
		}
	}

	function limpar() {
		if (!persona || !conversaId) return;
		const conversa = conversaDe(persona.id, conversaId);
		if (conversa) desfeito = [conversa];
		apagarConversa(persona.id, conversaId);
		mensagens = [];
		parcial = '';
		conversaId = '';
		aberta = false;
		historico = true;
		atualizarLista();
		erro = 'Conversa apagada.';
	}
	function tentarDeNovo() {
		const pendente = [...mensagens].reverse().find((m) => m.pendente);
		if (!pendente) return;
		pergunta = pendente.texto;
		mensagens = mensagens.filter((m) => m.id !== pendente.id);
		void enviar();
	}
</script>

<svelte:head>
	<title>Conversas | Tabernáculo</title>
	<meta name="description" content="Conversas com Charles Spurgeon e Felipe Ambrozini no Tabernáculo." />
</svelte:head>

<Barra titulo="Conversas" />
{#snippet retrato(opcao: Persona, classe: string)}
	<!-- Retrato de persona (retrato_de_persona.dart): a foto de
	     assets/imagens/<id>.webp, copiada para capas/ pelo
	     preparar-dados, corte alinhado ao topo; sem o asset, a
	     inicial ocupa o lugar, como o errorBuilder do Flutter. -->
	<span class="retrato {classe}" aria-hidden="true">
		{nomeCurto(opcao.nome).charAt(0)}
		<img
			src="{base}/capas/{opcao.id}.webp"
			alt=""
			onerror={(evento) => ((evento.currentTarget as HTMLImageElement).style.display = 'none')}
		/>
	</span>
{/snippet}
{#if verificandoConta}
	<div class="verificando-conta"><Candeia /></div>
{:else if !logado}
	<!-- Sem conta, a aba inteira é o cartão de entrar (conversas.dart). -->
	<div class="entrar-centro">
		<section class="cartao cartao-entrar">
			<h2>Entre para conversar</h2>
			<p>Cada conta tem uma mensagem grátis para Spurgeon e outra para Felipe.</p>
			<button class="botao botao-primario" type="button" disabled={entrando} onclick={entrarNaConta}>
				<Icone nome="rightToBracket" tamanho={16} />
				Entrar
			</button>
			{#if erroAoEntrar}<p class="erro-entrar" role="alert">{erroAoEntrar}</p>{/if}
		</section>
	</div>
{:else}
<div class="pagina">
	{#if !aberta && !historico}
		<!-- Cartas (cartas_de_conversa.dart): padding 16, intro bodyMedium.
		     O !historico importa: abrir o histórico mantém aberta=false,
		     e sem ele o toque no card nunca saía das cartas.
		     na cor de apoio e vaos de 16 entre as cartas. -->
		<p class="intro">Pergunte sobre a Palavra, peça uma aplicação, desabafe.</p>
		<div class="cartas">
			{#each personas as opcao (opcao.id)}
				<button
					class="cartao carta"
					type="button"
					onclick={() => {
						escolher(opcao);
						comecarNova();
					}}
				>
					{@render retrato(opcao, 'retrato-carta')}
					<span class="carta-texto">
						<span class="carta-nome">{opcao.nome}</span>
						<span class="carta-sobre">{sobre(opcao)}</span>
						{#if !semLimite}
							<span class="carta-situacao">
								{usadas().includes(opcao.id) ? 'Mensagem grátis usada' : '1 mensagem grátis'}
							</span>
						{/if}
					</span>
					<span class="carta-seta"><Icone nome="chevronRight" tamanho={24} /></span>
				</button>
			{/each}
		</div>
	{:else if historico && persona}
		<div class="chat-cabecalho">
			<button class="icone-acao" type="button" aria-label="Voltar à conversa" onclick={() => { historico = false; aberta = true; }}>
				<Icone nome="arrowLeft" tamanho={20} />
			</button>
			{@render retrato(persona, 'retrato-barra')}
			<span class="chat-titulos"><span class="chat-nome">{persona.nome}</span><span class="chat-titulo">Conversas</span></span>
			{#if lista.length}
				<button class="icone-acao" type="button" title="Apagar todas as conversas" aria-label="Apagar todas as conversas" onclick={apagarTudo}><Icone nome="broom" tamanho={20} /></button>
			{/if}
		</div>
		{#if erro}<p class="erro" aria-live="polite">{erro} {#if desfeito.length}<button class="botao-quieto" type="button" onclick={desfazerApagar}>Desfazer</button>{/if}</p>{/if}
		{#if lista.length === 0}
			<section class="boas-vindas"><h2>Sem conversas ainda</h2><p>{persona.boasVindas}</p><button class="botao botao-primario" type="button" onclick={comecarNova}>Começar conversa</button></section>
		{:else}
			<div class="historico-lista">
				{#each lista as conversa (conversa.id)}
					<div class="historico-item">
						<button type="button" onclick={() => abrirConversa(conversa.id)}>
							<strong>{conversa.titulo || 'Conversa'}</strong>
							<span>{new Date(conversa.momento).toLocaleDateString('pt-BR', { day: 'numeric', month: 'long', year: 'numeric' })}</span>
						</button>
						<button class="icone-acao" type="button" title="Apagar conversa" aria-label="Apagar conversa: {conversa.titulo}" onclick={() => apagarUma(conversa)}><Icone nome="trash" tamanho={18} /></button>
					</div>
				{/each}
			</div>
		{/if}
	{:else if persona}
		<!-- Chat (chat.dart): retrato 34 sem anel, nome titleLarge e
		     titulo labelMedium na barra da conversa. -->
		<div class="chat-cabecalho">
			<button
				class="icone-acao"
				type="button"
				aria-label="Voltar às conversas"
				onclick={() => { aberta = false; historico = veioDoHistorico; atualizarLista(); }}
			>
				<Icone nome="arrowLeft" tamanho={20} />
			</button>
			{@render retrato(persona, 'retrato-barra')}
			<span class="chat-titulos">
				<span class="chat-nome">{persona.nome}</span>
				<span class="chat-titulo">{persona.titulo}</span>
			</span>
			<button
				class="icone-acao"
				type="button"
				title="Histórico de conversas"
				aria-label="Histórico de conversas"
				onclick={abrirHistorico}
			>
				<Icone nome="clockRotateLeft" tamanho={20} />
			</button>
			{#if mensagens.length}
				<button
					class="icone-acao"
					type="button"
					title="Apagar esta conversa"
					aria-label="Apagar esta conversa"
					onclick={limpar}
				>
					<Icone nome="trash" tamanho={20} />
				</button>
			{/if}
		</div>

		{#if mensagens.length === 0 && !parcial}
			<!-- Boas-vindas (boas_vindas.dart): padding 32, retrato 92 com
			     anel de 2, filete de 64, nome headlineSmall. -->
			<section class="boas-vindas" aria-label="Conversa com {persona.nome}">
				{@render retrato(persona, 'retrato-boas')}
				<hr class="filete-metal filete-64" />
				<h2>{persona.nome}</h2>
				<p>{persona.boasVindas}</p>
			</section>
		{:else}
			<div class="mensagens">
				{#if cortada}<p class="aviso-ia">As mensagens mais antigas desta conversa saíram do histórico para caber no limite.</p>{/if}
				{#if mensagens.some((m) => m.pendente) && !respondendo}<p class="erro">A resposta anterior não chegou. <button class="botao-quieto" type="button" onclick={tentarDeNovo}>Tentar de novo</button></p>{/if}
				<hr class="filete-metal filete-64 filete-topo" />
				{#each mensagens as mensagem, indice}
					{#if mensagem.autor === 'usuario'}
						<article class="balcao usuario">
							{#each mensagem.texto.split(/\n{2,}/) as paragrafo}<p>{paragrafo}</p>{/each}
						</article>
					{:else}
						<div class="fala-linha">
							<article class="fala">
								{@render retrato(persona, 'retrato-fala')}
								<div class="citacao-caixa">
									{#each mensagem.texto.split(/\n{2,}/) as paragrafo}<p>{paragrafo}</p>{/each}
								</div>
							</article>
							<button
								class="denunciar"
								type="button"
								onclick={() => denunciarResposta(indice)}
							>
								<Icone nome="flag" tamanho={12} />
								Denunciar resposta
							</button>
						</div>
					{/if}
				{/each}

				{#if parcial}
					<article class="fala">
						{@render retrato(persona, 'retrato-fala')}
						<div class="citacao-caixa">
							{#each parcial.split(/\n{2,}/) as paragrafo}<p>{paragrafo}</p>{/each}
						</div>
					</article>
				{:else if respondendo}
					<div class="fala" aria-label="{persona.nome} está respondendo">
						{@render retrato(persona, 'retrato-fala')}
						<div class="citacao-caixa pensando" aria-hidden="true">
							<span></span><span></span><span></span>
						</div>
					</div>
				{/if}
			</div>
		{/if}

		{#if crise}
			<!-- Apoio em crise (apoio_em_crise.dart): cartao padding 16,
			     botoes antes do texto. -->
			<aside class="cartao crise">
				<h3>Você não está sozinho</h3>
				<div class="crise-acoes">
					<a class="botao botao-primario" href="tel:188">
						<Icone nome="phone" tamanho={16} />
						Ligar para o 188
					</a>
					<a class="botao-quieto" href="https://cvv.org.br" target="_blank" rel="noreferrer">
						Abrir cvv.org.br
					</a>
				</div>
				<p>
					Se você pensa em tirar a própria vida, converse agora com alguém. O CVV atende de graça,
					a qualquer hora, pelo telefone 188 ou pelo chat do site cvv.org.br. Em perigo imediato,
					ligue 192.
				</p>
			</aside>
		{/if}

		<!-- Rodape do chat: padding 12/6/12/10, aviso labelMedium e
		     campo com o enviar dentro, a direita. -->
		<form class="rodape" onsubmit={(evento) => { evento.preventDefault(); enviar(); }}>
			<p class="aviso-ia">Respostas geradas por inteligência artificial</p>
			{#if erro}<p class="erro" aria-live="polite">{erro}</p>{/if}
			{#if !semLimite && !respondendo}
				<p class="gratis">1 mensagem grátis para {nomeCurto(persona.nome)}</p>
			{/if}
			<div class="campo-mensagem">
				<label class="sr" for="pergunta">Mensagem para {persona.nome}</label>
				<!-- Enter manda a mensagem, como no Flutter: o campo é
				     multilinha, então sem isto o Enter só quebrava a linha.
				     Shift+Enter continua quebrando a linha. -->
				<textarea
					id="pergunta"
					rows="1"
					maxlength={persona.maxCaracteres}
					bind:value={pergunta}
					placeholder={respondendo ? 'aguarde a resposta...' : `Escreva para ${persona.nome}...`}
					onkeydown={(evento) => {
						if (evento.key === 'Enter' && !evento.shiftKey && !evento.isComposing) {
							evento.preventDefault();
							enviar();
						}
					}}
				></textarea>
				<button
					class="enviar"
					type="submit"
					disabled={respondendo || !pergunta.trim()}
					title={respondendo ? 'Parar resposta' : 'Enviar'}
					aria-label={respondendo ? 'Parar resposta' : 'Enviar'}
				>
					<Icone nome={respondendo ? 'stop' : 'paperPlane'} tamanho={20} />
				</button>
			</div>
		</form>
	{/if}
</div>
{/if}

<style>
	.pagina {
		padding: 0 0 112px;
	}
	.erro-entrar {
		margin: 12px 0 0;
		font-size: 14px;
		color: var(--carmim);
	}
	.sr {
		position: absolute;
		width: 1px;
		height: 1px;
		overflow: hidden;
		clip-path: inset(50%);
		white-space: nowrap;
	}

	.intro {
		margin: 0;
		padding: 16px 16px 0;
		font-size: 15px;
		line-height: 1.45;
		color: var(--texto-suave);
	}
	.cartas {
		display: grid;
		gap: 16px;
		padding: 16px;
	}
	/* Carta (carta_de_conversa.dart): padding 16, retrato 56, vao 16. */
	.carta {
		display: flex;
		align-items: center;
		gap: 16px;
		width: 100%;
		padding: 16px;
		color: var(--texto);
		text-align: left;
		cursor: pointer;
	}
	.carta-texto {
		flex: 1;
		display: grid;
	}
	.carta-nome {
		font-family: 'Cinzel', serif;
		font-size: 18px;
		font-weight: 600;
		line-height: 1.25;
		color: var(--metal);
	}
	.carta-sobre {
		margin-top: 4px;
		font-size: 15px;
		line-height: 1.45;
		color: var(--texto-suave);
	}
	.carta-situacao {
		margin-top: 4px;
		font-size: 14px;
		font-weight: 600;
		color: var(--metal-claro);
	}
	.carta-seta {
		color: var(--metal);
	}

	/* Retrato (retrato_de_persona.dart): anel primary de 1.5 com folga
	   de 2 nas entradas, foto com corte alinhado ao topo que preserva
	   o cabelo; sem o asset, a inicial ocupa o lugar. */
	.retrato {
		position: relative;
		flex: none;
		display: grid;
		place-items: center;
		border-radius: 50%;
		background: var(--superficie-alta);
		font-family: 'Cinzel', serif;
		font-weight: 600;
		color: var(--metal);
	}
	.retrato img {
		position: absolute;
		inset: 0;
		width: 100%;
		height: 100%;
		border-radius: 50%;
		object-fit: cover;
		object-position: top center;
	}
	.retrato-carta {
		width: 56px;
		height: 56px;
		font-size: 24px;
		box-shadow: 0 0 0 2px var(--fundo), 0 0 0 3.5px var(--metal);
		margin: 4px;
	}
	.retrato-barra {
		width: 34px;
		height: 34px;
		font-size: 14px;
	}
	.retrato-fala {
		width: 28px;
		height: 28px;
		font-size: 12px;
	}
	.retrato-boas {
		width: 92px;
		height: 92px;
		font-size: 39px;
		box-shadow: 0 0 0 2px var(--fundo), 0 0 0 4px var(--metal);
		margin: 4px;
	}

	.chat-cabecalho {
		display: flex;
		align-items: center;
		gap: 10px;
		padding: 8px 16px;
	}
	.chat-titulos {
		flex: 1;
		display: grid;
		min-width: 0;
	}
	.chat-nome {
		font-family: 'Cinzel', serif;
		font-size: 18px;
		font-weight: 600;
		line-height: 1.25;
		color: var(--metal);
		white-space: nowrap;
		overflow: hidden;
		text-overflow: ellipsis;
	}
	.chat-titulo {
		font-size: 12px;
		color: var(--texto-suave);
		white-space: nowrap;
		overflow: hidden;
		text-overflow: ellipsis;
	}
	.icone-acao {
		display: grid;
		place-items: center;
		width: 48px;
		height: 48px;
		border: 0;
		border-radius: 12px;
		background: transparent;
		color: var(--metal);
		cursor: pointer;
	}
	.icone-acao:hover {
		background: rgb(from var(--metal) r g b / 0.05);
	}
	.icone-acao:active {
		background: rgb(from var(--metal) r g b / 0.16);
	}

	.boas-vindas {
		display: grid;
		justify-items: center;
		padding: 32px;
		text-align: center;
	}
	.filete-64 {
		width: 64px;
		margin: 18px 0 12px;
	}
	.filete-topo {
		margin: 0 auto 18px;
	}
	.boas-vindas h2 {
		font-size: 19px;
	}
	.boas-vindas p {
		margin: 10px 0 0;
		font-size: 17px;
		line-height: 1.6;
		color: var(--texto-suave);
	}

	.mensagens {
		display: grid;
		gap: 10px;
		padding: 16px 16px 8px;
	}
	/* Balcao (balcao_de_mensagem.dart): teto de 460, padding 14/10,
	   raio 10, bodyMedium com altura 1.5. */
	.balcao {
		justify-self: end;
		max-width: 460px;
		padding: 10px 14px;
		border: 1px solid rgb(from var(--metal) r g b / 0.4);
		border-radius: 10px;
		background: var(--superficie);
		font-size: 15px;
		line-height: 1.5;
	}
	.balcao p,
	.citacao-caixa p {
		margin: 0;
	}
	.balcao p + p,
	.citacao-caixa p + p {
		margin-top: 0.75em;
	}
	.fala-linha {
		justify-self: start;
		max-width: 100%;
	}
	.fala {
		display: flex;
		align-items: flex-end;
		gap: 8px;
	}
	/* Caixa de citacao: fio primary de 3 a esquerda sobre o tom alto. */
	.citacao-caixa {
		max-width: 460px;
		min-height: 48px;
		padding: 10px 14px;
		border-left: 3px solid var(--metal);
		border-radius: 10px;
		background: var(--superficie-alta);
		font-size: 15px;
		line-height: 1.5;
	}
	.denunciar {
		display: inline-flex;
		align-items: center;
		gap: 8px;
		min-height: 48px;
		margin-left: 36px;
		padding: 0 4px;
		border: 0;
		border-radius: 12px;
		background: transparent;
		color: var(--texto-suave);
		font-size: 12px;
		cursor: pointer;
	}
	.denunciar:hover {
		background: rgb(from var(--metal) r g b / 0.05);
	}
	.pensando {
		display: flex;
		align-items: center;
		gap: 4px;
		padding: 12px 14px;
	}
	.pensando span {
		width: 6px;
		height: 6px;
		border-radius: 50%;
		background: var(--metal-claro);
		animation: pontinho 1.2s ease-in-out infinite;
	}
	.pensando span:nth-child(2) {
		animation-delay: 0.15s;
	}
	.pensando span:nth-child(3) {
		animation-delay: 0.3s;
	}
	@keyframes pontinho {
		0%,
		100% {
			opacity: 0.3;
		}
		50% {
			opacity: 1;
		}
	}
	@media (prefers-reduced-motion: reduce) {
		.pensando span {
			animation: none;
		}
	}

	.crise {
		margin: 8px 16px 0;
		padding: 16px;
	}
	.crise h3 {
		font-family: 'Montserrat', sans-serif;
		font-size: 16px;
		font-weight: 600;
		color: var(--texto);
	}
	.crise-acoes {
		display: flex;
		flex-wrap: wrap;
		gap: 8px;
		margin-top: 12px;
	}
	.crise-acoes a {
		text-decoration: none;
	}
	.crise p {
		margin: 12px 0 0;
		font-size: 15px;
		line-height: 1.45;
		color: var(--texto-suave);
	}

	.rodape {
		padding: 6px 12px 10px;
	}
	.aviso-ia {
		margin: 0 0 6px;
		font-size: 12px;
		color: var(--texto-suave);
	}
	.erro {
		margin: 0 0 6px;
		font-size: 14px;
		font-weight: 600;
		color: var(--carmim);
	}
	.gratis {
		margin: 0 0 6px;
		font-size: 14px;
		font-weight: 600;
		color: var(--metal-claro);
	}
	.campo-mensagem {
		position: relative;
	}
	.campo-mensagem textarea {
		width: 100%;
		min-height: 52px;
		max-height: calc(4 * 1.5em + 24px);
		padding: 12px 56px 12px 16px;
		border: 1px solid var(--texto-suave);
		border-radius: 12px;
		background: var(--superficie);
		color: var(--texto);
		font-size: 15px;
		line-height: 1.5;
		resize: vertical;
	}
	.campo-mensagem textarea::placeholder {
		color: var(--texto-suave);
	}
	.campo-mensagem textarea:focus {
		outline: 1px solid var(--metal);
		border-color: var(--metal);
	}
	.enviar {
		position: absolute;
		right: 4px;
		bottom: 4px;
		display: grid;
		place-items: center;
		width: 48px;
		height: 48px;
		border: 0;
		border-radius: 12px;
		background: transparent;
		color: var(--metal);
		cursor: pointer;
	}
	.enviar:hover:not(:disabled) {
		background: rgb(from var(--metal) r g b / 0.05);
	}
	.enviar:disabled {
		opacity: 0.38;
		cursor: default;
	}
.historico-lista { display: grid; }
	.historico-item { display: flex; align-items: center; gap: 8px; border-bottom: 1px solid var(--outline-variant); padding: 8px 0; }
	.historico-item > button:first-child { flex: 1; display: grid; gap: 4px; text-align: left; background: none; border: 0; color: inherit; font: inherit; cursor: pointer; }
	.historico-item span { color: var(--on-surface-variant); font-size: .85rem; }
</style>
