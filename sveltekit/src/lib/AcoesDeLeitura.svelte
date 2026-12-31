<script lang="ts">
	// A folha de ações da leitura (linha_de_versiculo.dart e
	// cartao_de_leitura.dart do Flutter): Copiar, Compartilhar, Anotar
	// e Favoritar, nesta ordem; anotar e favoritar só com conta. Com
	// nota, o item vira Editar anotação e o de remover dos favoritos
	// some, porque a nota mantém a marcação. Remover avisa com
	// Desfazer. Compartilhar leva o cartão-imagem junto do texto.
	// Na Bíblia, o comentário de Spurgeon mora na folha: título, voz e
	// texto em itálico, e copiar/compartilhar pergunta a parte.
	import Icone from '#lib/Icone.svelte';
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

	let anotando = $state(false);
	let nota = $state('');
	let escolhendoParte = $state<'copiar' | 'compartilhar' | null>(null);

	$effect(() => {
		if (aberto) {
			anotando = false;
			escolhendoParte = null;
			nota = notaInicial;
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
			mostrarErro('Não foi possível copiar');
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
			mostrarErro('Não foi possível compartilhar');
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
</script>

{#if aberto}
	<div class="veu" role="presentation" onclick={() => (aberto = false)}>
		<div
			class="folha"
			role="dialog"
			aria-modal="true"
			aria-label={titulo}
			onclick={(evento) => evento.stopPropagation()}
			onkeydown={(evento) => {
				if (evento.key === 'Escape') aberto = false;
			}}
			tabindex="-1"
		>
			<div class="alca" aria-hidden="true"></div>
			<h2>{titulo}</h2>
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
					<textarea class="campo" rows="4" bind:value={nota} placeholder="Escreva sua nota"></textarea>
				</label>
				<div class="acoes">
					<button class="botao-quieto" type="button" onclick={() => (anotando = false)}>Voltar</button>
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
							<Icone nome={favoritado ? 'solidBookmark' : 'bookmark'} tamanho={20} />
							<span>{favoritado ? 'Remover dos favoritos' : 'Favoritar'}</span>
						</button>
					{/if}
				</div>
			{/if}
		</div>
	</div>
{/if}

<style>
	.veu {
		position: fixed;
		inset: 0;
		z-index: 90;
		display: flex;
		align-items: flex-end;
		justify-content: center;
		background: rgb(0 0 0 / 0.55);
	}
	.folha {
		width: min(100%, 720px);
		max-height: 86dvh;
		overflow: auto;
		padding: 10px 20px calc(20px + env(safe-area-inset-bottom));
		border-radius: 20px 20px 0 0;
		background: var(--superficie);
		color: var(--texto);
	}
	.alca {
		width: 44px;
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
	.trecho {
		display: -webkit-box;
		overflow: hidden;
		margin: 0 0 14px;
		color: var(--texto-suave);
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
		font-size: 15px;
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
