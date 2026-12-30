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
	conclusao: null
};
const ouvintes = new Set<(estado: EstadoDaVoz) => void>();
let audio: HTMLAudioElement | null = null;
let proximoDaSessao: string | undefined;
let encerrando = false;
let versao = 0;

function publicar(mudanca: Partial<EstadoDaVoz>) {
	estado = { ...estado, ...mudanca };
	for (const ouvir of ouvintes) ouvir(estado);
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
		if (estado.chave && (estado.tocando || estado.preparando)) {
			publicar({ tocando: false, pausado: true, preparando: false });
		}
	});
	audio.addEventListener('timeupdate', () => publicar({ posicao: audio?.currentTime ?? 0 }));
	audio.addEventListener('durationchange', () => publicar({ duracao: audio?.duration ?? 0 }));
	audio.addEventListener('ended', () => void aoTerminar());
	audio.addEventListener('error', () => {
		if (!estado.chave) return;
		publicar({
			tocando: false,
			pausado: false,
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
		ganho.gain.setValueAtTime(0.12, ctx.currentTime);
		ganho.gain.exponentialRampToValueAtTime(0.001, ctx.currentTime + 0.7);
		osc.connect(ganho).connect(ctx.destination);
		osc.start();
		osc.stop(ctx.currentTime + 0.7);
	} catch {}
}

async function aoTerminar() {
	const chave = estado.chave;
	const titulo = estado.titulo;
	const proximo = proximoDaSessao;
	publicar({ tocando: false, pausado: false, preparando: false, posicao: 0, chave: null });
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
		const [, livro, capitulo] = proximo.split('/');
		const proximaChave = `biblia/${livro}/${capitulo}.mp3`;
		if ((await disponibilidadeDoAudio(proximaChave)) === 'existe') {
			if (!matchMedia('(prefers-reduced-motion: reduce)').matches) {
				sino();
				await new Promise((resolver) => setTimeout(resolver, 350));
			}
			try {
				const { goto } = await import('$app/navigation');
				await goto(`${baseApp}${proximo}?tocar=1`);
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
			elemento.pause();
			return;
		}
		if (estado.pausado) {
			publicar({ erro: '' });
			try {
				await elemento.play();
			} catch {
				publicar({ erro: 'Não foi possível tocar o áudio. Tente de novo em instantes.' });
			}
			return;
		}
	}
	const minha = ++versao;
	proximoDaSessao = proximo;
	encerrando = true;
	elemento.pause();
	elemento.src = url;
	elemento.playbackRate = estado.velocidade;
	publicar({
		chave: caminho,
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
			navigator.mediaSession.setActionHandler('play', () => void elemento.play());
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

export function encerrarVoz() {
	if (!audio || !estado.chave) return;
	versao++;
	encerrando = true;
	audio.pause();
	audio.currentTime = 0;
	proximoDaSessao = undefined;
	publicar({ chave: null, tocando: false, pausado: false, preparando: false, posicao: 0 });
}

/** Trocar de aba para a leitura, menos pausada (moldura._irParaAba). */
export function pararVozAoTrocarDeAba() {
	if (estado.chave && !estado.pausado) encerrarVoz();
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
