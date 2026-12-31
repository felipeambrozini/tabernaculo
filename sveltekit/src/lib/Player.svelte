<script lang="ts">
	// Pílula de voz do Flutter (lib/widgets/botao_de_voz.dart): comprimido
	// raio 30 sobre surfaceContainerHighest, retrato de Spurgeon em repouso,
	// anel do metal tocando ou pausada, velocidade e X dentro da pílula e a
	// linha fina de progresso na borda de baixo. A sessão é global por
	// chave (lib/voz.ts): o mesmo áudio em duas telas mostra o mesmo
	// estado, e a pausada sobrevive à navegação. O botão só aparece com o
	// áudio confirmado (offline em cache ou HEAD remoto); sem rede para
	// checar, aparece o aviso de tentar de novo, menos onde
	// mostrarSemRede é falso (um botão por comentário no capítulo).
	import { base as baseApp } from './base';
	import Icone from '#lib/Icone.svelte';
	import { altura, troca } from '#lib/movimento.ts';
	import { encolherParaCaber } from '#lib/encolher-texto.ts';
	import { observarRecursosDoApp } from '#lib/recursos.ts';
	import {
		alternarVoz,
		disponibilidadeDoAudio,
		encerrarVoz,
		observarVoz,
		proximaVelocidade,
		urlDoAudio,
		type EstadoDaVoz
	} from '#lib/voz.ts';

	let {
		caminho,
		titulo,
		proximo,
		tocarAoAbrir = false,
		oQueOuvir,
		mostrarSemRede = true
	}: {
		caminho: string;
		titulo: string;
		proximo?: string;
		tocarAoAbrir?: boolean;
		oQueOuvir?: string;
		mostrarSemRede?: boolean;
	} = $props();

	const url = $derived(urlDoAudio(caminho));
	let voz = $state<EstadoDaVoz | null>(null);
	let ouvirAtivo = $state(true);
	let disponivel = $state<boolean | null>(null);
	let semRede = $state(false);
	let retratoFalhou = $state(false);
	let conclusaoVista = 0;
	let avisoConclusao = $state('');

	$effect(() => observarRecursosDoApp((r) => (ouvirAtivo = r.ouvirTextosAtivo)));
	$effect(() =>
		observarVoz((estado) => {
			voz = estado;
			if (estado.conclusao && estado.conclusao.em !== conclusaoVista) {
				conclusaoVista = estado.conclusao.em;
				// O aviso de fim é de quem estava ouvindo esta chave: a
				// pílula montada na tela mostra, sem repetir em cada uma
				// das outras que porventura estejam montadas.
				if (estado.conclusao.texto.endsWith(titulo) || titulo === '') {
					avisoConclusao = estado.conclusao.texto;
					setTimeout(() => (avisoConclusao = ''), 6000);
				}
			}
		})
	);

	async function checar() {
		disponivel = null;
		semRede = false;
		const resultado = await disponibilidadeDoAudio(caminho);
		disponivel = resultado === 'existe';
		semRede = resultado === 'sem-rede';
	}
	$effect(() => {
		void caminho;
		void checar();
	});
	$effect(() => {
		if (!tocarAoAbrir) return;
		const timer = setTimeout(() => {
			if (disponivel) void alternarVoz(caminho, titulo, proximo);
		}, 350);
		return () => clearTimeout(timer);
	});

	const minha = $derived(voz?.chave === caminho);
	const tocando = $derived(minha && (voz?.tocando ?? false));
	const pausado = $derived(minha && (voz?.pausado ?? false));
	const preparando = $derived(minha && (voz?.preparando ?? false) && !tocando);
	const repouso = $derived(!tocando && !pausado && !preparando);
	const ouvir = $derived(oQueOuvir ? `Ouvir ${oQueOuvir}` : 'Ouvir');
	const visivel = $derived(
		preparando
			? 'Preparando a voz…'
			: tocando
				? 'O pregador está lendo…'
				: pausado
					? 'Pausado. Toque para retomar.'
					: ouvir
	);
	const rotulo = $derived(
		preparando
			? 'Preparando a voz de Spurgeon. Toque para cancelar.'
			: tocando
				? 'O pregador está lendo. Toque para pausar a leitura.'
				: pausado
					? 'A leitura foi pausada. Toque para retomar.'
					: `${ouvir} na voz de Spurgeon`
	);
	const rotuloVelocidade = $derived(
		`${String(voz?.velocidade ?? 1).replace(/\.0$/, '').replace('.', ',')}x`
	);
	const fracao = $derived(
		minha && voz && voz.duracao > 0
			? Math.min(1, Math.max(0, voz.posicao / voz.duracao))
			: null
	);
	const erro = $derived(minha ? (voz?.erro ?? '') : '');
</script>

{#if url && ouvirAtivo && disponivel}
	<div class={["voz", { ativa: tocando || pausado }]}>
		<div class="linha">
			<button
				class="principal"
				type="button"
				onclick={() => void alternarVoz(caminho, titulo, proximo)}
				aria-pressed={tocando}
				aria-label={rotulo}
				title={tocando
					? 'Pausar a leitura'
					: pausado
						? 'Retomar a leitura'
						: preparando
							? 'Cancelar o preparo'
							: `${ouvir} na voz de Spurgeon`}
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
				{#if preparando}
					<span class="ampulheta" aria-hidden="true">
						<span class="areia areia-inicio"><Icone nome="hourglassStart" tamanho={20} /></span>
						<span class="areia areia-meio"><Icone nome="hourglassHalf" tamanho={20} /></span>
						<span class="areia areia-fim"><Icone nome="hourglassEnd" tamanho={20} /></span>
					</span>
				{:else}
					{#key tocando}<span class="icone" in:troca={{ y: 4 }}>
						<Icone nome={tocando ? 'pause' : 'play'} tamanho={20} />
					</span>{/key}
				{/if}
				{#key visivel}<span class={["rotulo", { aceso: tocando || pausado, repouso }]} in:troca={{ y: 4 }} {@attach encolherParaCaber}>{visivel}</span>{/key}
			</button>
			{#if tocando || pausado}
				<button
					class="velocidade" in:troca={{ x: 8, y: 0 }}
					type="button"
					onclick={proximaVelocidade}
					aria-label="Velocidade da leitura: {rotuloVelocidade}. Toque para mudar."
					title="Velocidade da leitura"
				>
					{rotuloVelocidade}
				</button>
				<button
					class="encerrar" in:troca={{ x: 8, y: 0 }}
					type="button"
					onclick={encerrarVoz}
					aria-label={pausado ? 'Encerrar a leitura pausada' : 'Encerrar a leitura'}
					title={pausado ? 'Encerrar a leitura pausada' : 'Encerrar a leitura'}
				>
					<Icone nome="xmark" tamanho={18} />
				</button>
			{/if}
		</div>
		{#if preparando || tocando || pausado}
			<div class="progresso" aria-hidden="true" transition:altura>
				{#if fracao === null}
					<div class="fio indeterminado"></div>
				{:else}
					<div class="fio" style="width: {fracao * 100}%"></div>
				{/if}
			</div>
		{/if}
	</div>
	{#if erro}
		<p class="erro" aria-live="polite" in:altura>
			{erro}
			<button class="tentar" type="button" onclick={() => void alternarVoz(caminho, titulo, proximo)}>
				Tentar de novo
			</button>
		</p>
	{/if}
	{#if avisoConclusao}<p class="conclusao" aria-live="polite" in:altura>{avisoConclusao}</p>{/if}
{:else if url && ouvirAtivo && semRede && mostrarSemRede}
	<button
		class="sem-rede"
		type="button"
		onclick={() => void checar()}
		aria-label="{ouvir} na voz de Spurgeon, indisponível sem conexão. Toque para tentar de novo"
		title="Sem conexão para checar o áudio. Toque para tentar de novo."
	>
		<Icone nome="plugCircleXmark" tamanho={16} />
		<span>{oQueOuvir ? 'Áudio do comentário sem conexão. Toque para tentar' : 'Sem conexão. Toque para tentar'}</span>
	</button>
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
		transition: border-color 200ms cubic-bezier(0.33, 1, 0.68, 1), background-color 200ms cubic-bezier(0.33, 1, 0.68, 1);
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
		flex: 0 1 auto;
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
	/* Ampulheta do preparo: a areia cai (início, meio, fim) e no fim do
	   ciclo ela vira de cabeça para baixo e recomeça, como a do Flutter. */
	.ampulheta {
		flex: none;
		display: grid;
		place-items: center;
		width: 20px;
		height: 20px;
		color: var(--metal);
		animation: ampulheta-virar 1.8s ease-in-out infinite;
	}
	.ampulheta .areia {
		grid-area: 1 / 1;
		display: grid;
		place-items: center;
		opacity: 0;
	}
	.ampulheta .areia-inicio { animation: areia-inicio 1.8s linear infinite; }
	.ampulheta .areia-meio { animation: areia-meio 1.8s linear infinite; }
	.ampulheta .areia-fim { animation: areia-fim 1.8s linear infinite; }
	@keyframes areia-inicio {
		0%, 37% { opacity: 1; }
		38%, 100% { opacity: 0; }
	}
	@keyframes areia-meio {
		0%, 37% { opacity: 0; }
		38%, 71% { opacity: 1; }
		72%, 100% { opacity: 0; }
	}
	@keyframes areia-fim {
		0%, 71% { opacity: 0; }
		72%, 100% { opacity: 1; }
	}
	@keyframes ampulheta-virar {
		0%, 82% { transform: rotate(0deg); }
		100% { transform: rotate(180deg); }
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
	/* Em repouso o rótulo quebra em até duas linhas em vez de cortar,
	   como o Text do Flutter; com a sessão viva, uma linha e a letra
	   encolhe até caber (encolherParaCaber), reticências só sem jeito:
	   "Pausado. Toque para retomar." não pode virar "Pausado. Toque p…". */
	.rotulo.repouso {
		white-space: normal;
		display: -webkit-box;
		-webkit-line-clamp: 2;
		line-clamp: 2;
		-webkit-box-orient: vertical;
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
			transition: width 300ms cubic-bezier(0.33, 1, 0.68, 1);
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
	.tentar {
		border: 0;
		background: transparent;
		color: var(--metal-claro);
		font: inherit;
		font-weight: 600;
		cursor: pointer;
		padding: 4px;
	}
	.conclusao {
		margin: 8px 0 0;
		font-size: 14px;
		color: var(--texto-suave);
	}
	/* _botaoSemRede: pílula compacta, fio do traço a 35%, toque tenta
	   checar de novo. */
	.sem-rede {
		display: inline-flex;
		align-items: center;
		gap: 6px;
		min-height: 48px;
		padding: 8px 14px;
		border: 1px solid rgb(from var(--traco) r g b / 0.35);
		border-radius: 30px;
		background: var(--superficie-alta);
		color: var(--texto-suave);
		font: inherit;
		font-size: 13px;
		cursor: pointer;
	}
	.sem-rede:hover {
		background: rgb(from var(--metal) r g b / 0.05);
	}
	@media (prefers-reduced-motion: reduce) {
		.voz,
		.fio {
			transition: none;
		}
		.fio.indeterminado {
			animation: none;
		}
		.ampulheta,
		.ampulheta .areia {
			animation: none;
		}
		.ampulheta .areia-inicio {
			opacity: 1;
		}
	}
</style>
