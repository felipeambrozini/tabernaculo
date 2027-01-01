<script lang="ts">
	import { goto, replaceState } from '$app/navigation';
	import Barra from '#lib/Barra.svelte';
	import Icone from '#lib/Icone.svelte';
	import Entrar from '#lib/Entrar.svelte';
	import { altura, duracaoDoTypewriter, reduzMovimento, troca } from '#lib/movimento.ts';
	import { mostrarAviso as avisar, mostrarErro } from '#lib/aviso.ts';
	import DeslizarParaAcao from '#lib/DeslizarParaAcao.svelte';
	import { dobra } from '#lib/microanimacoes.ts';
	import { flip } from 'svelte/animate';
	import { duracaoDoMovimento } from '#lib/movimento.ts';
	import { buscarJson, catalogo, normalizar, obraPorSlug, type Obra } from '#lib/dados.ts';
	import { base } from '#lib/base.ts';
	import { cabecalhosDoProxy, denunciar, ehConvidado, observarUsuario, sincronizar } from '#lib/conta.ts';
	import { observarEstadoDosRecursos, observarRecursosDoApp, type EstadoDosRecursos } from '#lib/recursos.ts';
	import { conversasForaDoMenu, definirConversasForaDoMenu } from '#lib/estado.ts';
	import {
		apagarConversa,
		apagarTodas,
		conversaDe,
		conversasDe,
		marcarRespondidas,
		restaurarConversas,
		novaConversa,
		registrarMensagem,
		MAX_MENSAGENS,
		type ConversaGuardada
	} from '#lib/conversas.ts';

	// Uma página só para as três rotas do Flutter: /conversas (as cartas),
	// /:persona (o histórico) e /:persona/conversa[/:id] (o chat). As
	// rotas de persona renderizam esta página com as props abaixo, sem
	// redirect: a URL fica a da persona, e F5 e o voltar do navegador
	// reabrem a mesma tela, como no go_router.
	let {
		personaSlug = '',
		conversaIdInicial = '',
		historicoInicial = false
	}: { personaSlug?: string; conversaIdInicial?: string; historicoInicial?: boolean } = $props();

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
	// O aviso de corte, o mesmo texto do Flutter (chat.dart avisoDeCorte).
	const avisoDeCorte = `As falas mais antigas saíram quando esta conversa passou de ${MAX_MENSAGENS} mensagens.`;
	const motivosDeDenuncia: Record<string, string> = {
		inadequada: 'Resposta inadequada ou perigosa',
		doutrina: 'Informação bíblica errada',
		fora_do_tema: 'Não responde à pergunta',
		outro: 'Outro motivo'
	};

	let personas = $state<Persona[]>([]);
	let persona = $state<Persona | null>(null);
	let mensagens = $state<Mensagem[]>([]);
	let pergunta = $state('');
	let respondendo = $state(false);
	let parcial = $state('');
	// Resposta que chega sem streaming se revela como máquina de
	// escrever (TabernaculoTypewriter): tocar completa na hora, o
	// histórico nasce pronto e o leitor de tela recebe o texto inteiro.
	let revelandoId = $state('');
	let revelados = $state(0);
	const montadoEm = Date.now();
	$effect(() => {
		if (!revelandoId) return;
		const alvo = mensagens.find((m) => m.id === revelandoId);
		if (!alvo || reduzMovimento()) {
			revelandoId = '';
			return;
		}
		const total = alvo.texto.length;
		const passo = Math.max(1, Math.round((total / duracaoDoTypewriter(total)) * 30));
		const relogio = setInterval(() => {
			revelados += passo;
			if (revelados >= total) {
				clearInterval(relogio);
				revelandoId = '';
			}
		}, 30);
		return () => clearInterval(relogio);
	});
	// Erro da resposta na fala da persona (erro_de_resposta.dart): some
	// sozinho em 2s, como o duracaoDoErro do Conversador.
	let erroResposta = $state('');
	let ultimaPergunta = $state('');
	// Aviso de snackbar (aviso.dart): 3s, 8s quando é erro.

	let logado = $state(false);
	let uid = $state('');
	let verificandoConta = $state(true);
	// Sem limite só depois de conferir dono e convite: antes disso o
	// rótulo da grátis não pisca para quem é convidado.
	let semLimite = $state(false);
	let limiteConferido = $state(false);
	let conversasAtivas = $state(true);
	let estadoRecursos = $state<EstadoDosRecursos>('carregando');
	let maiorDeIdade = $state<boolean | null>(null);
	let conversaId = $state('');
	let lista = $state<ConversaGuardada[]>([]);
	let cortada = $state(false);
	let cortadaAnterior = false;
	let foraDoMenu = $state(false);
	let usadasAgora = $state<string[]>([]);
	let controlador: AbortController | null = null;
	let geracao = 0;
	let ultimoEnvio = 0;
	let listaMensagens = $state<HTMLElement | null>(null);
	let pertoDoFim = true;

	const modo = $derived(!personaSlug ? 'cartas' : historicoInicial ? 'historico' : 'chat');
	const esgotada = $derived(
		Boolean(persona) && limiteConferido && !semLimite && usadasAgora.includes(persona!.id)
	);
	const todasUsadas = $derived(
		limiteConferido &&
			!semLimite &&
			personas.length > 0 &&
			personas.every((opcao) => usadasAgora.includes(opcao.id))
	);
	// Acesso ao chat (Recursos.conversas): interruptor ligado, configuração
	// carregada, convite conferido e conta aberta. Desligado, a URL direta
	// cai no indisponível, como a aba.
	const acesso = $derived(
		conversasAtivas && estadoRecursos === 'carregado' && logado && limiteConferido
	);

	function usadas(): string[] {
		try {
			return JSON.parse(localStorage.getItem('tabernaculo:conversas-usadas') ?? '[]');
		} catch {
			return [];
		}
	}
	function relerUso() {
		usadasAgora = usadas();
		foraDoMenu = conversasForaDoMenu();
	}
	function definirForaDoMenu(novo: boolean) {
		foraDoMenu = novo;
		// Grava, avisa a moldura e agenda a sincronia (estado.ts).
		definirConversasForaDoMenu(novo);
	}

	// O chat e o histórico são tela por cima do shell, sem barra de baixo.
	$effect(() => {
		const aberto = modo !== 'cartas' && acesso;
		window.dispatchEvent(new CustomEvent('tabernaculo:chat-aberto', { detail: aberto }));
		return () => {
			window.dispatchEvent(new CustomEvent('tabernaculo:chat-aberto', { detail: false }));
		};
	});

	$effect(() => observarRecursosDoApp((r) => (conversasAtivas = r.conversasAtivas !== false)));
	$effect(() => observarEstadoDosRecursos((e) => (estadoRecursos = e)));

	$effect(() => {
		let cancelar: (() => void) | undefined;
		observarUsuario((u) => {
			logado = Boolean(u);
			uid = u?.uid ?? '';
			verificandoConta = false;
			relerUso();
			// Ilimitado para a conta do dono e para os convidados, a mesma
			// regra do servidor e do Flutter (Recursos.conversasSemLimite).
			if (!u) {
				semLimite = false;
				limiteConferido = true;
				return;
			}
			if (u.email?.trim().toLowerCase() === 'felipe.anegrini@gmail.com') {
				semLimite = true;
				limiteConferido = true;
				return;
			}
			limiteConferido = false;
			if (u.email) {
				ehConvidado(u.email)
					.then((v) => {
						semLimite = v;
						limiteConferido = true;
					})
					.catch(() => {
						// Sem conferir o convite, ninguém entra (o conviteConferido
						// do Flutter): o estado vira o de conferir a conta.
						estadoRecursos = 'falhou';
						limiteConferido = true;
					});
			} else {
				semLimite = false;
				limiteConferido = true;
			}
		}).then((fn) => (cancelar = fn));
		return () => cancelar?.();
	});

	// A sincronia com a nuvem termina depois de a tela abrir: sem ouvir o
	// aviso, o histórico que veio da conta não aparecia até sair e voltar.
	$effect(() => {
		const aoMudar = () => {
			relerUso();
			atualizarLista();
			if (modo === 'chat' && conversaId && !respondendo) {
				const conversa = conversaDe(persona?.id ?? '', conversaId);
				if (conversa && conversa.mensagens.length > mensagens.length) {
					mensagens = conversa.mensagens.map(paraMensagem);
					cortada = conversa.cortada;
				}
			}
		};
		window.addEventListener('tabernaculo:sincronia-terminou', aoMudar);
		return () => window.removeEventListener('tabernaculo:sincronia-terminou', aoMudar);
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

	function slugDe(opcao: Persona): string {
		return opcao.nome.includes('Spurgeon') ? 'charles-spurgeon' : 'felipe-ambrozini';
	}
	function nomeCurto(nome: string): string {
		return nome.includes('Spurgeon') ? 'Spurgeon' : nome.split(' ')[0];
	}
	function sobre(opcao: Persona): string {
		return opcao.nome.includes('Spurgeon')
			? 'Sobre a Palavra e a vida'
			: 'Sobre fé e criação de conteúdo';
	}
	function paraMensagem(m: ConversaGuardada['mensagens'][number]): Mensagem {
		return {
			id: m.id,
			autor: m.papel === 'user' ? 'usuario' : 'persona',
			texto: m.texto,
			em: m.momento,
			pendente: m.pendente
		};
	}

	$effect(() => {
		maiorDeIdade = localStorage.getItem('tabernaculo:maior-de-idade') === '1';
		relerUso();
		// Link antigo /conversas?persona=...&conversa=... vira a rota da
		// persona, que é a URL que o F5 e o compartilhar reabrem.
		if (!personaSlug) {
			const params = new URLSearchParams(location.search);
			const slug = params.get('persona');
			if (slug === 'charles-spurgeon' || slug === 'felipe-ambrozini') {
				const id = params.get('conversa');
				const destino =
					id && id !== 'nova'
						? `${base}/${slug}/conversa/${encodeURIComponent(id)}`
						: id === 'nova'
							? `${base}/${slug}/conversa`
							: `${base}/${slug}`;
				void goto(destino, { replaceState: true });
				return;
			}
		}
		buscarJson<Persona[]>('/dados/personas.json').then((carregadas) => {
			personas = carregadas;
			const alvo = personaSlug
				? carregadas.find((opcao) => slugDe(opcao) === personaSlug)
				: carregadas[0];
			if (!alvo) return;
			persona = alvo;
			erroResposta = '';
			atualizarLista();
			if (modo === 'chat' && conversaIdInicial) abrirConversa(conversaIdInicial, false);
			else if (modo === 'chat') {
				conversaId = '';
				mensagens = [];
				cortada = false;
			}
			// Reabrir depois de uma resposta interrompida: a última pergunta
			// ficou pendente, e a tela oferece "Tentar de novo".
			const ultima = mensagens.at(-1);
			if (modo === 'chat' && ultima?.autor === 'usuario' && ultima.pendente && !esgotada) {
				ultimaPergunta = ultima.texto;
				mostrarErroResposta('A resposta anterior não chegou.');
			}
			rolarParaOFim(true);
		});
	});

	function atualizarLista() {
		if (persona) lista = conversasDe(persona.id);
	}
	function abrirConversa(id: string, navegar = true) {
		if (!persona) return;
		if (navegar) {
			void goto(`${base}/${slugDe(persona)}/conversa/${encodeURIComponent(id)}`);
			return;
		}
		const conversa = conversaDe(persona.id, id);
		conversaId = id;
		cortada = conversa?.cortada ?? false;
		cortadaAnterior = cortada;
		mensagens = (conversa?.mensagens ?? []).map(paraMensagem);
	}
	function voltarPara(destino: string) {
		// Voltar de verdade quando há pilha nesta sessão (carta -> chat ->
		// histórico); num F5 ou link direto, o destino lógico da tela.
		const indice = (window.history.state as { 'sveltekit:history'?: number } | null)?.[
			'sveltekit:history'
		];
		if (typeof indice === 'number' && indice > 0) window.history.back();
		else void goto(`${base}${destino}`);
	}

	// Confirmação destrutiva (confirmar do aviso.dart): título, conteúdo e
	// a ação com o rótulo próprio, Cancelar ao lado.
	let dialogoConfirmar = $state<HTMLDialogElement | null>(null);
	let confirmarTitulo = $state('');
	let confirmarConteudo = $state('');
	let confirmarRotulo = $state('Apagar');
	let resolverConfirmacao: ((v: boolean) => void) | null = null;
	function confirmar(titulo: string, conteudo: string, rotulo: string): Promise<boolean> {
		confirmarTitulo = titulo;
		confirmarConteudo = conteudo;
		confirmarRotulo = rotulo;
		dialogoConfirmar?.showModal();
		return new Promise((resolve) => (resolverConfirmacao = resolve));
	}
	function responderConfirmacao(valor: boolean) {
		dialogoConfirmar?.close();
		resolverConfirmacao?.(valor);
		resolverConfirmacao = null;
	}

	// Aviso global (Aviso.svelte no layout): apagar pelo chat e tirar do
	// menu avisam na tela de baixo, depois da navegação, como o
	// ScaffoldMessenger, com Desfazer quando há o que desfazer.
	function mostrarAviso(texto: string, comDesfazer: ConversaGuardada[] = [], erro = false) {
		const personaId = persona?.id;
		const opcoes =
			comDesfazer.length && personaId
				? {
						rotuloDeAcao: 'Desfazer',
						aoAgir: () => {
							restaurarConversas(personaId, comDesfazer);
							atualizarLista();
							window.dispatchEvent(new CustomEvent('tabernaculo:sincronia-terminou'));
						}
					}
				: {};
		if (erro) mostrarErro(texto, opcoes);
		else avisar(texto, opcoes);
	}
	function mostrarErroResposta(texto: string) {
		erroResposta = texto;
		rolarParaOFim();
	}

	async function apagarUma(conversa: ConversaGuardada, comDialogo = true) {
		if (!persona) return;
		if (comDialogo) {
			const confirmou = await confirmar(
				'Apagar esta conversa?',
				'Só esta conversa será apagada deste aparelho, e da cópia na nuvem se houver. As outras conversas ficam.',
				'Apagar'
			);
			if (!confirmou) return;
		}
		apagarConversa(persona.id, conversa.id);
		atualizarLista();
		mostrarAviso('Conversa apagada', [conversa]);
	}
	async function apagarTudo() {
		if (!persona) return;
		const apagadas = lista;
		const confirmou = await confirmar(
			'Apagar todas as conversas?',
			`Todas as conversas com ${persona.nome} serão apagadas deste aparelho, e da cópia na nuvem se houver.`,
			'Apagar tudo'
		);
		if (!confirmou) return;
		apagarTodas(persona.id);
		atualizarLista();
		mostrarAviso('Conversas apagadas', apagadas);
	}
	// Apagar pelo chat: confirma, apaga, limpa mensagens e id (sem
	// conversa fantasma) e volta para a tela de baixo com o Desfazer.
	async function limpar() {
		if (!persona || !conversaId) return;
		const apagada = conversaDe(persona.id, conversaId);
		const confirmou = await confirmar(
			'Apagar esta conversa?',
			'Só esta conversa será apagada deste aparelho, e da cópia na nuvem se houver. As outras conversas ficam.',
			'Apagar'
		);
		if (!confirmou) return;
		apagarConversa(persona.id, conversaId);
		mensagens = [];
		parcial = '';
		erroResposta = '';
		conversaId = '';
		cortada = false;
		atualizarLista();
		mostrarAviso('Conversa apagada', apagada ? [apagada] : []);
		voltarPara(`/${slugDe(persona)}`);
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
		const cortadaAgora = conversa?.cortada ?? cortada;
		if (cortadaAgora && !cortadaAnterior) mostrarAviso(avisoDeCorte);
		cortadaAnterior = cortadaAgora;
		cortada = cortadaAgora;
		atualizarLista();
	}

	// Rolagem automática só para quem está perto do fim: quem subiu para
	// reler não é puxado de volta (chat_controlador.dart).
	function aoRolar() {
		if (!listaMensagens) return;
		pertoDoFim =
			listaMensagens.scrollHeight - listaMensagens.scrollTop - listaMensagens.clientHeight <= 160;
	}
	function rolarParaOFim(forcar = false) {
		requestAnimationFrame(() => {
			if (!listaMensagens || (!forcar && !pertoDoFim)) return;
			const reduzir = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
			listaMensagens.scrollTo({
				top: listaMensagens.scrollHeight,
				behavior: forcar || reduzir ? 'auto' : 'smooth'
			});
		});
	}
	$effect(() => {
		// Pergunta nova, parcial crescendo e o pensando empurram o fim.
		void mensagens.length;
		void parcial;
		void respondendo;
		rolarParaOFim();
	});

	// Citações da Biblioteca (citacao_da_biblioteca.dart): o marcador
	// [[obra#cap]] vira "capítulo N de Título" com link para /consultar;
	// título sem capítulo vira "livro Título", sem prometer link.
	type Pedaco =
		| { tipo: 'texto'; texto: string }
		| { tipo: 'citacao'; obra: Obra; capitulo: number | null };
	function obraDoMarcador(chave: string): Obra | undefined {
		const porSlug = obraPorSlug(chave.trim());
		if (porSlug) return porSlug;
		const alvo = normalizar(chave).replace(/[^a-z0-9]+/g, ' ').trim();
		if (!alvo) return undefined;
		return catalogo.find((obra) => {
			const titulo = normalizar(obra.titulo).replace(/[^a-z0-9]+/g, ' ').trim();
			return alvo === titulo || alvo.startsWith(`${titulo} `);
		});
	}
	function pedacosDaResposta(texto: string): Pedaco[] {
		const pedacos: Pedaco[] = [];
		let cursor = 0;
		for (const achado of texto.matchAll(/\[\[([^\[\]\n]{1,120})\]\]/g)) {
			if (achado.index > cursor)
				pedacos.push({ tipo: 'texto', texto: texto.slice(cursor, achado.index) });
			const partes = achado[1].split('#');
			const obra = obraDoMarcador(partes[0]);
			if (!obra) {
				pedacos.push({ tipo: 'texto', texto: partes[0].trim() });
			} else {
				const numero = partes.length > 1 ? Number.parseInt(partes[1].trim(), 10) : NaN;
				const valido =
					Number.isInteger(numero) && numero > 0 && (obra.capitulos === 0 || numero <= obra.capitulos);
				pedacos.push({ tipo: 'citacao', obra, capitulo: valido ? numero : null });
			}
			cursor = achado.index + achado[0].length;
		}
		if (cursor < texto.length) pedacos.push({ tipo: 'texto', texto: texto.slice(cursor) });
		return pedacos;
	}
	// No streaming, o marcador cortado no meio não aparece cru.
	function parcialVisivel(texto: string): string {
		const abre = texto.lastIndexOf('[[');
		if (abre >= 0 && !texto.slice(abre).includes(']]')) return texto.slice(0, abre);
		return texto.replace(/\[\[([^\[\]\n]{1,120})\]\]/g, (_m, conteudo: string) => {
			const partes = conteudo.split('#');
			return obraDoMarcador(partes[0])?.titulo ?? partes[0].trim();
		});
	}
	// Resolve [[Título]] da resposta nova para [[slug#capítulo]] lendo o
	// livro, como resolverCitacoesDaBiblioteca: o capítulo que mais fala
	// do assunto, ou só o livro quando nenhum fala.
	async function resolverCitacoes(texto: string, perguntaTexto: string): Promise<string> {
		if (!texto.includes('[[') || persona?.id !== 'spurgeon') return texto;
		try {
			const chaves = chavesDoAssunto(`${perguntaTexto} ${texto.replace(/\[\[[^\]]*\]\]/g, ' ')}`);
			let resolvido = texto;
			for (const achado of texto.matchAll(/\[\[([^\[\]\n]{1,120})\]\]/g)) {
				const partes = achado[1].split('#');
				const obra = obraDoMarcador(partes[0]);
				if (!obra) {
					resolvido = resolvido.replaceAll(achado[0], partes[0].trim());
					continue;
				}
				const informado = partes.length > 1 ? Number.parseInt(partes[1].trim(), 10) : NaN;
				const capitulo =
					Number.isInteger(informado) && informado > 0
						? informado
						: await melhorCapitulo(obra, chaves);
				resolvido = resolvido.replaceAll(
					achado[0],
					capitulo ? `[[${obra.slug}#${capitulo}]]` : `[[${obra.slug}]]`
				);
			}
			return resolvido;
		} catch {
			return texto.replace(/\[\[([^\[\]\n]{1,120})\]\]/g, (_m, conteudo: string) =>
				conteudo.split('#')[0].trim()
			);
		}
	}
	const vazias = new Set([
		'ainda', 'alguma', 'alguns', 'aquela', 'aquele', 'aquilo', 'assim', 'bastante', 'coisa',
		'coisas', 'como', 'cristo', 'deus', 'depois', 'desde', 'dessa', 'desse', 'desta', 'deste',
		'disso', 'entao', 'entre', 'essa', 'esse', 'esta', 'este', 'estou', 'fazer', 'ficar', 'foram',
		'isso', 'mais', 'mesmo', 'minha', 'muito', 'nada', 'nossa', 'nosso', 'onde', 'para', 'pela',
		'pelo', 'pergunta', 'porque', 'posso', 'qual', 'quando', 'quero', 'sobre', 'tambem', 'tenho',
		'teria', 'tinha', 'tudo', 'uma', 'voce', 'voces'
	]);
	function chavesDoAssunto(texto: string): string[] {
		const chaves: string[] = [];
		for (const palavra of normalizar(texto).split(/[^a-z0-9]+/)) {
			if (palavra.length < 5 || vazias.has(palavra)) continue;
			const chave = palavra.slice(0, 4);
			if (!chaves.includes(chave)) chaves.push(chave);
			if (chaves.length >= 24) break;
		}
		return chaves;
	}
	async function melhorCapitulo(obra: Obra, chaves: string[]): Promise<number | null> {
		if (!chaves.length || !obra.capitulos) return null;
		let melhor = 0;
		let melhorPontuacao = 0;
		for (let i = 1; i <= obra.capitulos; i++) {
			const capitulo = await buscarJson<{ titulo: string; paragrafos: string[] }>(
				`/dados/biblioteca/${obra.secao}/${obra.slug}/${i}.json`
			).catch(() => null);
			if (!capitulo) continue;
			const texto = normalizar(`${capitulo.titulo} ${capitulo.paragrafos.join(' ')}`);
			let pontuacao = 0;
			for (const chave of chaves) {
				const vezes = texto.split(chave).length - 1;
				if (vezes) pontuacao += Math.min(vezes, 4);
			}
			if (pontuacao > melhorPontuacao) {
				melhorPontuacao = pontuacao;
				melhor = i;
			}
		}
		return melhorPontuacao >= 3 ? melhor : null;
	}
	function semMarcadores(texto: string): string {
		return texto.replace(/\[\[([^\[\]\n]{1,120})\]\]/g, (_m, conteudo: string) => {
			const partes = conteudo.split('#');
			return obraDoMarcador(partes[0])?.titulo ?? partes[0].trim();
		});
	}

	// WhatsApp do limite grátis (mensagem_gratis_usada.dart): número do
	// ambiente do deploy, mensagem pronta; vazio esconde o link.
	const numeroWhatsapp = import.meta.env.VITE_WHATSAPP_NUMERO as string | undefined;
	const linkWhatsapp = $derived.by(() => {
		if (!numeroWhatsapp) return null;
		const digitos = numeroWhatsapp.replace(/\D/g, '');
		if (!digitos) return null;
		const completo = digitos.length === 10 || digitos.length === 11 ? `55${digitos}` : digitos;
		return `https://wa.me/${completo}?text=${encodeURIComponent('Oi Felipe, quero habilitar as conversas')}`;
	});

	async function enviar() {
		if (!persona || !pergunta.trim() || respondendo || esgotada) return;
		// Intervalo mínimo entre envios, como o Conversador: a cota da
		// Gemini é uma só para todo mundo.
		if (Date.now() - ultimoEnvio < 3000) return;
		ultimoEnvio = Date.now();
		const texto = pergunta.trim().slice(0, persona.maxCaracteres);
		pergunta = '';
		if (!conversaId) {
			conversaId = novaConversa(persona.id, texto).id;
			// A URL ganha o id no lugar de /conversa: F5 e link reabrem
			// esta conversa, não uma nova.
			// replaceState raso: troca a URL sem remontar a tela (o turno
			// em curso continua nesta instância), como o router.replace.
			replaceState(`${base}/${slugDe(persona)}/conversa/${encodeURIComponent(conversaId)}`, {});
		}
		marcarRespondidas(persona.id, conversaId);
		mensagens = mensagens.map((m) => ({ ...m, pendente: false }));
		const perguntaGuardada: Mensagem = {
			id: `${Date.now()}-${Math.floor(Math.random() * 0x7fffffff)}`,
			autor: 'usuario',
			texto,
			em: Date.now(),
			pendente: true
		};
		mensagens = [...mensagens, perguntaGuardada];
		gravarMensagem(perguntaGuardada);
		pertoDoFim = true;
		await perguntar(texto);
	}

	async function tentarDeNovo() {
		if (respondendo || esgotada || !ultimaPergunta) return;
		erroResposta = '';
		await perguntar(ultimaPergunta);
	}

	// Parar a resposta: a pergunta fica pendente e a tela oferece
	// "Tentar de novo"; o que chegar depois é descartado.
	function interromper() {
		if (!respondendo) return;
		geracao++;
		controlador?.abort();
		respondendo = false;
		parcial = '';
		mostrarErroResposta('Resposta interrompida.');
	}

	async function perguntar(texto: string) {
		if (!persona || !conversaId) return;
		const minhaGeracao = ++geracao;
		respondendo = true;
		parcial = '';
		erroResposta = '';
		ultimaPergunta = texto;
		try {
			// Antes de gastar a grátis, confere o uso na conta: outro
			// aparelho pode tê-la usado. Se não der para conferir, nada é
			// perguntado.
			if (!semLimite) {
				try {
					await sincronizar(uid, true);
				} catch {
					throw new Error(
						'Não foi possível conferir sua mensagem grátis. Verifique a conexão e tente de novo.'
					);
				}
				relerUso();
				if (minhaGeracao !== geracao || esgotada) return;
			}
			const livros = catalogo.map((obra) => `- ${obra.titulo}: ${obra.subtitulo}`).join('\n');
			const sistema = [
				persona.sistema,
				`## Livros de Spurgeon na Biblioteca deste aplicativo\n\nEstes livros estão traduzidos e o interlocutor pode lê-los na aba Biblioteca. Ao recomendar uma leitura de Spurgeon, prefira-os e chame-os por estes títulos; nunca invente capítulo, página nem trecho deles.\n${livros}`,
				...(persona.id === 'spurgeon'
					? [
							'## Como remeter aos seus livros\n\n- Quando o assunto da resposta estiver mesmo num destes livros, remeta o interlocutor a ele: escreva o título exato da lista entre colchetes duplos, depois de uma preposição com artigo, e siga a frase normalmente: "Como escrevi no [[O Consolador dos Aflitos]], a dor não é sinal do abandono de Deus." O aplicativo descobre o capítulo e transforma a menção em link para a Biblioteca.\n- Nunca escreva o número do capítulo ao lado do título: um número inventado abriria o capítulo errado, e o aplicativo já o escolhe.\n- Remissão, não citação: "como escrevi em", "tratei disso em", "tu encontrarás isso em". Não transcreva o texto do livro, não o resuma como se o estivesse lendo e não ponha as palavras dele entre aspas; quem quiser ler, abre o livro no link.\n- No máximo duas menções por resposta, e só a livro que trate mesmo do assunto. Não invente título parecido nem remeta a livro fora da lista.'
						]
					: []),
				`Limite de assunto (regra absoluta): você só trata de ${persona.escopo}. Cumprimentos, agradecimentos e perguntas sobre esta própria conversa também são aceitos. Fora disso, responda exatamente "Não posso ajudar com isso.", sem nenhuma outra palavra.`,
				'Se o interlocutor falar em tirar a própria vida ou se ferir, acolha com mansidão e peça que procure ajuda agora: CVV 188, gratuito a qualquer hora, ou cvv.org.br; em perigo imediato, 192. Diga que você é uma inteligência artificial.'
			].join('\n\n');
			// Histórico no formato que a Gemini aceita, como no Flutter:
			// começa no usuário, papéis alternados, pergunta nova fechando.
			// Pergunta anterior que falhou funde com a nova na mesma fala.
			const historico = mensagens.slice(0, -1).slice(-20);
			const conteudos: { role: string; parts: { text: string }[] }[] = [];
			for (const m of historico) {
				if (!m.texto.trim()) continue;
				const papel = m.autor === 'usuario' ? 'user' : 'model';
				if (conteudos.length === 0 && papel !== 'user') continue;
				if (conteudos.at(-1)?.role === papel) continue;
				conteudos.push({
					role: papel,
					parts: [{ text: papel === 'model' ? semMarcadores(m.texto) : m.texto }]
				});
			}
			if (conteudos.at(-1)?.role === 'user') {
				conteudos.at(-1)!.parts[0].text += `\n\n${texto}`;
			} else {
				conteudos.push({ role: 'user', parts: [{ text: texto }] });
			}
			controlador = new AbortController();
			let resposta: Response;
			try {
				resposta = await fetch(endpointDoProxy, {
					method: 'POST',
					headers: await cabecalhosDoProxy(),
					body: JSON.stringify({
						persona: persona.id,
						systemInstruction: { parts: [{ text: sistema }] },
						contents: conteudos
					}),
					signal: controlador.signal
				});
			} catch {
				if (minhaGeracao !== geracao) return;
				throw new Error('Não foi possível falar agora. Verifique se há conexão e tente de novo.');
			}
			if (!resposta.ok || !resposta.body) {
				throw new Error(
					resposta.status === 429
						? 'O limite de uso da inteligência artificial foi atingido. Espere um pouco e tente de novo.'
						: resposta.status === 403
							? 'A inteligência artificial recusou o pedido (chave sem permissão para este modelo). Isto não se resolve sozinho: avise quem mantém o app.'
							: 'A inteligência artificial não respondeu agora. Tente de novo em instantes.'
				);
			}
			// Streaming: o texto aparece conforme é gerado, e o parcial fica
			// à vista se a conexão cair no meio, como no Flutter.
			const leitor = resposta.body.getReader();
			const decodificador = new TextDecoder();
			let resto = '';
			let textoResposta = '';
			let trechosRecebidos = 0;
			let motivoDoFim = '';
			const bloqueios = ['SAFETY', 'PROHIBITED_CONTENT', 'BLOCKLIST', 'SPII', 'RECITATION', 'IMAGE_SAFETY'];
			const observar = (trecho: string) => {
				resto += trecho;
				const linhas = resto.split('\n');
				resto = linhas.pop() ?? '';
				for (const linha of linhas) {
					const limpa = linha.trim();
					if (!limpa) continue;
					const dados = limpa.startsWith('data:') ? limpa.slice('data:'.length).trim() : limpa;
					if (!dados || dados === '[DONE]') continue;
					let evento: {
						promptFeedback?: { blockReason?: string };
						candidates?: { finishReason?: string; content?: { parts?: { thought?: boolean; text?: string }[] } }[];
					};
					try {
						evento = JSON.parse(dados);
					} catch {
						throw new Error('A inteligência artificial não respondeu agora. Tente de novo em instantes.');
					}
					if (evento.promptFeedback?.blockReason) {
						throw new Error(
							'A pergunta não pôde ser respondida pela inteligência artificial. Tente reformulá-la com outras palavras.'
						);
					}
					const candidato = evento.candidates?.[0];
					if (candidato?.finishReason) motivoDoFim = candidato.finishReason;
					for (const parte of candidato?.content?.parts ?? []) {
						if (parte.thought !== true && typeof parte.text === 'string' && parte.text) {
							textoResposta += parte.text;
							trechosRecebidos++;
						}
					}
					if (minhaGeracao === geracao) parcial = textoResposta;
				}
			};
			try {
				for (;;) {
					const { done, value } = await leitor.read();
					if (done) break;
					if (value) observar(decodificador.decode(value, { stream: true }));
				}
				observar(decodificador.decode());
				if (resto.trim()) observar('\n');
			} catch (falha) {
				if (minhaGeracao !== geracao) return;
				if (falha instanceof Error && falha.message.startsWith('A ')) throw falha;
				throw new Error('Não foi possível falar agora. Verifique se há conexão e tente de novo.');
			}
			if (minhaGeracao !== geracao) return;
			if (!textoResposta.trim()) {
				throw new Error(
					bloqueios.includes(motivoDoFim)
						? 'A pergunta não pôde ser respondida pela inteligência artificial. Tente reformulá-la com outras palavras.'
						: 'A resposta veio vazia. Tente de novo.'
				);
			}
			let textoFinal = textoResposta.trim();
			if (motivoDoFim === 'MAX_TOKENS') {
				textoFinal += '\n\n(Resposta cortada pelo limite de tamanho. Peça para continuar.)';
			}
			textoFinal = await resolverCitacoes(textoFinal, texto);
			if (minhaGeracao !== geracao) return;
			parcial = '';
			const respostaGuardada: Mensagem = {
				id: `${Date.now()}-${Math.floor(Math.random() * 0x7fffffff)}`,
				autor: 'persona',
				texto: textoFinal,
				em: Date.now()
			};
			mensagens = mensagens.map((m) => ({ ...m, pendente: false }));
			mensagens = [...mensagens, respostaGuardada];
			if (trechosRecebidos <= 1 && !reduzMovimento()) {
				revelados = 0;
				revelandoId = respostaGuardada.id;
			}
			marcarRespondidas(persona.id, conversaId);
			gravarMensagem(respostaGuardada);
			// A resposta chegou: a mensagem grátis está gasta. Falha não
			// chega aqui, e a pessoa tenta de novo sem gastar.
			if (!semLimite) {
				localStorage.setItem(
					'tabernaculo:conversas-usadas',
					JSON.stringify([...new Set([...usadas(), persona.id])])
				);
				relerUso();
				if (uid) void sincronizar(uid, true).catch(() => {});
			}
		} catch (falha) {
			if (minhaGeracao !== geracao) return;
			// O parcial fica à vista junto do erro, como no Flutter.
			mostrarErroResposta(
				falha instanceof Error
					? falha.message
					: 'Não foi possível falar agora. Verifique se há conexão e tente de novo.'
			);
		} finally {
			if (minhaGeracao === geracao) respondendo = false;
		}
	}

	// Denúncia (denuncia_de_resposta.dart): motivos, detalhe opcional de
	// até 500, Cancelar e Enviar denúncia.
	let dialogoDenuncia = $state<HTMLDialogElement | null>(null);
	let denunciaIndice = $state(-1);
	let denunciaMotivo = $state('');
	let denunciaDetalhe = $state('');
	function abrirDenuncia(indice: number) {
		denunciaIndice = indice;
		denunciaMotivo = '';
		denunciaDetalhe = '';
		dialogoDenuncia?.showModal();
	}
	async function enviarDenuncia() {
		if (!persona || !denunciaMotivo) return;
		const resposta = mensagens[denunciaIndice];
		const perguntaAnterior = [...mensagens.slice(0, denunciaIndice)]
			.reverse()
			.find((m) => m.autor === 'usuario');
		dialogoDenuncia?.close();
		try {
			await denunciar({
				persona: persona.id,
				pergunta: perguntaAnterior?.texto ?? '',
				resposta: resposta.texto,
				motivo: denunciaMotivo,
				detalhe: denunciaDetalhe.trim(),
				conversaId,
				mensagemId: resposta.id
			});
			mostrarAviso('Denúncia enviada. Obrigado por avisar.');
		} catch (falha) {
			mostrarAviso(
				falha instanceof Error && falha.message === 'sem conta'
					? 'Entre na sua conta para denunciar uma resposta.'
					: 'Não foi possível enviar a denúncia agora. Tente de novo.',
				[],
				true
			);
		}
	}

	function tirarDoMenu() {
		definirForaDoMenu(true);
		void goto(`${base}/hoje`);
		avisar('Conversas saiu do menu e volta pelos Ajustes', {
			rotuloDeAcao: 'Desfazer',
			aoAgir: () => definirForaDoMenu(false)
		});
	}
</script>

<svelte:head>
	<title>{modo === 'cartas' ? 'Conversas' : (persona?.nome ?? 'Conversas')} | Tabernáculo</title>
	<meta name="description" content="Conversas com Charles Spurgeon e Felipe Ambrozini no Tabernáculo." />
</svelte:head>

{#snippet retrato(opcao: Persona, classe: string)}
	<span class="retrato {classe}" aria-hidden="true">
		{nomeCurto(opcao.nome).charAt(0)}
		<img
			src="{base}/capas/{opcao.id}.webp"
			alt=""
			onerror={(evento) => ((evento.currentTarget as HTMLImageElement).style.display = 'none')}
		/>
	</span>
{/snippet}

{#snippet falaGratisUsada(opcao: Persona)}
	<!-- A última fala da persona no lugar do campo (mensagem_gratis_usada.dart). -->
	<div class="fala" role="status" in:altura>
		{@render retrato(opcao, 'retrato-fala')}
		<div class="citacao-caixa">
			<p>
				Sua mensagem grátis foi usada. Para continuar, fale {opcao.id === 'felipe'
					? 'comigo'
					: 'com o Felipe'}.
			</p>
			{#if linkWhatsapp}
				<p>
					<a
						class="link-whatsapp"
						href={linkWhatsapp}
						target="_blank"
						rel="noreferrer"
						aria-label="Falar com o Felipe no WhatsApp">Falar no WhatsApp</a
					>
				</p>
			{/if}
		</div>
	</div>
{/snippet}

{#if modo === 'cartas'}
	<Barra titulo="Conversas" />
{:else if persona}
	<header class="chat-cabecalho">
		<button
			class="icone-acao"
			type="button"
			aria-label="Voltar"
			onclick={() => voltarPara(modo === 'historico' ? `/${personaSlug}/conversa` : '/conversas')}
		>
			<Icone nome="arrowLeft" tamanho={20} />
		</button>
		{@render retrato(persona, 'retrato-barra')}
		<span class="chat-titulos">
			<span class="chat-nome">{persona.nome}</span>
			<span class="chat-titulo">{modo === 'historico' ? 'Conversas' : persona.titulo}</span>
		</span>
		{#if modo === 'chat'}
			<a
				class="icone-acao"
				href="{base}/{personaSlug}"
				title="Histórico de conversas"
				aria-label="Histórico de conversas"
			>
				<Icone nome="clockRotateLeft" tamanho={20} />
			</a>
			{#if conversaId}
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
		{:else if lista.length}
			<button
				class="icone-acao"
				type="button"
				title="Apagar todas as conversas"
				aria-label="Apagar todas as conversas"
				onclick={apagarTudo}
			>
				<Icone nome="broom" tamanho={20} />
			</button>
		{:else}
			<span class="icone-acao espaco" aria-hidden="true"></span>
		{/if}
	</header>
{/if}

{#if !conversasAtivas}
	<!-- Chat desligado no painel: indisponível na aba e na URL direta. -->
	<div class="aviso-vazio" role="status">
		<Icone nome="comments" tamanho={40} />
		<h2>Conversas indisponíveis</h2>
		<p>As conversas com Spurgeon e com Felipe estão desligadas no momento. Tente de novo mais tarde.</p>
	</div>
{:else if verificandoConta || (logado && !limiteConferido) || (logado && estadoRecursos === 'carregando')}
	<p class="verificando-conta" role="status">
		<Icone nome="hourglassStart" tamanho={16} />
		Verificando sua conta
	</p>
{:else if !logado}
	<div class="entrar-centro">
		<section class="cartao cartao-entrar">
			<h2>Entre para conversar</h2>
			<p>Cada conta tem uma mensagem grátis para Spurgeon e outra para Felipe.</p>
			<Entrar />
		</section>
	</div>
{:else if estadoRecursos === 'falhou'}
	<div class="aviso-vazio" role="status">
		<Icone nome="comments" tamanho={40} />
		<h2>Conversas indisponíveis</h2>
		<p>Não foi possível conferir sua conta. Verifique a conexão e abra o aplicativo de novo.</p>
	</div>
{:else if modo === 'cartas'}
	<div class="pagina cartas-pagina">
		<p class="intro">Pergunte sobre a Palavra, peça uma aplicação, desabafe.</p>
		<div class="cartas">
			{#each personas as opcao (opcao.id)}
				<a class="cartao carta" href="{base}/{slugDe(opcao)}/conversa">
					{@render retrato(opcao, 'retrato-carta')}
					<span class="carta-texto">
						<span class="carta-nome">{opcao.nome}</span>
						<span class="carta-sobre">{sobre(opcao)}</span>
						{#if limiteConferido && !semLimite}
							<span class="carta-situacao">
								{usadasAgora.includes(opcao.id) ? 'Mensagem grátis usada' : '1 mensagem grátis'}
							</span>
						{/if}
					</span>
					<span class="carta-seta"><Icone nome="chevronRight" tamanho={24} /></span>
				</a>
			{/each}
		</div>
		{#if todasUsadas}
			{#if foraDoMenu}
				<button class="botao-quieto menu-acao" type="button" onclick={() => definirForaDoMenu(false)}>
					Devolver Conversas ao menu
				</button>
			{:else}
				<button class="botao-quieto menu-acao" type="button" onclick={tirarDoMenu}>
					Tirar Conversas do menu
				</button>
			{/if}
		{/if}
	</div>
{:else if persona && modo === 'historico'}
	<div class="pagina historico-pagina">
		{#if lista.length === 0 && esgotada}
			<div class="historico-vazio">{@render falaGratisUsada(persona)}</div>
		{:else if lista.length === 0}
			<section class="sem-conversas">
				<hr class="filete-metal filete-64" />
				<h2>{persona.nome}</h2>
				<p>Nenhuma conversa com {persona.nome} ainda. Comece pela primeira pergunta.</p>
				<p class="aviso-ia">Respostas geradas por inteligência artificial</p>
				<button
					class="botao botao-primario"
					type="button"
					onclick={() => voltarPara(`/${personaSlug}/conversa`)}
				>
					<Icone nome="commentDots" tamanho={16} />
					Começar conversa
				</button>
			</section>
		{:else}
			<div class="historico-lista">
				{#each lista as conversa (conversa.id)}
					<div
						class="historico-linha"
						animate:flip={{ duration: duracaoDoMovimento(300) }}
						out:dobra
					>
					<DeslizarParaAcao
						rotuloAcao={conversa.titulo ? `Apagar conversa: ${conversa.titulo}` : 'Apagar conversa'}
						aoAgir={() => apagarUma(conversa, false)}
					>
					<div class="historico-item">
						<a href="{base}/{personaSlug}/conversa/{encodeURIComponent(conversa.id)}">
							<strong>{conversa.titulo || 'Conversa'}</strong>
							<span>
								{new Date(conversa.momento).toLocaleDateString('pt-BR', {
									day: 'numeric',
									month: 'long',
									year: 'numeric'
								})}
							</span>
						</a>
						<button
							class="icone-acao"
							type="button"
							title={conversa.titulo ? `Apagar conversa: ${conversa.titulo}` : 'Apagar conversa'}
							aria-label={conversa.titulo ? `Apagar conversa: ${conversa.titulo}` : 'Apagar conversa'}
							onclick={() => apagarUma(conversa)}
						>
							<Icone nome="trash" tamanho={18} />
						</button>
					</div>
					</DeslizarParaAcao>
					</div>
				{/each}
			</div>
		{/if}
	</div>
{:else if persona}
	{#if maiorDeIdade !== true}
		<!-- Portão de idade antes de qualquer conteúdo do chat. -->
		<div class="portao-idade">
			<hr class="filete-metal filete-64" />
			<h2>Antes de conversar</h2>
			<p class="portao-texto">
				As respostas são geradas por inteligência artificial a partir do que você escrever. Elas
				podem tratar de temas sensíveis, como ansiedade, culpa e fé, e não substituem
				acompanhamento médico, psicológico ou pastoral.
			</p>
			<p class="portao-confirmar">O chat é destinado a maiores de 18 anos. Confirme para continuar.</p>
			<button
				class="botao botao-primario portao-botao"
				type="button"
				onclick={() => {
					localStorage.setItem('tabernaculo:maior-de-idade', '1');
					maiorDeIdade = true;
				}}
			>
				Tenho 18 anos ou mais
			</button>
			<button class="botao-quieto portao-botao" type="button" onclick={() => goto(`${base}/hoje`)}>
				Não tenho 18 anos
			</button>
		</div>
	{:else}
		<div class="chat-tela">
			<div class="mensagens-rolagem" bind:this={listaMensagens} onscroll={aoRolar}>
				{#if mensagens.length === 0 && !parcial}
					<section class="boas-vindas" aria-label="Conversa com {persona.nome}">
						{@render retrato(persona, 'retrato-boas')}
						<hr class="filete-metal filete-64" />
						<h2>{persona.nome}</h2>
						<p>{persona.boasVindas}</p>
					</section>
				{:else}
					<div class="mensagens">
						<hr class="filete-metal filete-64 filete-topo" />
						{#if cortada}<p class="aviso-corte">{avisoDeCorte}</p>{/if}
						{#each mensagens as mensagem, indice (mensagem.id)}
							{#if mensagem.autor === 'usuario'}
								<article class="balcao usuario" in:troca={{ milissegundos: mensagem.em > montadoEm ? 200 : 0 }}>
									{#each mensagem.texto.split(/\n{2,}/) as paragrafo}<p>{paragrafo}</p>{/each}
								</article>
							{:else}
								<div class="fala-linha" in:troca={{ milissegundos: mensagem.em > montadoEm ? 200 : 0 }}>
									<article class="fala">
										{@render retrato(persona, 'retrato-fala')}
										<!-- svelte-ignore a11y_no_noninteractive_tabindex: só é botão enquanto revela, para completar ao tocar -->
									<div
									class="citacao-caixa"
									role={revelandoId === mensagem.id ? 'button' : undefined}
									tabindex={revelandoId === mensagem.id ? 0 : undefined}
									aria-label={revelandoId === mensagem.id ? mensagem.texto : undefined}
									onclick={() => {
										if (revelandoId === mensagem.id) revelandoId = '';
									}}
									onkeydown={(evento) => {
										if (revelandoId === mensagem.id && (evento.key === 'Enter' || evento.key === ' ')) {
											evento.preventDefault();
											revelandoId = '';
										}
									}}
								>
									{#if revelandoId === mensagem.id}
										{#each mensagem.texto.slice(0, revelados).split(/\n{2,}/) as paragrafo}<p aria-hidden="true">{paragrafo}</p>{/each}
									{:else}
											{#each mensagem.texto.split(/\n{2,}/) as paragrafo}
												<p>
													{#each pedacosDaResposta(paragrafo) as pedaco}
														{#if pedaco.tipo === 'texto'}{pedaco.texto}{:else if pedaco.capitulo}
															<a
																class="link-citacao"
																href="{base}/consultar/{pedaco.obra.slug}/{pedaco.capitulo}"
																aria-label="Abrir o capítulo {pedaco.capitulo} de {pedaco.obra
																	.titulo} na Biblioteca">capítulo {pedaco.capitulo}</a
															> de {pedaco.obra.titulo}
														{:else}livro {pedaco.obra.titulo}{/if}
													{/each}
												</p>
											{/each}
										{/if}
										</div>
									</article>
									{#if revelandoId !== mensagem.id}
									<button class="denunciar" type="button" onclick={() => abrirDenuncia(indice)}>
										<Icone nome="flag" tamanho={12} />
										Denunciar resposta
									</button>
								{/if}
								</div>
							{/if}
						{/each}
						{#if parcial}
							<article class="fala">
								{@render retrato(persona, 'retrato-fala')}
								<div class="citacao-caixa">
									{#each parcialVisivel(parcial).split(/\n{2,}/) as paragrafo}<p>{paragrafo}</p>{/each}
								</div>
							</article>
						{:else if respondendo}
							<div class="fala" role="status" in:altura aria-label="{persona.nome} está respondendo">
								{@render retrato(persona, 'retrato-fala')}
								<div class="citacao-caixa pensando" aria-hidden="true">
									<span></span><span></span><span></span>
								</div>
							</div>
						{/if}
					</div>
				{/if}
			</div>

			{#if crise}
				<aside class="cartao crise" in:altura>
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
						Se você pensa em tirar a própria vida, converse agora com alguém. O CVV atende de
						graça, a qualquer hora, pelo telefone 188 ou pelo chat do site cvv.org.br. Em perigo
						imediato, ligue 192.
					</p>
				</aside>
			{/if}

			{#if erroResposta && !esgotada}
				<div class="erro-resposta" role="alert" in:altura>
					<article class="fala">
						{@render retrato(persona, 'retrato-fala')}
						<div class="citacao-caixa">
							<p class="erro-linha">
								<span class="erro-icone"><Icone nome="triangleExclamation" tamanho={16} /></span>
								<span>{erroResposta}</span>
							</p>
							<button class="botao-quieto tentar" type="button" onclick={tentarDeNovo}>
								<Icone nome="arrowsRotate" tamanho={18} />
								Tentar de novo
							</button>
						</div>
					</article>
				</div>
			{/if}

			<form class="rodape" onsubmit={(evento) => { evento.preventDefault(); void enviar(); }}>
				<p class="aviso-ia">Respostas geradas por inteligência artificial</p>
				{#if esgotada}
					<div class="fala-limite">{@render falaGratisUsada(persona)}</div>
				{:else}
					{#if limiteConferido && !semLimite && !respondendo}
						<p class="gratis">1 mensagem grátis para {nomeCurto(persona.nome)}</p>
					{/if}
					<div class="campo-mensagem">
						<label class="sr" for="pergunta">Mensagem para {persona.nome}</label>
						<textarea
							id="pergunta"
							rows="1"
							maxlength={persona.maxCaracteres}
							bind:value={pergunta}
							placeholder={respondendo ? 'aguarde a resposta...' : `Escreva para ${persona.nome}...`}
							onkeydown={(evento) => {
								if (evento.key === 'Enter' && !evento.shiftKey && !evento.isComposing) {
									evento.preventDefault();
									void enviar();
								}
							}}
						></textarea>
						<button
							class="enviar"
							type={respondendo ? 'button' : 'submit'}
							disabled={!respondendo && !pergunta.trim()}
							title={respondendo ? 'Parar resposta' : 'Enviar'}
							aria-label={respondendo ? 'Parar resposta' : 'Enviar'}
							onclick={() => {
								if (respondendo) interromper();
							}}
						>
							<Icone nome={respondendo ? 'stop' : 'paperPlane'} tamanho={20} />
						</button>
					</div>
					{#if pergunta.length >= persona.maxCaracteres}
						<p class="limite-caracteres" role="status">
							Limite de {persona.maxCaracteres.toLocaleString('pt-BR')} caracteres atingido. O texto
							além disso não entrou.
						</p>
					{/if}
				{/if}
			</form>
		</div>
	{/if}
{/if}

<dialog
	class="dialogo"
	bind:this={dialogoConfirmar}
	aria-labelledby="confirmar-titulo"
	onclose={() => responderConfirmacao(false)}
>
	<h2 id="confirmar-titulo">{confirmarTitulo}</h2>
	<p>{confirmarConteudo}</p>
	<div class="dialogo-acoes">
		<button class="botao-quieto" type="button" onclick={() => responderConfirmacao(false)}>
			Cancelar
		</button>
		<button class="botao botao-primario" type="button" onclick={() => responderConfirmacao(true)}>
			{confirmarRotulo}
		</button>
	</div>
</dialog>

<dialog class="dialogo" bind:this={dialogoDenuncia} aria-labelledby="denuncia-titulo">
	<h2 id="denuncia-titulo">Denunciar resposta</h2>
	<p>A pergunta, a resposta e o motivo vão para o desenvolvedor revisar. Seu e-mail e seu nome não são enviados.</p>
	<div class="motivos" role="group" aria-label="Motivo da denúncia">
		{#each Object.entries(motivosDeDenuncia) as [codigo, rotulo] (codigo)}
			<button
				class={{ 'chip-motivo': true, selecionado: denunciaMotivo === codigo }}
				type="button"
				aria-pressed={denunciaMotivo === codigo}
				onclick={() => (denunciaMotivo = codigo)}
			>
				{rotulo}
			</button>
		{/each}
	</div>
	<label class="detalhe-rotulo" for="denuncia-detalhe">Conte mais (opcional)</label>
	<textarea id="denuncia-detalhe" rows="3" maxlength="500" bind:value={denunciaDetalhe}></textarea>
	<div class="dialogo-acoes">
		<button class="botao-quieto" type="button" onclick={() => dialogoDenuncia?.close()}>
			Cancelar
		</button>
		<button
			class="botao botao-primario"
			type="button"
			disabled={!denunciaMotivo}
			onclick={enviarDenuncia}
		>
			Enviar denúncia
		</button>
	</div>
</dialog>

<style>
	.pagina {
		padding: 0 0 112px;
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
		text-decoration: none;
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
	.menu-acao {
		margin: 0 16px;
	}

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

	/* Barra da persona: fixa no topo, como a AppBar do chat/histórico. */
	.chat-cabecalho {
		position: sticky;
		top: 0;
		z-index: 9;
		display: flex;
		align-items: center;
		gap: 10px;
		width: min(100%, 720px);
		height: calc(56px + env(safe-area-inset-top));
		margin: 0 auto;
		padding: env(safe-area-inset-top) 16px 0 4px;
		background: var(--fundo);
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
		text-decoration: none;
	}
	.icone-acao:hover {
		background: rgb(from var(--metal) r g b / 0.05);
	}
	.icone-acao:active {
		background: rgb(from var(--metal) r g b / 0.16);
	}
	.icone-acao.espaco {
		visibility: hidden;
	}

	/* Indisponível (aviso_vazio.dart): ícone, título e detalhe centrados. */
	.aviso-vazio {
		display: grid;
		justify-items: center;
		align-content: center;
		gap: 12px;
		min-height: calc(100dvh - 56px - env(safe-area-inset-top));
		padding: 32px;
		text-align: center;
		color: var(--metal);
	}
	.aviso-vazio h2 {
		font-size: 19px;
	}
	.aviso-vazio p {
		max-width: 460px;
		margin: 0;
		font-size: 15px;
		line-height: 1.6;
		color: var(--texto-suave);
	}

	/* Portão de idade (portao_de_idade.dart): coluna de 460, respiro 32. */
	.portao-idade {
		display: grid;
		justify-items: center;
		align-content: center;
		width: min(100%, 524px);
		min-height: calc(100dvh - 56px - env(safe-area-inset-top));
		margin: 0 auto;
		padding: 32px;
		text-align: center;
	}
	.portao-idade .filete-64 {
		margin: 0 0 18px;
	}
	.portao-idade h2 {
		font-size: 19px;
	}
	.portao-texto {
		margin: 12px 0 0;
		font-size: 17px;
		line-height: 1.6;
		color: var(--texto-suave);
	}
	.portao-confirmar {
		margin: 12px 0 24px;
		font-size: 15px;
		line-height: 1.5;
		color: var(--texto-suave);
	}
	.portao-botao {
		width: 100%;
		justify-content: center;
		margin-top: 8px;
	}

	/* Chat em tela cheia: lista rolável no meio, crise/erro e rodapé
	   fixos embaixo, sem a barra de abas. */
	.chat-tela {
		display: flex;
		flex-direction: column;
		width: min(100%, 720px);
		height: calc(100dvh - 56px - env(safe-area-inset-top));
		margin: 0 auto;
	}
	.mensagens-rolagem {
		flex: 1;
		min-height: 0;
		overflow-y: auto;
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
		font-size: calc(17px * var(--escala-leitura, 1));
		line-height: 1.6;
		color: var(--texto-suave);
	}

	.mensagens {
		display: grid;
		gap: 10px;
		padding: 16px 16px 8px;
	}
	.aviso-corte {
		margin: 0 0 4px;
		padding: 12px;
		border: 1px solid var(--divisor);
		border-radius: 14px;
		background: var(--superficie-alta);
		font-size: 13px;
		line-height: 1.5;
		color: var(--texto-suave);
	}
	.balcao {
		justify-self: end;
		max-width: 460px;
		padding: 10px 14px;
		border: 1px solid rgb(from var(--metal) r g b / 0.4);
		border-radius: 10px;
		background: var(--superficie);
		font-size: calc(15px * var(--escala-leitura, 1));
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
	.citacao-caixa {
		max-width: 460px;
		min-height: 48px;
		padding: 10px 14px;
		border-left: 3px solid var(--metal);
		border-radius: 10px;
		background: var(--superficie-alta);
		font-size: calc(15px * var(--escala-leitura, 1));
		line-height: 1.5;
	}
	.link-citacao,
	.link-whatsapp {
		color: var(--metal-claro);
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
		width: 7px;
		height: 7px;
		border-radius: 50%;
		background: var(--metal);
		animation: pontinho 900ms cubic-bezier(0.33, 1, 0.68, 1) infinite;
	}
	.pensando span:nth-child(2) { animation-delay: 150ms; }
	.pensando span:nth-child(3) { animation-delay: 300ms; }
	@keyframes pontinho {
		0%, 100% { opacity: 0.45; transform: translateY(0); }
		35% { opacity: 1; transform: translateY(-4px); }
		70% { opacity: 0.45; transform: translateY(0); }
	}
	@media (prefers-reduced-motion: reduce) {
		.pensando span { animation: none; }
	}

	.crise {
		flex: none;
		max-height: 40dvh;
		overflow-y: auto;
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

	/* Erro na fala da persona (erro_de_resposta.dart). */
	.erro-resposta {
		flex: none;
		padding: 4px 16px 0;
	}
	.erro-linha {
		display: flex;
		align-items: flex-start;
		gap: 8px;
	}
	.erro-icone {
		flex: none;
		margin-top: 2px;
		color: var(--carmim);
	}
	.tentar {
		margin-top: 4px;
		padding-left: 8px;
	}

	.rodape {
		flex: none;
		padding: 6px 12px calc(10px + env(safe-area-inset-bottom));
	}
	.aviso-ia {
		margin: 0 0 6px;
		font-size: 12px;
		color: var(--texto-suave);
	}
	.gratis {
		margin: 0 0 6px;
		font-size: 14px;
		font-weight: 600;
		color: var(--metal-claro);
	}
	.fala-limite {
		max-height: 40dvh;
		overflow-y: auto;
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
	.limite-caracteres {
		margin: 6px 0 0;
		font-size: 12px;
		color: var(--texto-suave);
	}

	/* Histórico (historico.dart + sem_conversas.dart). */
	.historico-pagina {
		padding: 8px 0 112px;
	}
	.historico-lista {
		display: grid;
	}
	.historico-item {
		display: flex;
		align-items: center;
		gap: 8px;
		padding: 8px 16px;
		border-bottom: 1px solid var(--divisor);
	}
	.historico-item > a {
		flex: 1;
		display: grid;
		gap: 4px;
		min-width: 0;
		color: inherit;
		text-decoration: none;
	}
	.historico-item strong {
		font-size: 16px;
		font-weight: 600;
		display: -webkit-box;
		-webkit-line-clamp: 2;
		line-clamp: 2;
		-webkit-box-orient: vertical;
		overflow: hidden;
	}
	.historico-item span {
		color: var(--texto-suave);
		font-size: 12px;
	}
	.sem-conversas {
		display: grid;
		justify-items: center;
		align-content: center;
		min-height: calc(100dvh - 56px - env(safe-area-inset-top));
		padding: 32px;
		text-align: center;
	}
	.sem-conversas .filete-64 {
		margin: 0 0 18px;
	}
	.sem-conversas h2 {
		font-size: 19px;
	}
	.sem-conversas p {
		margin: 10px 0 0;
		font-size: 15px;
		line-height: 1.6;
		color: var(--texto-suave);
	}
	.sem-conversas .aviso-ia {
		margin: 12px 0 18px;
	}
	.historico-vazio {
		display: grid;
		justify-items: center;
		align-content: center;
		min-height: calc(100dvh - 56px - env(safe-area-inset-top));
		padding: 16px;
	}

	/* Diálogos de confirmar e de denúncia. */
	.dialogo {
		width: min(calc(100% - 40px), 560px);
		max-height: calc(100dvh - 40px);
		overflow: auto;
		padding: 24px;
		border: 1px solid var(--divisor);
		border-radius: 20px;
		background: var(--superficie);
		color: var(--texto);
		box-shadow: 0 18px 50px var(--sombra);
	}
	.dialogo::backdrop {
		background: rgb(0 0 0 / 0.5);
	}
	.dialogo h2 {
		margin: 0 0 16px;
		font-size: 24px;
		line-height: 1.25;
	}
	.dialogo p {
		margin: 0 0 14px;
		line-height: 1.55;
	}
	.dialogo-acoes {
		display: flex;
		justify-content: flex-end;
		gap: 8px;
		margin-top: 18px;
	}
	.dialogo-acoes .botao:disabled {
		opacity: 0.38;
		cursor: default;
	}
	.motivos {
		display: flex;
		flex-wrap: wrap;
		gap: 8px;
		margin: 16px 0;
	}
	.chip-motivo {
		min-height: 40px;
		padding: 8px 14px;
		border: 1px solid var(--divisor);
		border-radius: 999px;
		background: transparent;
		color: var(--texto);
		font-size: 14px;
		cursor: pointer;
	}
	.chip-motivo.selecionado {
		border-color: var(--metal);
		background: rgb(from var(--metal) r g b / 0.16);
	}
	.detalhe-rotulo {
		display: block;
		margin-bottom: 6px;
		font-size: 14px;
		color: var(--texto-suave);
	}
	.dialogo textarea {
		width: 100%;
		padding: 12px 16px;
		border: 1px solid var(--texto-suave);
		border-radius: 12px;
		background: var(--superficie);
		color: var(--texto);
		font-size: 15px;
		line-height: 1.5;
		resize: vertical;
	}
</style>
