<script lang="ts">
	import Icone from '#lib/Icone.svelte';

	let {
		aberto = $bindable(false),
		titulo,
		texto,
		link,
		logado = false,
		favoritado = false,
		notaInicial = '',
		aoFavoritar,
		aoAnotar
	}: {
		aberto?: boolean;
		titulo: string;
		texto: string;
		link?: string;
		logado?: boolean;
		favoritado?: boolean;
		notaInicial?: string;
		aoFavoritar?: () => void;
		aoAnotar?: (nota: string) => void;
	} = $props();

	let anotando = $state(false);
	let nota = $state('');
	let aviso = $state('');

	$effect(() => {
		if (aberto) {
			anotando = false;
			nota = notaInicial;
			aviso = '';
		}
	});

	async function copiar() {
		try {
			await navigator.clipboard.writeText(texto);
			aviso = 'Texto copiado';
		} catch {
			aviso = 'Não foi possível copiar';
		}
	}

	async function compartilhar() {
		const conteudo = link ? `${texto}\n\n${link}` : texto;
		try {
			if (navigator.share) {
				await navigator.share({ title: titulo, text: conteudo, url: link });
			} else {
				await navigator.clipboard.writeText(conteudo);
				aviso = 'Texto copiado';
			}
		} catch {
			aviso = 'Não foi possível compartilhar';
		}
	}

	function salvarNota() {
		aoAnotar?.(nota.trim());
		aberto = false;
	}
</script>

{#if aberto}
	<div class="veu" role="presentation" onclick={() => (aberto = false)}>
		<section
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
			{#if anotando}
				<label class="campo-nota">
					<span>Nota</span>
					<textarea class="campo" rows="4" bind:value={nota} placeholder="Escreva sua nota"></textarea>
				</label>
				<div class="acoes">
					<button class="botao-quieto" type="button" onclick={() => (anotando = false)}>Voltar</button>
					<button class="botao botao-primario" type="button" onclick={salvarNota}>Salvar nota</button>
				</div>
			{:else}
				<div class="lista">
					<button type="button" onclick={copiar}>
						<Icone nome="copy" tamanho={20} /><span>Copiar</span>
					</button>
					<button type="button" onclick={compartilhar}>
						<Icone nome="arrowUpFromBracket" tamanho={20} /><span>Compartilhar</span>
					</button>
					{#if logado && aoAnotar}
						<button type="button" onclick={() => (anotando = true)}>
							<Icone nome="penToSquare" tamanho={20} /><span>Anotar</span>
						</button>
					{/if}
					{#if logado && aoFavoritar}
						<button
							type="button"
							onclick={() => {
								aoFavoritar?.();
								aberto = false;
							}}
						>
							<Icone nome={favoritado ? 'solidBookmark' : 'bookmark'} tamanho={20} />
							<span>{favoritado ? 'Remover favorito' : 'Favoritar'}</span>
						</button>
					{/if}
				</div>
			{/if}
			{#if aviso}<p class="aviso" aria-live="polite">{aviso}</p>{/if}
		</section>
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
	.aviso {
		margin: 12px 0 0;
		color: var(--metal-claro);
	}
</style>
