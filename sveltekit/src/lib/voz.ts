// A voz de app inteiro (Voz.instancia do Flutter, lib/dados/voz.dart):
// um player só, sessão por chave (o caminho do MP3), para o botão da
// introdução e o do capítulo mostrarem o mesmo estado do mesmo áudio e
// a sessão pausada sobreviver à navegação entre telas. O <audio> mora
// aqui, fora das páginas: trocar de rota não o desmonta.
import { base as baseApp } from './base.ts';

export type Disponibilidade = 'existe' | 'nao-existe' | 'sem-rede';

export type EstadoDaVoz = {
	chave: string | null;
	titulo: string;
	tocando: boolean;
	pausado: boolean;
	preparando: boolean;
	posicao: number;
	duracao: number;
	velocidade: number;
	erro: string;
	/** Aviso de fim ("Leitura concluída: João 3"), com carimbo para repetir. */
	conclusao: { texto: string; em: number } | null;
	/** Trecho do mini player do versículo: sem pílula na barra. */
	trecho: boolean;
};

const baseAudio = (import.meta.env.VITE_AUDIO_BASE_URL as string | undefined)?.replace(/\/$/, '');

export function urlDoAudio(caminho: string): string | null {
	return baseAudio ? `${baseAudio}/${caminho}` : null;
}

const velocidades = [1, 1.25, 1.5, 1.75, 2];

let estado: EstadoDaVoz = {
	chave: null,
	titulo: '',
	tocando: false,
	pausado: false,
	preparando: false,
	posicao: 0,
	duracao: 0,
	velocidade: 1,
	erro: '',
	conclusao: null,
	trecho: false
};
const ouvintes = new Set<(estado: EstadoDaVoz) => void>();
let audio: HTMLAudioElement | null = null;
let proximoDaSessao: string | undefined;
// Fim do trecho do mini player do versículo: ao alcançar, para sem
// concluir a leitura do capítulo.
let fimDoTrecho: number | null = null;
let encerrando = false;
let versao = 0;

function publicar(mudanca: Partial<EstadoDaVoz>) {
	estado = { ...estado, ...mudanca };
	for (const ouvir of ouvintes) ouvir(estado);
}

// Pausa pedida pelo próprio app (encerrar, trocar de áudio): o evento
// pause que ela gera não é pausa do usuário e não pode virar sessão
// pausada. A bandeira só arma se o áudio estava tocando: pausar quem já
// está pausado não gera evento, e a bandeira armada engolia a pausa
// seguinte do usuário, que ficava com a pílula dizendo "está lendo"
// sobre um áudio parado, sem voltar nunca.
function pausarPeloApp(elemento: HTMLAudioElement) {
	encerrando = !elemento.paused;
	elemento.pause();
}

export function observarVoz(ouvir: (estado: EstadoDaVoz) => void): () => void {
	ouvintes.add(ouvir);
	ouvir(estado);
	return () => ouvintes.delete(ouvir);
}

export function estadoDaVoz(): EstadoDaVoz {
	return estado;
}

function garantirAudio(): HTMLAudioElement {
	if (audio) return audio;
	audio = new Audio();
	audio.preload = 'none';
	try {
		const guardada = Number(localStorage.getItem('tabernaculo:velocidade-voz'));
		if (velocidades.includes(guardada)) estado = { ...estado, velocidade: guardada };
	} catch {}
	audio.addEventListener('playing', () =>
		publicar({ tocando: true, pausado: false, preparando: false, erro: '' })
	);
	audio.addEventListener('waiting', () => {
		if (estado.tocando || estado.preparando) publicar({ preparando: true });
	});
	audio.addEventListener('pause', () => {
		if (encerrando) {
			encerrando = false;
			return;
		}
		// Pausa de fora (tela de bloqueio, fone, interrupção do sistema)
		// também é pausa: a sessão fica pausada e retomável, qualquer
		// que fosse o estado publicado antes dela.
		if (estado.chave && !audio?.ended) {
			publicar({ tocando: false, pausado: true, preparando: false });
		}
	});
	audio.addEventListener('timeupdate', () => {
		const posicao = audio?.currentTime ?? 0;
		if (fimDoTrecho !== null && posicao >= fimDoTrecho) {
			fimDoTrecho = null;
			encerrarVoz();
			return;
		}
		publicar({ posicao });
	});
	audio.addEventListener('durationchange', () => publicar({ duracao: audio?.duration ?? 0 }));
	audio.addEventListener('ended', () => void aoTerminar());
	audio.addEventListener('error', () => {
		if (!estado.chave) return;
		// Erro no meio não mata a sessão: fica pausada onde parou, e o
		// toque retoma recarregando a fonte (ver retomar).
		publicar({
			tocando: false,
			pausado: true,
			preparando: false,
			erro: 'Não foi possível tocar o áudio. Tente de novo em instantes.'
		});
	});
	return audio;
}

// Disponibilidade (disponibilidadeRemota do Flutter): offline em cache
// vale sem rede; remoto confirma com HEAD, 403/404/410 é ausência
// (o Storage responde 403 para objeto ausente sem permissão de listar)
// e o resto é sem-rede, que nunca entra no cache da sessão porque a
// causa pode ser passageira. Confirmado fica guardado por chave.
const cacheDeDisponibilidade = new Map<string, Disponibilidade>();

export async function disponibilidadeDoAudio(caminho: string): Promise<Disponibilidade> {
	const url = urlDoAudio(caminho);
	if (!url) return 'nao-existe';
	const emCache = cacheDeDisponibilidade.get(caminho);
	if (emCache) return emCache;
	try {
		const cache = await caches.open('tabernaculo-audios');
		if (await cache.match(url)) {
			cacheDeDisponibilidade.set(caminho, 'existe');
			return 'existe';
		}
	} catch {}
	try {
		const resposta = await fetch(url, {
			method: 'HEAD',
			signal: AbortSignal.timeout(8000)
		});
		const resultado: Disponibilidade =
			resposta.status === 200
				? 'existe'
				: resposta.status === 403 || resposta.status === 404 || resposta.status === 410
					? 'nao-existe'
					: 'sem-rede';
		if (resultado !== 'sem-rede') cacheDeDisponibilidade.set(caminho, resultado);
		return resultado;
	} catch {
		return 'sem-rede';
	}
}

function sino() {
	try {
		const ctx = new AudioContext();
		const osc = ctx.createOscillator();
		const ganho = ctx.createGain();
		osc.frequency.value = 880;
		ganho.gain.setValueAtTime(0.35 * 0.75 * 0.5, ctx.currentTime);
		ganho.gain.exponentialRampToValueAtTime(0.0001, ctx.currentTime + 0.35);
		osc.connect(ganho).connect(ctx.destination);
		osc.start();
		osc.stop(ctx.currentTime + 0.7);
	} catch {}
}

async function aoTerminar() {
	encerrando = false;
	const chave = estado.chave;
	const titulo = estado.titulo;
	const proximo = proximoDaSessao;
	publicar({ tocando: false, pausado: false, preparando: false, posicao: 0, chave: null, trecho: false });
	if (!chave) return;
	// Contínua (biblia_controlador.aoConcluirAudio): só capítulo da
	// Bíblia com próximo, só com a tela da frente mostrando aquele
	// capítulo, recurso ligado e próximo com áudio confirmado. A troca
	// é navegação do SvelteKit (sem recarregar a página) e o tocar
	// espera a página nova montar o botão dela (?tocar=1).
	const continua =
		document.documentElement.dataset.reproducaoContinua === 'true' ||
		localStorage.getItem('tabernaculo:reproducao-continua') === '1';
	const naFrente = document.visibilityState === 'visible';
	const caminhoAtual = location.pathname.replace(baseApp, '');
	const naTelaDoCapitulo =
		chave.startsWith('biblia/') &&
		!chave.startsWith('biblia/comentarios/') &&
		!chave.startsWith('biblia/introducoes/') &&
		caminhoAtual === `/biblia/${chave.slice('biblia/'.length, -'.mp3'.length)}`;
	if (proximo && continua && naFrente && naTelaDoCapitulo) {
		// O próximo pode levar o contexto do dia na consulta
		// (?plano=...&capitulos=...): o capítulo é o trecho antes dela.
		const [, livro, capituloComConsulta] = proximo.split('/');
		const capitulo = capituloComConsulta?.split('?')[0];
		const proximaChave = `biblia/${livro}/${capitulo}.mp3`;
		if ((await disponibilidadeDoAudio(proximaChave)) === 'existe') {
			if (!matchMedia('(prefers-reduced-motion: reduce)').matches) {
				sino();
				await new Promise((resolver) => setTimeout(resolver, 350));
			}
			try {
				const { goto } = await import('$app/navigation');
				await goto(`${baseApp}${proximo}${proximo.includes('?') ? '&' : '?'}tocar=1`);
				return;
			} catch {
				publicar({
					erro: 'Não foi possível tocar o áudio. Tente de novo em instantes.',
					chave,
					titulo
				});
				return;
			}
		}
	}
	publicar({
		conclusao: {
			texto: titulo ? `Leitura concluída: ${titulo}` : 'Leitura concluída',
			em: Date.now()
		}
	});
}

/** Retoma a sessão pausada de onde parou, recarregando a fonte se ela caiu. */
async function retomar(elemento: HTMLAudioElement): Promise<void> {
	publicar({ erro: '', preparando: true });
	try {
		if (elemento.error || elemento.readyState === 0) {
			const posicao = estado.posicao;
			elemento.load();
			if (posicao > 0) {
				elemento.addEventListener(
					'loadedmetadata',
					() => {
						elemento.currentTime = posicao;
					},
					{ once: true }
				);
			}
		}
		await elemento.play();
	} catch {
		publicar({
			tocando: false,
			pausado: true,
			preparando: false,
			erro: 'Não foi possível tocar o áudio. Tente de novo em instantes.'
		});
	}
}

/** Alterna a sessão da chave: toca, pausa, retoma ou cancela o preparo. */
export async function alternarVoz(
	caminho: string,
	titulo: string,
	proximo?: string
): Promise<void> {
	const url = urlDoAudio(caminho);
	if (!url) return;
	const elemento = garantirAudio();
	if (estado.chave === caminho) {
		if (estado.preparando && !estado.tocando) {
			encerrarVoz();
			return;
		}
		if (estado.tocando) {
			// Parado por baixo do estado (rede caiu, sistema interrompeu
			// sem evento): o toque retoma, não pausa o nada.
			if (elemento.paused) await retomar(elemento);
			else elemento.pause();
			return;
		}
		if (estado.pausado) {
			await retomar(elemento);
			return;
		}
	}
	const minha = ++versao;
	fimDoTrecho = null;
	proximoDaSessao = proximo;
	pausarPeloApp(elemento);
	elemento.src = url;
	elemento.playbackRate = estado.velocidade;
	publicar({
		chave: caminho,
		trecho: false,
		titulo,
		tocando: false,
		pausado: false,
		preparando: true,
		posicao: 0,
		duracao: 0,
		erro: ''
	});
	try {
		await elemento.play();
		if (minha !== versao) return;
		if ('mediaSession' in navigator) {
			navigator.mediaSession.metadata = new MediaMetadata({
				title: titulo,
				artist: 'Tabernáculo',
				album: 'Leitura em voz alta'
			});
			navigator.mediaSession.setActionHandler('play', () => void retomar(elemento));
			navigator.mediaSession.setActionHandler('pause', () => elemento.pause());
		}
	} catch {
		if (minha !== versao) return;
		publicar({
			tocando: false,
			preparando: false,
			erro: 'Não foi possível tocar o áudio. Tente de novo em instantes.'
		});
	}
}

/**
 * Mini player do versículo: toca só o trecho [inicio, fim] do áudio do
 * capítulo, nas marcas de tempo geradas das pausas entre versículos.
 * A chave leva o versículo para não confundir com a sessão do capítulo.
 */
export async function alternarTrecho(
	caminho: string,
	titulo: string,
	inicio: number,
	fim: number
): Promise<void> {
	const url = urlDoAudio(caminho);
	if (!url) return;
	const elemento = garantirAudio();
	const chave = `${caminho}#${inicio}`;
	if (estado.chave === chave) {
		if (estado.tocando && !elemento.paused) elemento.pause();
		else await retomar(elemento);
		return;
	}
	const minha = ++versao;
	fimDoTrecho = fim;
	proximoDaSessao = undefined;
	pausarPeloApp(elemento);
	if (!elemento.src.endsWith(caminho)) elemento.src = url;
	elemento.playbackRate = estado.velocidade;
	publicar({
		chave,
		trecho: true,
		titulo,
		tocando: false,
		pausado: false,
		preparando: true,
		posicao: inicio,
		erro: ''
	});
	try {
		// preload none: sem load() os metadados nunca chegam e o
		// primeiro toque ficava esperando para sempre.
		if (elemento.readyState === 0) elemento.load();
		if (elemento.readyState === 0) {
			await new Promise<void>((resolver) =>
				elemento.addEventListener('loadedmetadata', () => resolver(), { once: true })
			);
		}
		if (minha !== versao) return;
		elemento.currentTime = inicio;
		await elemento.play();
	} catch {
		if (minha !== versao) return;
		fimDoTrecho = null;
		publicar({
			tocando: false,
			preparando: false,
			erro: 'Não foi possível tocar o áudio. Tente de novo em instantes.'
		});
	}
}

export function encerrarVoz() {
	if (!audio || !estado.chave) return;
	versao++;
	pausarPeloApp(audio);
	try {
		audio.currentTime = 0;
	} catch {}
	proximoDaSessao = undefined;
	fimDoTrecho = null;
	publicar({ chave: null, trecho: false, tocando: false, pausado: false, preparando: false, posicao: 0 });
}

/** Trocar de aba para a leitura, menos pausada (moldura._irParaAba). */
/**
 * Sair da tela do capítulo para a leitura dele (Felipe, 01/01/2027):
 * voltar ao sumário do plano, trocar de aba ou abrir outro capítulo
 * não pode deixar o áudio tocando por baixo. Só encerra a sessão
 * daquele capítulo, inteira ou trecho do versículo; áudio de outra
 * tela não é tocado. Ficar no mesmo capítulo, só mudando a consulta
 * do endereço, não para nada.
 */
export function pararVozAoSairDoCapitulo(de: string, para: string) {
	const capitulo = /^\/biblia\/([^/]+)\/(\d+)$/.exec(de);
	if (!capitulo || para === de || !estado.chave) return;
	const chaveDoCapitulo = `biblia/${capitulo[1]}/${capitulo[2]}.mp3`;
	if (estado.chave === chaveDoCapitulo || estado.chave.startsWith(`${chaveDoCapitulo}#`)) {
		encerrarVoz();
	}
}

/**
 * Sair da tela do devocional ou do capítulo da Biblioteca para a
 * leitura dele (Felipe, 01/01/2027), como já acontece no capítulo da
 * Bíblia: trocar de aba, voltar ou abrir outra data não pode deixar
 * o áudio tocando por baixo. Só encerra a sessão daquela tela;
 * ficar nela, só mudando a consulta do endereço, não para nada.
 * A introdução mora dentro de outras telas (capítulo, devocional) e
 * na rota própria: sair de qualquer uma encerra o áudio dela.
 */
export function pararVozAoSairDaLeitura(de: string, para: string) {
	if (para === de || !estado.chave) return;
	const devocional = de === '/devocional' || de.startsWith('/devocional/');
	const biblioteca = /^\/biblioteca\/[^/]+\/\d+$/.test(de);
	if (
		(devocional && estado.chave.startsWith('devocionais/')) ||
		(biblioteca && estado.chave.startsWith('biblioteca/')) ||
		estado.chave.startsWith('biblia/introducoes/')
	) {
		encerrarVoz();
	}
}

export function pararVozAoTrocarDeAba() {
	// Trecho de versículo não vira sessão: trocar de aba encerra, mesmo
	// pausado, para não aparecer o player na barra.
	if (estado.chave && (estado.trecho || !estado.pausado)) encerrarVoz();
}

export function proximaVelocidade() {
	const indice = velocidades.indexOf(estado.velocidade);
	const velocidade = velocidades[(indice + 1) % velocidades.length];
	publicar({ velocidade });
	try {
		localStorage.setItem('tabernaculo:velocidade-voz', String(velocidade));
	} catch {}
	if (audio) audio.playbackRate = velocidade;
}
