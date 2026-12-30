<script lang="ts">
	import { untrack } from 'svelte';
	import { goto } from '$app/navigation';
	import { page } from '$app/state';
	import Barra from '#lib/Barra.svelte';
	import Icone from '#lib/Icone.svelte';
	import Candeia from '#lib/Candeia.svelte';
	import { base } from '#lib/base.ts';
	import { atualizarPlanoCompartilhado, entrar, observarUsuario } from '#lib/conta.ts';
	import { copiaPlanosLocal, salvarPlanos, type PlanoDoUsuario } from '#lib/estado.ts';
	import {
		origemDoPlano,
		podeEditarPlano,
		sincronizarConclusao,
		tituloDoPlanoCronologico,
		tituloDoPlanoDaSemana,
		tituloDoPlanoGenesisApocalipse
	} from '#lib/planos.ts';
	import FormularioDePlano, { type DadosDoFormulario } from '../../FormularioDePlano.svelte';

	// Editar plano (editar_plano.dart) como tela/rota completa: mesmos
	// campos da criação, pré-preenchidos, com o aviso de reiniciar
	// quando livros ou dias mudam. Só o criador edita plano
	// compartilhado; plano fixo não edita.
	const id = $derived(page.params.id ?? '');
	let plano = $state<PlanoDoUsuario | null>(null);
	let carregando = $state(true);
	let erro = $state('');

	let logado = $state(false);
	let uid = $state('');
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
		const planoId = id;
		untrack(() => {
			plano = copiaPlanosLocal().planos.find((p) => p.id === planoId) ?? null;
			carregando = false;
		});
	});

	const souCriador = $derived(
		Boolean(plano && (!plano.compartilhado || !plano.criadoPor || plano.criadoPor === uid))
	);

	async function salvar(dados: DadosDoFormulario) {
		const atual = plano;
		if (!atual || !podeEditarPlano(atual) || !souCriador) return;
		const novoTitulo = dados.titulo || atual.titulo;
		const reservados = [
			tituloDoPlanoDaSemana,
			tituloDoPlanoCronologico,
			tituloDoPlanoGenesisApocalipse
		];
		if (
			origemDoPlano(atual) === 'biblia' &&
			reservados.includes(novoTitulo) &&
			atual.titulo !== novoTitulo
		) {
			erro = `Título reservado para ${novoTitulo}`;
			return;
		}
		const mudouODiaADia =
			dados.dias !== atual.dias ||
			dados.livros.length !== atual.livros.length ||
			dados.livros.some((slug, i) => slug !== atual.livros[i]);
		const atualizado: PlanoDoUsuario = {
			...atual,
			titulo: novoTitulo,
			livros: dados.livros,
			dias: dados.dias,
			incluirDevocionais: dados.incluirDevocionais,
			devocionalAntes: dados.devocionalAntes,
			atualizadoEm: Date.now(),
			// Livros ou dias mudaram: os dias escritos à mão não descrevem
			// mais o plano, e o progresso marcado é apagado junto.
			...(mudouODiaADia ? { diasProprios: undefined } : {})
		};
		// Compartilhado: o documento muda antes do espelho local, com
		// revisão nova quando livros ou dias mudam (editarPlano do
		// Flutter); se a nuvem recusar, nada muda aqui.
		if (atual.compartilhado) {
			try {
				await atualizarPlanoCompartilhado(atual.id, {
					titulo: novoTitulo,
					livros: dados.livros,
					dias: dados.dias,
					incluirDevocionais: dados.incluirDevocionais,
					devocionalAntes: dados.devocionalAntes,
					mudouODiaADia
				});
			} catch {
				erro = 'Não foi possível salvar as mudanças. Verifique a conexão e tente de novo.';
				return;
			}
		}
		const copia = copiaPlanosLocal();
		copia.planos = copia.planos.map((p) => (p.id === atual.id ? atualizado : p));
		if (mudouODiaADia) {
			const { [atual.id]: _lidos, ...lidos } = copia.planos_lidos;
			copia.planos_lidos = lidos;
		}
		sincronizarConclusao(copia, atualizado);
		salvarPlanos(copia);
		goto(`${base}/plano/${encodeURIComponent(atual.id)}`);
	}
</script>

<svelte:head>
	<title>Editar plano | Tabernáculo</title>
	<meta name="description" content="Edite um plano de leitura do Tabernáculo." />
</svelte:head>

<Barra titulo="Editar plano" voltar="/plano/{encodeURIComponent(id)}" />
{#if verificandoConta || carregando}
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
{:else if !podeEditarPlano(plano)}
	<div class="entrar-centro">
		<section class="cartao cartao-entrar">
			<h2>Este plano não pode ser editado</h2>
			<p>O conteúdo dele é fixo para todos os participantes.</p>
			<a class="botao botao-primario" href="{base}/plano/{encodeURIComponent(plano.id)}">
				Voltar ao plano
			</a>
		</section>
	</div>
{:else if !souCriador}
	<div class="entrar-centro">
		<section class="cartao cartao-entrar">
			<h2>Só quem criou edita o plano</h2>
			<p>Os demais participantes veem o mesmo título e a mesma escolha de devocionais.</p>
			<a class="botao botao-primario" href="{base}/plano/{encodeURIComponent(plano.id)}">
				Voltar ao plano
			</a>
		</section>
	</div>
{:else}
	<div class="pagina">
		{#if erro}<p class="erro" role="alert">{erro}</p>{/if}
		<FormularioDePlano
			origem={origemDoPlano(plano)}
			inicial={{
				titulo: plano.titulo,
				livros: plano.livros,
				dias: plano.dias,
				incluirDevocionais: plano.incluirDevocionais,
				devocionalAntes: plano.devocionalAntes
			}}
			rotuloSalvar="Salvar"
			comPrevia={false}
			compartilhado={plano.compartilhado}
			aoSalvar={salvar}
		/>
	</div>
{/if}

<style>
	.pagina {
		padding: 12px 16px 112px;
	}
	.erro-entrar,
	.erro {
		margin: 0 0 12px;
		font-size: 14px;
		color: var(--carmim);
	}
</style>
