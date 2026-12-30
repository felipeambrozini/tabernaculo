<script lang="ts">
	import Barra from '#lib/Barra.svelte';
	import Icone from '#lib/Icone.svelte';
	import { base } from '#lib/base.ts';
	import { buscarJson, catalogo, livroPorSlug, normalizar, resolverReferencia } from '#lib/dados.ts';
	import { page } from '$app/state';

	type VersiculoBusca = [string, number, number, string];
	type Aba = 'biblia' | 'devocionais' | 'biblioteca';

	let termo = $state('');
	// O termo que a busca já atendeu: é ele que manda no estado vazio e
	// no destaque, não o que está sendo digitado (termoBuscado do
	// BuscaControlador).
	let termoBuscado = $state('');
	let resultados = $state<VersiculoBusca[]>([]);
	let buscando = $state(false);
	let aviso = $state('');
	let indice: VersiculoBusca[] | null = null;
	let aba = $state<Aba>('biblia');
	let outros = $state<{ titulo: string; detalhe: string; trecho: string; href: string }[]>([]);
	let indiceDev: [string, number, string, string, string][] | null = null;
	let documentosBib: [number, number, number][] | null = null;
	const pedacosBib = new Map<number, Record<string, number[]>>();
	const capitulosBib = new Map<string, { titulo?: string; paragrafos?: string[] }>();
	let total = $state(0);
	let origem = $state('/biblia');
	let relogio: ReturnType<typeof setTimeout> | undefined;
	let geracao = 0;

	$effect(() => {
		const parametros = page.url.searchParams;
		const abaPedida = parametros.get('aba');
		if (abaPedida === 'devocionais' || abaPedida === 'biblioteca' || abaPedida === 'biblia') aba = abaPedida;
		const voltar = parametros.get('voltar');
		if (voltar?.startsWith('/')) origem = voltar;
		try {
			const guardado = JSON.parse(sessionStorage.getItem('tabernaculo:busca') ?? 'null') as { termo?: string; aba?: Aba } | null;
			if (!termo && guardado?.termo) {
				termo = guardado.termo;
				if (!abaPedida && guardado.aba) aba = guardado.aba;
				void buscar(false);
			}
		} catch {}
	});

	// Referência reconhecida vira cartão "Ir para" no topo dos achados,
	// sem navegar sozinha (cartao_de_referencia.dart).
	const referencia = $derived.by(() => {
		if (aba !== 'biblia' || !/\d/.test(termoBuscado)) return null;
		return resolverReferencia(termoBuscado);
	});

	// Busca ao digitar, 400ms depois que a digitação para
	// (BuscaControlador.aoDigitar).
	function aoDigitar() {
		aviso = '';
		clearTimeout(relogio);
		relogio = setTimeout(() => buscar(false), 400);
	}

	function guardar() { try { sessionStorage.setItem('tabernaculo:busca', JSON.stringify({ termo, aba })); } catch {} }

	function limpar() {
		clearTimeout(relogio);
		geracao++;
		termo = '';
		termoBuscado = '';
		resultados = [];
		outros = [];
		buscando = false;
		aviso = '';
		total = 0;
		guardar();
	}

	function trocarAba(nova: Aba) {
		aba = nova;
		guardar();
		if (termo.trim().length >= 3) buscar(false);
	}

	function expressaoDePalavra(alvo: string): RegExp {
		const escapado = alvo.replace(/[.*+?^${}()|[\]\\]/g, '\\$&').replace(/\s+/g, '\\s+');
		return new RegExp(`(?<![\\p{L}\\p{N}_])${escapado}(?![\\p{L}\\p{N}_])`, 'iu');
	}
	function trechoEmVolta(texto: string, expressao: RegExp): string | null {
		const plano = normalizar(texto);
		const achado = expressao.exec(plano);
		if (!achado) return null;
		let de = Math.max(0, achado.index - 40);
		if (de > 0) { const espaco = texto.indexOf(' ', de); if (espaco >= 0 && espaco < achado.index) de = espaco + 1; }
		return `${de > 0 ? '... ' : ''}${texto.slice(de, de + 400).replace(/\s+/g, ' ')}`;
	}
	const meses = ['janeiro','fevereiro','março','abril','maio','junho','julho','agosto','setembro','outubro','novembro','dezembro'];

	async function buscar(avisar: boolean) {
		clearTimeout(relogio);
		const digitado = termo.trim();
		// Menos de três letras devolveria meia Bíblia: ao digitar, limpa
		// em silêncio; só o Enter e o botão avisam.
		if (digitado.length < 3) {
			if (avisar) {
				aviso = 'Escreva ao menos três letras para buscar.';
			} else {
				termoBuscado = '';
				resultados = [];
				outros = [];
				buscando = false;
			}
			return;
		}
		aviso = '';
		termoBuscado = digitado;
		const minha = ++geracao;
		const busca = normalizar(digitado);
		const expressao = expressaoDePalavra(busca);
		guardar();
		buscando = true;
		try {
			if (aba === 'devocionais') {
				indiceDev ??= await buscarJson<[string, number, string, string, string][]>('/dados/busca-devocionais.json');
				if (minha !== geracao) return;
				const achados = [];
				for (const [leitura, interprete, chave, titulo, texto] of indiceDev) {
					const trecho = trechoEmVolta(`${titulo}\n${texto}`, expressao);
					if (!trecho) continue;
					const [dia, mes] = chave.split('-').map(Number);
					const nome = interprete ? 'O Intérprete' : leitura === 'promessas' ? 'Promessas de Deus' : leitura === 'manha' ? 'Manhã' : 'Noite';
					achados.push({
						titulo,
						detalhe: `${nome} · ${dia} de ${meses[mes - 1]}`,
						trecho,
						href: `${base}/devocional/${mes}-${dia}?leitura=${leitura}${interprete ? '&livro=interprete' : ''}`
					});
				}
				total = achados.length;
				outros = achados.slice(0, 300);
				resultados = [];
				return;
			}
			if (aba === 'biblioteca') {
				documentosBib ??= (
					await buscarJson<{ documentos: [number, number, number][] }>(
						'/dados/busca-biblioteca-documentos.json'
					)
				).documentos;
				const palavras = [...new Set(busca.split(/[^\p{L}\p{N}_]+/u).filter((p) => p.length >= 3))];
				if (!palavras.length) throw new Error('termo curto');
				const pedacoDe = (termo: string) => {
					let hash = 0;
					for (const letra of termo) hash = (hash * 31 + letra.codePointAt(0)!) >>> 0;
					return hash % 16;
				};
				const listas: number[][] = [];
				for (const palavra of palavras) {
					const pedaco = pedacoDe(palavra);
					if (!pedacosBib.has(pedaco)) {
						pedacosBib.set(
							pedaco,
							await buscarJson<Record<string, number[]>>(`/dados/busca-biblioteca-termos-${pedaco}.json`)
						);
					}
					listas.push(pedacosBib.get(pedaco)?.[palavra] ?? []);
				}
				if (minha !== geracao) return;
				const [primeira, ...resto] = listas.sort((a, b) => a.length - b.length);
				const conjuntos = resto.map((lista) => new Set(lista));
				const candidatos = (primeira ?? []).filter((id) => conjuntos.every((c) => c.has(id)));
				total = candidatos.length;
				const achados = [];
				for (const id of candidatos.slice(0, 300)) {
					const [obraIndice, numero, paragrafo] = documentosBib[id];
					const obra = catalogo[obraIndice];
					const { slug, titulo, secao } = obra;
					const chaveCapitulo = `${secao}/${slug}/${numero}`;
					if (!capitulosBib.has(chaveCapitulo)) {
						capitulosBib.set(
							chaveCapitulo,
							await buscarJson<{ titulo?: string; paragrafos?: string[] }>(`/dados/biblioteca/${secao}/${slug}/${numero}.json`)
						);
					}
					if (minha !== geracao) return;
					const texto = capitulosBib.get(chaveCapitulo)?.paragrafos?.[paragrafo - 1] ?? '';
					const trecho = trechoEmVolta(texto, expressao);
					if (!trecho && palavras.length > 1) continue;
					achados.push({
						titulo,
						detalhe: capitulosBib.get(chaveCapitulo)?.titulo || `Capítulo ${numero}`,
						trecho: trecho ?? texto.slice(0, 400),
						href: `${base}/consultar/${slug}/${numero}?paragrafo=${paragrafo}`
					});
				}
				outros = achados;
				resultados = [];
				return;
			}
			outros = [];
			indice ??= await buscarJson<VersiculoBusca[]>('/dados/busca-biblia.json');
			if (minha !== geracao) return;
			const achados = indice.filter(([, , , texto]) => expressao.test(normalizar(texto)));
			total = achados.length;
			resultados = achados.slice(0, 300);
		} catch {
			if (minha === geracao) aviso = 'A busca falhou. Confira a conexão e tente de novo.';
		} finally {
			if (minha === geracao) buscando = false;
		}
	}

	// destacar() do Flutter: o termo em secondary/700 sobre bodyMedium/1,5.
	function segmentos(texto: string): { texto: string; forte: boolean }[] {
		const alvo = normalizar(termoBuscado);
		if (!alvo) return [{ texto, forte: false }];
		const plano = normalizar(texto);
		const partes: { texto: string; forte: boolean }[] = [];
		let posicao = 0;
		for (;;) {
			const achado = plano.indexOf(alvo, posicao);
			if (achado < 0) break;
			if (achado > posicao) partes.push({ texto: texto.slice(posicao, achado), forte: false });
			partes.push({ texto: texto.slice(achado, achado + alvo.length), forte: true });
			posicao = achado + alvo.length;
		}
		if (posicao < texto.length) partes.push({ texto: texto.slice(posicao), forte: false });
		return partes.length ? partes : [{ texto, forte: false }];
	}

	const vazios = {
		biblia: { icone: 'magnifyingGlass', titulo: 'Busque um versículo', detalhe: 'A busca ignora acentos e maiúsculas' },
		devocionais: { icone: 'bookOpen', titulo: 'Busque nos devocionais', detalhe: 'Manhã e Noite, Promessas de Deus e O Intérprete, na voz de Spurgeon' },
		biblioteca: { icone: 'bookBookmark', titulo: 'Busque nos livros', detalhe: 'O texto inteiro dos livros de Spurgeon' }
	} as const;
</script>

<svelte:head>
	<title>Busca | Tabernáculo</title>
	<meta name="description" content="Busca no texto da Bíblia e por referência no Tabernáculo." />
</svelte:head>

<!-- TelaBusca: título "Buscar" e TabBar no rodapé da barra. -->
<Barra titulo="Buscar" voltar={origem} />
<nav class="abas-busca" aria-label="Onde buscar">
	<button type="button" class={{ ativa: aba === 'biblia' }} aria-pressed={aba === 'biblia'} onclick={() => trocarAba('biblia')}>Bíblia</button>
	<button type="button" class={{ ativa: aba === 'devocionais' }} aria-pressed={aba === 'devocionais'} onclick={() => trocarAba('devocionais')}>Devocionais</button>
	<button type="button" class={{ ativa: aba === 'biblioteca' }} aria-pressed={aba === 'biblioteca'} onclick={() => trocarAba('biblioteca')}>Biblioteca</button>
</nav>

<div class="pagina busca-pagina">
	<form onsubmit={(evento) => { evento.preventDefault(); buscar(true); }}>
		<div class="campo-busca">
			<span class="prefixo" aria-hidden="true"><Icone nome="magnifyingGlass" tamanho={24} /></span>
			<input
				id="termo"
				class="campo"
				type="search"
				placeholder="Palavra, expressão ou referência"
				aria-label="Palavra, expressão ou referência"
				autocomplete="off"
				bind:value={termo}
				oninput={aoDigitar}
			/>
			{#if termo}
				<button class="sufixo" type="button" aria-label="Limpar busca" title="Limpar busca" onclick={limpar}>
					<Icone nome="xmark" tamanho={24} />
				</button>
			{/if}
			<button class="sufixo" type="submit" aria-label="Buscar" title="Buscar">
				<Icone nome="arrowRight" tamanho={24} />
			</button>
		</div>
	</form>

	{#if aviso}
		<p class="aviso" role="status">{aviso}</p>
	{/if}

	{#if !termoBuscado}
		<div class="aviso-vazio">
			<span class="icone-vazio" aria-hidden="true"><Icone nome={vazios[aba].icone} tamanho={44} /></span>
			<h2>{vazios[aba].titulo}</h2>
			<p>{vazios[aba].detalhe}</p>
		</div>
	{:else if referencia || resultados.length || outros.length || buscando}
		<p class="contagem" aria-live="polite">
			<span>
				{buscando && !resultados.length && !outros.length ? 'Buscando' : `${total} ${total === 1 ? 'resultado' : 'resultados'}`}
			</span>
			{#if buscando}<span class="esqueleto" aria-label="Buscando"></span>{/if}
		</p>
		<ol class="resultados">
			{#if referencia}
				<li>
					<a
						class="referencia"
						href="{base}/biblia/{referencia.livro.slug}/{referencia.capitulo}{referencia.versiculo
							? `?v=${referencia.versiculo}${referencia.versiculoFinal ? `-${referencia.versiculoFinal}` : ''}`
							: ''}"
					>
						<Icone nome="arrowRight" tamanho={18} />
						<span>
							Ir para {referencia.livro.nome}
							{referencia.capitulo}{referencia.versiculo ? `:${referencia.versiculo}${referencia.versiculoFinal ? `-${referencia.versiculoFinal}` : ''}` : ''}
						</span>
					</a>
				</li>
			{/if}
			{#each outros as item}
				<li>
					<a href={item.href}>
						<strong>{item.titulo}</strong>
						<span class="detalhe-resultado">{item.detalhe}</span>
						<span class="trecho">{#each segmentos(item.trecho) as parte}{#if parte.forte}<mark>{parte.texto}</mark>{:else}{parte.texto}{/if}{/each}</span>
					</a>
				</li>
			{/each}
			{#each resultados as [slug, capitulo, versiculo, texto]}
				<li>
					<a href="{base}/biblia/{slug}/{capitulo}?v={versiculo}">
						<strong>{livroPorSlug(slug)?.nome} {capitulo}:{versiculo}</strong>
						<span class="trecho">{#each segmentos(texto) as parte}{#if parte.forte}<mark>{parte.texto}</mark>{:else}{parte.texto}{/if}{/each}</span>
					</a>
				</li>
			{/each}
		</ol>
	{:else}
		<div class="aviso-vazio">
			<span class="icone-vazio" aria-hidden="true"><Icone nome="magnifyingGlassMinus" tamanho={44} /></span>
			<h2>Nada encontrado</h2>
			<p>{aba === 'biblioteca' ? `Nenhum livro com "${termoBuscado}"` : aba === 'devocionais' ? `Nenhum devocional com "${termoBuscado}"` : `Nenhum versículo com "${termoBuscado}"`}</p>
		</div>
	{/if}
</div>

<style>
	/* TabBar do tema: 14/600, escolhido na cor secondary, indicador no
	   metal, divisor embaixo, abas centradas com padding de 16. */
	.abas-busca {
		position: sticky;
		top: 56px;
		z-index: 9;
		display: flex;
		justify-content: center;
		overflow-x: auto;
		background: var(--fundo);
		border-bottom: 1px solid var(--divisor);
	}
	.abas-busca button {
		min-height: 48px;
		padding: 0 16px;
		border: 0;
		background: transparent;
		color: var(--texto-suave);
		font: inherit;
		font-size: 14px;
		font-weight: 600;
		white-space: nowrap;
		cursor: pointer;
	}
	.abas-busca button:hover { background: rgb(from var(--metal) r g b / 0.05); }
	.abas-busca button:active { background: rgb(from var(--metal) r g b / 0.12); }
	.abas-busca .ativa {
		color: var(--metal-claro);
		box-shadow: inset 0 -2px 0 var(--metal);
	}

	.busca-pagina { padding-top: 0; }
	.detalhe-resultado { display:block; color:var(--texto-suave); font-size:13px; margin:2px 0 4px; }
	/* Campo da busca com padding de 16 em volta. */
	form { margin: 16px 0; }
	.campo-busca {
		position: relative;
		display: flex;
		align-items: center;
	}
	.campo-busca .campo {
		padding-left: 48px;
		padding-right: 96px;
	}
	.prefixo {
		position: absolute;
		left: 0;
		display: grid;
		place-items: center;
		width: 48px;
		color: var(--texto-suave);
		pointer-events: none;
	}
	.sufixo {
		display: grid;
		place-items: center;
		width: 48px;
		height: 48px;
		margin-left: -48px;
		border: 0;
		border-radius: 50%;
		background: transparent;
		color: var(--metal);
		cursor: pointer;
	}
	.sufixo:hover { background: rgb(from var(--metal) r g b / 0.05); }
	.sufixo:active { background: rgb(from var(--metal) r g b / 0.16); }

	.aviso {
		margin: 0 0 8px;
		font-size: 14px;
		font-weight: 600;
		color: var(--metal-claro);
	}

	/* TabernaculoAvisoVazio: ícone 44 no traço, sp16, headlineSmall,
	   sp8, bodySmall, tudo centrado com padding de 32, no meio da
	   altura que sobra abaixo da barra, das abas e do campo. */
	.aviso-vazio {
		display: grid;
		place-content: center;
		justify-items: center;
		min-height: calc(100dvh - 232px - env(safe-area-inset-top));
		padding: 32px;
		text-align: center;
	}
	.icone-vazio {
		display: grid;
		place-items: center;
		color: var(--traco);
	}
	.aviso-vazio h2 {
		margin-top: 16px;
		font-size: 19px;
	}
	.aviso-vazio p {
		margin: 8px 0 0;
		font-size: 13px;
		line-height: 1.45;
		color: var(--texto-suave);
	}

	/* Contagem: titleSmall com padding 16/0/16/8, e a barra de
	   esqueleto ao lado enquanto busca (contagem_de_achados.dart). */
	.contagem {
		display: flex;
		align-items: center;
		gap: 10px;
		margin: 0 0 8px;
		font-size: 14px;
		font-weight: 600;
		color: var(--texto-suave);
	}
	.esqueleto {
		width: 36px;
		height: 8px;
		border-radius: 3px;
		background: linear-gradient(
			90deg,
			var(--superficie-alta),
			rgb(from var(--metal) r g b / 0.28),
			var(--superficie-alta)
		);
		background-size: 200% 100%;
		animation: brilho 1.2s ease-in-out infinite;
	}
	@keyframes brilho {
		from { background-position: 100% 0; }
		to { background-position: -100% 0; }
	}
	@media (prefers-reduced-motion: reduce) {
		.esqueleto { animation: none; }
	}

	/* Cartão de referência (cartao_de_referencia.dart): seta de 18,
	   vão de 10, titleSmall no primary, padding 10/4, alvo de 48 e
	   hover metal de raio 8. */
	.resultados a.referencia {
		display: flex;
		align-items: center;
		gap: 10px;
		min-height: 48px;
		padding: 10px 4px;
		border-radius: 8px;
		color: var(--metal);
		font-size: 14px;
		font-weight: 600;
	}

	/* Lista com Divider de altura 18 entre os itens. */
	.resultados {
		list-style: none;
		margin: 0;
		padding: 0;
	}
	.resultados li { padding: 9px 0; }
	.resultados li:first-child { padding-top: 0; }
	.resultados li:not(:last-child) { border-bottom: 1px solid var(--divisor); }

	/* TabernaculoItemDeAchado: padding 4, título titleSmall na cor
	   secondary, sp4, trecho bodyMedium/1,5 em até 4 linhas. */
	.resultados a {
		display: grid;
		gap: 4px;
		padding: 4px;
		border-radius: 12px;
		color: var(--texto);
		text-decoration: none;
	}
	.resultados a:hover {
		background: rgb(from var(--metal) r g b / 0.05);
		box-shadow: inset 0 0 0 1px rgb(from var(--metal) r g b / 0.65);
	}
	.resultados a:active {
		background: rgb(from var(--metal) r g b / 0.12);
		box-shadow: inset 0 0 0 1px rgb(from var(--metal) r g b / 0.9);
	}
	.resultados strong {
		font-size: 14px;
		font-weight: 600;
		line-height: 1.4;
		color: var(--metal-claro);
	}
	.trecho {
		display: -webkit-box;
		-webkit-box-orient: vertical;
		-webkit-line-clamp: 4;
		line-clamp: 4;
		overflow: hidden;
		font-size: 15px;
		line-height: 1.5;
	}
	.trecho mark {
		background: transparent;
		color: var(--metal-claro);
		font-weight: 700;
	}
</style>
