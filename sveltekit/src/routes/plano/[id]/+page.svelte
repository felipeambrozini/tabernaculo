<script lang="ts">
	import { untrack } from 'svelte';
	import { page } from '$app/state';
	import Barra from '#lib/Barra.svelte';
	import Icone from '#lib/Icone.svelte';
	import Candeia from '#lib/Candeia.svelte';
	import { base } from '#lib/base.ts';
	import { entrar, lerPlanoCompartilhado, observarUsuario } from '#lib/conta.ts';
	import { livroPorSlug, obraPorSlug } from '#lib/dados.ts';
	import { capitulosDoPlano, diasDoPlano } from '#lib/planos.ts';
	import {
		copiaPlanosLocal,
		salvarPlanos,
		type CopiaPlanos,
		type PlanoDoUsuario
	} from '#lib/estado.ts';

	// A tela de um plano (meu_plano.dart, rota /plano/:id dentro da aba
	// Plano): cabeçalho com o progresso e os dias, cada um recolhido no
	// resumo. A lista de Meus planos mostra só os cartões e navega para
	// cá; nada do plano se expande na lista.
	const id = $derived(page.params.id ?? '');

	let copia = $state<CopiaPlanos>({
		planos: [],
		planos_lidos: {},
		planos_concluidos: {},
		planos_recomecados: {}
	});
	let carregandoPlano = $state(true);
	let diasAbertos = $state<Record<number, boolean>>({});

	const plano = $derived(copia.planos.find((p) => p.id === id));
	// Plano da Biblioteca lê obra da estante e volta para a Biblioteca;
	// o da Bíblia lê capítulo e volta para Meus planos. Nunca cruza.
	const daBiblioteca = $derived(plano?.origem === 'biblioteca');
	function nomeDoSlug(slug: string): string {
		return (daBiblioteca ? obraPorSlug(slug)?.titulo : livroPorSlug(slug)?.nome) ?? slug;
	}
	const dias = $derived(plano ? diasDoPlano(plano) : []);
	const lidos = $derived(plano ? (copia.planos_lidos[plano.id] ?? []) : []);
	const proximoDia = $derived(dias.findIndex((_, indice) => !lidos.includes(indice + 1)) + 1);

	// Sem conta, o cartão de entrar ocupa o lugar do plano
	// (meu_plano.dart): os planos são da conta, e a rota também abre
	// pela barra de endereço ou por um link compartilhado.
	let logado = $state(false);
	let verificandoConta = $state(true);
	let entrando = $state(false);
	let erroAoEntrar = $state('');
	$effect(() => {
		let cancelar: (() => void) | undefined;
		observarUsuario((usuario) => {
			logado = Boolean(usuario);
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
		const planoId = id;
		untrack(() => carregar(planoId));
	});

	async function carregar(planoId: string) {
		carregandoPlano = true;
		copia = copiaPlanosLocal();
		if (!copia.planos.some((p) => p.id === planoId)) {
			// Aberto por link e ainda fora da cópia local: o documento
			// compartilhado é a fonte, como no meu_plano.dart.
			try {
				const remoto = await lerPlanoCompartilhado(planoId);
				if (remoto && id === planoId) {
					const agora = Date.now();
					copia = {
						...copiaPlanosLocal(),
						planos: [
							...copiaPlanosLocal().planos,
							{
								id: planoId,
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
				}
			} catch {
				// Sem rede ou sem o documento: cai no aviso de não
				// encontrado, com o caminho de volta para a lista.
			}
		}
		if (id !== planoId) return;
		// O primeiro dia ainda não lido já nasce aberto
		// (abertoPorPadrao do meu_plano.dart).
		const atual = copia.planos.find((p) => p.id === planoId);
		if (atual) {
			const lidosDoPlano = copia.planos_lidos[atual.id] ?? [];
			const proximo =
				diasDoPlano(atual).findIndex((_, indice) => !lidosDoPlano.includes(indice + 1)) + 1;
			diasAbertos = proximo > 0 ? { [proximo]: true } : {};
		}
		carregandoPlano = false;
	}

	// Rola até o próximo dia a 15% da altura, uma vez só, quando a
	// lista já está na tela (conta resolvida e plano carregado): num
	// plano de muitos dias, achar onde se parou na mão é cansativo.
	let jaRolou = false;
	$effect(() => {
		if (!plano || !logado || carregandoPlano || jaRolou || proximoDia < 1) return;
		jaRolou = true;
		const alvoId = `dia-do-plano-${proximoDia}`;
		requestAnimationFrame(() => {
			const alvo = document.getElementById(alvoId);
			if (!alvo) return;
			window.scrollTo({
				top: alvo.getBoundingClientRect().top + window.scrollY - window.innerHeight * 0.15
			});
		});
	});

	function alternarDia(dia: number) {
		if (!plano) return;
		const marcados = new Set(copia.planos_lidos[plano.id] ?? []);
		if (marcados.has(dia)) marcados.delete(dia);
		else marcados.add(dia);
		copia = {
			...copia,
			planos_lidos: { ...copia.planos_lidos, [plano.id]: [...marcados].sort((a, b) => a - b) }
		};
		salvarPlanos(copia);
	}
</script>

<svelte:head>
	<title>{plano ? `${plano.titulo} | Tabernáculo` : 'Plano | Tabernáculo'}</title>
	<meta name="description" content="Plano de leitura do Tabernáculo." />
</svelte:head>

<Barra titulo={plano?.titulo ?? 'Plano'} voltar={daBiblioteca ? '/biblioteca' : '/meus-planos'} />
{#if verificandoConta || carregandoPlano}
	<div class="verificando-conta"><Candeia /></div>
{:else if !logado}
	<div class="entrar-centro">
		<section class="cartao cartao-entrar">
			<h2>Entre para ver seus planos</h2>
			<p>Os planos de leitura ficam guardados na sua conta.</p>
			<button class="botao botao-primario" type="button" disabled={entrando} onclick={entrarNaConta}>
				<Icone nome="rightToBracket" tamanho={16} />
				Entrar
			</button>
			{#if erroAoEntrar}<p class="erro-entrar" role="alert">{erroAoEntrar}</p>{/if}
		</section>
	</div>
{:else if !plano}
	<div class="entrar-centro">
		<section class="cartao cartao-entrar">
			<h2>Plano não encontrado</h2>
			<p>Este plano não está na sua conta. Ele pode ter sido excluído ou o link pode estar errado.</p>
			<a class="botao botao-primario" href="{base}/meus-planos">Ver meus planos</a>
		</section>
	</div>
{:else}
	<div class="pagina">
		<!-- Cabecalho do plano (cabecalho_do_plano.dart): padding 16,
		     livros em titleMedium, meta e progresso embaixo. O título
		     do plano já está na barra. -->
		<section class="cartao cabecalho" aria-label="Resumo de {plano.titulo}">
			<p class="livros-do-plano">
				{plano.livros.map((slug) => nomeDoSlug(slug)).join(', ')}
			</p>
			<p class="meta">{plano.dias} dias · {capitulosDoPlano(plano).length} capítulos</p>
			<p class="lidos">{lidos.length} de {dias.length} dias lidos</p>
			<div
				class="progresso"
				role="progressbar"
				aria-label="Progresso de {plano.titulo}"
				aria-valuemin="0"
				aria-valuemax="100"
				aria-valuenow={dias.length ? Math.round((lidos.length / dias.length) * 100) : 0}
			>
				<span style:width="{dias.length ? (lidos.length / dias.length) * 100 : 0}%"></span>
			</div>
		</section>

		<!-- Dias do plano (meu_plano.dart): cartoes de dia com vao de 10. -->
		<ol class="dias">
			{#each dias as trechos, indice}
				{@const numero = indice + 1}
				{@const lido = lidos.includes(numero)}
				{@const aberto = diasAbertos[numero] ?? false}
				{@const rotulo = trechos
					.map((trecho) => `${nomeDoSlug(trecho.livro)} ${trecho.capitulo}`)
					.join(', ')}
				<li id="dia-do-plano-{numero}" class="cartao dia">
					<button
						class="resumo"
						type="button"
						aria-expanded={aberto}
						aria-label="Dia {numero}, {rotulo}"
						onclick={() => (diasAbertos = { ...diasAbertos, [numero]: !aberto })}
					>
						<span class={{ numero: true, lido }}>{numero}</span>
						<span class={{ rotulo: true, lido }}>{rotulo}</span>
						<span class={{ chevron: true, aberto }}>
							<Icone nome="chevronDown" tamanho={16} />
						</span>
					</button>
					{#if aberto}
						<div class="detalhe">
							<div class="faixas">
								{#each trechos as trecho}
									<a class="botao faixa" href="{base}/{daBiblioteca ? 'biblioteca' : 'biblia'}/{trecho.livro}/{trecho.capitulo}">
										<Icone nome="bookBible" tamanho={17} />
										{nomeDoSlug(trecho.livro)} {trecho.capitulo}
									</a>
								{/each}
							</div>
							<button
								class="botao-quieto marcar"
								type="button"
								aria-pressed={lido}
								title={lido ? `Desmarcar ${rotulo}` : `Marcar ${rotulo} como lido`}
								onclick={() => alternarDia(numero)}
							>
								<Icone nome={lido ? 'circleCheck' : 'circle'} tamanho={14} />
								{lido ? 'Dia lido' : 'Marcar como lido'}
							</button>
						</div>
					{/if}
				</li>
			{/each}
		</ol>
	</div>
{/if}

<style>
	.pagina {
		padding: 12px 16px 112px;
	}
	.erro-entrar {
		margin: 12px 0 0;
		font-size: 14px;
		color: var(--carmim);
	}

	.cabecalho {
		padding: 16px;
		margin-bottom: 10px;
	}
	.livros-do-plano {
		margin: 0;
		font-size: 16px;
		font-weight: 600;
		line-height: 1.45;
		color: var(--texto);
	}
	.meta {
		margin: 4px 0 0;
		font-size: 13px;
		line-height: 1.45;
		color: var(--texto-suave);
	}
	.lidos {
		margin: 12px 0 0;
		font-size: 12px;
		line-height: 1.45;
		color: var(--texto-suave);
	}
	/* Progresso fino (progresso_fino.dart): 6px, raio 3. */
	.progresso {
		height: 6px;
		margin-top: 6px;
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

	.dias {
		list-style: none;
		margin: 0;
		padding: 0;
		display: grid;
		gap: 10px;
	}
	.dia {
		padding: 12px 14px 4px;
		transition:
			background-color 140ms cubic-bezier(0.33, 1, 0.68, 1),
			box-shadow 140ms cubic-bezier(0.33, 1, 0.68, 1);
	}
	/* Hover metal do cartão de dia tocável (TabernaculoHoverMetal). */
	.dia:hover {
		background-image: linear-gradient(
			rgb(from var(--metal) r g b / 0.05),
			rgb(from var(--metal) r g b / 0.05)
		);
		box-shadow: inset 0 0 0 1px rgb(from var(--metal) r g b / 0.65);
	}
	.dia:active {
		background-image: linear-gradient(
			rgb(from var(--metal) r g b / 0.12),
			rgb(from var(--metal) r g b / 0.12)
		);
		box-shadow: inset 0 0 0 1px rgb(from var(--metal) r g b / 0.9);
	}
	.resumo {
		display: flex;
		align-items: flex-start;
		width: 100%;
		min-height: 48px;
		padding: 0;
		border: 0;
		border-radius: 10px;
		background: transparent;
		color: var(--texto);
		text-align: left;
		cursor: pointer;
	}
	.numero {
		min-width: 34px;
		margin-right: 8px;
		font-family: 'Cinzel', serif;
		font-size: 19px;
		font-weight: 600;
		line-height: 1.25;
		color: var(--metal);
	}
	.numero.lido {
		color: var(--metal-claro);
	}
	/* bodyMedium do dia: desfaz o labelSmall global de .rotulo. */
	.rotulo {
		flex: 1;
		font-size: 15px;
		font-weight: 400;
		line-height: 1.45;
		letter-spacing: normal;
		text-transform: none;
		color: var(--texto);
	}
	.rotulo.lido {
		color: var(--texto-suave);
		text-decoration: line-through;
	}
	.chevron {
		padding: 6px 0 0 8px;
		color: var(--metal);
		transition: transform 0.22s ease-out;
	}
	.chevron.aberto {
		transform: rotate(180deg);
	}
	.detalhe {
		margin: 10px 0 0 42px;
	}
	.faixas {
		display: flex;
		flex-wrap: wrap;
		gap: 8px;
	}
	.faixa {
		text-decoration: none;
	}
	.marcar {
		margin-top: 4px;
		margin-left: -8px;
		padding: 8px;
	}
	@media (prefers-reduced-motion: reduce) {
		.chevron,
		.progresso span {
			transition: none;
		}
	}
</style>
