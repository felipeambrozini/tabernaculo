<script lang="ts">
	import { goto } from '$app/navigation';
	import Barra from '#lib/Barra.svelte';
	import Icone from '#lib/Icone.svelte';
	import { base } from '#lib/base.ts';
	import { entrar, observarUsuario } from '#lib/conta.ts';
	import { canon, catalogo, livroPorSlug, obraPorSlug } from '#lib/dados.ts';
	import { copiaPlanosLocal, salvarPlanos, type PlanoDoUsuario } from '#lib/estado.ts';

	// Formulário de um novo plano (novo_plano.dart, rota /plano/novo
	// dentro da aba Plano): nome opcional, os livros e em quantos dias.
	// Criar grava e abre a tela do plano, como o _abrirNovoPlano do
	// Flutter empilha /plano/:id logo depois do formulário.
	// ?origem=biblioteca cria plano da Biblioteca (obras da estante);
	// sem isso, plano da Bíblia. As duas áreas nunca se misturam.
	let daBiblioteca = $state(false);
	$effect(() => {
		daBiblioteca = new URLSearchParams(location.search).get('origem') === 'biblioteca';
	});
	const opcoes = $derived(
		daBiblioteca
			? catalogo.map((obra) => ({ slug: obra.slug, nome: obra.titulo, capitulos: obra.capitulos }))
			: canon.map((livro) => ({ slug: livro.slug, nome: livro.nome, capitulos: livro.capitulos }))
	);
	function nomeDoSlug(slug: string): string | undefined {
		return daBiblioteca ? obraPorSlug(slug)?.titulo : livroPorSlug(slug)?.nome;
	}
	let titulo = $state('');
	let dias = $state(30);
	let livrosEscolhidos = $state<string[]>([]);

	// Os planos são da conta: sem ela, o convite ocupa o lugar do
	// formulário (a rota também abre pela barra de endereço).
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

	const capitulosEscolhidos = $derived(
		livrosEscolhidos.reduce(
			(total, slug) =>
				total + (opcoes.find((opcao) => opcao.slug === slug)?.capitulos ?? 0),
			0
		)
	);

	function criar() {
		if (!livrosEscolhidos.length) return;
		const agora = Date.now();
		const plano: PlanoDoUsuario = {
			id: `plano-${agora}-${Math.random().toString(36).slice(2, 10)}`,
			titulo: titulo.trim() || livrosEscolhidos.map((slug) => nomeDoSlug(slug)).join(', '),
			livros: [...livrosEscolhidos],
			dias: Math.max(1, dias),
			criadoEm: agora,
			atualizadoEm: agora,
			compartilhado: false,
			criadoPor: null,
			incluirDevocionais: false,
			devocionalAntes: true,
			outrosParticipantes: 0,
			origem: daBiblioteca ? 'biblioteca' : 'biblia'
		};
		const copia = copiaPlanosLocal();
		salvarPlanos({ ...copia, planos: [plano, ...copia.planos] });
		goto(`${base}/plano/${encodeURIComponent(plano.id)}`);
	}
</script>

<svelte:head>
	<title>Novo plano de leitura | Tabernáculo</title>
	<meta name="description" content="Crie um plano personalizado de leitura do Tabernáculo." />
</svelte:head>

<Barra titulo="Novo plano de leitura" voltar={daBiblioteca ? '/biblioteca' : '/meus-planos'} />
{#if verificandoConta}
	<p class="verificando-conta" role="status">
		<Icone nome="hourglassStart" tamanho={16} />
		Verificando sua conta
	</p>
{:else if !logado}
	<div class="entrar-centro">
		<section class="cartao cartao-entrar">
			<h2>Entre para criar seus planos</h2>
			<p>Os planos de leitura ficam guardados na sua conta.</p>
			<button class="botao botao-primario" type="button" disabled={entrando} onclick={entrarNaConta}>
				<Icone nome="rightToBracket" tamanho={16} />
				Entrar
			</button>
			{#if erroAoEntrar}<p class="erro-entrar" role="alert">{erroAoEntrar}</p>{/if}
		</section>
	</div>
{:else}
	<div class="pagina">
		<!-- Novo plano (novo_plano.dart): sem cartao, vaos de 20 entre os
		     campos e 24 antes do primario de largura cheia. -->
		<section class="novo" aria-label="Novo plano">
			<label class="campo-rotulo">
				Nome do plano (opcional)
				<input class="campo" type="text" placeholder={daBiblioteca ? 'Ex.: Ler Somente pela Graça' : 'Ex.: Ler os Evangelhos'} bind:value={titulo} />
			</label>
			<fieldset>
				<legend>Quais livros?</legend>
				<div class="livros">
					{#each opcoes as livro}
						<label class="livro">
							<input type="checkbox" value={livro.slug} bind:group={livrosEscolhidos} />
							{livro.nome}
						</label>
					{/each}
				</div>
			</fieldset>
			<label class="campo-rotulo">
				Em quantos dias?
				<input class="campo" type="number" min="1" max="365" bind:value={dias} />
				<span class="ajuda">
					{capitulosEscolhidos === 0
						? 'Escolha os livros para ver o tamanho do plano'
						: `O plano terá ${capitulosEscolhidos} ${capitulosEscolhidos === 1 ? 'capítulo' : 'capítulos'}`}
				</span>
			</label>
			<button
				class="botao botao-primario criar"
				type="button"
				disabled={!livrosEscolhidos.length}
				onclick={criar}
			>
				<Icone nome="check" tamanho={20} />
				Criar plano
			</button>
		</section>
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

	.novo {
		display: grid;
		gap: 20px;
	}
	.campo-rotulo {
		display: grid;
		gap: 8px;
		font-size: 15px;
		color: var(--texto-suave);
	}
	.ajuda {
		font-size: 12px;
		color: var(--texto-suave);
	}
	fieldset {
		border: 0;
		margin: 0;
		padding: 0;
	}
	legend {
		padding: 0;
		margin-bottom: 8px;
		font-size: 16px;
		font-weight: 600;
		color: var(--texto);
	}
	.livros {
		display: grid;
		grid-template-columns: repeat(auto-fill, minmax(9rem, 1fr));
		max-height: 16rem;
		overflow: auto;
		border: 1px solid var(--borda);
		border-radius: 14px;
		padding: 4px 8px;
	}
	.livro {
		display: flex;
		align-items: center;
		gap: 12px;
		min-height: 48px;
		font-size: 15px;
		color: var(--texto);
		cursor: pointer;
	}
	.livro input {
		width: 20px;
		height: 20px;
		margin: 0;
		accent-color: var(--metal);
	}
	.criar {
		width: 100%;
		margin-top: 4px;
	}
	.criar:disabled {
		opacity: 0.38;
		cursor: default;
	}
</style>
