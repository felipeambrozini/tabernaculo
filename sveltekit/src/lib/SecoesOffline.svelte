<script lang="ts">
	// Áudio offline e Textos offline da folha de ajustes
	// (_SecaoAudioOfflineExpansivel e TabernaculoTextosOffline do
	// Flutter), nos mesmos caches que a v2 já usa: áudios em
	// tabernaculo-audios (o da página da obra) e textos no cache do
	// service worker, onde ele já guarda o que foi aberto.
	import Icone from '#lib/Icone.svelte';
	import { base } from '#lib/base.ts';
	import { instalacaoDisponivel, instalarComoApp, observarInstalacao } from '#lib/instalacao.ts';

	let {
		ouvirAtivo = true,
		interpreteAtivo = true
	}: { ouvirAtivo?: boolean; interpreteAtivo?: boolean } = $props();

	const baseAudio = (import.meta.env.VITE_AUDIO_BASE_URL as string | undefined)?.replace(/\/$/, '');
	const suportado = typeof window !== 'undefined' && 'caches' in window;

	type Categoria = { id: string; rotulo: string; doQue: string; caminhos: string[] };
	let categorias = $state<Categoria[]>([]);
	let contagens = $state<Record<string, number>>({});
	let armazenamentoMb = $state(0);
	let baixando = $state('');
	let progresso = $state(0);
	let erro = $state('');
	let cancelar = false;
	let livros = $state<{ slug: string; nome: string; caminhos: string[] }[]>([]);
	let textosBase = $state<string[]>([]);
	let textosAPedido = $state<string[]>([]);
	let textosGuardados = $state(0);
	let baseGuardada = $state(false);
	let confirmacao: HTMLDialogElement | undefined = $state();
	let confirmarApagar: (() => Promise<void>) | null = null;
	let tituloConfirmacao = $state('');
	// "Instalar para guardar o áudio": só enquanto dá para instalar; no
	// PWA já instalado o pedido não faria sentido (folha_de_ajustes.dart).
	let podeInstalar = $state(false);

	const diasDoAno = (() => {
		const dias: string[] = [];
		const meses = [31, 29, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31];
		meses.forEach((total, mes) => {
			for (let dia = 1; dia <= total; dia++) dias.push(`${dia}-${mes + 1}`);
		});
		return dias;
	})();

	async function montarListas() {
		if (categorias.length) return;
		// O cânon e o catálogo só entram quando a seção abre, para não
		// pesar o carregamento de toda tela que tem o botão de ajustes.
		const { canon, catalogo } = await import('#lib/dados.ts');
		const biblia = canon.flatMap((livro) =>
			Array.from({ length: livro.capitulos }, (_, i) => `biblia/${livro.slug}/${i + 1}.mp3`)
		);
		livros = canon.map((livro) => ({
			slug: livro.slug,
			nome: livro.nome,
			caminhos: Array.from(
				{ length: livro.capitulos },
				(_, i) => `biblia/${livro.slug}/${i + 1}.mp3`
			)
		}));
		categorias = [
			{ id: 'biblia', rotulo: 'Bíblia (1.189 capítulos)', doQue: 'da Bíblia', caminhos: biblia },
			{
				id: 'introducao',
				rotulo: 'Introduções (66 livros)',
				doQue: 'das introduções',
				caminhos: canon.map((livro) => `biblia/introducoes/${livro.slug}.mp3`)
			},
			{
				id: 'manha_noite',
				rotulo: 'Manhã e Noite (732)',
				doQue: 'de Manhã e Noite',
				caminhos: diasDoAno.flatMap((dia) => [
					`devocionais/manha_e_noite/manha/${dia}.mp3`,
					`devocionais/manha_e_noite/noite/${dia}.mp3`
				])
			},
			...(interpreteAtivo
				? [
						{
							id: 'interprete',
							rotulo: 'O Intérprete (732)',
							doQue: 'de O Intérprete',
							caminhos: diasDoAno.flatMap((dia) => [
								`devocionais/o_interprete/manha/${dia}.mp3`,
								`devocionais/o_interprete/noite/${dia}.mp3`
							])
						}
					]
				: []),
			{
				id: 'promessas',
				rotulo: 'Promessas de Deus (366)',
				doQue: 'de Promessas de Deus',
				caminhos: diasDoAno.map((dia) => `devocionais/promessas_de_deus/${dia}.mp3`)
			}
		];
		textosBase = [
			...canon.flatMap((livro) =>
				Array.from(
					{ length: livro.capitulos },
					(_, i) => `${base}/dados/biblia/${livro.slug}/${i + 1}.json`
				)
			),
			...canon.map((livro) => `${base}/dados/biblia/introducoes/${livro.slug}.json`),
			...diasDoAno.flatMap((dia) => [
				`${base}/dados/devocionais/manha_noite/${dia}.json`,
				`${base}/dados/devocionais/promessas/${dia}.json`,
				`${base}/dados/devocionais/interprete/${dia}.json`
			])
		];
		textosAPedido = [
			...canon.map((livro) => `${base}/dados/biblia/comentarios/${livro.slug}.json`),
			...catalogo.flatMap((obra) =>
				Array.from(
					{ length: obra.capitulos },
					(_, i) => `${base}/dados/biblioteca/${obra.secao}/${obra.slug}/${i + 1}.json`
				)
			)
		];
		await atualizarContagens();
	}

	async function cacheDeTextos(): Promise<Cache> {
		const chaves = await caches.keys();
		const doServico = chaves.find(
			(chave) => chave.startsWith('tabernaculo-') && chave !== 'tabernaculo-audios'
		);
		return caches.open(doServico ?? 'tabernaculo-textos');
	}

	async function atualizarContagens() {
		if (!suportado) return;
		if (baseAudio) {
			const cache = await caches.open('tabernaculo-audios');
			const pedidos = await cache.keys();
			const urls = new Set(pedidos.map((pedido) => pedido.url));
			const novas: Record<string, number> = {};
			for (const categoria of categorias) {
				novas[categoria.id] = categoria.caminhos.filter((caminho) =>
					urls.has(`${baseAudio}/${caminho}`)
				).length;
			}
			for (const livro of livros) {
				novas[`livro:${livro.slug}`] = livro.caminhos.filter((caminho) =>
					urls.has(`${baseAudio}/${caminho}`)
				).length;
			}
			contagens = novas;
			const respostas = await Promise.all(pedidos.map((pedido) => cache.match(pedido)));
			const bytes = respostas.reduce(
				(soma, resposta) => soma + Number(resposta?.headers.get('content-length') ?? 0),
				0
			);
			armazenamentoMb = bytes / (1024 * 1024);
		}
		const cacheTextos = await cacheDeTextos();
		const caminhosGuardados = new Set<string>();
		for (const pedido of await cacheTextos.keys()) {
			const caminho = new URL(pedido.url).pathname;
			caminhosGuardados.add(caminho);
			const dados = caminho.indexOf('/dados/');
			if (dados >= 0) caminhosGuardados.add(caminho.slice(dados));
		}
		const guardado = (caminho: string) =>
			caminhosGuardados.has(caminho) ||
			caminhosGuardados.has(caminho.slice(caminho.indexOf('/dados/')));
		baseGuardada = textosBase.length > 0 && textosBase.every(guardado);
		textosGuardados = textosAPedido.filter(guardado).length;
	}

	async function baixar(id: string, urls: string[], cache: Cache) {
		baixando = id;
		cancelar = false;
		erro = '';
		let feitos = 0;
		for (const url of urls) {
			if (cancelar) break;
			try {
				if (!(await cache.match(url))) await cache.add(url);
				feitos++;
			} catch {
				erro = 'O download parou. Confira a internet e o espaço livre no aparelho.';
				break;
			}
			progresso = feitos / urls.length;
			if (feitos % 10 === 0) await atualizarContagens();
		}
		baixando = '';
		progresso = 0;
		await atualizarContagens();
	}

	async function baixarAudio(id: string, caminhos: string[]) {
		if (!baseAudio) return;
		await baixar(id, caminhos.map((caminho) => `${baseAudio}/${caminho}`), await caches.open('tabernaculo-audios'));
	}

	async function apagarAudio(caminhos: string[]) {
		if (!baseAudio) return;
		const cache = await caches.open('tabernaculo-audios');
		for (const caminho of caminhos) await cache.delete(`${baseAudio}/${caminho}`);
		await atualizarContagens();
	}

	function pedirConfirmacao(titulo: string, apagar: () => Promise<void>) {
		tituloConfirmacao = titulo;
		confirmarApagar = apagar;
		confirmacao?.showModal();
	}

	$effect(() => {
		podeInstalar = instalacaoDisponivel();
		return observarInstalacao(() => (podeInstalar = instalacaoDisponivel()));
	});
</script>

{#snippet linhaDeAudio(id: string, rotulo: string, doQue: string, caminhos: string[])}
	{const baixados = $derived(contagens[id] ?? 0)}
	{const pronto = $derived(baixados >= caminhos.length && caminhos.length > 0)}
	<div class="linha">
		<span class="linha-texto">
			<span class="linha-titulo">{rotulo}</span>
			{#if baixando === id}
				<span class="progresso" role="progressbar" aria-valuemin={0} aria-valuemax={100} aria-valuenow={Math.round(progresso * 100)}>
					<span class="progresso-fio" style="width: {progresso * 100}%"></span>
				</span>
			{:else}
				<span class="linha-sub">{pronto ? 'Baixado' : `${baixados}/${caminhos.length}`}</span>
			{/if}
		</span>
		{#if pronto}
			<button
				class="icone-acao"
				type="button"
				aria-label="Apagar o áudio {doQue}"
				title="Apagar"
				disabled={baixando !== ''}
				onclick={() => pedirConfirmacao(`Apagar o áudio ${doQue}?`, () => apagarAudio(caminhos))}
			>
				<Icone nome="trash" tamanho={18} />
			</button>
		{:else if baixando === id}
			<button class="botao" type="button" onclick={() => (cancelar = true)}>Parar</button>
		{:else}
			<button
				class="botao botao-primario"
				type="button"
				disabled={baixando !== ''}
				onclick={() => baixarAudio(id, caminhos)}
			>
				{baixados > 0 ? 'Continuar' : 'Baixar'}
			</button>
		{/if}
	</div>
{/snippet}

{#if suportado && ouvirAtivo && baseAudio}
	<details class="expansivel" ontoggle={(evento) => evento.currentTarget.open && montarListas()}>
		<summary>
			<span class="expansivel-icone"><Icone nome="headphones" tamanho={18} /></span>
			<span class="linha-texto">
				<span class="linha-titulo">Áudio offline</span>
				<span class="linha-sub">Baixe para ouvir sem internet</span>
			</span>
			<span class="expansivel-seta"><Icone nome="chevronDown" tamanho={18} /></span>
		</summary>
		<div class="expansivel-corpo">
			<h3 class="secao-titulo">Áudio offline</h3>
			<p class="secao-texto">
				O áudio baixado toca sem internet, guardado neste navegador. Baixe a Bíblia inteira ou só
				alguns livros. Para os livros da Biblioteca, use o botão na página de cada livro.
			</p>
			{#if podeInstalar}
				<button
					class="linha"
					type="button"
onclick={instalarComoApp}
				>
					<span class="linha-texto">
						<span class="linha-titulo">Instalar para guardar o áudio</span>
						<span class="linha-sub">O navegador pode apagar o áudio de um site não instalado</span>
					</span>
					<span class="linha-icone"><Icone nome="mobileScreen" tamanho={20} /></span>
				</button>
			{/if}
			{#each categorias as categoria (categoria.id)}
				{@render linhaDeAudio(categoria.id, categoria.rotulo, categoria.doQue, categoria.caminhos)}
				{#if categoria.id === 'biblia'}
					<details class="livros" ontoggle={(evento) => evento.currentTarget.open && montarListas()}>
						<summary class="linha">
							<span class="linha-texto"><span class="linha-titulo">Escolher livros da Bíblia</span></span>
							<span class="expansivel-seta"><Icone nome="chevronRight" tamanho={14} /></span>
						</summary>
						<p class="secao-texto">Baixe só os livros que vai ouvir</p>
						{#each livros as livro (livro.slug)}
							{@render linhaDeAudio(`livro:${livro.slug}`, livro.nome, `de ${livro.nome}`, livro.caminhos)}
						{/each}
					</details>
				{/if}
			{/each}
			{#if erro}
				<p class="erro" role="alert">{erro}</p>
			{/if}
			<div class="linha">
				<span class="linha-texto">
					<span class="linha-titulo">
						Armazenamento: {armazenamentoMb.toFixed(1).replace('.', ',')} MB
					</span>
				</span>
				<button
					class="botao-quieto"
					type="button"
					disabled={baixando !== ''}
					onclick={() =>
						pedirConfirmacao('Apagar todo o áudio baixado?', async () => {
							await caches.delete('tabernaculo-audios');
							await atualizarContagens();
						})}
				>
					Apagar tudo
				</button>
			</div>
		</div>
	</details>
{/if}

{#if suportado}
	<details class="expansivel" ontoggle={(evento) => evento.currentTarget.open && montarListas()}>
		<summary>
			<span class="expansivel-icone"><Icone nome="bookOpen" tamanho={18} /></span>
			<span class="linha-texto">
				<span class="linha-titulo">Textos offline</span>
				<span class="linha-sub">Baixe para ler sem internet</span>
			</span>
			<span class="expansivel-seta"><Icone nome="chevronDown" tamanho={18} /></span>
		</summary>
		<div class="expansivel-corpo">
			<div class="linha">
				<span class="linha-texto">
					<span class="linha-titulo">Bíblia, introduções e devocionais</span>
					<span class="linha-sub">
						{baseGuardada ? 'Guardados neste navegador' : 'Baixam sozinhos quando há internet'}
					</span>
				</span>
			</div>
			<div class="linha">
				<span class="linha-texto">
					<span class="linha-titulo">Comentários e livros da Biblioteca</span>
					{#if baixando === 'textos'}
						<span class="progresso" role="progressbar" aria-valuemin={0} aria-valuemax={100} aria-valuenow={Math.round(progresso * 100)}>
							<span class="progresso-fio" style="width: {progresso * 100}%"></span>
						</span>
					{:else}
						<span class="linha-sub">
							{textosAPedido.length > 0 && textosGuardados >= textosAPedido.length
								? 'Guardados neste navegador'
								: `${textosGuardados}/${textosAPedido.length} guardados`}
						</span>
					{/if}
				</span>
			</div>
			<div class="acao-textos">
				{#if baixando === 'textos'}
					<button class="botao" type="button" onclick={() => (cancelar = true)}>Parar</button>
				{:else if textosAPedido.length > 0 && textosGuardados >= textosAPedido.length}
					<button
						class="botao"
						type="button"
						onclick={() =>
							pedirConfirmacao('Apagar os comentários e livros?', async () => {
								const cache = await cacheDeTextos();
								for (const caminho of textosAPedido) {
									for (const pedido of await cache.keys()) {
										if (pedido.url.endsWith(caminho)) await cache.delete(pedido);
									}
								}
								await atualizarContagens();
							})}
					>
						Apagar
					</button>
				{:else}
					<button
						class="botao"
						type="button"
						disabled={baixando !== ''}
						onclick={async () => {
							await montarListas();
							await baixar(
								'textos',
								textosAPedido.map((caminho) => `${window.location.origin}${caminho}`),
								await cacheDeTextos()
							);
						}}
					>
						{textosGuardados > 0 ? 'Continuar' : 'Baixar'}
					</button>
				{/if}
			</div>
			{#if erro}
				<p class="erro" role="alert">{erro}</p>
			{/if}
		</div>
	</details>
{/if}

<dialog
	class="confirmacao"
	bind:this={confirmacao}
	aria-label={tituloConfirmacao}
	onclick={(evento) => {
		if (evento.target === confirmacao) confirmacao?.close();
	}}
>
	<h2>{tituloConfirmacao}</h2>
	<p>Ele sai deste navegador e volta a abrir só com internet. Dá para baixar de novo depois.</p>
	<div class="confirmacao-acoes">
		<button class="botao-quieto" type="button" onclick={() => confirmacao?.close()}>Cancelar</button>
		<button
			class="botao-quieto"
			type="button"
			onclick={async () => {
				confirmacao?.close();
				await confirmarApagar?.();
			}}
		>
			Apagar
		</button>
	</div>
</dialog>

<style>
	/* ExpansionTile da folha: ícone no metal, título, subtítulo de apoio
	   e a seta que vira ao abrir. */
	.expansivel > summary {
		display: flex;
		align-items: center;
		gap: 16px;
		min-height: 56px;
		padding: 8px 0;
		border-radius: 12px;
		cursor: pointer;
		list-style: none;
	}
	.expansivel > summary::-webkit-details-marker { display: none; }
	.expansivel > summary:hover { background: rgb(from var(--metal) r g b / 0.05); }
	.expansivel-icone {
		flex: none;
		display: grid;
		place-items: center;
		width: 24px;
		color: var(--metal);
	}
	.expansivel-seta {
		flex: none;
		display: grid;
		place-items: center;
		color: var(--texto-suave);
		transition: transform 0.14s ease-out;
	}
	.expansivel[open] > summary .expansivel-seta { transform: rotate(180deg); }
	.expansivel-corpo { padding-bottom: 8px; }
	.secao-titulo {
		margin: 24px 0 4px;
		font-size: 19px;
	}
	.secao-texto {
		margin: 0 0 8px;
		font-size: 13px;
		line-height: 1.45;
		color: var(--texto-suave);
	}
	.linha {
		display: flex;
		align-items: center;
		gap: 16px;
		width: 100%;
		min-height: 56px;
		padding: 8px 0;
		border: 0;
		border-radius: 12px;
		background: transparent;
		color: var(--texto);
		text-align: left;
	}
	button.linha { cursor: pointer; }
	button.linha:hover { background: rgb(from var(--metal) r g b / 0.05); }
	.linha-texto {
		flex: 1;
		display: grid;
		min-width: 0;
	}
	.linha-titulo {
		font-size: 16px;
		line-height: 1.45;
	}
	.linha-sub {
		font-size: 14px;
		line-height: 1.45;
		color: var(--texto-suave);
	}
	.linha-icone {
		flex: none;
		display: grid;
		place-items: center;
		width: 24px;
		color: var(--metal);
	}
	.icone-acao {
		flex: none;
		display: grid;
		place-items: center;
		width: 48px;
		height: 48px;
		border: 0;
		border-radius: 999px;
		background: transparent;
		color: var(--metal);
		cursor: pointer;
	}
	.icone-acao:hover { background: rgb(from var(--metal) r g b / 0.05); }
	.icone-acao:disabled { opacity: 0.38; cursor: default; }
	.progresso {
		display: block;
		height: 4px;
		margin-top: 8px;
		border-radius: 2px;
		background: var(--superficie-alta);
		overflow: hidden;
	}
	.progresso-fio {
		display: block;
		height: 100%;
		background: var(--metal);
	}
	.livros > summary {
		cursor: pointer;
		list-style: none;
	}
	.livros > summary::-webkit-details-marker { display: none; }
	.livros[open] > summary .expansivel-seta { transform: rotate(90deg); }
	.acao-textos {
		padding: 0 0 8px;
	}
	.erro {
		margin: 8px 0;
		font-size: 14px;
		line-height: 1.45;
		color: var(--erro);
	}
	.confirmacao {
		width: min(420px, calc(100vw - 32px));
		margin: auto;
		padding: 24px;
		border: 0;
		border-radius: 14px;
		background: var(--superficie);
		color: var(--texto);
	}
	.confirmacao::backdrop { background: rgb(0 0 0 / 0.5); }
	.confirmacao h2 { font-size: 19px; }
	.confirmacao p {
		margin: 12px 0 0;
		font-size: 15px;
		line-height: 1.5;
	}
	.confirmacao-acoes {
		display: flex;
		justify-content: flex-end;
		gap: 4px;
		margin-top: 16px;
	}
	@media (prefers-reduced-motion: reduce) {
		.expansivel-seta { transition: none; }
	}
</style>
