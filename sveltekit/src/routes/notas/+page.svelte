<script lang="ts">
	// TelaNotas do Flutter: favoritos e anotações de uma origem (?aba=
	// biblia|devocional|biblioteca|todas), em duas abas com contagem e
	// busca sem acento por referência e nota. Sem conta, o convite de
	// entrar ocupa o lugar. Cópia de segurança exporta/importa o JSON
	// do Estado, com o aviso de perda do localStorage na web.
	import Barra from '#lib/Barra.svelte';
	import { altura, troca } from '#lib/movimento.ts';
	import DeslizarParaAcao from '#lib/DeslizarParaAcao.svelte';
	import { dobra } from '#lib/microanimacoes.ts';
	import Icone from '#lib/Icone.svelte';
	import { base } from '#lib/base.ts';
	import { buscarJson, canon, catalogo, livroPorSlug, normalizar, obraParaAbrir } from '#lib/dados.ts';
	import {
		definirNotaDestaque,
		definirNotaMarcacao,
		destaques,
		diasLidos,
		exportarCopia,
		importarCopia,
		marcacoes,
		removerDestaque,
		removerMarcacao,
		salvarDestaques,
		salvarMarcacoes,
		type Destaque,
		type Marcacao
	} from '#lib/estado.ts';
	import { consentimentoDaNuvem, observarUsuario } from '#lib/conta.ts';
	import { abrirFolhaDeEntrar } from '#lib/entrar.ts';
	import { mostrarAviso, mostrarErro } from '#lib/aviso.ts';
	import { fecharAoSair, modal } from '#lib/dialogo.ts';
	import { browser } from '$app/env';
	import { page } from '$app/state';

	type Origem = 'biblia' | 'devocional' | 'biblioteca' | 'todas';
	const rotulos: Record<Origem, string> = {
		biblia: 'Bíblia',
		devocional: 'Devocional',
		biblioteca: 'Biblioteca',
		todas: 'Todas'
	};
	// ?aba= lido só no cliente: no prerender url.searchParams lança
	// (a página estática não tem consulta), e a aba padrão é a Bíblia.
	const origem = $derived.by<Origem>(() => {
		const aba = browser ? page.url.searchParams.get('aba') : null;
		return aba === 'devocional' || aba === 'biblioteca' || aba === 'todas' ? aba : 'biblia';
	});
	const titulo = $derived(origem === 'todas' ? 'Favoritos e notas' : `Notas: ${rotulos[origem]}`);
	const voltar = $derived(
		origem === 'todas'
			? '/perfil'
			: origem === 'devocional'
				? '/devocional'
				: origem === 'biblioteca'
					? '/biblioteca'
					: '/biblia'
	);

	let logado = $state<boolean | null>(null);
	let versao = $state(0);
	let abaNotas = $state<'favoritos' | 'notas'>('favoritos');
	let busca = $state('');
	let textos = $state<Record<string, string>>({});
	let menuAberto = $state(false);
	let dialogo: HTMLDialogElement | undefined = $state();
	let dialogoTitulo = $state('');
	let dialogoTexto = $state('');
	let dialogoRotulo = $state('');
	let dialogoAcao = $state('');
	let aoConfirmarDialogo: (() => void) | null = null;
	let editando = $state<{ referencia: string; nota: string; salvar: (nota: string) => void } | null>(null);
	let importando = $state(false);
	let dialogoEditar = $state<HTMLDialogElement | null>(null);
	let dialogoImportar = $state<HTMLDialogElement | null>(null);
	let erroImportar = $state('');
	let textoImportar = $state('');

	$effect(() => {
		let cancelar: (() => void) | undefined;
		observarUsuario((u) => (logado = u !== null))
			.then((fn) => (cancelar = fn))
			.catch(() => (logado = false));
		const ouvir = () => versao++;
		window.addEventListener('tabernaculo:estado-pessoal', ouvir);
		return () => {
			cancelar?.();
			window.removeEventListener('tabernaculo:estado-pessoal', ouvir);
		};
	});

	const ordemCanonica = new Map(canon.map((livro, i) => [livro.slug, i]));
	const todasMarcacoes = $derived.by<Marcacao[]>(() => {
		void versao;
		return [...marcacoes()].sort(
			(a, b) =>
				(ordemCanonica.get(a.livro) ?? 999) - (ordemCanonica.get(b.livro) ?? 999) ||
				a.capitulo - b.capitulo ||
				a.versiculo - b.versiculo
		);
	});
	const ehDevocional = (slug: string) => slug.startsWith('devocional_');
	type ItemDestaque = { destaque: Destaque; referencia: string; href: string; rotuloOrigem: string };
	const itensDestaque = $derived.by<ItemDestaque[]>(() => {
		void versao;
		if (origem === 'biblia') return [];
		const meses = ['janeiro','fevereiro','março','abril','maio','junho','julho','agosto','setembro','outubro','novembro','dezembro'];
		const itens: ItemDestaque[] = [];
		for (const d of destaques()) {
			const dev = ehDevocional(d.slug);
			if (origem !== 'todas' && dev !== (origem === 'devocional')) continue;
			if (dev) {
				const leitura = d.slug.slice('devocional_'.length);
				if (leitura !== 'manha' && leitura !== 'noite' && leitura !== 'promessas') continue;
				const mes = Math.floor(d.capitulo / 100);
				const dia = d.capitulo % 100;
				if (mes < 1 || mes > 12 || dia < 1 || dia > 31) continue;
				const nome = leitura === 'manha' ? 'Manhã' : leitura === 'noite' ? 'Noite' : 'Promessas de Deus';
				itens.push({
					destaque: d,
					referencia: `${nome}, ${dia} de ${meses[mes - 1]}`,
					href: `${base}/devocional/${mes}-${dia}?leitura=${leitura}`,
					rotuloOrigem: 'Devocional'
				});
			} else {
				const obra = obraParaAbrir(d.slug) ?? catalogo.find((o) => o.slug === d.slug);
				if (!obra) continue;
				itens.push({
					destaque: d,
					referencia: `${obra.titulo}, capítulo ${d.capitulo + 1}`,
					href: `${base}/biblioteca/${d.slug}/${d.capitulo + 1}?paragrafo=${d.paragrafo + 1}`,
					rotuloOrigem: obra.titulo
				});
			}
		}
		// Devocional pelo calendário, depois Biblioteca; a Bíblia vem antes.
		const devs = itens
			.filter((i) => ehDevocional(i.destaque.slug))
			.sort((a, b) => a.destaque.capitulo - b.destaque.capitulo || a.destaque.slug.localeCompare(b.destaque.slug));
		const livros = itens.filter((i) => !ehDevocional(i.destaque.slug));
		return [...devs, ...livros];
	});

	function combina(referencia: string, nota: string): boolean {
		if (!busca.trim()) return true;
		const alvo = normalizar(busca.trim());
		return normalizar(referencia).includes(alvo) || normalizar(nota).includes(alvo);
	}
	const referenciaMarcacao = (m: Marcacao) =>
		`${livroPorSlug(m.livro)?.nome ?? m.livro} ${m.capitulo}:${m.versiculo}`;
	const comBiblia = $derived(origem === 'biblia' || origem === 'todas');
	const marcacoesFiltradas = $derived(
		comBiblia ? todasMarcacoes.filter((m) => combina(referenciaMarcacao(m), m.nota)) : []
	);
	const destaquesFiltrados = $derived(
		itensDestaque.filter((i) => combina(i.referencia, i.destaque.nota))
	);
	const favoritosMarcacoes = $derived(marcacoesFiltradas);
	const notasMarcacoes = $derived(marcacoesFiltradas.filter((m) => m.nota.trim()));
	const favoritosDestaques = $derived(destaquesFiltrados);
	const notasDestaques = $derived(destaquesFiltrados.filter((i) => i.destaque.nota.trim()));
	const totalFavoritos = $derived(favoritosMarcacoes.length + favoritosDestaques.length);
	const totalNotas = $derived(notasMarcacoes.length + notasDestaques.length);
	const temOQuePerder = $derived.by(() => {
		void versao;
		return todasMarcacoes.length > 0 || diasLidos().length > 0;
	});

	// Texto de trás de cada cartão, sob demanda como no Flutter. A carga
	// sai de um efeito: pedida pelo template, ela gravaria estado durante
	// o desenho, o que o Svelte recusa, e o cartão ficava sem texto.
	const pedidos = new Set<string>();
	async function carregarTexto(chave: string, buscar: () => Promise<string>) {
		if (pedidos.has(chave)) return;
		pedidos.add(chave);
		try {
			textos[chave] = await buscar();
		} catch {
			pedidos.delete(chave);
			textos[chave] = 'Não foi possível carregar este texto';
		}
	}
	$effect(() => {
		if (!logado) return;
		for (const m of marcacoesFiltradas) carregarMarcacao(m);
		for (const item of destaquesFiltrados) carregarDestaque(item.destaque);
	});
	const chaveMarcacao = (m: Marcacao) => `m:${m.livro}/${m.capitulo}/${m.versiculo}`;
	const chaveDestaque = (d: Destaque) => `d:${d.slug}/${d.capitulo}/${d.paragrafo}`;
	function carregarMarcacao(m: Marcacao) {
		void carregarTexto(chaveMarcacao(m), async () => {
			const dados = await buscarJson<{ versiculos: Record<string, string> }>(
				`/dados/biblia/${m.livro}/${m.capitulo}.json`
			);
			return dados.versiculos[String(m.versiculo)] ?? '';
		});
	}
	function carregarDestaque(d: Destaque) {
		void carregarTexto(chaveDestaque(d), async () => {
			if (ehDevocional(d.slug)) {
				const leitura = d.slug.slice('devocional_'.length);
				const mes = Math.floor(d.capitulo / 100);
				const dia = d.capitulo % 100;
				const chaveData = `${String(dia).padStart(2, '0')}-${String(mes).padStart(2, '0')}`;
				if (leitura === 'promessas') {
					const dados = await buscarJson<{ devocional?: string }>(`/dados/devocionais/promessas/${chaveData}.json`);
					return dados.devocional ?? '';
				}
				const dados = await buscarJson<Record<string, { devocional?: string }>>(
					`/dados/devocionais/manha_noite/${chaveData}.json`
				);
				return dados[leitura]?.devocional ?? '';
			}
			const obra = obraParaAbrir(d.slug);
			if (!obra) return '';
			const dados = await buscarJson<{ paragrafos?: string[] }>(
				`/dados/biblioteca/${obra.pasta ?? obra.secao}/${d.slug}/${d.capitulo + 1}.json`
			);
			return dados.paragrafos?.[d.paragrafo] ?? '';
		});
	}

	function confirmar(tituloDialogo: string, texto: string, acao: string, aoConfirmar: () => void) {
		dialogoTitulo = tituloDialogo;
		dialogoTexto = texto;
		dialogoAcao = acao;
		dialogoRotulo = '';
		aoConfirmarDialogo = aoConfirmar;
		dialogo?.showModal();
	}

	function removerMarcacaoComDesfazer(m: Marcacao, comDialogo = true) {
		const referencia = referenciaMarcacao(m);
		const executar = () => {
			removerMarcacao(m);
			versao++;
			mostrarAviso('Favorito removido', {
				rotuloDeAcao: 'Desfazer',
				duracao: 8000,
				aoAgir: () => {
					salvarMarcacoes([...marcacoes(), m]);
					versao++;
				}
			});
		};
		if (!comDialogo) return executar();
		confirmar(
			'Remover dos favoritos?',
			m.nota.trim()
				? `${referencia} e a anotação serão removidos.`
				: `${referencia} será removido dos favoritos.`,
			'Remover',
			executar
		);
	}
	function removerDestaqueComDesfazer(item: ItemDestaque, comDialogo = true) {
		const d = item.destaque;
		const executar = () => {
			removerDestaque(d);
			versao++;
			mostrarAviso('Favorito removido', {
				rotuloDeAcao: 'Desfazer',
				duracao: 8000,
				aoAgir: () => {
					salvarDestaques([...destaques(), d]);
					versao++;
				}
			});
		};
		if (!comDialogo) return executar();
		confirmar(
			'Remover dos favoritos?',
			d.nota.trim()
				? `${item.referencia} e a anotação serão removidos.`
				: `${item.referencia} será removido dos favoritos.`,
			'Remover',
			executar
		);
	}

	async function exportar() {
		menuAberto = false;
		const texto = exportarCopia();
		try {
			if (navigator.share) {
				await navigator.share({ text: texto });
				mostrarAviso(
					'Cópia enviada. Para guardar, salve no app de Notas; depois, é colando aqui de novo que você importa.'
				);
				return;
			}
			throw new Error('sem compartilhar');
		} catch (erro) {
			if ((erro as Error).name === 'AbortError') return;
			try {
				await navigator.clipboard.writeText(texto);
				mostrarAviso('Cópia copiada. Guarde num lugar seguro; depois, é colando aqui de novo que você importa.');
			} catch {
				mostrarErro('Não foi possível exportar a cópia neste aparelho.');
			}
		}
	}
	function importar() {
		menuAberto = false;
		importando = true;
		textoImportar = '';
		erroImportar = '';
	}
	function confirmarImportar() {
		if (!textoImportar.trim()) return;
		try {
			const resultado = importarCopia(textoImportar);
			dialogoImportar?.close();
			versao++;
			mostrarAviso(
				resultado.marcacoes === 0 && resultado.dias === 0
					? 'Nada de novo na cópia; tudo já estava aqui'
					: `Importado: ${resultado.marcacoes} favoritos, ${resultado.dias} dias de leitura`
			);
		} catch {
			// No próprio diálogo: o aviso comum ficaria atrás dele.
			erroImportar = 'Cópia não reconhecida. Verifique se colou o texto inteiro exportado e tente de novo.';
		}
	}

	const dicas: Record<Origem, { favorito: string; nota: string }> = {
		biblia: {
			favorito: 'Toque num versículo na Bíblia para favoritá-lo',
			nota: 'Toque num versículo na Bíblia para anotar'
		},
		devocional: {
			favorito: 'Toque no texto de um devocional para favoritá-lo',
			nota: 'Toque no texto de um devocional para anotar'
		},
		biblioteca: {
			favorito: 'Toque num parágrafo de um livro da Biblioteca para favoritá-lo',
			nota: 'Toque num parágrafo de um livro da Biblioteca para anotar'
		},
		todas: {
			favorito: 'Toque num versículo, devocional ou parágrafo de livro para favoritá-lo',
			nota: 'Toque num versículo, devocional ou parágrafo de livro para anotar'
		}
	};
</script>

<svelte:head>
	<title>{titulo} | Tabernáculo</title>
	<meta name="description" content="Versículos favoritos e notas do Tabernáculo." />
</svelte:head>

<Barra {titulo} voltar={voltar}>
	{#if logado}
		<span class="menu-copia" {@attach menuAberto && fecharAoSair(() => (menuAberto = false))}>
			<button
				class="icone-acao"
				type="button"
				aria-label="Cópia de segurança"
				title="Cópia de segurança"
				aria-haspopup="menu"
				aria-expanded={menuAberto}
				onclick={() => (menuAberto = !menuAberto)}
			>
				<Icone nome="ellipsisVertical" tamanho={20} />
			</button>
			{#if menuAberto}
				<span class="menu" role="menu">
					<button type="button" role="menuitem" onclick={exportar}>
						<Icone nome="upload" tamanho={18} /> Exportar cópia
					</button>
					<button type="button" role="menuitem" onclick={importar}>
						<Icone nome="download" tamanho={18} /> Importar cópia
					</button>
				</span>
			{/if}
		</span>
	{/if}
</Barra>

{#if logado === null}
	<div class="pagina"><p class="suave">Verificando a conta…</p></div>
{:else if !logado}
	<div class="pagina">
		<section class="cartao entrar">
			<h2>Entre para ver favoritos e notas</h2>
			<p>Seus favoritos e notas ficam na sua conta.</p>
			<button class="botao botao-primario" type="button" onclick={() => abrirFolhaDeEntrar()}>
				Entrar
			</button>
		</section>
	</div>
{:else}
	<nav class="abas-notas" aria-label="Favoritos e notas">
		<button type="button" class={{ ativa: abaNotas === 'favoritos' }} aria-pressed={abaNotas === 'favoritos'} onclick={() => (abaNotas = 'favoritos')}>
			Favoritos ({totalFavoritos})
		</button>
		<button type="button" class={{ ativa: abaNotas === 'notas' }} aria-pressed={abaNotas === 'notas'} onclick={() => (abaNotas = 'notas')}>
			Notas ({totalNotas})
		</button>
	</nav>
	<div class="pagina notas">
		{#if temOQuePerder}
			<section class="aviso-perda" role="note">
				<p>
					{#if consentimentoDaNuvem()}
						Seus favoritos e notas também ficam na sua conta
					{:else}
						Favoritos, notas e progresso vivem neste navegador, que pode limpar o armazenamento sem
						aviso. Guarde uma cópia de segurança.
					{/if}
				</p>
				<button class="botao-quieto" type="button" onclick={exportar}>Exportar cópia</button>
			</section>
		{/if}
		<div class="campo-busca-notas">
			<span class="prefixo" aria-hidden="true"><Icone nome="magnifyingGlass" tamanho={20} /></span>
			<input
				class="campo"
				type="search"
				placeholder="Buscar por referência ou anotação"
				aria-label="Buscar por referência ou anotação"
				autocomplete="off"
				bind:value={busca}
			/>
			{#if busca}
				<button class="limpar" type="button" aria-label="Limpar busca" onclick={() => (busca = '')}>
					<Icone nome="xmark" tamanho={20} />
				</button>
			{/if}
		</div>

		{#snippet cartaoMarcacao(m: Marcacao, mostrarNota: boolean)}
			<li class="cartao nota" out:dobra>
				<DeslizarParaAcao
					rotuloAcao="Remover {referenciaMarcacao(m)} dos favoritos"
					fundo="var(--superficie)"
					aoAgir={() => removerMarcacaoComDesfazer(m, false)}
				>
				<div class="nota-topo">
					<a class="referencia" href="{base}/biblia/{m.livro}/{m.capitulo}?v={m.versiculo}">
						{#if origem === 'todas'}<span class="origem">Bíblia</span>{/if}
						{referenciaMarcacao(m)}
					</a>
					<button
						class="icone-acao"
						type="button"
						aria-label="Editar anotação de {referenciaMarcacao(m)}"
						title="Editar anotação de {referenciaMarcacao(m)}"
						onclick={() =>
							(editando = {
								referencia: referenciaMarcacao(m),
								nota: m.nota,
								salvar: (nota) => {
									definirNotaMarcacao(m.livro, m.capitulo, m.versiculo, nota);
									versao++;
								}
							})}
					>
						<Icone nome="penToSquare" tamanho={20} />
					</button>
					<button
						class="icone-acao"
						type="button"
						aria-label="Remover {referenciaMarcacao(m)} dos favoritos"
						title="Remover {referenciaMarcacao(m)} dos favoritos"
						onclick={() => removerMarcacaoComDesfazer(m)}
					>
						<Icone nome="trash" tamanho={20} />
					</button>
				</div>
				<p class="texto-marcado">{textos[chaveMarcacao(m)] ?? ''}</p>
				{#if mostrarNota && m.nota.trim()}<p class="nota-texto">{m.nota}</p>{/if}
				</DeslizarParaAcao>
			</li>
		{/snippet}
		{#snippet cartaoDestaque(item: ItemDestaque, mostrarNota: boolean)}
			<li class="cartao nota" out:dobra>
				<DeslizarParaAcao
					rotuloAcao="Remover {item.referencia} dos favoritos"
					fundo="var(--superficie)"
					aoAgir={() => removerDestaqueComDesfazer(item, false)}
				>
				<div class="nota-topo">
					<a class="referencia" href={item.href}>
						{#if origem === 'todas'}<span class="origem">{item.rotuloOrigem}</span>{/if}
						{item.referencia}
					</a>
					<button
						class="icone-acao"
						type="button"
						aria-label="Editar anotação de {item.referencia}"
						title="Editar anotação de {item.referencia}"
						onclick={() =>
							(editando = {
								referencia: item.referencia,
								nota: item.destaque.nota,
								salvar: (nota) => {
									definirNotaDestaque(item.destaque.slug, item.destaque.capitulo, item.destaque.paragrafo, nota);
									versao++;
								}
							})}
					>
						<Icone nome="penToSquare" tamanho={20} />
					</button>
					<button
						class="icone-acao"
						type="button"
						aria-label="Remover {item.referencia} dos favoritos"
						title="Remover {item.referencia} dos favoritos"
						onclick={() => removerDestaqueComDesfazer(item)}
					>
						<Icone nome="trash" tamanho={20} />
					</button>
				</div>
				<p class="texto-marcado clamp">{textos[chaveDestaque(item.destaque)] ?? ''}</p>
				{#if mostrarNota && item.destaque.nota.trim()}<p class="nota-texto">{item.destaque.nota}</p>{/if}
				</DeslizarParaAcao>
			</li>
		{/snippet}

		{#if abaNotas === 'favoritos'}
			{#if totalFavoritos}
				{#key abaNotas}<ul class="lista" in:troca>
					{#each favoritosMarcacoes as m (m.livro + m.capitulo + ':' + m.versiculo)}
						{@render cartaoMarcacao(m, false)}
					{/each}
					{#each favoritosDestaques as item (item.destaque.slug + item.destaque.capitulo + '/' + item.destaque.paragrafo)}
						{@render cartaoDestaque(item, false)}
					{/each}
				</ul>{/key}
			{:else}
				<section class="vazio" in:troca>
					<span class="vazio-icone"><Icone nome={busca ? 'magnifyingGlassMinus' : 'bookmark'} tamanho={44} /></span>
					<h2>{busca ? 'Nada encontrado' : 'Nenhum favorito'}</h2>
					{#if busca}<p>Confira a escrita ou apague a busca para ver todos os favoritos.</p>{:else}<p>{dicas[origem].favorito}</p>{/if}
				</section>
			{/if}
		{:else if totalNotas}
			<ul class="lista" in:troca>
				{#each notasMarcacoes as m (m.livro + m.capitulo + ':' + m.versiculo)}
					{@render cartaoMarcacao(m, true)}
				{/each}
				{#each notasDestaques as item (item.destaque.slug + item.destaque.capitulo + '/' + item.destaque.paragrafo)}
					{@render cartaoDestaque(item, true)}
				{/each}
			</ul>
		{:else}
			<section class="vazio" in:troca>
				<span class="vazio-icone"><Icone nome={busca ? 'magnifyingGlassMinus' : 'penToSquare'} tamanho={44} /></span>
				<h2>{busca ? 'Nada encontrado' : 'Nenhuma anotação'}</h2>
				{#if busca}<p>Confira a escrita ou apague a busca para ver todas as anotações.</p>{:else}<p>{dicas[origem].nota}</p>{/if}
			</section>
		{/if}
	</div>
{/if}

<dialog class="dialogo" bind:this={dialogo} aria-labelledby="dialogo-titulo">
	<h2 id="dialogo-titulo">{dialogoTitulo}</h2>
	<p>{dialogoTexto}</p>
	<div class="dialogo-acoes">
		<button class="botao-quieto" type="button" onclick={() => dialogo?.close()}>Cancelar</button>
		<button
			class="botao botao-primario"
			type="button"
			onclick={() => {
				dialogo?.close();
				aoConfirmarDialogo?.();
			}}
		>
			{dialogoAcao}
		</button>
	</div>
</dialog>

{#if editando}
	<dialog
		class="dialogo"
		{@attach modal}
		bind:this={dialogoEditar}
		aria-labelledby="editar-titulo"
		onclose={() => (editando = null)}
	>
		<h2 id="editar-titulo">{editando.referencia}</h2>
		<label class="rotulo-campo" for="nota-editada">Sua anotação</label>
		<textarea id="nota-editada" class="campo" rows="4" bind:value={editando.nota}></textarea>
		<div class="dialogo-acoes">
			<button class="botao-quieto" type="button" onclick={() => dialogoEditar?.close()}>Cancelar</button>
			<button
				class="botao botao-primario"
				type="button"
				onclick={() => {
					editando?.salvar(editando.nota);
					dialogoEditar?.close();
				}}
			>
				Salvar
			</button>
		</div>
	</dialog>
{/if}

{#if importando}
	<dialog
		class="dialogo"
		{@attach modal}
		bind:this={dialogoImportar}
		aria-labelledby="importar-titulo"
		onclose={() => (importando = false)}
	>
		<h2 id="importar-titulo">Importar cópia</h2>
		<p>Cole aqui o texto exportado. Nada é apagado: a cópia se junta ao que já está no aparelho.</p>
		<label class="rotulo-campo" for="texto-importar">Texto exportado</label>
		<textarea id="texto-importar" class="campo" rows="6" bind:value={textoImportar}></textarea>
		{#if erroImportar}<p class="erro-importar" role="alert">{erroImportar}</p>{/if}
		<div class="dialogo-acoes">
			<button class="botao-quieto" type="button" onclick={() => dialogoImportar?.close()}>Cancelar</button>
			<button class="botao botao-primario" type="button" onclick={confirmarImportar}>Importar</button>
		</div>
	</dialog>
{/if}

<style>
	.abas-notas {
		position: sticky;
		top: 56px;
		/* Abaixo da barra (9): o menu dela abre por cima das abas. */
		z-index: 8;
		display: flex;
		justify-content: center;
		background: var(--fundo);
		border-bottom: 1px solid var(--divisor);
	}
	.abas-notas button {
		transition: background-color 140ms cubic-bezier(0.33, 1, 0.68, 1), color 140ms cubic-bezier(0.33, 1, 0.68, 1);
		min-height: 48px;
		padding: 0 16px;
		border: 0;
		background: transparent;
		color: var(--texto-suave);
		font: inherit;
		font-size: 14px;
		font-weight: 600;
		cursor: pointer;
	}
	.abas-notas .ativa {
		color: var(--metal-claro);
		box-shadow: inset 0 -2px 0 var(--metal);
	}
	.notas { padding-top: 12px; }
	.erro-importar { margin: 10px 0 0; font-size: 14px; line-height: 1.45; color: var(--carmim); }
	.aviso-perda {
		display: flex;
		align-items: center;
		gap: 12px;
		margin: 0 0 12px;
		padding: 12px 16px;
		border: 1px solid rgb(from var(--metal) r g b / 0.5);
		border-radius: 14px;
		background: var(--superficie);
	}
	.aviso-perda p { flex: 1; margin: 0; font-size: 14px; line-height: 1.45; }
	.campo-busca-notas { position: relative; margin: 0 0 12px; }
	.campo-busca-notas .campo { padding-left: 48px; padding-right: 48px; }
	.prefixo {
		position: absolute;
		left: 0;
		display: grid;
		place-items: center;
		width: 48px;
		height: 100%;
		color: var(--texto-suave);
		pointer-events: none;
	}
	.limpar {
		position: absolute;
		right: 0;
		top: 0;
		display: grid;
		place-items: center;
		width: 48px;
		height: 100%;
		border: 0;
		background: transparent;
		color: var(--metal);
		cursor: pointer;
	}
	.lista { display: grid; gap: 10px; list-style: none; margin: 0; padding: 0; }
	.nota { padding: 12px 8px 12px 16px; }
	.nota-topo { display: flex; align-items: center; gap: 4px; }
	.referencia {
		display: flex;
		flex: 1;
		flex-direction: column;
		justify-content: center;
		min-width: 0;
		min-height: 48px;
		font-size: 14px;
		font-weight: 600;
		line-height: 1.35;
		color: var(--metal-claro);
		text-decoration: none;
	}
	.origem {
		display: block;
		font-size: 12px;
		font-weight: 500;
		color: var(--texto-suave);
	}
	.icone-acao {
		display: grid;
		place-items: center;
		width: 48px;
		height: 48px;
		flex: none;
		border: 0;
		border-radius: 999px;
		background: transparent;
		color: var(--metal);
		cursor: pointer;
	}
	.icone-acao:hover { background: rgb(from var(--metal) r g b / 0.05); }
	.icone-acao:active { background: rgb(from var(--metal) r g b / 0.16); }
	.texto-marcado { margin: 4px 8px 0 0; font-size: calc(15px * var(--escala-leitura, 1)); line-height: 1.55; }
	.texto-marcado.clamp {
		display: -webkit-box;
		-webkit-box-orient: vertical;
		-webkit-line-clamp: 4;
		line-clamp: 4;
		overflow: hidden;
	}
	.nota-texto {
		margin: 12px 8px 0 0;
		padding: 12px;
		border-left: 3px solid var(--metal);
		border-radius: 10px;
		background: var(--superficie-alta);
		font-size: calc(15px * var(--escala-leitura, 1));
		font-style: italic;
		line-height: 1.55;
	}
	.vazio {
		display: grid;
		justify-items: center;
		align-content: center;
		min-height: calc(100dvh - 280px);
		padding: 32px;
		text-align: center;
	}
	.vazio-icone { display: grid; place-items: center; color: var(--traco); }
	.vazio h2 { margin-top: 16px; font-size: 19px; }
	.vazio p { margin: 8px 0 0; font-size: 13px; line-height: 1.45; color: var(--texto-suave); }
	.entrar { display: grid; gap: 12px; justify-items: start; }
	.entrar h2 { margin: 0; font-size: 19px; }
	.entrar p { margin: 0; color: var(--texto-suave); }
	.menu-copia { position: relative; }
	.menu {
		position: absolute;
		right: 0;
		top: 48px;
		z-index: 20;
		display: grid;
		min-width: 220px;
		padding: 8px;
		border: 1px solid var(--borda);
		border-radius: 14px;
		background: var(--superficie);
		box-shadow: 0 8px 24px var(--sombra);
	}
	.menu button {
		display: flex;
		align-items: center;
		gap: 12px;
		min-height: 48px;
		padding: 0 12px;
		border: 0;
		border-radius: 10px;
		background: transparent;
		color: var(--texto);
		font: inherit;
		text-align: left;
		cursor: pointer;
	}
	.menu button:hover { background: rgb(from var(--metal) r g b / 0.05); }
	.dialogo {
		width: min(92vw, 460px);
		padding: 24px;
		border: 1px solid var(--borda);
		border-radius: 14px;
		background: var(--superficie);
		color: var(--texto);
	}
	.dialogo::backdrop { background: rgb(0 0 0 / 0.5); }
	.dialogo h2 { margin: 0 0 12px; font-size: 19px; }
	.dialogo p { line-height: 1.5; }
	.dialogo textarea { width: 100%; box-sizing: border-box; }
	.rotulo-campo { display: block; margin: 12px 0 6px; font-size: 14px; color: var(--texto-suave); }
	.dialogo-acoes { display: flex; justify-content: flex-end; gap: 8px; margin-top: 20px; }
</style>
