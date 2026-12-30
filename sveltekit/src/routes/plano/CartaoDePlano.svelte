<script lang="ts">
	import Icone from '#lib/Icone.svelte';
	import { base } from '#lib/base.ts';
	import type { PlanoDoUsuario } from '#lib/estado.ts';
	import {
		diasMontadosDoPlano,
		ehPlanoFixo,
		listaDosLivros,
		origemDoPlano,
		podeExcluirPlano,
		totalDeCapitulosDoPlano
	} from '#lib/planos.ts';
	import DialogoDeConfirmacao from './DialogoDeConfirmacao.svelte';

	// Cartão de plano (cartao_de_plano.dart), o mesmo em Meus planos e na
	// Biblioteca: título, livros com "e" final, dias/capítulos, progresso
	// e as ações de quem criou (compartilhar/excluir) ou de quem participa
	// (sair). Plano fixo não tem ação; fixo do dono não exclui.
	let {
		plano,
		lidos,
		uid,
		aoCompartilhar,
		aoRemover
	}: {
		plano: PlanoDoUsuario;
		lidos: number;
		uid: string;
		aoCompartilhar: (plano: PlanoDoUsuario) => void;
		/** modo: excluir (para todos), sair (só eu). */
		aoRemover: (plano: PlanoDoUsuario, modo: 'excluir' | 'sair') => void;
	} = $props();

	const origem = $derived(origemDoPlano(plano));
	const totalDeDias = $derived(diasMontadosDoPlano(plano).length);
	const capitulos = $derived(totalDeCapitulosDoPlano(plano));
	const souCriador = $derived(
		!plano.compartilhado || !plano.criadoPor || plano.criadoPor === uid
	);
	const temOutros = $derived(plano.compartilhado && plano.outrosParticipantes > 0);

	let confirmando = $state<'excluir' | 'sair' | null>(null);
</script>

<section class="cartao cartao-plano" aria-label={plano.titulo}>
	<div class="linha-titulo">
		<h2>
			<a
				class="abrir-plano"
				href="{base}/plano/{encodeURIComponent(plano.id)}"
				aria-label="Abrir o plano {plano.titulo}"
			>
				{plano.titulo}
			</a>
		</h2>
		{#if temOutros}
			<span class="selo-grupo" title="Plano com outros participantes">
				<Icone nome="userGroup" tamanho={18} />
			</span>
		{/if}
		{#if !ehPlanoFixo(plano)}
			{#if souCriador}
				<button
					class="icone-acao"
					type="button"
					title="Compartilhar plano"
					aria-label="Compartilhar plano {plano.titulo}"
					onclick={() => aoCompartilhar(plano)}
				>
					<Icone nome="shareNodes" tamanho={20} />
				</button>
				{#if podeExcluirPlano(plano)}
					<button
						class="icone-acao"
						type="button"
						title="Excluir plano"
						aria-label="Excluir plano {plano.titulo}"
						onclick={() => (confirmando = 'excluir')}
					>
						<Icone nome="trash" tamanho={20} />
					</button>
				{/if}
			{:else}
				<button
					class="icone-acao"
					type="button"
					title="Sair do plano"
					aria-label="Sair do plano {plano.titulo}"
					onclick={() => (confirmando = 'sair')}
				>
					<Icone nome="rightFromBracket" tamanho={20} />
				</button>
			{/if}
		{/if}
	</div>
	<p class="livros-do-plano">{listaDosLivros(plano.livros, origem)}</p>
	<p class="meta">{plano.dias} dias · {capitulos} capítulos</p>
	<p class="lidos">{lidos} de {totalDeDias} dias lidos</p>
	<div
		class="progresso"
		role="progressbar"
		aria-label="Progresso de {plano.titulo}"
		aria-valuemin="0"
		aria-valuemax="100"
		aria-valuenow={totalDeDias ? Math.round((lidos / totalDeDias) * 100) : 0}
	>
		<span style:width="{totalDeDias ? (lidos / totalDeDias) * 100 : 0}%"></span>
	</div>
</section>

{#if confirmando === 'excluir' && temOutros}
	<!-- Criador com outros participantes escolhe: apaga para todos ou sai só ele. -->
	<DialogoDeConfirmacao
		aberto
		titulo="Excluir plano?"
		conteudo="Este plano tem outros participantes. Excluir para todos apaga o plano e o progresso de cada um. Essa ação não pode ser desfeita. Sair remove a sua participação e mantém o plano para os outros."
		rotuloDaAcao="Excluir para todos"
		rotuloExtra="Sair do plano"
		aoConfirmar={() => {
			confirmando = null;
			aoRemover(plano, 'excluir');
		}}
		aoExtra={() => {
			confirmando = null;
			aoRemover(plano, 'sair');
		}}
		aoCancelar={() => (confirmando = null)}
	/>
{:else if confirmando === 'excluir'}
	<DialogoDeConfirmacao
		aberto
		titulo="Excluir plano?"
		conteudo={plano.compartilhado
			? 'O plano será apagado para todos os participantes, junto com o progresso de cada um. Essa ação não pode ser desfeita.'
			: 'O plano e o progresso dele serão apagados. Essa ação não pode ser desfeita.'}
		rotuloDaAcao="Excluir"
		aoConfirmar={() => {
			confirmando = null;
			aoRemover(plano, 'excluir');
		}}
		aoCancelar={() => (confirmando = null)}
	/>
{:else if confirmando === 'sair'}
	<DialogoDeConfirmacao
		aberto
		titulo="Sair do plano?"
		conteudo="Seu progresso deixa de aparecer para os outros; o plano continua para quem permaneceu."
		rotuloDaAcao="Sair"
		aoConfirmar={() => {
			confirmando = null;
			aoRemover(plano, 'sair');
		}}
		aoCancelar={() => (confirmando = null)}
	/>
{/if}

<style>
	.cartao-plano {
		position: relative;
		margin-bottom: 10px;
		padding: 12px 8px 12px 14px;
		transition:
			background-color 140ms cubic-bezier(0.33, 1, 0.68, 1),
			box-shadow 140ms cubic-bezier(0.33, 1, 0.68, 1);
	}
	.cartao-plano:hover {
		background-image: linear-gradient(
			rgb(from var(--metal) r g b / 0.05),
			rgb(from var(--metal) r g b / 0.05)
		);
		box-shadow: inset 0 0 0 1px rgb(from var(--metal) r g b / 0.65);
	}
	.cartao-plano:active {
		background-image: linear-gradient(
			rgb(from var(--metal) r g b / 0.12),
			rgb(from var(--metal) r g b / 0.12)
		);
		box-shadow: inset 0 0 0 1px rgb(from var(--metal) r g b / 0.9);
	}
	.linha-titulo {
		display: flex;
		align-items: flex-start;
		min-height: 48px;
	}
	.linha-titulo h2 {
		flex: 1;
		margin: 0;
		font-size: 18px;
	}
	.abrir-plano {
		color: inherit;
		text-decoration: none;
	}
	.abrir-plano::after {
		content: '';
		position: absolute;
		inset: 0;
		border-radius: 14px;
	}
	.abrir-plano:focus-visible {
		outline: none;
	}
	.abrir-plano:focus-visible::after {
		box-shadow: inset 0 0 0 2px var(--metal);
	}
	.selo-grupo {
		position: relative;
		z-index: 1;
		padding: 2px 0 0 8px;
		color: var(--metal);
	}
	.icone-acao {
		position: relative;
		z-index: 1;
		display: grid;
		place-items: center;
		width: 48px;
		height: 48px;
		margin-top: -12px;
		border: 0;
		border-radius: 12px;
		background: transparent;
		color: var(--metal);
		cursor: pointer;
	}
	.icone-acao:hover {
		background: rgb(from var(--metal) r g b / 0.05);
	}
	.icone-acao:active {
		background: rgb(from var(--metal) r g b / 0.16);
	}
	.livros-do-plano {
		margin: 2px 6px 0 0;
		font-size: 13px;
		line-height: 1.45;
		color: var(--texto-suave);
	}
	.meta {
		margin: 0 6px 0 0;
		font-size: 12px;
		line-height: 1.45;
		color: var(--texto-suave);
	}
	.lidos {
		margin: 10px 6px 0 0;
		font-size: 12px;
		line-height: 1.45;
		color: var(--texto-suave);
	}
	.progresso {
		height: 6px;
		margin: 6px 6px 0 0;
		border-radius: 3px;
		background: var(--superficie-alta);
		overflow: hidden;
	}
	.progresso span {
		display: block;
		height: 100%;
		background: var(--metal);
		transition: width 0.25s ease-out;
	}
	@media (prefers-reduced-motion: reduce) {
		.progresso span {
			transition: none;
		}
	}
</style>
