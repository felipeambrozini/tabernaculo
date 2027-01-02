<script lang="ts">
	import { base } from '#lib/base.ts';
	import Icone from '#lib/Icone.svelte';
	import PortoesDaConta from '#lib/PortoesDaConta.svelte';
	import Aviso from '#lib/Aviso.svelte';
	import FolhaDeEntrar from '#lib/FolhaDeEntrar.svelte';
	import InstalarComoApp from '#lib/InstalarComoApp.svelte';
	import ArrastarParaRecarregar from '#lib/ArrastarParaRecarregar.svelte';
	import Esqueleto from '#lib/Esqueleto.svelte';
	import { observarRecursosDoApp, type Recursos } from '#lib/recursos.ts';
	import { conversasForaDoMenu } from '#lib/estado.ts';
	import { migrarDadosDoFlutter } from '#lib/migracao.ts';
	import { browser } from '$app/env';
	import { pararVozAoSairDaLeitura, pararVozAoSairDoCapitulo, pararVozAoTrocarDeAba } from '#lib/voz.ts';
	import { caminhoDoLembrete, cancelarLembretesAoSair, rearmarLembretes } from '#lib/lembretes.ts';
	import { faixaDoEndereco } from '#lib/faixa.ts';
	import { ehConvidado, observarUsuario } from '#lib/conta.ts';
	import { afterNavigate, beforeNavigate, goto, onNavigate } from '$app/navigation';
	import { armarGuardaDoVoltar, guardaArmada, observarReservaDoVoltar } from '#lib/voltar.ts';
	import { ehViradaDeCapitulo, reduzMovimento, sentidoDaRota } from '#lib/movimento.ts';
	import {
		abaDaRota,
		chaveDaAbertura,
		chaveDaUltimaAba,
		chaveDoModoDaAbertura,
		destinoDepoisDaAbertura,
		diaLocal,
		esperaDaAbertura,
		modoDaAbertura
	} from '#lib/abertura.ts';
	import '../app.css';
	import { page } from '$app/state';
	import type { Snippet } from 'svelte';

	let { children }: { children: Snippet } = $props();
	let esqueletoDaAba = $state<string | null>(null);

	// Dados locais do Flutter web migram para a v2 na abertura, antes de
	// qualquer tela ler o armazenamento (item 9 do roteiro). O tema
	// migrado entra já neste quadro, corrigindo o que o app.html leu
	// antes da migração existir.
	if (browser && migrarDadosDoFlutter()) {
		const modo = localStorage.getItem('tabernaculo-tema');
		if (modo === 'claro' || modo === 'escuro' || modo === 'sistema') {
			document.documentElement.dataset.modoTema = modo;
		}
	}

	// A abertura do app.html sai no primeiro quadro montado, como o
	// flutter-first-frame tira a do Flutter: esmaece e some, sem o app
	// esperar a animação dela. Quando ela fica até a animação inteira
	// passar, quem escolhe é a folha de ajustes (ver lib/abertura.ts):
	// sempre, só na primeira vez do dia (o padrão) ou nunca. Ficando,
	// ela sai nesse instante, sem respiração nem esmaecimento depois,
	// porque a v2 monta rápido demais para ela ser vista; nas saídas
	// rápidas, a de sempre — e no nunca nem esmaece, some direto (o
	// app.html já nem a mostra). O dia só é gravado quando a abertura
	// completa termina de passar: fechar no meio não gasta a vez do
	// dia, e no nunca nada se grava, para voltar à primeira do dia
	// ainda valer hoje. Sem armazenamento, sai rápido.
	$effect(() => {
		// Marca para o vigia do app.html: montou, não precisa recarregar.
		(window as unknown as { tabernaculoMontado?: boolean }).tabernaculoMontado = true;
		const abertura = document.getElementById('carregando');
		if (!abertura) return;
		const hoje = diaLocal(new Date());
		let modo = modoDaAbertura(null);
		let espera = 0;
		try {
			modo = modoDaAbertura(localStorage.getItem(chaveDoModoDaAbertura));
			espera = esperaDaAbertura(
				modo,
				localStorage.getItem(chaveDaAbertura),
				hoje,
				performance.now() -
					((window as unknown as { tabernaculoAberturaInicio?: number })
						.tabernaculoAberturaInicio ?? 0),
				window.matchMedia('(prefers-reduced-motion: reduce)').matches
			);
		} catch {
			espera = 0;
		}
		// Depois da abertura: primeira do dia com a longa de 10s vai
		// para Hoje; nas outras, volta para a última aba guardada no
		// aparelho, já navegando atrás da abertura para o esqueleto
		// daquela tela estar lá quando ela sair (Felipe, 01/01/2027).
		// Uma vez por sessão: recarregar ou abrir Hoje na mão não desvia.
		try {
			if (!sessionStorage.getItem('tabernaculo:abertura-feita')) {
				sessionStorage.setItem('tabernaculo:abertura-feita', '1');
				const rotaInicial = location.pathname.replace(base, '') || '/';
				const destino = destinoDepoisDaAbertura(
					Boolean((window as unknown as { tabernaculoAberturaPrimeiraDoDia?: boolean }).tabernaculoAberturaPrimeiraDoDia),
					localStorage.getItem(chaveDaUltimaAba),
					rotaInicial
				);
				if (destino) {
					esqueletoDaAba = destino;
					void goto(`${base}${destino}`, { replaceState: true }).finally(() => {
						esqueletoDaAba = null;
					});
				}
			}
		} catch {}
		let relogio: ReturnType<typeof setTimeout>;
		let jaSaiu = false;
		const sair = () => {
			// Uma vez só: o GIF curto já pode ter terminado e tirado a
			// abertura no app.html, e nenhum relógio atrasado a traz
			// de volta nem faz o GIF recomeçar.
			if (jaSaiu) return;
			jaSaiu = true;
			clearTimeout(relogio);
			if (modo !== 'nunca') {
				try {
					localStorage.setItem(chaveDaAbertura, hoje);
				} catch {}
			}
			if (espera > 0 || modo === 'nunca') {
				abertura.remove();
				return;
			}
			abertura.classList.add('saindo');
			relogio = setTimeout(() => abertura.remove(), 250);
		};
		// O GIF é pesado e pode chegar depois da pintura: a contagem
		// dos 1,5s só começa quando ele carrega, senão a abertura
		// sai antes de dar para ver (Felipe, 01/01/2027).
		const gif = abertura.querySelector<HTMLImageElement | HTMLVideoElement>('img, video');
		if (espera > 0 && gif && !('complete' in gif ? gif.complete : gif.readyState >= 2)) {
			gif.addEventListener('complete' in gif ? 'load' : 'loadeddata', () => {
				clearTimeout(relogio);
				relogio = setTimeout(sair, (window as unknown as { tabernaculoAberturaLonga?: boolean }).tabernaculoAberturaLonga ? 10000 : 1500);
			}, { once: true });
			relogio = setTimeout(sair, 14000);
		} else if (espera > 0) {
			relogio = setTimeout(sair, espera);
		} else {
			sair();
		}
		return () => clearTimeout(relogio);
	});

	// Tema (ModoDoTema do Flutter): o padrão é Automático, seguindo o
	// sistema; Claro e Escuro são escolhas gravadas. Quem resolve o modo
	// no primeiro quadro é o script do app.html, que deixa o modo em
	// data-modo-tema e o tema resolvido em data-theme. Aqui só o modo
	// Automático continua ouvindo o sistema, para virar junto com ele
	// sem recarregar, e a cor da barra do navegador acompanha.
	$effect(() => {
		const consulta = window.matchMedia('(prefers-color-scheme: light)');
		const aplicar = () => {
			const raiz = document.documentElement;
			if (raiz.dataset.modoTema === 'claro' || raiz.dataset.modoTema === 'escuro') {
				raiz.dataset.theme = raiz.dataset.modoTema;
			} else {
				raiz.dataset.modoTema = 'sistema';
				raiz.dataset.theme = consulta.matches ? 'claro' : 'escuro';
			}
			document
				.querySelector('meta[name="theme-color"]')
				?.setAttribute('content', raiz.dataset.theme === 'claro' ? '#F7F1E3' : '#2E1B10');
		};
		aplicar();
		consulta.addEventListener('change', aplicar);
		return () => consulta.removeEventListener('change', aplicar);
	});

	// Movimento das folhas, diálogos e expansões (DESIGN.md): entrar já
	// anima pelo CSS global; sair precisa de um instante com a classe
	// .saindo antes de fechar de verdade, como o reverseDuration do
	// Material. O fechamento nativo é interceptado uma vez, aqui, para
	// toda folha e diálogo do app sair igual, inclusive no Esc. Com
	// animações reduzidas fecha na hora.
	$effect(() => {
		const fecharNativo = HTMLDialogElement.prototype.close;
		HTMLDialogElement.prototype.close = function (retorno?: string) {
			if (!this.open || reduzMovimento() || this.classList.contains('saindo')) {
				fecharNativo.call(this, retorno);
				return;
			}
			this.classList.add('saindo');
			setTimeout(() => {
				this.classList.remove('saindo');
				if (this.open) fecharNativo.call(this, retorno);
			}, 180);
		};
		const aoCancelar = (evento: Event) => {
			const dialogo = evento.target as HTMLDialogElement;
			// Quem segura (nota aberta, portões da conta) decide sozinho.
			if ('segura' in dialogo.dataset) {
				evento.preventDefault();
				return;
			}
			if (reduzMovimento()) return;
			evento.preventDefault();
			dialogo.close();
		};
		document.addEventListener('cancel', aoCancelar, true);
		return () => {
			HTMLDialogElement.prototype.close = fecharNativo;
			document.removeEventListener('cancel', aoCancelar, true);
		};
	});

	// Expansão com altura animada (TabernaculoAltura) para todo
	// details/summary: o conteúdo não empurra o texto de uma vez.
	$effect(() => {
		const aoClicar = (evento: MouseEvent) => {
			const resumo = (evento.target as HTMLElement).closest('summary');
			const detalhes = resumo?.parentElement as HTMLDetailsElement | null;
			if (!resumo || !detalhes || detalhes.tagName !== 'DETAILS') return;
			if (reduzMovimento()) return;
			evento.preventDefault();
			const abrindo = !detalhes.open;
			const alturaFechado = detalhes.offsetHeight;
			if (abrindo) detalhes.open = true;
			const alturaAberto = detalhes.offsetHeight;
			const de = abrindo ? alturaFechado : alturaAberto;
			const para = abrindo ? alturaAberto : alturaFechado;
			detalhes.style.overflow = 'hidden';
			const animacao = detalhes.animate(
				[{ height: `${de}px` }, { height: `${para}px` }],
				{ duration: 200, easing: 'cubic-bezier(0.33, 1, 0.68, 1)' }
			);
			animacao.onfinish = () => {
				if (!abrindo) detalhes.open = false;
				detalhes.style.overflow = '';
			};
		};
		document.addEventListener('click', aoClicar);
		return () => document.removeEventListener('click', aoClicar);
	});

	// Rota e aba com fade direcional (DESIGN.md), inclusive no voltar
	// do navegador, e a capa voando da estante para o sumário e de
	// volta, só a capa. Link direto nasce pronto, sem transição, e
	// capítulo virando fica parado sob o dedo, sem deslize de rota.
	onNavigate((navegacao) => {
		if (!navegacao.from || !navegacao.to) return;
		const de = navegacao.from.url.pathname.replace(base, '') || '/';
		const para = navegacao.to.url.pathname.replace(base, '') || '/';
		if (de === para || ehViradaDeCapitulo(de, para)) return;
		if (reduzMovimento() || !document.startViewTransition) return;
		document.documentElement.dataset.sentido = sentidoDaRota(de, para, navegacao.type);
		const slugDoSumario = para.match(/^\/biblioteca\/([^/]+)\/?$/)?.[1];
		const slugDaVolta = de.match(/^\/biblioteca\/([^/]+)\/?$/)?.[1];
		const slugQueVoa =
			de === '/biblioteca' && slugDoSumario
				? slugDoSumario
				: para === '/biblioteca' && slugDaVolta
					? slugDaVolta
					: null;
		for (const capa of document.querySelectorAll<HTMLElement>('[data-capa-voando]')) {
			const slug = capa.dataset.capaVoando;
			capa.style.viewTransitionName =
				slugQueVoa && slug === slugQueVoa ? `capa-${slug}` : '';
		}
		return new Promise<void>((resolver) => {
			document.startViewTransition(async () => {
				resolver();
				// Navegação cancelada no beforeNavigate rejeita o
				// complete: sem o catch a transição fica esperando e
				// a tela congela no retrato da rota anterior.
				await navegacao.complete.catch(() => {});
				// A capa do destino recebe o mesmo nome para o voo pousar.
				if (slugQueVoa) {
					for (const capa of document.querySelectorAll<HTMLElement>(
						'[data-capa-voando]'
					)) {
						capa.style.viewTransitionName =
							capa.dataset.capaVoando === slugQueVoa ? `capa-${slugQueVoa}` : '';
					}
				}
			});
		});
	});

	// O chat aberto dentro de Conversas é tela por cima do shell no
	// Flutter (/:persona/conversa), sem barra de baixo; a página avisa
	// por evento porque o estado de aberto mora nela.
	let chatAberto = $state(false);
	let barrasOcultas = $state(false);
	let recursos = $state<Recursos>({});
	let foraDoMenu = $state(false);
	let semLimite = $state(false);
	$effect(() => observarRecursosDoApp((r) => (recursos = r)));
	$effect(() => {
		foraDoMenu = conversasForaDoMenu();
		const ouvir = () => (foraDoMenu = conversasForaDoMenu());
		window.addEventListener('tabernaculo:uso-das-conversas', ouvir);
		// Rearma os lembretes na abertura, se ligados (main.dart).
		void rearmarLembretes();
		let cancelar: (() => void) | undefined;
		let tinhaUsuario = false;
		observarUsuario((usuario) => {
			semLimite = usuario?.email?.trim().toLowerCase() === 'felipe.anegrini@gmail.com';
			if (usuario?.email && !semLimite) {
				ehConvidado(usuario.email).then((v) => (semLimite = v)).catch(() => {});
			}
			// Sair cancela e limpa os lembretes deste aparelho.
			if (tinhaUsuario && !usuario) void cancelarLembretesAoSair();
			tinhaUsuario = usuario !== null;
		})
			.then((fn) => (cancelar = fn))
			.catch(() => {});
		return () => {
			window.removeEventListener('tabernaculo:uso-das-conversas', ouvir);
			cancelar?.();
		};
	});
	$effect(() => {
		const ouvir = (evento: Event) => {
			chatAberto = Boolean((evento as CustomEvent<boolean>).detail);
		};
		window.addEventListener('tabernaculo:chat-aberto', ouvir);
		return () => {
			window.removeEventListener('tabernaculo:chat-aberto', ouvir);
		};
	});

	// Entrada uma vez por rota na sessão (TabernaculoEntrada com chave):
	// voltar para uma tela já vista não repete a cascata. A leitura é
	// síncrona na troca de rota e a gravação vem depois, no efeito, para
	// a classe não cortar a entrada que está acontecendo.
	const caminho = $derived.by(() => {
		const bruto = page.url.pathname;
		const semBase = base && bruto.startsWith(base) ? bruto.slice(base.length) : bruto;
		return semBase.length > 1 ? semBase.replace(/\/$/, '') : semBase;
	});
	const jaVista = $derived.by(() => {
		const atual = caminho;
		try {
			return (JSON.parse(sessionStorage.getItem('tabernaculo:rotas-vistas') ?? '[]') as string[]).includes(atual);
		} catch {
			return false;
		}
	});
	$effect(() => {
		try {
			const vistas = JSON.parse(sessionStorage.getItem('tabernaculo:rotas-vistas') ?? '[]') as string[];
			if (!vistas.includes(caminho)) {
				sessionStorage.setItem('tabernaculo:rotas-vistas', JSON.stringify([...vistas, caminho]));
			}
		} catch {}
		if (
			caminho !== '/conversas' &&
			!caminho.startsWith('/charles-spurgeon') &&
			!caminho.startsWith('/felipe-ambrozini')
		)
			chatAberto = false;
	});

	// Link direto não fura o desligamento do painel (redirect do
	// main.dart): livro com a Biblioteca desligada volta para a estante
	// (que mostra o aviso), persona com Conversas desligadas cai na aba.
	$effect(() => {
		if (
			recursos.bibliotecaAtiva === false &&
			((caminho.startsWith('/biblioteca/') && caminho !== '/biblioteca') ||
				caminho.startsWith('/consultar/'))
		) {
			void goto(`${base}/biblioteca`, { replaceState: true });
		} else if (
			recursos.conversasAtivas === false &&
			(caminho.startsWith('/charles-spurgeon') || caminho.startsWith('/felipe-ambrozini'))
		) {
			void goto(`${base}/conversas`, { replaceState: true });
		}
	});

	// Toque no lembrete (?lembrete=manha): abre a leitura respeitando os
	// interruptores e tira o parâmetro da URL, para o próximo toque
	// achar a URL limpa (_abrirLeituraDoLembreteDoLink).
	$effect(() => {
		const chave = page.url.searchParams.get('lembrete');
		if (!chave) return;
		const destino = caminhoDoLembrete(chave);
		const url = new URL(page.url.href);
		url.searchParams.delete('lembrete');
		if (destino) {
			void goto(`${base}${destino}`, { replaceState: true });
		} else {
			history.replaceState(history.state, '', url.href);
		}
	});

	// Barras ao rolar (barras_ao_rolar.dart): nas telas de leitura a
	// barra de cima e a de baixo somem ao rolar para o fim e só voltam
	// no topo ou no fim; já no fim, um gesto novo para o fim esconde de
	// novo. Trocar de tela mostra. No trilho largo ele nunca desce
	// (moldura.dart); só o cabeçalho some.
	const telasDeBarras = $derived(
		caminho === '/biblia' ||
			caminho.startsWith('/biblia/') ||
			caminho === '/devocional' ||
			caminho.startsWith('/devocional/') ||
			caminho === '/biblioteca' ||
			caminho.startsWith('/biblioteca/')
	);
	$effect(() => {
		barrasOcultas = false;
		let ultimo = window.scrollY;
		let escondidasNoFim = false;
		const aoRolar = () => {
			const atual = window.scrollY;
			const fim = document.documentElement.scrollHeight - window.innerHeight;
			if (!telasDeBarras || document.querySelector('dialog[open]')) {
				barrasOcultas = false;
				ultimo = atual;
				return;
			}
			if (atual <= 1) {
				escondidasNoFim = false;
				barrasOcultas = false;
			} else if (fim - atual <= 1) {
				if (!escondidasNoFim) barrasOcultas = false;
				// Gesto novo já no fim: rolagem que tenta passar do fim.
				if (atual > ultimo + 8 && !barrasOcultas) {
					escondidasNoFim = true;
					barrasOcultas = true;
				}
			} else if (atual > ultimo + 4 && fim - atual > 140) {
				barrasOcultas = true;
			}
			if (fim - atual > 2) escondidasNoFim = false;
			ultimo = atual;
		};
		aoRolar();
		window.addEventListener('scroll', aoRolar, { passive: true });
		return () => window.removeEventListener('scroll', aoRolar);
	});
	// Barra oculta não recebe toque, foco nem leitor de tela.
	$effect(() => {
		const estreita = window.matchMedia('(max-width: 719px)').matches;
		for (const elemento of document.querySelectorAll<HTMLElement>(
			'header.barra, header.barra-capitulo, nav.abas'
		)) {
			const ehTrilho = elemento.tagName === 'NAV' && !estreita;
			const oculta = barrasOcultas && telasDeBarras && !ehTrilho;
			elemento.toggleAttribute('inert', oculta);
			if (oculta) elemento.setAttribute('aria-hidden', 'true');
			else elemento.removeAttribute('aria-hidden');
		}
	});

	// Estado e rolagem das abas preservados, no viável do SvelteKit: a
	// última rota de cada aba fica guardada (voltar para a Biblioteca
	// reabre o livro) e a rolagem de cada rota volta ao retornar pela
	// barra. Tocar na aba atual, e sempre na Plano, reseta para a raiz
	// dela (goBranch initialLocation da moldura).
	const memoriaDeAba = new Map<string, string>();
	const rolagemDeRota = new Map<string, number>();

	// Voltar do Android espelhando a seta (Felipe, 01/01/2027): tela
	// com seta e sem tela embaixo na pilha (link direto, F5, abertura
	// que trocou a entrada com replaceState) fechava o PWA, porque o
	// voltar nativo não conhece a reserva da seta. A guarda de
	// lib/voltar.ts planta uma entrada marcada na mesma URL; o voltar
	// estoura essa entrada, o popstate chega sem a marca e daqui vai
	// para a reserva, substituindo a tela, igual à seta. Voltar de
	// uma tela da frente cai na entrada marcada e não desvia: a tela
	// da seta reaparece e o próximo voltar é que estoura a guarda.
	$effect(() => {
		let reservaGuardada = guardaArmada();
		const desouvir = observarReservaDoVoltar((reserva) => {
			if (reserva) reservaGuardada = armarGuardaDoVoltar(reserva) ?? reservaGuardada;
		});
		const aoEstourar = (evento: PopStateEvent) => {
			const marcada = guardaArmada(evento.state);
			if (marcada) {
				// Caiu na guarda vindo da frente: ela continua armada.
				reservaGuardada = marcada;
				return;
			}
			if (!reservaGuardada) return;
			const destino = reservaGuardada;
			reservaGuardada = null;
			void goto(`${base}${destino}`, { replaceState: true });
		};
		window.addEventListener('popstate', aoEstourar);
		return () => {
			desouvir();
			window.removeEventListener('popstate', aoEstourar);
		};
	});
	beforeNavigate(({ from, to }) => {
		if (!from) return;
		const de = from.url.pathname.replace(base, '') || '/';
		pararVozAoSairDoCapitulo(de, to?.url.pathname.replace(base, '') || '/');
		pararVozAoSairDaLeitura(de, to?.url.pathname.replace(base, '') || '/');
		rolagemDeRota.set(de, window.scrollY);
		const abaDe = ['/hoje', '/biblia', '/devocional', '/biblioteca', '/plano', '/conversas'].find(
			(aba) => de === aba || de.startsWith(`${aba}/`) || (aba === '/plano' && de.startsWith('/meus-planos'))
		);
		// Capítulo em consulta é visita a partir da introdução, não
		// leitura da aba Biblioteca: sair dele de volta à introdução
		// não grava o sermão como última rota da Biblioteca, senão
		// tocar na aba depois reabre o sermão citado em vez da
		// estante onde a pessoa estava (Felipe, 01/01/2027).
		if (abaDe && from.url.searchParams.get('consulta') !== '1') memoriaDeAba.set(abaDe, de);
	});
	afterNavigate(({ to, type }) => {
		if (!to) return;
		const abaAtual = abaDaRota(to.url.pathname.replace(base, '') || '/');
		if (abaAtual) {
			try { localStorage.setItem(chaveDaUltimaAba, abaAtual); } catch {}
		}
		// Link para um versículo rola até ele, não ao ponto guardado.
		if (faixaDoEndereco(to.url.searchParams).de) return;
		const para = to.url.pathname.replace(base, '') || '/';
		const rolagem = rolagemDeRota.get(para);
		if (rolagem == null || rolagem <= 0) return;
		// Voltar do Android (popstate) também restaura daqui: a
		// restauração do navegador corta a posição quando o conteúdo
		// ainda está carregando ou expandindo, como a introdução
		// aberta de onde se abriu um sermão citado, e a página volta
		// ao topo. Tenta de novo até a altura existir, por pouco
		// tempo, e desiste se a pessoa rolar na mão.
		let tentativas = 0;
		let desistiu = false;
		const desistir = () => (desistiu = true);
		window.addEventListener('touchmove', desistir, { passive: true, once: true });
		window.addEventListener('wheel', desistir, { passive: true, once: true });
		const tentar = () => {
			if (desistiu) return;
			window.scrollTo(0, rolagem);
			tentativas++;
			const alcancavel =
				document.documentElement.scrollHeight - window.innerHeight >= rolagem - 1;
			if (!alcancavel && tentativas < 20) setTimeout(tentar, 50);
			else {
				window.removeEventListener('touchmove', desistir);
				window.removeEventListener('wheel', desistir);
			}
		};
		requestAnimationFrame(tentar);
	});

	// Ordem decidida pelo Felipe em 01/01/2027: Hoje, Bíblia, Plano,
	// Devocional, Biblioteca, Conversas. A aba ativa usa a versão solid quando
	// ela existe (sol, calendário, comentários); Bíblia, pena e livro
	// com marcador são o mesmo desenho nos dois estados.
	const abas = [
		{ href: '/hoje', rotulo: 'Hoje', icone: 'sun', iconeAtivo: 'solidSun' },
		{ href: '/biblia', rotulo: 'Bíblia', icone: 'bookBible', iconeAtivo: 'bookBible' },
		{ href: '/plano', rotulo: 'Plano', icone: 'calendarDays', iconeAtivo: 'solidCalendarDays' },
		{ href: '/devocional', rotulo: 'Devocional', icone: 'featherPointed', iconeAtivo: 'featherPointed' },
		{ href: '/biblioteca', rotulo: 'Biblioteca', icone: 'bookBookmark', iconeAtivo: 'bookBookmark' },
		{ href: '/conversas', rotulo: 'Conversas', icone: 'comments', iconeAtivo: 'solidComments' }
	] as const;

	function ativa(href: string): boolean {
		// Meus planos é a segunda aba de dentro do Plano
		// (abas_do_plano.dart), não uma seção própria: quem está nela, ou
		// num plano aberto a partir dela, continua na aba Plano.
		if (href === '/plano' && (caminho === '/meus-planos' || caminho.startsWith('/meus-planos/'))) {
			return true;
		}
		return caminho === href || caminho.startsWith(`${href}/`);
	}

	// A barra só existe dentro do shell (StatefulShellRoute do Flutter):
	// as seis abas e o que mora dentro delas. A Bíblia aberta
	// (/biblia/livro/capitulo e a introdução) mora dentro da aba Bíblia,
	// como o capítulo que o Flutter troca sem sair da rota /biblia; um
	// plano aberto (/plano/:id, /plano/novo) e Meus planos moram dentro
	// da aba Plano, como as rotas filhas de /plano em main.dart. Em tela
	// larga o trilho fica sempre (moldura.dart); em tela estreita é a
	// barra de baixo que acompanha essas telas. Perfil, Busca, o chat
	// aberto e as demais telas empurradas por cima nascem sem ela.
	const mostrarAbas = $derived(
		!chatAberto &&
			(caminho === '/hoje' ||
				caminho === '/biblia' ||
				caminho.startsWith('/biblia/') ||
				caminho === '/plano' ||
				caminho.startsWith('/plano/') ||
				caminho === '/meus-planos' ||
				caminho.startsWith('/meus-planos/') ||
				caminho === '/conversas' ||
				caminho === '/devocional' ||
				caminho.startsWith('/devocional/') ||
				caminho === '/biblioteca' ||
				caminho.startsWith('/biblioteca/'))
	);

	// Abas que somem: Biblioteca e Conversas desligadas no painel saem
	// da barra, e Conversas sai para quem a tirou do menu, menos
	// enquanto está aberta e para quem tem convite (_destinosNoMenu).
	const abasVisiveis = $derived(
		abas.filter(
			(aba) =>
				(aba.href !== '/biblioteca' || recursos.bibliotecaAtiva !== false) &&
				(aba.href !== '/conversas' ||
					(recursos.conversasAtivas !== false &&
						(!foraDoMenu || semLimite || caminho === '/conversas')))
		)
	);

	// Menu lateral da tela larga: um círculo de destaque segue o
	// ponteiro pelo trilho e, ao sair, assenta no ícone da aba ativa
	// (animação das abas do Muse, pedida pelo Felipe em 01/01/2027).
	// Cada destino tem 64px, com o centro do ícone a 30px do topo do
	// trilho no primeiro e 64px a mais em cada seguinte. No celular o
	// círculo nem existe; com movimento reduzido ele fica parado na
	// aba ativa, sem seguir o ponteiro.
	const indiceDaAbaAtiva = $derived(abasVisiveis.findIndex((aba) => ativa(aba.href)));
	let destaqueDoPonteiro = $state<number | null>(null);
	let relogioDoDestaque: ReturnType<typeof setTimeout> | undefined;
	const centroDoItem = (indice: number) => 30 + indice * 64;
	const centroDoDestaque = $derived(
		destaqueDoPonteiro ??
			(indiceDaAbaAtiva >= 0 ? centroDoItem(indiceDaAbaAtiva) : centroDoItem(0))
	);

	function seguirPonteiroNoTrilho(evento: PointerEvent) {
		if (window.innerWidth < 720 || reduzMovimento()) return;
		clearTimeout(relogioDoDestaque);
		const trilho = (evento.currentTarget as HTMLElement).getBoundingClientRect();
		const primeiro = centroDoItem(0);
		const ultimo = centroDoItem(Math.max(abasVisiveis.length - 1, 0));
		destaqueDoPonteiro = Math.min(
			ultimo,
			Math.max(primeiro, evento.clientY - trilho.top)
		);
	}

	function assentarDestaqueDoTrilho() {
		clearTimeout(relogioDoDestaque);
		destaqueDoPonteiro = null;
	}

	function soltarPonteiroNoTrilho(evento: PointerEvent) {
		// No toque não há "sair" do trilho: o círculo fica um instante
		// no item tocado e depois assenta na aba que abriu.
		if (evento.pointerType !== 'touch') return;
		clearTimeout(relogioDoDestaque);
		relogioDoDestaque = setTimeout(assentarDestaqueDoTrilho, 260);
	}

	function focarItemDoTrilho(indice: number) {
		if (window.innerWidth < 720 || reduzMovimento()) return;
		clearTimeout(relogioDoDestaque);
		destaqueDoPonteiro = centroDoItem(indice);
	}

	function sairDoFocoDoTrilho(evento: FocusEvent) {
		const destino = evento.relatedTarget as Node | null;
		if (destino && (evento.currentTarget as HTMLElement).contains(destino)) return;
		assentarDestaqueDoTrilho();
	}

	function destinoDaAba(href: string): string {
		if (ativa(href) || href === '/plano') return href;
		return memoriaDeAba.get(href) ?? href;
	}

	// Trocar de aba para a voz (menos pausada) e fecha folhas abertas,
	// que moram no Navigator da aba no Flutter e reapareceriam ao
	// voltar para ela (moldura._irParaAba).
	function aoTrocarDeAba(href: string) {
		if (ativa(href)) {
			rolagemDeRota.delete(href);
			memoriaDeAba.delete(href);
			window.scrollTo({ top: 0, behavior: reduzMovimento() ? 'auto' : 'smooth' });
			return;
		}
		pararVozAoTrocarDeAba();
		for (const folha of document.querySelectorAll<HTMLDialogElement>('dialog[open]')) {
			folha.close();
		}
		barrasOcultas = false;
	}

	// Arrastar na horizontal sobre a barra troca de aba, sem dar a
	// volta nas pontas (_aoArrastarNaBarra: velocidade de 250px/s).
	let arrastoBarra: { x: number; y: number; em: number } | null = null;
	// O clique que o navegador dispara ao soltar o dedo depois do
	// arrasto cairia no destino sob o dedo e desfaria a troca de aba.
	let ignorarCliqueBarraAte = 0;
	function aoTocarBarra(evento: TouchEvent) {
		const toque = evento.touches[0];
		arrastoBarra = { x: toque.clientX, y: toque.clientY, em: performance.now() };
	}
	function aoSoltarBarra(evento: TouchEvent) {
		if (!arrastoBarra) return;
		const toque = evento.changedTouches[0];
		const dx = toque.clientX - arrastoBarra.x;
		const dy = toque.clientY - arrastoBarra.y;
		const velocidade = (dx / Math.max(performance.now() - arrastoBarra.em, 1)) * 1000;
		arrastoBarra = null;
		if (Math.abs(velocidade) < 250 || Math.abs(dy) * 2.5 > Math.abs(dx)) return;
		const atual = abasVisiveis.findIndex((aba) => ativa(aba.href));
		const destino = abasVisiveis[atual + (dx > 0 ? 1 : -1)];
		if (atual < 0 || !destino) return;
		ignorarCliqueBarraAte = Date.now() + 700;
		aoTrocarDeAba(destino.href);
		void goto(`${base}${destinoDaAba(destino.href)}`);
	}
</script>

<PortoesDaConta />
<Aviso />
<FolhaDeEntrar />
<InstalarComoApp />
<ArrastarParaRecarregar />
<main class={{ 'sem-abas': !mostrarAbas, 'sem-entrada': jaVista, 'barras-ocultas': barrasOcultas && telasDeBarras }}>
	{#if esqueletoDaAba}
		<!-- Esqueleto da última aba enquanto ela carrega atrás da abertura. -->
		<div class="pagina" aria-hidden="true">
			<section class="cartao"><Esqueleto linhas={4} /></section>
			<section class="cartao"><Esqueleto linhas={4} /></section>
			<section class="cartao"><Esqueleto linhas={3} /></section>
		</div>
	{:else}
		{@render children()}
	{/if}
</main>


{#if mostrarAbas}
<nav
	class={{
		abas: true,
		ocultas: barrasOcultas && telasDeBarras,
		'destaque-visivel': indiceDaAbaAtiva >= 0 || destaqueDoPonteiro !== null
	}}
	aria-label="Seções do Tabernáculo"
	style="--abas: {abasVisiveis.length}; --destaque-y: {centroDoDestaque}px"
	ontouchstart={aoTocarBarra}
	ontouchend={aoSoltarBarra}
	onpointermove={seguirPonteiroNoTrilho}
	onpointerdown={seguirPonteiroNoTrilho}
	onpointerup={soltarPonteiroNoTrilho}
	onpointerleave={assentarDestaqueDoTrilho}
	onpointercancel={assentarDestaqueDoTrilho}
	onfocusout={sairDoFocoDoTrilho}
	onclickcapture={(evento) => {
		if (Date.now() < ignorarCliqueBarraAte) {
			evento.preventDefault();
			evento.stopPropagation();
		}
	}}
>
	<span class="destaque-lateral" aria-hidden="true"></span>
	{#each abasVisiveis as aba, indice (aba.href)}
		<a
			href="{base}{destinoDaAba(aba.href)}"
			class={['aba-' + aba.href.slice(1), { ativa: ativa(aba.href) }]}
			aria-current={ativa(aba.href) ? 'page' : undefined}
			onclick={() => aoTrocarDeAba(aba.href)}
			onfocus={() => focarItemDoTrilho(indice)}
		>
			<span class="indicador">
				<Icone nome={ativa(aba.href) ? aba.iconeAtivo : aba.icone} tamanho={24} />
			</span>
			<span class="rotulo-aba">{aba.rotulo}</span>
		</a>
	{/each}
</nav>
{/if}

<style>
	/* Fora do shell não há barra para o conteúdo passar por baixo: o
	   respiro de baixo volta aos 32 da largura de leitura, em vez dos
	   112 que reservam a barra. */
	main.sem-abas :global(.pagina) {
		padding-bottom: 32px;
	}
	/* NavigationBar do Flutter (moldura.dart + navigationBarTheme):
	   80px de altura, fundo surfaceContainer, sem sombra nem desfoque;
	   indicador em pílula de 64x32 no traço a 45% atrás do ícone de 24,
	   4px até o rótulo Montserrat 11/600; ativo no secondary, inativo
	   no onSurfaceVariant. O recorte de baixo do sistema soma por fora
	   dos 80, como a SafeArea de dentro do NavigationBar. */
	.abas {
		position: fixed;
		inset: auto 0 0;
		z-index: 10;
		display: grid;
		grid-template-columns: repeat(var(--abas, 6), minmax(0, 1fr));
		height: calc(80px + env(safe-area-inset-bottom));
		padding-bottom: env(safe-area-inset-bottom);
		background: var(--superficie);
	}

	.abas a {
		display: flex;
		flex-direction: column;
		align-items: center;
		justify-content: center;
		gap: 4px;
		color: var(--texto-suave);
		text-decoration: none;
		-webkit-tap-highlight-color: transparent;
	}

	/* Overlay do tema (toqueImediato): hover 5%, foco 8%, pressionado 12%
	   do primary, sem esperar a tela seguinte. */
	.abas a:hover {
		background: rgb(from var(--metal) r g b / 0.05);
	}

	.abas a:focus-visible {
		background: rgb(from var(--metal) r g b / 0.08);
		outline: 1px solid var(--metal); outline-offset: -1px;
	}

	.abas a:active {
		background: rgb(from var(--metal) r g b / 0.12);
	}

	.indicador {
		display: grid;
		place-items: center;
		/* 64 do Material, menos onde seis abas não cabem (abaixo de 384px). */
		width: min(64px, 100%);
		height: 32px;
		border-radius: 999px;
		transition: background-color 200ms cubic-bezier(0.33, 1, 0.68, 1);
	}

	.abas a.ativa {
		color: var(--metal-claro);
	}

	.abas a.ativa .indicador {
		background: rgb(from var(--traco) r g b / 0.45);
	}

	/* O círculo só existe no trilho lateral; na barra de baixo o
	   indicador continua a pílula de sempre. */
	.destaque-lateral {
		display: none;
	}

	/* O rótulo encolhe só o bastante para o mais longo caber numa linha
	   (o _rotuloQueCabeNaBarra da moldura): a 390px cada destino tem
	   65px e "Devocional" a 11px já mede 64px. */
	.rotulo-aba {
		font-size: min(11px, 2.82vw);
		font-weight: 600;
		line-height: 14px;
		white-space: nowrap;
	}

	/* Tela larga (>= 720, o telaLarga da moldura): NavigationRail de
	   72px encostado à esquerda, altura inteira, com o VerticalDivider
	   de 1px no outline a 40%; indicador de 56x32, rótulo 12/600,
	   destinos a partir do topo. O corpo anda 73px para o lado, como
	   o Row da moldura, em vez de passar por baixo do trilho. */
	@media (min-width: 720px) {
		main:not(.sem-abas) {
			margin-left: 73px;
		}

		.abas {
			inset: 0 auto 0 0;
			grid-template-columns: 72px;
			align-content: start;
			width: 73px;
			height: auto;
			padding: 8px 0;
			border-right: 1px solid var(--divisor);
		}

		.abas a {
			position: relative;
			z-index: 1;
			height: 64px;
		}

		/* Sem retângulo de hover no trilho: quem mostra onde o
		   ponteiro está é o círculo deslizando atrás do ícone. */
		.abas a:hover,
		.abas a:active {
			background: transparent;
		}

		.abas a:focus-visible {
			background: transparent;
		}

		/* Círculo de couro e ouro atrás do ícone: segue o ponteiro
		   com um atraso curto, que é o deslize, e assenta no item
		   ativo ao sair. A pílula do indicador sai daqui para não
		   dobrar o destaque. */
		.destaque-lateral {
			position: absolute;
			z-index: 0;
			top: 0;
			left: 12px;
			display: block;
			width: 48px;
			height: 48px;
			border: 1px solid rgb(from var(--metal) r g b / 0.35);
			border-radius: 50%;
			background: rgb(from var(--traco) r g b / 0.45);
			box-shadow: 0 2px 10px rgb(from var(--metal) r g b / 0.18);
			opacity: 0;
			pointer-events: none;
			transform: translateY(calc(var(--destaque-y, 30px) - 24px));
			transition:
				transform 240ms cubic-bezier(0.33, 1, 0.68, 1),
				opacity 180ms ease;
		}

		.abas.destaque-visivel .destaque-lateral {
			opacity: 1;
		}

		.abas a.ativa .indicador {
			background: transparent;
		}

		/* Ao passar, focar ou tocar, a luz dourada acende atrás do
		   item e o ícone ganha vida com a animação dele, a do seu
		   desenho e do conteúdo da aba, sem marca genérica igual
		   para todos. Na saída tudo apaga suave, pela mesma
		   transição. */
		.abas a {
			transition: color 200ms ease;
		}

		.abas a::before {
			position: absolute;
			z-index: -1;
			inset: 2px 4px;
			border-radius: 18px;
			background: radial-gradient(
				circle at 50% 34%,
				rgb(from var(--metal) r g b / 0.38),
				rgb(from var(--traco) r g b / 0.18) 38%,
				transparent 70%
			);
			content: '';
			opacity: 0;
			transform: scale(0.82);
			transition:
				opacity 260ms ease,
				transform 260ms cubic-bezier(0.33, 1, 0.68, 1);
			pointer-events: none;
		}

		.abas a:is(:hover, :focus-visible, :active) {
			color: var(--metal-claro);
		}

		.abas a:is(:hover, :focus-visible, :active)::before {
			opacity: 1;
			transform: scale(1);
		}

		.indicador {
			position: relative;
		}

		.indicador > :global(svg) {
			transition:
				transform 240ms cubic-bezier(0.33, 1, 0.68, 1),
				filter 240ms ease;
		}

		.abas a:is(:hover, :focus-visible, :active) .indicador > :global(svg) {
			filter: drop-shadow(0 0 6px rgb(from var(--metal) r g b / 0.65));
		}

		/* Hoje: o sol gira e acende. */
		.abas a.aba-hoje:is(:hover, :focus-visible, :active) .indicador > :global(svg) {
			transform: rotate(28deg) scale(1.12);
		}

		/* Bíblia: o livro abre a partir da lombada, capa virando
		   para a esquerda como quem abre para ler. */
		.abas a.aba-biblia .indicador > :global(svg) {
			transform-origin: left center;
		}

		.abas a.aba-biblia:is(:hover, :focus-visible, :active) .indicador > :global(svg) {
			transform: perspective(120px) rotateY(-32deg) skewY(-3deg) scale(1.1);
		}

		/* Plano: um quadrado do calendário é marcado, o dia do
		   plano acendendo em ouro dentro da grade. */
		.abas a.aba-plano:is(:hover, :focus-visible, :active) .indicador > :global(svg) {
			transform: scale(1.08);
		}

		.abas a.aba-plano .indicador::after {
			position: absolute;
			top: 18px;
			left: 30px;
			width: 5px;
			height: 5px;
			border-radius: 1px;
			background: var(--metal-claro);
			box-shadow: 0 0 5px rgb(from var(--metal) r g b / 0.8);
			content: '';
			opacity: 0;
			transform: scale(0.3);
			transition:
				opacity 200ms ease,
				transform 220ms cubic-bezier(0.34, 1.56, 0.64, 1);
			pointer-events: none;
		}

		.abas a.aba-plano:is(:hover, :focus-visible, :active) .indicador::after {
			opacity: 1;
			transform: scale(1);
		}

		/* Devocional: a pena escreve, deslizando e inclinando, e o
		   traço da escrita nasce embaixo dela. */
		.abas a.aba-devocional:is(:hover, :focus-visible, :active) .indicador > :global(svg) {
			transform: translate(3px, -2px) rotate(-14deg);
		}

		.abas a.aba-devocional .indicador::after {
			position: absolute;
			bottom: 3px;
			left: 18px;
			width: 20px;
			height: 2px;
			border-radius: 999px;
			background: var(--metal-claro);
			content: '';
			opacity: 0;
			transform: scaleX(0);
			transform-origin: left center;
			transition:
				opacity 200ms ease,
				transform 260ms cubic-bezier(0.33, 1, 0.68, 1);
			pointer-events: none;
		}

		.abas a.aba-devocional:is(:hover, :focus-visible, :active) .indicador::after {
			opacity: 1;
			transform: scaleX(1);
		}

		/* Biblioteca: o livro também abre, capa virando para a
		   direita, o outro lado da Bíblia. */
		.abas a.aba-biblioteca .indicador > :global(svg) {
			transform-origin: right center;
		}

		.abas a.aba-biblioteca:is(:hover, :focus-visible, :active) .indicador > :global(svg) {
			transform: perspective(120px) rotateY(32deg) skewY(3deg) scale(1.1);
		}

		/* Conversas: os balões saltam e bolhas de pensamento sobem
		   do canto, como quem está pensando a resposta. */
		.abas a.aba-conversas .indicador > :global(svg) {
			transform-origin: bottom left;
		}

		.abas a.aba-conversas:is(:hover, :focus-visible, :active) .indicador > :global(svg) {
			transform: scale(1.12) rotate(4deg);
		}

		.abas a.aba-conversas .indicador::after {
			position: absolute;
			top: 1px;
			right: 10px;
			width: 7px;
			height: 7px;
			border: 1.5px solid var(--metal-claro);
			border-radius: 50%;
			box-shadow: -6px 6px 0 -2px var(--metal-claro);
			content: '';
			opacity: 0;
			transform: translateY(4px) scale(0.5);
			transition:
				opacity 220ms ease,
				transform 260ms cubic-bezier(0.34, 1.56, 0.64, 1);
			pointer-events: none;
		}

		.abas a.aba-conversas:is(:hover, :focus-visible, :active) .indicador::after {
			opacity: 1;
			transform: translateY(0) scale(1);
		}

		.indicador {
			width: 56px;
		}

		.rotulo-aba {
			font-size: 12px;
			line-height: 16px;
		}
	}

	@media (prefers-reduced-motion: reduce) {
		.indicador,
		.destaque-lateral,
		.abas a,
		.abas a::before,
		.indicador > :global(svg) {
			transition: none;
		}

		.abas a:is(:hover, :focus-visible, :active) .indicador > :global(svg),
		.abas a:is(:hover, :focus-visible, :active)::before,
		.abas a .indicador::after {
			transform: none;
			transition: none;
		}

		.abas a .indicador::after {
			opacity: 0;
		}
	}
	.abas { transition: transform 200ms cubic-bezier(0.33, 1, 0.68, 1); } .abas.ocultas { transform: translateY(110%); }
	/* Cabeçalho some junto, recortado por cima; no trilho largo a barra
	   de abas fica, só o cabeçalho desce. */
	main.barras-ocultas :global(header.barra),
	main.barras-ocultas :global(header.barra-capitulo) {
		transform: translateY(-110%);
	}
	/* As seções da Biblioteca grudam embaixo da barra: com ela oculta,
	   sobem juntas para o topo. Paradas a 56px, o conteúdo vazava por
	   cima delas e parecia que o arrasto as arrastava junto. */
	main.barras-ocultas :global(.abas-secao) {
		transform: translateY(calc(-56px - env(safe-area-inset-top)));
	}
	main :global(header.barra),
	main :global(header.barra-capitulo) {
		transition: transform 200ms cubic-bezier(0.33, 1, 0.68, 1);
	}
	@media (min-width: 720px) {
		.abas.ocultas { transform: none; }
	}
	@media (prefers-reduced-motion: reduce) {
		.abas, main :global(header.barra), main :global(header.barra-capitulo), main :global(.abas-secao) { transition: none; }
	}
</style>
