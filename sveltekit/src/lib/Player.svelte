<script lang="ts">
	// Pílula de voz do Flutter (lib/widgets/botao_de_voz.dart): comprimido
	// raio 30 sobre surfaceContainerHighest, retrato de Spurgeon em repouso,
	// anel do metal tocando ou pausada, velocidade e X dentro da pílula e a
	// linha fina de progresso na borda de baixo. Os MP3 pré-gerados seguem
	// nos mesmos caminhos relativos do app (lib/dados/voz.dart); a base vem
	// do ambiente do deploy e, sem ela, o botão some e a leitura em texto
	// continua inteira.
	import { base as baseApp } from './base';
	import Icone from '#lib/Icone.svelte';
	import { observarRecursosDoApp } from '#lib/recursos.ts';

	let {
		caminho,
		titulo,
		proximo,
		tocarAoAbrir = false
	}: { caminho: string; titulo: string; proximo?: string; tocarAoAbrir?: boolean } = $props();
	const idDaSessao = Math.random().toString(36).slice(2);

	const baseAudio = (import.meta.env.VITE_AUDIO_BASE_URL as string | undefined)?.replace(/\/$/, '');
	const url = $derived(baseAudio ? `${baseAudio}/${caminho}` : null);
	let audio = $state<HTMLAudioElement | null>(null);
	let tocando = $state(false);
	let pausado = $state(false);
	let preparando = $state(false);
	let erro = $state('');
	let retratoFalhou = $state(false);
	let ouvirAtivo = $state(true);
	$effect(() => observarRecursosDoApp((r) => (ouvirAtivo = r.ouvirTextosAtivo)));
	let encerrando = false;
	let sessao = 0;
	let posicao = $state(0);
	let duracao = $state(0);
	const velocidades = [1, 1.25, 1.5, 1.75, 2];
	let indiceVelocidade = $state(0);
	const velocidade = $derived(velocidades[indiceVelocidade]);
	const rotuloVelocidade = $derived(
		`${String(velocidade).replace(/\.0$/, '').replace('.', ',')}x`
	);
	const fracao = $derived(duracao > 0 ? Math.min(1, Math.max(0, posicao / duracao)) : null);
	const repouso = $derived(!tocando && !pausado && !preparando);
	// Carregando vem antes de tocando: o evento play dispara antes de o
	// áudio chegar, e na primeira vez a pílula dizia "O pregador está
	// lendo" sem som nenhum. Só o playing, com som saindo, vira lendo.
	const visivel = $derived(
		preparando
			? 'Carregando o áudio…'
			: tocando
				? 'O pregador está lendo…'
				: pausado
					? 'Pausado. Toque para retomar.'
					: 'Ouvir'
	);
	const rotulo = $derived(
		preparando
			? 'Carregando o áudio. Toque para cancelar.'
			: tocando
				? 'O pregador está lendo. Toque para pausar a leitura.'
				: pausado
					? 'A leitura foi pausada. Toque para retomar.'
					: 'Ouvir na voz de Spurgeon'
	);

	$effect(() => {
		const guardada = Number(localStorage.getItem('tabernaculo:velocidade-voz'));
		const indice = velocidades.indexOf(guardada);
		if (indice >= 0) indiceVelocidade = indice;
		const aoOutraVoz = (evento: Event) => {
			if ((evento as CustomEvent<string>).detail !== idDaSessao && (tocando || pausado || preparando)) encerrar();
		};
		window.addEventListener('tabernaculo:voz-ativa', aoOutraVoz);
		let timer: ReturnType<typeof setTimeout> | undefined;
		if (tocarAoAbrir) timer = setTimeout(() => void alternar(), 350);
		return () => {
			window.removeEventListener('tabernaculo:voz-ativa', aoOutraVoz);
			if (timer) clearTimeout(timer);
		};
	});

	function sino() {
		try {
			const ctx = new AudioContext();
			const osc = ctx.createOscillator(); const ganho = ctx.createGain();
			osc.frequency.value = 880; ganho.gain.setValueAtTime(0.12, ctx.currentTime);
			ganho.gain.exponentialRampToValueAtTime(0.001, ctx.currentTime + 0.7);
			osc.connect(ganho).connect(ctx.destination); osc.start(); osc.stop(ctx.currentTime + 0.7);
		} catch {}
	}

	async function alternar() {
		if (!audio || !url) return;
		window.dispatchEvent(new CustomEvent('tabernaculo:voz-ativa', { detail: idDaSessao }));
		erro = '';
		try {
			if (preparando) {
				encerrar();
				return;
			}
			if (tocando) {
				audio.pause();
				return;
			}
			if (!audio.src) audio.src = url;
			audio.playbackRate = velocidade;
			preparando = !pausado;
			const minhaSessao = ++sessao;
			await audio.play();
			if (minhaSessao !== sessao) { encerrar(); return; }
			if ('mediaSession' in navigator) {
				navigator.mediaSession.metadata = new MediaMetadata({
					title: titulo,
					artist: 'Tabernáculo',
					album: 'Leitura em voz alta'
				});
				navigator.mediaSession.setActionHandler('play', () => audio?.play());
				navigator.mediaSession.setActionHandler('pause', () => audio?.pause());
				if (proximo) {
					navigator.mediaSession.setActionHandler('nexttrack', () => {
						window.location.href = proximo.startsWith('/') && !proximo.startsWith(baseApp) ? `${baseApp}${proximo}` : proximo;
					});
				}
			}
		} catch {
			erro = 'O áudio não tocou. Confira a conexão e tente de novo.';
			tocando = false;
			preparando = false;
		}
	}

	function encerrar() {
		if (!audio) return;
		sessao++;
		encerrando = true;
		audio.pause();
		audio.currentTime = 0;
		posicao = 0;
		tocando = false;
		pausado = false;
		preparando = false;
	}

	function proximaVelocidade() {
		indiceVelocidade = (indiceVelocidade + 1) % velocidades.length;
		try { localStorage.setItem('tabernaculo:velocidade-voz', String(velocidades[indiceVelocidade])); } catch {}
		if (audio) audio.playbackRate = velocidades[indiceVelocidade];
	}

	function aoTerminar() {
		tocando = false; pausado = false; preparando = false; posicao = 0;
		const continua = document.documentElement.dataset.reproducaoContinua === 'true' ||
			localStorage.getItem('tabernaculo:reproducao-continua') === '1';
		if (proximo && continua) {
			if (!matchMedia('(prefers-reduced-motion: reduce)').matches) sino();
			const destino = proximo.startsWith('/') && !proximo.startsWith(baseApp) ? `${baseApp}${proximo}` : proximo;
			setTimeout(() => { window.location.href = `${destino}?tocar=1`; }, 350);
		}
	}

</script>

{#if url && ouvirAtivo}
	<div class={["voz", { ativa: tocando || pausado }]}>
		<div class="linha">
			<button
				class="principal"
				type="button"
				onclick={alternar}
				aria-pressed={tocando}
				aria-label={rotulo}
				title={tocando
					? 'Pausar a leitura'
					: pausado
						? 'Retomar a leitura'
						: preparando
							? 'Cancelar o preparo'
							: 'Ouvir na voz de Spurgeon'}
			>
				{#if repouso}
					<span class="retrato" aria-hidden="true">
						{#if retratoFalhou}
							<span class="inicial">S</span>
						{:else}
							<img
								src="{baseApp}/capas/spurgeon.webp"
								alt=""
								onerror={() => (retratoFalhou = true)}
							/>
						{/if}
					</span>
				{/if}
				<span class="icone">
					<Icone nome={preparando ? 'hourglassStart' : tocando ? 'pause' : 'play'} tamanho={20} />
				</span>
				<span class={["rotulo", { aceso: tocando || pausado }]}>{visivel}</span>
			</button>
			{#if tocando || pausado}
				<button
					class="velocidade"
					type="button"
					onclick={proximaVelocidade}
					aria-label="Velocidade da leitura: {rotuloVelocidade}. Toque para mudar."
					title="Velocidade da leitura"
				>
					{rotuloVelocidade}
				</button>
				<button
					class="encerrar"
					type="button"
					onclick={encerrar}
					aria-label={pausado ? 'Encerrar a leitura pausada' : 'Encerrar a leitura'}
					title={pausado ? 'Encerrar a leitura pausada' : 'Encerrar a leitura'}
				>
					<Icone nome="xmark" tamanho={18} />
				</button>
			{/if}
		</div>
		{#if preparando || tocando || pausado}
			<div class="progresso" aria-hidden="true">
				{#if fracao === null}
					<div class="fio indeterminado"></div>
				{:else}
					<div class="fio" style="width: {fracao * 100}%"></div>
				{/if}
			</div>
		{/if}
	</div>
	<!-- Baixar para offline não mora na pílula do Flutter: fica nos ajustes. -->
	<audio
		bind:this={audio}
		preload="none"
		onended={aoTerminar}
		onpause={() => { if (encerrando) { encerrando = false; return; } if (tocando) pausado = true; tocando = false; preparando = false; }}
		onplaying={() => { tocando = true; pausado = false; preparando = false; }}
		onwaiting={() => { if (tocando || preparando) preparando = true; }}
		ontimeupdate={() => (posicao = audio?.currentTime ?? 0)}
		ondurationchange={() => (duracao = audio?.duration ?? 0)}
	></audio>
	{#if erro}<p class="erro" aria-live="polite">{erro}</p>{/if}
{/if}

<style>
	/* AnimatedContainer da pílula: fundo alto, raio 30, anel de 1,5 do metal
	   só com a sessão viva (transparente em repouso, sem empurrar o conteúdo). */
	.voz {
		display: inline-flex;
		flex-direction: column;
		max-width: 100%;
		background: var(--superficie-alta);
		border: 1.5px solid transparent;
		border-radius: 30px;
		overflow: hidden;
		transition: border-color 0.2s ease-out;
	}
	.voz.ativa {
		border-color: var(--metal);
	}
	.linha {
		display: flex;
		align-items: center;
		min-height: 48px;
		padding: 6px 16px 6px 6px;
	}
	.principal {
		display: flex;
		align-items: center;
		min-width: 0;
		min-height: 48px;
		padding: 0;
		border: 0;
		border-radius: 30px;
		background: transparent;
		cursor: pointer;
		text-align: left;
	}
	.principal:hover {
		background: rgb(from var(--metal) r g b / 0.05);
	}
	.principal:active {
		background: rgb(from var(--metal) r g b / 0.12);
	}
	/* TabernaculoRetratoDePersona: foto de 38, folga de 4, anel de 1,5. */
	.retrato {
		flex: none;
		display: grid;
		place-items: center;
		width: 49px;
		height: 49px;
		margin-right: 10px;
		border: 1.5px solid var(--metal);
		border-radius: 50%;
	}
	.retrato img {
		width: 38px;
		height: 38px;
		border-radius: 50%;
		object-fit: cover;
		object-position: top center;
	}
	.inicial {
		font-family: 'Cinzel', serif;
		font-size: 16px;
		font-weight: 600;
		color: var(--metal);
	}
	.icone {
		flex: none;
		display: grid;
		place-items: center;
		color: var(--metal);
	}
	/* labelLarge na cor de apoio em repouso, no metal com a sessão viva. */
	.rotulo {
		margin-left: 6px;
		font-size: 14px;
		font-weight: 600;
		line-height: 1.35;
		color: var(--texto-suave);
		white-space: nowrap;
		overflow: hidden;
		text-overflow: ellipsis;
	}
	.rotulo.aceso {
		color: var(--metal);
	}
	.velocidade,
	.encerrar {
		flex: none;
		display: grid;
		place-items: center;
		width: 48px;
		height: 48px;
		margin-left: 6px;
		padding: 0;
		border: 0;
		border-radius: 30px;
		background: transparent;
		cursor: pointer;
	}
	.velocidade {
		font-size: 14px;
		font-weight: 600;
		font-variant-numeric: tabular-nums;
		color: var(--metal);
	}
	.encerrar {
		color: var(--texto-suave);
	}
	.velocidade:hover,
	.encerrar:hover {
		background: rgb(from var(--metal) r g b / 0.05);
	}
	/* _ProgressoDeLeitura: fio de 3 do metal sobre o trilho na cor da página. */
	.progresso {
		height: 3px;
		background: var(--fundo);
	}
	.fio {
		height: 100%;
		background: var(--metal);
		transition: width 0.25s linear;
	}
	.fio.indeterminado {
		width: 40%;
		animation: preparando 1.2s ease-in-out infinite alternate;
	}
	@keyframes preparando {
		from { transform: translateX(0); }
		to { transform: translateX(150%); }
	}
	.erro {
		margin: 8px 0 0;
		font-size: 14px;
		color: var(--erro);
	}
	@media (prefers-reduced-motion: reduce) {
		.voz,
		.fio {
			transition: none;
		}
		.fio.indeterminado {
			animation: none;
		}
	}
</style>
