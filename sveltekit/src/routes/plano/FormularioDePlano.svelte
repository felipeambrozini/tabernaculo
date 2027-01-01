<script lang="ts">
	import { untrack } from 'svelte';
	import Icone from '#lib/Icone.svelte';
	import { canon, catalogo, normalizar } from '#lib/dados.ts';
	import {
		carregarIndiceDeDevocionais,
		montarDiasDaReceita,
		nomeDoSlugDoPlano,
		tituloPadraoDoPlano,
		totalDeCapitulos,
		type IndiceDeDevocionais,
		type OrigemDoPlano
	} from '#lib/planos.ts';
	import { fecharDepois } from '#lib/aviso.ts';
	import AvisoComDesfazer from './AvisoComDesfazer.svelte';
	import { flip } from 'svelte/animate';
	import { duracaoDoMovimento } from '#lib/movimento.ts';

	export type DadosDoFormulario = {
		titulo: string;
		livros: string[];
		dias: number;
		incluirDevocionais: boolean;
		devocionalAntes: boolean;
	};

	// Formulário de plano novo e de edição (novo_plano.dart e
	// editar_plano.dart): nome opcional com o título padrão de dica,
	// seletor de livros com busca e atalhos, chips com remover/limpar/
	// reordenar, dias validados até o total de capítulos, devocionais e
	// prévia. Na edição, mudar livros ou dias avisa que remonta e o
	// botão vira "Mudar e reiniciar".
	let {
		origem,
		inicial = null,
		rotuloSalvar = 'Criar plano',
		comPrevia = true,
		compartilhado = false,
		aoSalvar
	}: {
		origem: OrigemDoPlano;
		inicial?: DadosDoFormulario | null;
		rotuloSalvar?: string;
		comPrevia?: boolean;
		compartilhado?: boolean;
		aoSalvar: (dados: DadosDoFormulario) => void;
	} = $props();

	// O formulário nasce dos dados iniciais e depois é do usuário:
	// untrack deixa claro que mudar a prop não remonta os campos.
	let titulo = $state(untrack(() => inicial?.titulo ?? ''));
	let livros = $state<string[]>(untrack(() => [...(inicial?.livros ?? [])]));
	let diasTexto = $state(untrack(() => String(inicial?.dias ?? 30)));
	let incluirDevocionais = $state(untrack(() => inicial?.incluirDevocionais ?? false));
	let devocionalAntes = $state(untrack(() => inicial?.devocionalAntes ?? true));
	let erro = $state('');
	let indice = $state<IndiceDeDevocionais | null>(null);

	const dias = $derived(Number.parseInt(diasTexto, 10) || 0);
	const capitulos = $derived(totalDeCapitulos(livros, origem));
	const mudouODiaADia = $derived(
		inicial != null &&
			(dias !== inicial.dias ||
				livros.length !== inicial.livros.length ||
				livros.some((slug, i) => slug !== inicial.livros[i]))
	);
	const previa = $derived(
		comPrevia
			? montarDiasDaReceita({
					livros,
					dias,
					origem,
					incluirDevocionais: origem === 'biblia' && incluirDevocionais,
					devocionalAntes,
					indiceDeDevocionais: indice
				})
			: []
	);

	$effect(() => {
		if (origem !== 'biblia' || !incluirDevocionais || indice) return;
		carregarIndiceDeDevocionais()
			.then((carregado) => (indice = carregado))
			.catch(() => {});
	});

	function validarDias(): string {
		if (!Number.isInteger(dias) || dias < 1) {
			return inicial
				? 'Informe em quantos dias o plano acontece'
				: 'Informe em quantos dias o plano acontece.';
		}
		if (capitulos > 0 && dias > capitulos) {
			return inicial
				? `Os livros têm ${capitulos} capítulos; o máximo é ${capitulos} dias`
				: `Os livros têm ${capitulos} capítulos; o máximo é ${capitulos} dias.`;
		}
		return '';
	}
	const erroDosDias = $derived(diasTexto === '' ? '' : validarDias());

	function salvar() {
		if (!livros.length) {
			erro = 'Escolha pelo menos um livro';
			return;
		}
		const problema = validarDias();
		if (problema) {
			erro = problema;
			return;
		}
		erro = '';
		aoSalvar({
			titulo: titulo.trim(),
			livros: [...livros],
			dias,
			incluirDevocionais: origem === 'biblia' && incluirDevocionais,
			devocionalAntes
		});
	}

	// --- Livros escolhidos: chips, remover/limpar com Desfazer, ordem ---
	let expandido = $state(false);
	let aviso = $state<{ texto: string; slugs: string[]; indice: number } | null>(null);
	let relogioDoAviso: ReturnType<typeof setTimeout> | undefined;
	function avisarRemocao(texto: string, slugs: string[], indice: number) {
		aviso = { texto, slugs, indice };
		clearTimeout(relogioDoAviso);
		relogioDoAviso = fecharDepois(() => (aviso = null));
	}
	function removerLivro(slug: string) {
		const indice = livros.indexOf(slug);
		livros = livros.filter((item) => item !== slug);
		avisarRemocao(`${nomeDoSlugDoPlano(slug, origem)} removido`, [slug], indice);
	}
	function limparLivros() {
		const backup = [...livros];
		livros = [];
		avisarRemocao(`${backup.length} livros removidos`, backup, 0);
	}
	function desfazerRemocao() {
		if (!aviso) return;
		const proximos = [...livros];
		let ponto = Math.min(Math.max(aviso.indice, 0), proximos.length);
		for (const slug of aviso.slugs) {
			if (!proximos.includes(slug)) proximos.splice(ponto++, 0, slug);
		}
		livros = proximos;
		aviso = null;
	}
	const colapsado = $derived(livros.length > 6 && !expandido);
	const visiveis = $derived(colapsado ? livros.slice(0, 6) : livros);

	// --- Seletor de livros ---
	let seletor = $state<HTMLDialogElement | null>(null);
	let busca = $state('');
	let selecionados = $state<Set<string>>(new Set());
	const opcoes = $derived(
		origem === 'biblioteca'
			? catalogo.map((obra) => ({
					slug: obra.slug,
					nome: obra.titulo,
					subtitulo: obra.subtitulo,
					capitulos: obra.capitulos,
					testamento: ''
				}))
			: canon.map((livro) => ({
					slug: livro.slug,
					nome: livro.nome,
					subtitulo: '',
					capitulos: livro.capitulos,
					testamento: livro.testamento
				}))
	);
	const achados = $derived.by(() => {
		const termo = normalizar(busca);
		if (!termo) return opcoes;
		return opcoes.filter(
			(opcao) => normalizar(opcao.nome).includes(termo) || normalizar(opcao.subtitulo).includes(termo)
		);
	});
	function abrirSeletor() {
		selecionados = new Set(livros);
		busca = '';
		seletor?.showModal();
	}
	function alternarSelecionado(slug: string, marcado: boolean) {
		const proximos = new Set(selecionados);
		if (marcado) proximos.add(slug);
		else proximos.delete(slug);
		selecionados = proximos;
	}
	function estadoDoTestamento(testamento: string): 'todos' | 'nenhum' | 'parte' {
		const grupo = opcoes.filter((opcao) => opcao.testamento === testamento);
		const marcados = grupo.filter((opcao) => selecionados.has(opcao.slug)).length;
		return marcados === 0 ? 'nenhum' : marcados === grupo.length ? 'todos' : 'parte';
	}
	function alternarTestamento(testamento: string) {
		const grupo = opcoes.filter((opcao) => opcao.testamento === testamento);
		const proximos = new Set(selecionados);
		if (estadoDoTestamento(testamento) === 'todos') {
			for (const opcao of grupo) proximos.delete(opcao.slug);
		} else {
			for (const opcao of grupo) proximos.add(opcao.slug);
		}
		selecionados = proximos;
	}
	function confirmarSeletor() {
		// Quem já estava mantém a ordem; livro novo entra no fim, na ordem
		// do cânon (ou da estante).
		livros = [
			...livros.filter((slug) => selecionados.has(slug)),
			...opcoes
				.filter((opcao) => selecionados.has(opcao.slug) && !livros.includes(opcao.slug))
				.map((opcao) => opcao.slug)
		];
		seletor?.close();
	}

	// --- Ordem de leitura ---
	let dialogoDaOrdem = $state<HTMLDialogElement | null>(null);
	let ordem = $state<string[]>([]);
	function abrirOrdem() {
		ordem = [...livros];
		dialogoDaOrdem?.showModal();
	}
	function mover(de: number, para: number) {
		if (para < 0 || para >= ordem.length) return;
		const proximos = [...ordem];
		const [slug] = proximos.splice(de, 1);
		proximos.splice(para, 0, slug);
		ordem = proximos;
	}

	// Arrastar com peso (Felipe, 01/01/2027): segurar o grip levanta a
	// linha com sombra e escala, arrastar reordena ao vivo e os irmãos
	// deslizam com flip. As setas continuam para quem não arrasta.
	let arrastandoSlug = $state<string | null>(null);
	let arrastoY = $state(0);
	let arrastoInicioY = 0;
	let arrastoAltura = 56;
	function comecarArrasto(evento: PointerEvent, slug: string) {
		const linha = (evento.currentTarget as HTMLElement).closest('.linha-ordem') as HTMLElement | null;
		arrastoAltura = linha?.offsetHeight || 56;
		arrastandoSlug = slug;
		arrastoY = 0;
		arrastoInicioY = evento.clientY;
		(evento.currentTarget as HTMLElement).setPointerCapture(evento.pointerId);
	}
	function moverArrasto(evento: PointerEvent) {
		if (!arrastandoSlug) return;
		arrastoY = evento.clientY - arrastoInicioY;
		const de = ordem.indexOf(arrastandoSlug);
		const passos = Math.round(arrastoY / arrastoAltura);
		if (passos !== 0) {
			const para = Math.max(0, Math.min(ordem.length - 1, de + passos));
			if (para !== de) {
				mover(de, para);
				arrastoInicioY += (para - de) * arrastoAltura;
				arrastoY = evento.clientY - arrastoInicioY;
			}
		}
	}
	function soltarArrasto() {
		arrastandoSlug = null;
		arrastoY = 0;
	}
</script>

<section class="formulario" aria-label={inicial ? 'Editar plano' : 'Novo plano'}>
	{#if mudouODiaADia}
		<div class="banner" role="status">
			<span class="filete" aria-hidden="true"></span>
			<p>
				{compartilhado
					? 'Mudar os livros ou os dias remonta o plano: o progresso de todos os participantes recomeça do zero.'
					: 'Mudar os livros ou os dias remonta o plano: o progresso já marcado será apagado.'}
			</p>
		</div>
	{/if}

	<label class="campo-rotulo">
		{inicial ? 'Nome do plano' : 'Nome do plano (opcional)'}
		<input
			class="campo"
			type="text"
			placeholder={livros.length
				? tituloPadraoDoPlano(livros, dias, origem)
				: origem === 'biblioteca'
					? 'Ex.: Ler os sermões'
					: 'Ex.: Ler os Evangelhos'}
			bind:value={titulo}
		/>
	</label>

	<div>
		<p class="titulo-campo">Quais livros?</p>
		<button class="botao escolher" type="button" onclick={abrirSeletor}>
			<Icone nome="book" tamanho={16} />
			{livros.length === 0
				? 'Escolher livros'
				: livros.length === 1
					? '1 livro escolhido'
					: `${livros.length} livros escolhidos`}
		</button>
		{#if livros.length}
			{#if colapsado}
				<p class="resumo-livros">
					{livros.length} livros: {nomeDoSlugDoPlano(livros[0], origem)}…{nomeDoSlugDoPlano(
						livros[livros.length - 1],
						origem
					)}
				</p>
			{/if}
			<div class="chips">
				{#each visiveis as slug, i (slug)}
					<span class="chip chip-livro">
						{livros.length > 1 ? `${i + 1} · ${nomeDoSlugDoPlano(slug, origem)}` : nomeDoSlugDoPlano(slug, origem)}
						<button
							type="button"
							aria-label="Remover {nomeDoSlugDoPlano(slug, origem)}"
							onclick={() => removerLivro(slug)}
						>
							<Icone nome="xmark" tamanho={12} />
						</button>
					</span>
				{/each}
			</div>
			<div class="acoes-livros">
				{#if livros.length > 6}
					<button
						class="botao-quieto"
						type="button"
						aria-expanded={expandido}
						onclick={() => (expandido = !expandido)}
					>
						<Icone nome="chevronDown" tamanho={14} />
						{colapsado ? `Ver todos (${livros.length})` : 'Ver menos'}
					</button>
				{/if}
				{#if livros.length > 1}
					<button class="botao-quieto" type="button" onclick={limparLivros}>Limpar</button>
					<button class="botao-quieto" type="button" onclick={abrirOrdem}>
						<Icone nome="listOl" tamanho={14} />
						Alterar ordem de leitura
					</button>
				{/if}
			</div>
		{/if}
	</div>

	<label class="campo-rotulo">
		Em quantos dias?
		<input
			class="campo"
			type="number"
			inputmode="numeric"
			min="1"
			bind:value={diasTexto}
			aria-invalid={erroDosDias ? 'true' : undefined}
		/>
		<span class="ajuda">
			{capitulos === 0
				? 'Escolha os livros para ver o tamanho do plano'
				: `O plano terá ${capitulos} ${capitulos === 1 ? 'capítulo' : 'capítulos'}`}
		</span>
		{#if erroDosDias}<span class="erro" role="alert">{erroDosDias}</span>{/if}
	</label>

	{#if origem === 'biblia'}
		<div>
			<label class="devocionais">
				<input type="checkbox" bind:checked={incluirDevocionais} />
				<span>
					<strong>Incluir devocionais dos livros</strong>
					<small>
						Junto de cada capítulo, os devocionais de Manhã, Noite, Promessas de Deus e O
						Intérprete que citam aquele texto.
					</small>
				</span>
			</label>
			{#if incluirDevocionais}
				<div class="ordem-devocionais" role="group" aria-label="Ordem dos devocionais">
					<button
						type="button"
						class={{ chip: true, ativa: devocionalAntes }}
						aria-pressed={devocionalAntes}
						onclick={() => (devocionalAntes = true)}
					>
						Antes do capítulo
					</button>
					<button
						type="button"
						class={{ chip: true, ativa: !devocionalAntes }}
						aria-pressed={!devocionalAntes}
						onclick={() => (devocionalAntes = false)}
					>
						Depois do capítulo
					</button>
				</div>
			{/if}
		</div>
	{/if}

	{#if comPrevia && previa.length}
		<section class="cartao previa" aria-label="Prévia do plano">
			<h2>Prévia</h2>
			{#each previa.slice(0, 5) as dia (dia.numero)}
				<p>Dia {dia.numero} · {dia.rotulo}</p>
			{/each}
			{#if previa.length > 5}
				<p class="mais">
					{previa.length === 6 ? '… e mais 1 dia' : `… e mais ${previa.length - 5} dias`}
				</p>
			{/if}
		</section>
	{/if}

	{#if erro}<p class="erro" role="alert">{erro}</p>{/if}
	<button class="botao botao-primario salvar" type="button" onclick={salvar}>
		{#if !inicial}<Icone nome="check" tamanho={20} />{/if}
		{mudouODiaADia ? 'Mudar e reiniciar' : rotuloSalvar}
	</button>
</section>

{#if aviso}
	<AvisoComDesfazer
		texto={aviso.texto}
		aoAgir={desfazerRemocao}
		aoFechar={() => (aviso = null)}
	/>
{/if}

<dialog bind:this={seletor} class="dialogo seletor" aria-label="Escolher livros">
	<h2>Escolher livros ({selecionados.size} de {opcoes.length})</h2>
	<input class="campo busca" type="search" placeholder="Buscar livro" bind:value={busca} />
	<div class="lista-seletor">
		{#if origem === 'biblia' && !busca}
			{#each [['antigo', 'Antigo Testamento'], ['novo', 'Novo Testamento']] as [testamento, nome]}
				{const estado = $derived(estadoDoTestamento(testamento))}
				{const grupo = $derived(opcoes.filter((opcao) => opcao.testamento === testamento))}
				<label class="linha-seletor">
					<input
						type="checkbox"
						checked={estado === 'todos'}
						indeterminate={estado === 'parte'}
						onchange={() => alternarTestamento(testamento)}
					/>
					<span>
						<strong>{nome}</strong>
						<small>{grupo.length} livros</small>
					</span>
				</label>
			{/each}
			<p class="nota-seletor">
				Caixa cheia marca o testamento inteiro. Traço quer dizer que só parte dele está marcada.
			</p>
			<hr />
		{/if}
		{#if achados.length === 0}
			<div class="vazio-seletor">
				<p>Nenhum livro encontrado</p>
				<button class="botao-quieto" type="button" onclick={() => (busca = '')}>
					Limpar busca
				</button>
			</div>
		{:else}
			{#each achados as opcao (opcao.slug)}
				<label class="linha-seletor">
					<input
						type="checkbox"
						checked={selecionados.has(opcao.slug)}
						onchange={(evento) =>
							alternarSelecionado(opcao.slug, (evento.currentTarget as HTMLInputElement).checked)}
					/>
					<span>
						<strong>{opcao.nome}</strong>
						<small>{opcao.capitulos} {opcao.capitulos === 1 ? 'capítulo' : 'capítulos'}</small>
					</span>
				</label>
			{/each}
		{/if}
	</div>
	<div class="acoes-dialogo">
		<button class="botao-quieto" type="button" onclick={() => seletor?.close()}>Cancelar</button>
		<button
			class="botao botao-primario"
			type="button"
			disabled={selecionados.size === 0}
			onclick={confirmarSeletor}
		>
			Confirmar
		</button>
	</div>
</dialog>

<dialog bind:this={dialogoDaOrdem} class="dialogo seletor" aria-label="Ordem de leitura">
	<h2>Ordem de leitura</h2>
	<p class="nota-seletor">Você escolhe a ordem, e ela define o que cai em cada dia.</p>
	<div class="lista-seletor">
		{#each ordem as slug, i (slug)}
			<div
				class={{ 'linha-ordem': true, levantada: arrastandoSlug === slug }}
				animate:flip={{ duration: arrastandoSlug === slug ? 0 : duracaoDoMovimento(200) }}
				style={arrastandoSlug === slug ? `transform: translateY(${arrastoY}px) scale(1.02)` : undefined}
			>
				<span
					class="grip"
					aria-hidden="true"
					onpointerdown={(evento) => comecarArrasto(evento, slug)}
					onpointermove={moverArrasto}
					onpointerup={soltarArrasto}
					onpointercancel={soltarArrasto}
				><Icone nome="gripLines" tamanho={16} /></span>
				<span class="nome-ordem">
					<strong>{i + 1}º · {nomeDoSlugDoPlano(slug, origem)}</strong>
					<small>
						{opcoes.find((opcao) => opcao.slug === slug)?.capitulos ?? 0} capítulos
					</small>
				</span>
				<button
					class="icone-acao"
					type="button"
					disabled={i === 0}
					aria-label="Mover {nomeDoSlugDoPlano(slug, origem)} para cima"
					onclick={() => mover(i, i - 1)}
				>
					<Icone nome="arrowUp" tamanho={16} />
				</button>
				<button
					class="icone-acao"
					type="button"
					disabled={i === ordem.length - 1}
					aria-label="Mover {nomeDoSlugDoPlano(slug, origem)} para baixo"
					onclick={() => mover(i, i + 1)}
				>
					<Icone nome="arrowDown" tamanho={16} />
				</button>
			</div>
		{/each}
	</div>
	<div class="acoes-dialogo">
		<button class="botao-quieto" type="button" onclick={() => dialogoDaOrdem?.close()}>
			Cancelar
		</button>
		<button
			class="botao botao-primario"
			type="button"
			onclick={() => {
				livros = [...ordem];
				dialogoDaOrdem?.close();
			}}
		>
			Salvar ordem
		</button>
	</div>
</dialog>

<style>
	.formulario {
		display: grid;
		gap: 20px;
	}
	.banner {
		padding: 12px;
		border: 1px solid rgb(from var(--traco) r g b / 0.5);
		border-radius: 12px;
	}
	.banner .filete {
		display: block;
		width: 48px;
		height: 2px;
		margin-bottom: 8px;
		background: var(--metal);
	}
	.banner p {
		margin: 0;
		font-size: 15px;
		line-height: 1.5;
	}
	.campo-rotulo {
		display: grid;
		gap: 8px;
		font-size: 15px;
		color: var(--texto-suave);
	}
	.titulo-campo {
		margin: 0 0 8px;
		font-size: 16px;
		font-weight: 600;
		color: var(--texto);
	}
	.ajuda {
		font-size: 12px;
		color: var(--texto-suave);
	}
	.erro {
		margin: 0;
		font-size: 13px;
		color: var(--carmim);
	}
	.escolher {
		width: 100%;
	}
	.resumo-livros {
		margin: 10px 0 0;
		font-size: 13px;
		color: var(--texto-suave);
	}
	.chips {
		display: flex;
		flex-wrap: wrap;
		gap: 8px;
		margin-top: 10px;
	}
	.chip-livro {
		cursor: default;
	}
	/* Desenho de 24, alvo de 48: o ::after cresce em volta. */
	.chip-livro button {
		position: relative;
		display: grid;
		place-items: center;
		width: 24px;
		height: 24px;
		margin-right: -8px;
		border: 0;
		border-radius: 50%;
		background: transparent;
		color: var(--metal);
		cursor: pointer;
	}
	.chip-livro button::after {
		content: '';
		position: absolute;
		inset: -12px;
	}
	.acoes-livros {
		display: flex;
		flex-wrap: wrap;
		gap: 8px;
		margin-top: 4px;
	}
	.devocionais {
		display: flex;
		gap: 12px;
		align-items: flex-start;
		cursor: pointer;
	}
	.devocionais input {
		width: 20px;
		height: 20px;
		margin: 2px 0 0;
		accent-color: var(--metal);
	}
	.devocionais strong {
		display: block;
		font-size: 15px;
		font-weight: 500;
		color: var(--texto);
	}
	.devocionais small {
		display: block;
		margin-top: 2px;
		font-size: 13px;
		line-height: 1.45;
		color: var(--texto-suave);
	}
	.ordem-devocionais {
		display: flex;
		flex-wrap: wrap;
		gap: 8px;
		margin-top: 8px;
		padding: 12px;
		border: 1px solid rgb(from var(--traco) r g b / 0.5);
		border-radius: 12px;
	}
	.ordem-devocionais .chip.ativa {
		background: var(--metal);
		border-color: var(--metal);
		color: var(--sobre-botao);
		font-weight: 600;
	}
	.previa {
		padding: 16px;
	}
	.previa h2 {
		margin: 0 0 8px;
		font-size: 14px;
		font-weight: 600;
		color: var(--texto-suave);
	}
	.previa p {
		margin: 0 0 4px;
		font-size: 13px;
		line-height: 1.45;
	}
	.previa .mais {
		color: var(--texto-suave);
	}
	.salvar {
		width: 100%;
		margin-top: 4px;
	}
	.dialogo {
		width: min(calc(100% - 32px), 460px);
		max-height: min(86dvh, 640px);
		padding: 20px;
		border: 1px solid var(--traco);
		border-radius: 14px;
		background: var(--superficie-alta);
		color: var(--texto);
	}
	.dialogo::backdrop {
		background: rgb(0 0 0 / 0.55);
	}
	.dialogo h2 {
		margin: 0 0 12px;
		font-size: 20px;
	}
	.busca {
		margin-bottom: 12px;
	}
	.lista-seletor {
		overflow-y: auto;
		max-height: 46dvh;
	}
	.linha-seletor {
		display: flex;
		align-items: center;
		gap: 12px;
		min-height: 48px;
		padding: 4px 8px;
		cursor: pointer;
	}
	.linha-seletor input {
		width: 20px;
		height: 20px;
		margin: 0;
		accent-color: var(--metal);
	}
	.linha-seletor strong {
		display: block;
		font-size: 15px;
		font-weight: 500;
	}
	.linha-seletor small,
	.nome-ordem small {
		display: block;
		font-size: 12px;
		color: var(--texto-suave);
	}
	.nota-seletor {
		margin: 4px 16px 8px;
		font-size: 13px;
		line-height: 1.45;
		color: var(--texto-suave);
	}
	.lista-seletor hr {
		border: 0;
		border-top: 1px solid var(--traco);
		margin: 8px 0;
	}
	.vazio-seletor {
		display: grid;
		justify-items: center;
		gap: 8px;
		padding: 20px 0;
	}
	.vazio-seletor p {
		margin: 0;
	}
	.acoes-dialogo {
		display: flex;
		justify-content: flex-end;
		gap: 8px;
		margin-top: 16px;
	}
	.acoes-dialogo .botao-primario:disabled {
		opacity: 0.38;
		cursor: default;
	}
	.linha-ordem {
		display: flex;
		align-items: center;
		gap: 8px;
		min-height: 56px;
		padding: 4px 0;
	}
	.linha-ordem.levantada {
		position: relative;
		z-index: 2;
		background: var(--superficie-alta);
		border-radius: 12px;
		box-shadow: 0 10px 24px var(--sombra);
		transition: box-shadow 200ms ease-out, background-color 200ms ease-out;
	}
	@media (prefers-reduced-motion: reduce) {
		.linha-ordem.levantada {
			transition: none;
		}
	}
	.grip {
		touch-action: none;
		cursor: grab;
		padding: 12px 4px;
		margin: -12px -4px;
		color: var(--texto-suave);
	}
	.nome-ordem {
		flex: 1;
	}
	.nome-ordem strong {
		display: block;
		font-size: 15px;
		font-weight: 500;
	}
	.icone-acao {
		display: grid;
		place-items: center;
		width: 48px;
		height: 48px;
		border: 0;
		border-radius: 12px;
		background: transparent;
		color: var(--metal);
		cursor: pointer;
	}
	.icone-acao:disabled {
		opacity: 0.38;
		cursor: default;
	}
</style>
