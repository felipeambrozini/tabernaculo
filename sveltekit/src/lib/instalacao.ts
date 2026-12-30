// Instalar a versão web como app (PWA), igual ao Flutter
// (lib/dados/instalacao.dart e instalacao_web.dart): o navegador decide
// sozinho quando um site pode ser instalado. No Chrome e no Edge ele
// avisa com o evento `beforeinstallprompt`, que o script do app.html
// guarda em `window.convitePraInstalar` antes de o Svelte carregar (o
// evento costuma chegar antes do primeiro quadro, e quem só ouve depois
// de montar perde o convite). Com o convite em mãos, pedir() abre a
// janela de instalação do próprio navegador. Safari e Firefox não
// mandam convite: ali só resta explicar o caminho pelo menu.

export type IconeDoApp = 'claro' | 'escuro';

type Convite = Event & {
	prompt: () => Promise<void>;
	userChoice: Promise<{ outcome: string }>;
};

type Janela = Window & {
	convitePraInstalar?: Convite | null;
	appInstalado?: boolean;
	iconeDoApp?: string;
	querInstalar?: boolean;
};

const ouvintes = new Set<() => void>();
let ouvindo = false;

function avisar() {
	for (const ouvinte of ouvintes) ouvinte();
}

// Os ouvintes do app.html foram registrados antes destes, então quando
// estes rodam as variáveis globais já estão atualizadas.
function ouvirNavegador() {
	if (ouvindo || typeof window === 'undefined') return;
	ouvindo = true;
	window.addEventListener('beforeinstallprompt', avisar);
	window.addEventListener('appinstalled', avisar);
}

/** Avisa quando o convite chega ou some; devolve o cancelamento. */
export function observarInstalacao(ouvinte: () => void): () => void {
	ouvirNavegador();
	ouvintes.add(ouvinte);
	return () => ouvintes.delete(ouvinte);
}

function janela(): Janela | null {
	return typeof window === 'undefined' ? null : (window as Janela);
}

function convite(): Convite | null {
	return janela()?.convitePraInstalar ?? null;
}

// Aberto pelo ícone da tela inicial (Android, Chrome/Edge no computador)
// ou, no iPhone, pelo "Adicionar à Tela de Início"
// (`navigator.standalone`, só do Safari).
function abertoComoApp(): boolean {
	if (typeof window === 'undefined') return true;
	return (
		window.matchMedia('(display-mode: standalone)').matches ||
		window.matchMedia('(display-mode: fullscreen)').matches ||
		window.matchMedia('(display-mode: minimal-ui)').matches ||
		(navigator as Navigator & { standalone?: boolean }).standalone === true
	);
}

/**
 * Faz sentido oferecer a instalação: fora do app já instalado e sem ter
 * acabado de instalar nesta aba. Não depende do convite do navegador:
 * sem convite, o toque mostra o caminho pelo menu, como no Flutter.
 */
export function instalacaoDisponivel(): boolean {
	return !abertoComoApp() && janela()?.appInstalado !== true;
}

/** O navegador mandou o convite, e pedir() abre a janela dele. */
export function temConviteDoNavegador(): boolean {
	return convite() !== null;
}

/**
 * Abre a janela de instalação do navegador. Devolve `true` se a pessoa
 * aceitou. O convite só serve uma vez: depois disso ele some até o
 * navegador mandar outro. Se a janela falhar, lança: quem chama mostra
 * o caminho pelo menu.
 */
export async function pedirInstalacao(): Promise<boolean> {
	const atual = convite();
	if (!atual) return false;
	const win = janela();
	if (win) win.convitePraInstalar = null;
	try {
		await atual.prompt();
		const escolha = await atual.userChoice;
		return escolha.outcome === 'accepted';
	} finally {
		avisar();
	}
}

/**
 * O ícone que a página carregou no manifesto: 'claro' ou 'escuro'. A
 * janela do Chrome não tem seletor, então a escolha é nossa, antes do
 * convite: cada ícone tem o seu manifesto (mesmo id e escopo) e a
 * página entra linkando o escolhido (ver o script do app.html).
 */
export function iconeAtual(): IconeDoApp {
	return janela()?.iconeDoApp === 'claro' ? 'claro' : 'escuro';
}

/** A escolha guardada de uma vez anterior, ou nulo se nunca escolheu. */
export function iconeSalvo(): IconeDoApp | null {
	try {
		const salvo = localStorage.getItem('icone_do_app');
		return salvo === 'claro' || salvo === 'escuro' ? salvo : null;
	} catch {
		return null;
	}
}

/**
 * A página voltou da recarga da escolha do ícone (`?instalar=1`): o
 * passo de instalação reabre sozinho, para o toque não se perder.
 */
export function querContinuarInstalacao(): boolean {
	return janela()?.querInstalar === true;
}

/**
 * Guarda a escolha e recarrega a página já com o manifesto dela,
 * preservando rota e parâmetros, com o sinal de continuar a instalação.
 */
export function aplicarIcone(icone: IconeDoApp) {
	try {
		localStorage.setItem('icone_do_app', icone);
	} catch {
		// Sem armazenamento, o parâmetro da URL carrega a escolha sozinho.
	}
	const url = new URL(window.location.href);
	url.searchParams.set('icone', icone);
	url.searchParams.set('instalar', '1');
	window.location.assign(url.href);
}

/** Tira o sinal de continuar da URL, depois de reabrir o passo. */
export function limparContinuacao() {
	const win = janela();
	if (win) win.querInstalar = false;
	const url = new URL(window.location.href);
	url.searchParams.delete('instalar');
	window.history.replaceState(null, '', url.href);
}

/**
 * No iPhone e no iPad, o Safari só entrega Web Push a site instalado na
 * tela de início (iOS 16.4+), e a permissão só pode ser pedida de
 * dentro do app instalado. Fora dele, ligar os lembretes falha, e a
 * única saída é instalar (lembretesPedemInstalar do Flutter).
 */
// iPadOS se apresenta como Macintosh no UA: o toque (maxTouchPoints)
// separa o iPad do Mac de verdade, que não tem tela sensível ao toque.
export function ehIOS(): boolean {
	if (typeof navigator === 'undefined') return false;
	return (
		/iPhone|iPad|iPod/.test(navigator.userAgent) ||
		(/Macintosh|Mac OS/.test(navigator.userAgent) && navigator.maxTouchPoints > 1)
	);
}

export function lembretesPedemInstalar(): boolean {
	return instalacaoDisponivel() && ehIOS();
}

/** O caminho pelo menu do navegador em cada sistema (passosParaInstalar). */
export function passosParaInstalar(): string[] {
	const agente = typeof navigator === 'undefined' ? '' : navigator.userAgent;
	if (ehIOS()) {
		return [
			'1. Toque em Compartilhar (o quadrado com a seta para cima). Se ele não estiver na barra do navegador, fica no botão de três pontinhos. Vale no Safari, no Chrome e no Edge.',
			'2. Role as opções e toque em Adicionar à Tela de Início.',
			'3. Toque em Adicionar. O Tabernáculo aparece entre os seus apps.',
			'4. Para receber os lembretes, abra o Tabernáculo pelo ícone novo, toque no botão de ajustes dele (os controles deslizantes, no alto da tela) e ligue os lembretes. No iPhone, eles só chegam assim.'
		];
	}
	if (/Android/.test(agente)) {
		return [
			'1. Abra o menu do navegador (os três pontinhos no canto).',
			'2. Toque em Instalar app ou Adicionar à tela inicial.',
			'3. Confirme. O Tabernáculo aparece entre os seus apps.'
		];
	}
	if (/Macintosh|Mac OS/.test(agente)) {
		return [
			'No Chrome ou no Edge, clique no ícone de instalar no fim da barra de endereço, ou procure Instalar Tabernáculo no menu do navegador.',
			'No Safari, abra o menu Arquivo e escolha Adicionar ao Dock.'
		];
	}
	return [
		'No Chrome ou no Edge, clique no ícone de instalar no fim da barra de endereço, ou procure Instalar Tabernáculo no menu do navegador.',
		'O Firefox no computador não instala sites como app.'
	];
}

/**
 * O toque em "Instalar": primeiro a escolha do ícone, depois a janela
 * do navegador ou os passos pelo menu. Quem mostra os diálogos é o
 * InstalarComoApp.svelte, montado uma vez no layout; aqui só o sinal,
 * para o cartão da Hoje, o item de Sobre e os convites da folha de
 * ajustes chamarem do mesmo jeito (instalarComoApp do Flutter).
 */
export function instalarComoApp() {
	window.dispatchEvent(new CustomEvent('tabernaculo:instalar'));
}
