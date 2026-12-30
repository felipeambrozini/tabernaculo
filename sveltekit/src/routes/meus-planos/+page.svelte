<script lang="ts">
	import { untrack } from 'svelte';
	import { goto } from '$app/navigation';
	import Barra from '#lib/Barra.svelte';
	import Icone from '#lib/Icone.svelte';
	import { base } from '#lib/base.ts';
	import { compartilharPlano, entrar, lerPlanoCompartilhado, observarUsuario } from '#lib/conta.ts';
	import { livroPorSlug } from '#lib/dados.ts';
	import { capitulosDoPlano, diasDoPlano } from '#lib/planos.ts';
	import {
		copiaPlanosLocal,
		salvarPlanos,
		type CopiaPlanos,
		type PlanoDoUsuario
	} from '#lib/estado.ts';

	// A aba Meus Planos do Flutter (aba_dos_meus_planos.dart): só a lista
	// de cartões. Tocar num cartão abre a tela do plano (/plano/:id,
	// meu_plano.dart) e Criar plano abre o formulário (/plano/novo,
	// novo_plano.dart); nenhum dos dois se expande aqui dentro.
	let copia = $state<CopiaPlanos>({
		planos: [],
		planos_lidos: {},
		planos_concluidos: {},
		planos_recomecados: {}
	});
	// Sem conta, a aba inteira é o cartão de entrar
	// (aba_dos_meus_planos.dart); a lista só existe com conta.
	let logado = $state(false);
	let uid = $state('');
	let aviso = $state('');
	let verificandoConta = $state(true);
	let entrando = $state(false);
	let erroAoEntrar = $state('');
	$effect(() => {
		let cancelar: (() => void) | undefined;
		observarUsuario((usuario) => {
			logado = Boolean(usuario);
			uid = usuario?.uid ?? '';
			verificandoConta = false;
		}).then((fn) => (cancelar = fn));
		return () => cancelar?.();
	});
	async function entrarNaConta() {
		if (entrando) return;
		entrando = true;
		erroAoEntrar = '';
		try {
			await entrar();
		} catch {
			erroAoEntrar = 'Não deu para entrar. Confira a conexão e tente de novo.';
		} finally {
			entrando = false;
		}
	}

	$effect(() => {
		// Sem untrack o efeito assinaria a própria cópia que ele grava e
		// recarregaria a lista a cada exclusão.
		untrack(() => carregar());
	});

	// Só planos da Bíblia: plano da Biblioteca nunca aparece aqui,
	// como no Flutter (origem do plano separa as duas áreas). Sem
	// origem gravada é plano da Bíblia, o padrão de sempre.
	const planosDaBiblia = $derived(
		copia.planos.filter((plano) => plano.origem !== 'biblioteca')
	);

	function carregar() {
		copia = copiaPlanosLocal();
		// Link compartilhado antigo (/meus-planos?plano=:id): entra no
		// plano, grava a cópia local e abre a tela dele, como o link
		// /plano/:id do Flutter abre direto no plano.
		const id = new URLSearchParams(location.search).get('plano');
		if (!id) return;
		if (copia.planos.some((p) => p.id === id)) {
			goto(`${base}/plano/${encodeURIComponent(id)}`, { replaceState: true });
			return;
		}
		lerPlanoCompartilhado(id)
			.then((remoto) => {
				if (!remoto) return;
				const agora = Date.now();
				copia = {
					...copia,
					planos: [
						...copia.planos,
						{
							id,
							titulo: remoto.titulo,
							livros: remoto.livros,
							dias: remoto.dias,
							origem: remoto.origem,
							criadoEm: agora,
							atualizadoEm: agora,
							compartilhado: true
						} as PlanoDoUsuario
					]
				};
				salvarPlanos(copia);
				goto(`${base}/plano/${encodeURIComponent(id)}`, { replaceState: true });
			})
			.catch(() => {});
	}

	// Compartilhar igual ao cartão do Flutter (cartao_de_plano.dart e
	// compartilharPlano): só quem criou, nunca o plano fixo A Vida de
	// Jesus; o primeiro compartilhar cria o documento na nuvem e abre a
	// folha com o convite. Sem folha, copia o convite.
	async function compartilhar(plano: PlanoDoUsuario) {
		if (!uid) return;
		aviso = '';
		try {
			if (!plano.compartilhado) {
				await compartilharPlano(uid, plano);
				copia = {
					...copia,
					planos: copia.planos.map((p) =>
						p.id === plano.id ? { ...p, compartilhado: true, criadoPor: uid } : p
					)
				};
				salvarPlanos(copia);
			}
			const link = `${location.origin}${base}/plano/${encodeURIComponent(plano.id)}`;
			const texto = `Venha ler comigo o plano ${plano.titulo} no Tabernáculo\n${link}`;
			if (navigator.share) {
				await navigator.share({ text: texto });
				return;
			}
			await navigator.clipboard.writeText(texto);
			aviso = 'Link do plano copiado';
		} catch (erro) {
			if (erro instanceof Error && erro.name === 'AbortError') return;
			aviso = 'Não foi possível compartilhar';
		}
	}

	function excluir(plano: PlanoDoUsuario) {
		copia = {
			...copia,
			planos: copia.planos.filter((p) => p.id !== plano.id),
			planos_apagados: { ...copia.planos_apagados, [plano.id]: Date.now() }
		};
		salvarPlanos(copia);
	}
</script>

<svelte:head>
	<title>Meus planos | Tabernáculo</title>
	<meta name="description" content="Planos personalizados de leitura do Tabernáculo." />
</svelte:head>

<!-- AppBar e abas do plano (abas_do_plano.dart): título Plano, sem
     voltar, porque Meus planos é aba de dentro do Plano. -->
<Barra titulo="Plano" />
<nav class="abas" aria-label="Plano">
	<a class="aba" href="{base}/plano">Cronograma</a>
	<span class="aba ativa" aria-current="page">Meus planos</span>
</nav>
{#if verificandoConta}
	<p class="verificando-conta" role="status">
		<Icone nome="hourglassStart" tamanho={16} />
		Verificando sua conta
	</p>
{:else if !logado}
	<div class="entrar-centro">
		<section class="cartao cartao-entrar">
			<h2>Entre para ver seus planos</h2>
			<p>
				Os planos de leitura ficam guardados na sua conta. Entre para ler "A Vida de Jesus em 30
				dias" e criar os seus.
			</p>
			<button class="botao botao-primario" type="button" disabled={entrando} onclick={entrarNaConta}>
				<Icone nome="rightToBracket" tamanho={16} />
				Entrar
			</button>
			{#if erroAoEntrar}<p class="erro-entrar" role="alert">{erroAoEntrar}</p>{/if}
		</section>
	</div>
{:else}
	<div class="pagina">
		<!-- Lista (aba_dos_meus_planos.dart): 16/12/16/32, titleSmall a
		     esquerda e o primario com plus a direita, vao de 12. -->
		<div class="cabecalho-lista">
			<p class="titulo-pequeno">Seus planos</p>
			<a class="botao botao-primario" href="{base}/plano/novo">
				<Icone nome="plus" tamanho={20} />
				Criar plano
			</a>
		</div>

		{#if aviso}<p class="aviso" role="status">{aviso}</p>{/if}
		{#if planosDaBiblia.length === 0}
			<p class="vazio">Nenhum plano ainda: toque em Criar plano para escolher os livros</p>
		{/if}

		{#each planosDaBiblia as plano (plano.id)}
			{@const totalDeDias = diasDoPlano(plano).length}
			{@const lidos = (copia.planos_lidos[plano.id] ?? []).length}
			{@const capitulos = capitulosDoPlano(plano).length}
			<!-- Cartao de plano (cartao_de_plano.dart): tocar abre a tela
			     do plano; a lixeira fica por cima do link esticado. -->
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
					{#if plano.compartilhado && plano.outrosParticipantes > 0}
						<span class="selo-grupo" title="Plano com outros participantes">
							<Icone nome="userGroup" tamanho={18} />
						</span>
					{/if}
					{#if plano.id !== 'jesus'}
						{@const souCriador =
							!plano.compartilhado || !plano.criadoPor || plano.criadoPor === uid}
						{#if souCriador}
							<button
								class="icone-acao"
								type="button"
								title="Compartilhar plano"
								aria-label="Compartilhar plano {plano.titulo}"
								onclick={() => compartilhar(plano)}
							>
								<Icone nome="shareNodes" tamanho={20} />
							</button>
							<button
								class="icone-acao"
								type="button"
								title="Excluir plano"
								aria-label="Excluir plano {plano.titulo}"
								onclick={() => excluir(plano)}
							>
								<Icone nome="trash" tamanho={20} />
							</button>
						{:else}
							<button
								class="icone-acao"
								type="button"
								title="Sair do plano"
								aria-label="Sair do plano {plano.titulo}"
								onclick={() => excluir(plano)}
							>
								<Icone nome="rightFromBracket" tamanho={20} />
							</button>
						{/if}
					{/if}
				</div>
				<p class="livros-do-plano">
					{plano.livros.map((slug) => livroPorSlug(slug)?.nome ?? slug).join(', ')}
				</p>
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
		{/each}
	</div>
{/if}

<style>
	.pagina {
		padding: 12px 16px 112px;
	}

	/* Barra e abas do plano ficam acima do cartão centrado. */
	.entrar-centro,
	.verificando-conta {
		min-height: calc(100dvh - 104px - env(safe-area-inset-top));
	}
	.erro-entrar {
		margin: 12px 0 0;
		font-size: 14px;
		color: var(--carmim);
	}

	/* TabBar no rodapé da AppBar: largura cheia, fora dos 720px. */
	.abas {
		display: flex;
	}
	.aba {
		flex: 1;
		display: grid;
		place-items: center;
		min-height: 48px;
		font-size: 14px;
		font-weight: 600;
		color: var(--texto-suave);
		text-decoration: none;
		border-bottom: 2px solid transparent;
	}
	.aba.ativa {
		color: var(--metal-claro);
		border-bottom-color: var(--metal);
	}
	.aba:hover {
		background: rgb(from var(--metal) r g b / 0.05);
	}
	.aba:active {
		background: rgb(from var(--metal) r g b / 0.12);
	}

	.cabecalho-lista {
		display: flex;
		align-items: center;
		gap: 12px;
		margin-bottom: 12px;
	}
	.titulo-pequeno {
		flex: 1;
		margin: 0;
		font-size: 14px;
		font-weight: 600;
		color: var(--texto-suave);
	}
	.aviso {
		margin: 0 0 10px;
		font-size: 14px;
		color: var(--metal-claro);
	}
	.vazio {
		margin: 0 0 10px;
		font-size: 15px;
		line-height: 1.45;
		color: var(--texto-suave);
	}

	/* Cartão de plano: padding 14/12/8/12 e vão de 10 entre cartões,
	   com o hover metal do TabernaculoHoverMetal. */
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
		font-size: 18px;
	}
	/* O link do título cobre o cartão inteiro (o InkWell do Flutter);
	   a lixeira e o selo ficam acima dele. */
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
	/* Progresso fino (progresso_fino.dart): 6px, raio 3. */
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
