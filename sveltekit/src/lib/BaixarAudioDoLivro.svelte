<script lang="ts">
	// Baixar/apagar o áudio do livro no seletor (seletor_de_livro.dart do
	// Flutter): acima da grade de capítulos, centralizado. Some sem
	// áudio disponível, com o Ouvir desligado ou sem Cache Storage. Os
	// arquivos moram no mesmo cache tabernaculo-audios do resto do app.
	import Icone from '#lib/Icone.svelte';
	import type { LivroCanon } from '#lib/dados.ts';
	import { observarRecursosDoApp } from '#lib/recursos.ts';

	let { livro }: { livro: LivroCanon } = $props();

	const baseAudio = (import.meta.env.VITE_AUDIO_BASE_URL as string | undefined)?.replace(/\/$/, '');
	const suportado =
		typeof window !== 'undefined' && 'caches' in window && Boolean(baseAudio);

	let ouvirAtivo = $state(true);
	$effect(() =>
		observarRecursosDoApp((recursos) => (ouvirAtivo = recursos.ouvirTextosAtivo !== false))
	);

	let disponivel = $state<boolean | null>(null);
	let tamanhoMb = $state<number | null>(null);
	let baixados = $state(0);
	let baixando = $state(false);
	let erro = $state('');
	let parar = false;
	let confirmacao: HTMLDialogElement | undefined = $state();

	const urls = $derived(
		Array.from(
			{ length: livro.capitulos },
			(_, i) => `${baseAudio}/biblia/${livro.slug}/${i + 1}.mp3`
		)
	);
	const pronto = $derived(baixados >= livro.capitulos && livro.capitulos > 0);

	async function conferir(slug: string, capitulos: number) {
		disponivel = null;
		tamanhoMb = null;
		baixados = 0;
		erro = '';
		if (!suportado) return;
		const cache = await caches.open('tabernaculo-audios');
		let quantos = 0;
		for (let capitulo = 1; capitulo <= capitulos; capitulo++) {
			if (await cache.match(`${baseAudio}/biblia/${slug}/${capitulo}.mp3`)) quantos++;
		}
		if (livro.slug !== slug) return;
		baixados = quantos;
		if (quantos >= capitulos) {
			disponivel = true;
			return;
		}
		// Disponibilidade e tamanho estimado pela amostra do primeiro
		// capítulo; sem resposta, o controle some em vez de prometer.
		try {
			const resposta = await fetch(`${baseAudio}/biblia/${slug}/1.mp3`, { method: 'HEAD' });
			if (livro.slug !== slug) return;
			disponivel = resposta.ok;
			const bytes = Number(resposta.headers.get('content-length') ?? 0);
			tamanhoMb = bytes > 0 ? (bytes * capitulos) / (1024 * 1024) : null;
		} catch {
			if (livro.slug === slug) disponivel = false;
		}
	}

	$effect(() => {
		void conferir(livro.slug, livro.capitulos);
	});

	async function baixar() {
		if (baixando || !suportado) return;
		baixando = true;
		parar = false;
		erro = '';
		try {
			const cache = await caches.open('tabernaculo-audios');
			for (const url of urls) {
				if (parar) break;
				if (!(await cache.match(url))) await cache.add(url);
				baixados = Math.min(baixados + 1, livro.capitulos);
			}
		} catch {
			erro = 'O download parou. Confira a internet e o espaço livre no aparelho.';
		} finally {
			baixando = false;
			void conferir(livro.slug, livro.capitulos);
		}
	}

	async function apagar() {
		confirmacao?.close();
		if (!suportado) return;
		const cache = await caches.open('tabernaculo-audios');
		for (const url of urls) await cache.delete(url);
		baixados = 0;
		void conferir(livro.slug, livro.capitulos);
	}

	function formatarMb(valor: number): string {
		return valor.toFixed(1).replace('.', ',');
	}
</script>

{#if suportado && ouvirAtivo && disponivel}
	<div class="baixar-audio">
		{#if baixando}
			<span class="estado">
				<Icone nome="download" tamanho={16} />
				Baixando o áudio ({baixados} de {livro.capitulos})
			</span>
			<span
				class="trilho"
				role="progressbar"
				aria-label="Download do áudio de {livro.nome}"
				aria-valuemin="0"
				aria-valuemax="100"
				aria-valuenow={Math.round((baixados / livro.capitulos) * 100)}
			>
				<span class="preenchido" style="width: {(baixados / livro.capitulos) * 100}%"></span>
			</span>
			<button class="botao-quieto" type="button" onclick={() => (parar = true)}>Parar</button>
		{:else if pronto}
			<span class="estado">
				<Icone nome="circleCheck" tamanho={16} />
				Áudio neste navegador, toca sem internet
			</span>
			<button class="botao-quieto" type="button" onclick={() => confirmacao?.showModal()}>
				<Icone nome="trash" tamanho={16} />
				Apagar
			</button>
		{:else}
			<button class="botao-quieto" type="button" onclick={baixar}>
				<Icone nome="download" tamanho={16} />
				{baixados > 0
					? `Continuar o download (${baixados} de ${livro.capitulos})`
					: `Baixar o áudio${tamanhoMb ? ` · ~${formatarMb(tamanhoMb)} MB` : ''}`}
			</button>
		{/if}
		{#if erro}<p class="erro" role="alert">{erro}</p>{/if}
	</div>

	<dialog
		class="confirmacao"
		bind:this={confirmacao}
		aria-label="Apagar o áudio de {livro.nome}?"
		onclick={(evento) => {
			if (evento.target === confirmacao) confirmacao?.close();
		}}
	>
		<h2>Apagar o áudio de {livro.nome}?</h2>
		<p>O áudio sai do aparelho e volta a tocar só com internet. Dá para baixar de novo depois.</p>
		<div class="acoes">
			<button class="botao-quieto" type="button" onclick={() => confirmacao?.close()}>Cancelar</button>
			<button class="botao" type="button" onclick={apagar}>Apagar</button>
		</div>
	</dialog>
{/if}

<style>
	.baixar-audio {
		display: flex;
		flex-wrap: wrap;
		align-items: center;
		justify-content: center;
		gap: 4px 8px;
		padding: 4px 0 8px;
		text-align: center;
	}
	.estado {
		display: inline-flex;
		align-items: center;
		gap: 8px;
		font-size: 14px;
		color: var(--texto-suave);
	}
	.trilho {
		display: block;
		width: 160px;
		height: 6px;
		border-radius: 3px;
		background: var(--superficie-alta);
		overflow: hidden;
	}
	.preenchido {
		display: block;
		height: 100%;
		background: var(--metal);
		transition: width 0.25s ease-out;
	}
	.erro {
		flex-basis: 100%;
		margin: 0;
		font-size: 13px;
		color: var(--texto-suave);
	}
	.confirmacao {
		width: min(420px, calc(100vw - 32px));
		padding: 20px;
		border: 1px solid var(--traco);
		border-radius: 14px;
		background: var(--superficie);
		color: var(--texto);
		box-shadow: none;
	}
	.confirmacao::backdrop {
		background: rgb(0 0 0 / 0.54);
	}
	.confirmacao h2 {
		font-size: 19px;
	}
	.confirmacao p {
		margin: 10px 0 0;
		font-size: 15px;
		line-height: 1.6;
	}
	.acoes {
		display: flex;
		justify-content: flex-end;
		gap: 8px;
		margin-top: 16px;
	}
	@media (prefers-reduced-motion: reduce) {
		.preenchido {
			transition: none;
		}
	}
</style>
