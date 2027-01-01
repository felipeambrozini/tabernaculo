<script lang="ts">
	// A folha de ações da leitura (linha_de_versiculo.dart e
	// cartao_de_leitura.dart do Flutter): Copiar, Compartilhar, Anotar
	// e Favoritar, nesta ordem; anotar e favoritar só com conta. Com
	// nota, o item vira Editar anotação e o de remover dos favoritos
	// some, porque a nota mantém a marcação. Remover avisa com
	// Desfazer. Compartilhar leva o cartão-imagem junto do texto.
	// Na Bíblia, o comentário de Spurgeon mora na folha: título, voz e
	// texto em itálico, e copiar/compartilhar pergunta a parte.
	// É um <dialog> modal, como as outras folhas: o foco entra nela e
	// volta para quem abriu, e Esc fecha. Com a nota aberta, tocar fora
	// não fecha e Esc só volta às ações, para não perder o que foi escrito.
	import { untrack } from 'svelte';
	import Icone from '#lib/Icone.svelte';
	import Candeia from '#lib/Candeia.svelte';
	import { altura, troca } from '#lib/movimento.ts';
	import Player from '#lib/Player.svelte';
	import Esqueleto from '#lib/Esqueleto.svelte';
	import { mostrarAviso, mostrarErro, duracaoDeAvisoAutomatico } from '#lib/aviso.ts';
	import { compartilharCartao } from '#lib/cartao-imagem.ts';

	export type ComentarioDaFolha = {
		/** Texto do comentário; vazio enquanto carrega ou se não há. */
		texto: string;
		carregando?: boolean;
		/** Já aparece junto ao texto do capítulo: a folha não repete. */
		juntoAoTexto?: boolean;
		caminhoAudio?: string;
		tituloAudio?: string;
		/** Referência por extenso, para os textos de copiar/compartilhar. */
		referencia: string;
	};

	let {
		aberto = $bindable(false),
		titulo,
		texto,
		textoCompleto,
		link,
		cartao,
		comentario,
		logado = false,
		favoritado = false,
		notaInicial = '',
		aoFavoritar,
		aoAnotar
	}: {
		aberto?: boolean;
		titulo: string;
		/** Trecho mostrado no alto da folha e base dos textos. */
		texto: string;
		/** Texto inteiro de copiar/compartilhar; sem ele, texto + link. */
		textoCompleto?: string;
		link?: string;
		/** Cartão-imagem do compartilhar: texto e assinatura. */
		cartao?: { texto: string; referencia: string };
		comentario?: ComentarioDaFolha;
		logado?: boolean;
		favoritado?: boolean;
		notaInicial?: string;
		aoFavoritar?: () => void;
		aoAnotar?: (nota: string) => void;
	} = $props();

	let folha = $state<HTMLDialogElement | null>(null);
	let cabecalho = $state<HTMLElement | null>(null);
	let anotando = $state(false);
	let nota = $state('');
	let escolhendoParte = $state<'copiar' | 'compartilhar' | null>(null);

	$effect(() => {
		if (aberto) {
			anotando = false;
			escolhendoParte = null;
			// Sem seguir a nota: a sincronia pode trocá-la com a folha
			// aberta, e isso apagaria o que está sendo escrito.
			nota = untrack(() => notaInicial);
			if (!folha?.open) folha?.showModal();
		} else if (folha?.open) {
			folha.close();
		}
	});

	const temNota = $derived(Boolean(notaInicial.trim()));
	const completo = $derived(textoCompleto ?? (link ? `${texto}\n\n${link}` : texto));

	type Parte = 'versiculo' | 'comentario' | 'osDois';

	function textoDaParte(parte: Parte): string {
		if (!comentario) return completo;
		if (parte === 'versiculo') return completo;
		if (parte === 'comentario') {
			return [
				`Comentário no estilo de Spurgeon sobre ${comentario.referencia}`,
				comentario.texto,
				link
			]
				.filter(Boolean)
				.join('\n\n');
		}
		return [
			texto,
			'Comentário no estilo de Spurgeon',
			comentario.texto,
			link
		]
			.filter(Boolean)
			.join('\n\n');
	}

	function cartaoDaParte(parte: Parte): { texto: string; referencia: string } | undefined {
		if (parte === 'comentario' && comentario) {
			return {
				texto: 'Comentário no estilo de Spurgeon',
				referencia: comentario.referencia
			};
		}
		return cartao;
	}

	async function copiar(parte: Parte = 'versiculo') {
		escolhendoParte = null;
		try {
			await navigator.clipboard.writeText(textoDaParte(parte));
			mostrarAviso(
				comentario?.texto
					? parte === 'comentario'
						? 'Comentário copiado'
						: parte === 'osDois'
							? 'Versículo e comentário copiados'
							: 'Versículo copiado'
					: 'Texto copiado'
			);
			aberto = false;
		} catch {
			// O aviso aparece atrás de um diálogo modal: a folha sai antes.
			aberto = false;
			mostrarErro('Não foi possível copiar. Selecione o texto e copie na mão.');
		}
	}

	async function compartilhar(parte: Parte = 'versiculo') {
		escolhendoParte = null;
		const acompanhamento = textoDaParte(parte);
		const imagem = cartaoDaParte(parte);
		try {
			if (imagem) {
				const resultado = await compartilharCartao({
					texto: imagem.texto,
					referencia: imagem.referencia,
					link,
					textoParaAcompanhar: acompanhamento
				});
				if (resultado === 'copiado') mostrarAviso('Texto copiado');
			} else if (navigator.share) {
				await navigator.share({ title: titulo, text: acompanhamento });
			} else {
				await navigator.clipboard.writeText(acompanhamento);
				mostrarAviso('Texto copiado');
			}
			aberto = false;
		} catch (erro) {
			if (erro instanceof Error && erro.name === 'AbortError') return;
			aberto = false;
			mostrarErro('Não foi possível compartilhar. Copie o texto e envie pelo aplicativo que quiser.');
		}
	}

	function aoCopiar() {
		if (comentario?.texto) escolhendoParte = 'copiar';
		else void copiar();
	}

	function aoCompartilhar() {
		if (comentario?.texto) escolhendoParte = 'compartilhar';
		else void compartilhar();
	}

	function favoritar() {
		const removendo = favoritado;
		aoFavoritar?.();
		aberto = false;
		if (removendo) {
			mostrarAviso('Removido dos favoritos', {
				rotuloDeAcao: 'Desfazer',
				aoAgir: () => aoFavoritar?.(),
				duracao: duracaoDeAvisoAutomatico
			});
		}
	}

	function salvarNota() {
		aoAnotar?.(nota.trim());
		aberto = false;
	}

	// O rascunho fica em `nota`: Anotar de novo o traz de volta.
	function voltarDaNota() {
		anotando = false;
		cabecalho?.focus();
	}
</script>

<dialog
	class="folha-acoes"
	bind:this={folha}
	aria-label={titulo}
	data-segura={anotando ? '' : undefined}
	onclick={(evento) => {
		if (evento.target === folha && !anotando) aberto = false;
	}}
	onkeydown={(evento) => {
		// O navegador só deixa segurar o cancel depois de um gesto da
		// pessoa; a tecla dá para segurar sempre.
		if (evento.key !== 'Escape' || !anotando || evento.isComposing) return;
		evento.preventDefault();
		voltarDaNota();
	}}
	oncancel={(evento) => {
		if (!anotando) return;
		evento.preventDefault();
		voltarDaNota();
	}}
	onclose={() => (aberto = false)}
>
	{#if aberto}
		<div class="corpo">
			<div class="alca" aria-hidden="true"></div>
			<!-- O foco começa no título: em "Copiar", a letra grande rolava o
			     texto para fora da vista. -->
			<!-- svelte-ignore a11y_autofocus -->
			<h2 tabindex="-1" autofocus bind:this={cabecalho}>{titulo}</h2>
			<p class="trecho">{texto}</p>
			{#if comentario && !comentario.juntoAoTexto}
				{#if comentario.carregando}
					<div class="comentario-espera"><Esqueleto linhas={3} /></div>
				{:else if comentario.texto}
					<div class="comentario" in:troca>
						<h3>Comentário no estilo de Spurgeon</h3>
						{#if comentario.caminhoAudio}
							<Player
								caminho={comentario.caminhoAudio}
								titulo={comentario.tituloAudio ?? 'Comentário no estilo de Spurgeon'}
								mostrarSemRede={false}
							/>
						{/if}
						<p>{comentario.texto}</p>
					</div>
				{/if}
			{/if}
			{#if anotando}
				<label class="campo-nota">
					<span>Nota</span>
					<textarea class="campo" rows="4" {@attach (campo) => campo.focus()} bind:value={nota} placeholder="Escreva sua nota"></textarea>
				</label>
				<div class="acoes">
					<button class="botao-quieto" type="button" onclick={voltarDaNota}>Voltar</button>
					<button class="botao botao-primario" type="button" onclick={salvarNota}>Salvar nota</button>
				</div>
			{:else if escolhendoParte}
				<div class="lista" role="group" aria-label="Qual parte?">
					<button type="button" onclick={() => (escolhendoParte === 'copiar' ? copiar('versiculo') : compartilhar('versiculo'))}>
						<span>Só o versículo</span>
					</button>
					<button type="button" onclick={() => (escolhendoParte === 'copiar' ? copiar('comentario') : compartilhar('comentario'))}>
						<span>Só o comentário</span>
					</button>
					<button type="button" onclick={() => (escolhendoParte === 'copiar' ? copiar('osDois') : compartilhar('osDois'))}>
						<span>Versículo e comentário</span>
					</button>
					<button type="button" onclick={() => (escolhendoParte = null)}>
						<span>Voltar</span>
					</button>
				</div>
			{:else}
				<div class="lista">
					<button type="button" onclick={aoCopiar}>
						<Icone nome="copy" tamanho={20} /><span>Copiar</span>
					</button>
					<button type="button" onclick={aoCompartilhar}>
						<Icone nome="arrowUpFromBracket" tamanho={20} /><span>Compartilhar</span>
					</button>
					{#if logado && aoAnotar}
						<button type="button" onclick={() => (anotando = true)}>
							<Icone nome="penToSquare" tamanho={20} /><span>{temNota ? 'Editar anotação' : 'Anotar'}</span>
						</button>
					{/if}
					{#if logado && aoFavoritar && !(favoritado && temNota)}
						<button type="button" onclick={favoritar}>
							<span class={{ 'candeia-favorito': true, acesa: favoritado }}><Candeia /></span>
							<span>{favoritado ? 'Remover dos favoritos' : 'Favoritar'}</span>
						</button>
					{/if}
				</div>
			{/if}
		</div>
	{/if}
</dialog>

<style>
	.folha-acoes {
		width: min(100%, 720px);
		max-width: 100%;
		max-height: 86dvh;
		margin: auto auto 0;
		padding: 0;
		border: 0;
		border-radius: 14px 14px 0 0;
		background: var(--superficie);
		color: var(--texto);
	}
	.folha-acoes::backdrop { background: rgb(0 0 0 / 0.54); }
	/* O respiro mora aqui dentro: tocar nele não é tocar fora. */
	.corpo { padding: 10px 20px calc(20px + env(safe-area-inset-bottom)); }
	.alca {
		width: 32px;
		height: 4px;
		margin: 0 auto 14px;
		border-radius: 999px;
		background: var(--divisor);
	}
	h2 {
		margin: 0 0 8px;
		font-family: Cinzel, serif;
		font-size: 20px;
	}
	h2:focus { outline: none; }
	.trecho {
		display: -webkit-box;
		overflow: hidden;
		margin: 0 0 14px;
		color: var(--texto-suave);
		font-size: calc(17px * var(--escala-leitura, 1));
		line-height: 1.5;
		-webkit-box-orient: vertical;
		-webkit-line-clamp: 4;
		line-clamp: 4;
		white-space: pre-line;
	}
	.comentario {
		margin: 0 0 14px;
	}
	.comentario h3 {
		margin: 0 0 10px;
		font-size: 17px;
	}
	.comentario p {
		margin: 12px 0 0;
		font-size: calc(15px * var(--escala-leitura, 1));
		font-style: italic;
		line-height: 1.65;
		white-space: pre-line;
	}
	.comentario-espera {
		margin: 0 0 14px;
	}
	.lista {
		display: grid;
	}
	.lista button {
		display: flex;
		align-items: center;
		gap: 14px;
		min-height: 52px;
		padding: 0 8px;
		border: 0;
		border-top: 1px solid var(--divisor);
		background: transparent;
		color: var(--texto);
		font: inherit;
		text-align: left;
		cursor: pointer;
	}
	.lista button:hover {
		background: rgb(from var(--metal) r g b / 0.06);
	}
	.campo-nota {
		display: grid;
		gap: 6px;
	}
	.acoes {
		display: flex;
		justify-content: flex-end;
		gap: 8px;
		margin-top: 14px;
	}
</style>
