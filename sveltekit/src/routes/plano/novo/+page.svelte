<script lang="ts">
	import { goto } from '$app/navigation';
	import Barra from '#lib/Barra.svelte';
	import Icone from '#lib/Icone.svelte';
	import { base } from '#lib/base.ts';
	import { entrar, observarUsuario } from '#lib/conta.ts';
	import { copiaPlanosLocal, salvarPlanos, type PlanoDoUsuario } from '#lib/estado.ts';
	import { tituloDoPlanoDaSemana, tituloPadraoDoPlano, type OrigemDoPlano } from '#lib/planos.ts';
	import { observarRecursosDoApp } from '#lib/recursos.ts';
	import FormularioDePlano, { type DadosDoFormulario } from '../FormularioDePlano.svelte';

	// Novo plano (novo_plano.dart): formulário completo com prévia;
	// criar grava e abre a tela do plano. ?origem=biblioteca cria plano
	// da Biblioteca, com título próprio da tela.
	let origem = $state<OrigemDoPlano>('biblia');
	$effect(() => {
		origem =
			new URLSearchParams(location.search).get('origem') === 'biblioteca' ? 'biblioteca' : 'biblia';
	});
	const daBiblioteca = $derived(origem === 'biblioteca');
	const tituloDaTela = $derived(daBiblioteca ? 'Novo plano da Biblioteca' : 'Novo plano de leitura');

	let logado = $state(false);
	let verificandoConta = $state(true);
	let entrando = $state(false);
	let erroAoEntrar = $state('');
	let planoPersonalizadoAtivo = $state(true);
	$effect(() =>
		observarRecursosDoApp(
			(recursos) => (planoPersonalizadoAtivo = recursos.planoPersonalizadoAtivo !== false)
		)
	);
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

	function novoId(): string {
		// Id difícil de adivinhar: é o único controle de acesso ao link
		// compartilhado (novoIdDePlano do Flutter).
		const aleatorio = [...crypto.getRandomValues(new Uint8Array(16))]
			.map((byte) => byte.toString(16).padStart(2, '0'))
			.join('');
		return `${Date.now().toString(36)}${aleatorio}`;
	}

	function criar(dados: DadosDoFormulario) {
		const copia = copiaPlanosLocal();
		const titulo = dados.titulo || tituloPadraoDoPlano(dados.livros, dados.dias, origem);
		// "A Semana que Mudou o Mundo" é uma só na conta: criar de novo
		// abre a que já existe (criarPlano do Flutter).
		if (origem === 'biblia' && titulo === tituloDoPlanoDaSemana) {
			const existente = copia.planos.find(
				(plano) => plano.origem !== 'biblioteca' && plano.titulo === tituloDoPlanoDaSemana
			);
			if (existente) {
				goto(`${base}/plano/${encodeURIComponent(existente.id)}`);
				return;
			}
		}
		const agora = Date.now();
		const plano: PlanoDoUsuario = {
			id: novoId(),
			titulo,
			livros: dados.livros,
			dias: dados.dias,
			criadoEm: agora,
			atualizadoEm: agora,
			compartilhado: false,
			criadoPor: null,
			incluirDevocionais: dados.incluirDevocionais,
			devocionalAntes: dados.devocionalAntes,
			outrosParticipantes: 0,
			origem
		};
		salvarPlanos({ ...copia, planos: [plano, ...copia.planos] });
		goto(`${base}/plano/${encodeURIComponent(plano.id)}`);
	}
</script>

<svelte:head>
	<title>{tituloDaTela} | Tabernáculo</title>
	<meta name="description" content="Crie um plano personalizado de leitura do Tabernáculo." />
</svelte:head>

<Barra titulo={tituloDaTela} voltar={daBiblioteca ? '/biblioteca' : '/meus-planos'} />
{#if !planoPersonalizadoAtivo}
	<div class="aviso-vazio">
		<Icone nome="calendarPlus" tamanho={40} />
		<h2>Planos indisponíveis</h2>
		<p>Os planos de leitura personalizados estão desligados no momento. Tente de novo mais tarde.</p>
	</div>
{:else if verificandoConta}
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
		<FormularioDePlano {origem} aoSalvar={criar} />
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
	.aviso-vazio {
		display: grid;
		justify-items: center;
		gap: 10px;
		padding: 64px 24px;
		text-align: center;
		color: var(--metal);
	}
	.aviso-vazio h2 {
		margin: 0;
		font-size: 20px;
		color: var(--texto);
	}
	.aviso-vazio p {
		margin: 0;
		font-size: 15px;
		line-height: 1.5;
		color: var(--texto-suave);
	}
</style>
