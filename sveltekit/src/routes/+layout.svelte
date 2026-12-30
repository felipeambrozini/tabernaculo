<script lang="ts">
	import { base } from '#lib/base.ts';
	import Icone from '#lib/Icone.svelte';
	import PortoesDaConta from '#lib/PortoesDaConta.svelte';
	import InstalarComoApp from '#lib/InstalarComoApp.svelte';
	import ArrastarParaRecarregar from '#lib/ArrastarParaRecarregar.svelte';
	import { observarRecursosDoApp, type Recursos } from '#lib/recursos.ts';
	import { chaveDaAbertura, diaLocal, esperaDaAbertura } from '#lib/abertura.ts';
	import '../app.css';
	import { page } from '$app/state';
	import type { Snippet } from 'svelte';

	let { children }: { children: Snippet } = $props();

	// A abertura do app.html sai no primeiro quadro montado, como o
	// flutter-first-frame tira a do Flutter: esmaece e some, sem o app
	// esperar a animação dela. Só na primeira vez do dia ela fica até a
	// animação inteira passar e sai nesse instante, sem respiração nem
	// esmaecimento depois, porque a v2 monta rápido demais para ela ser
	// vista; nas próximas, a saída rápida de sempre. O dia só é
	// gravado quando a abertura completa termina de passar: fechar no
	// meio não gasta a vez do dia. Sem armazenamento, sai rápido.
	$effect(() => {
		const abertura = document.getElementById('carregando');
		if (!abertura) return;
		const hoje = diaLocal(new Date());
		let espera = 0;
		try {
			espera = esperaDaAbertura(
				localStorage.getItem(chaveDaAbertura),
				hoje,
				performance.now(),
				window.matchMedia('(prefers-reduced-motion: reduce)').matches
			);
		} catch {
			espera = 0;
		}
		let relogio: ReturnType<typeof setTimeout>;
		const sair = () => {
			try {
				localStorage.setItem(chaveDaAbertura, hoje);
			} catch {}
			if (espera > 0) {
				abertura.remove();
				return;
			}
			abertura.classList.add('saindo');
			relogio = setTimeout(() => abertura.remove(), 250);
		};
		if (espera > 0) {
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

	// O chat aberto dentro de Conversas é tela por cima do shell no
	// Flutter (/:persona/conversa), sem barra de baixo; a página avisa
	// por evento porque o estado de aberto mora nela.
	let chatAberto = $state(false);
	let barrasOcultas = $state(false);
	let recursos = $state<Recursos>({});
	$effect(() => observarRecursosDoApp((r) => (recursos = r)));
	$effect(() => {
		const ouvir = (evento: Event) => {
			chatAberto = Boolean((evento as CustomEvent<boolean>).detail);
		};
		const ouvirRolagem = (evento: Event) => {
			barrasOcultas = Boolean((evento as CustomEvent<boolean>).detail);
		};
		window.addEventListener('tabernaculo:chat-aberto', ouvir);
		window.addEventListener('tabernaculo:barras-ocultas', ouvirRolagem);
		return () => {
			window.removeEventListener('tabernaculo:chat-aberto', ouvir);
			window.removeEventListener('tabernaculo:barras-ocultas', ouvirRolagem);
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
		if (caminho !== '/conversas') chatAberto = false;
	});

	// Mesma ordem, mesmos rótulos e mesmos ícones do Flutter
	// (lib/main.dart, _destinos): a aba ativa usa a versão solid quando
	// ela existe (sol, calendário, comentários); Bíblia, pena e livro
	// com marcador são o mesmo desenho nos dois estados.
	const abas = [
		{ href: '/hoje', rotulo: 'Hoje', icone: 'sun', iconeAtivo: 'solidSun' },
		{ href: '/biblia', rotulo: 'Bíblia', icone: 'bookBible', iconeAtivo: 'bookBible' },
		{ href: '/devocional', rotulo: 'Devocional', icone: 'featherPointed', iconeAtivo: 'featherPointed' },
		{ href: '/biblioteca', rotulo: 'Biblioteca', icone: 'bookBookmark', iconeAtivo: 'bookBookmark' },
		{ href: '/plano', rotulo: 'Plano', icone: 'calendarDays', iconeAtivo: 'solidCalendarDays' },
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
</script>

<PortoesDaConta />
<InstalarComoApp />
<ArrastarParaRecarregar />
<main class={{ 'sem-abas': !mostrarAbas, 'sem-entrada': jaVista }}>
	{@render children()}
</main>

{#if mostrarAbas}
<nav class={{ abas: true, ocultas: barrasOcultas }} aria-label="Seções do Tabernáculo">
	{#each abas.filter((aba) => (aba.href !== '/biblioteca' || recursos.bibliotecaAtiva !== false) && (aba.href !== '/conversas' || recursos.conversasAtivas !== false)) as aba (aba.href)}
		<a
			href="{base}{aba.href}"
			class={{ ativa: ativa(aba.href) }}
			aria-current={ativa(aba.href) ? 'page' : undefined}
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
		grid-template-columns: repeat(6, 1fr);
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
		outline: none;
	}

	.abas a:active {
		background: rgb(from var(--metal) r g b / 0.12);
	}

	.indicador {
		display: grid;
		place-items: center;
		width: 64px;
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
			height: 64px;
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
		.indicador {
			transition: none;
		}
	}
.abas { transition: transform .25s ease; } .abas.ocultas { transform: translateY(110%); } @media (prefers-reduced-motion: reduce) { .abas { transition: none; } }
</style>
