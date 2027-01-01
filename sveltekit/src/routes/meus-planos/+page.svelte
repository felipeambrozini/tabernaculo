<script lang="ts">
	import { untrack } from 'svelte';
	import { goto } from '$app/navigation';
	import Barra from '#lib/Barra.svelte';
	import Icone from '#lib/Icone.svelte';
	import { mostrarAviso, mostrarErro } from '#lib/aviso.ts';
	import { base } from '#lib/base.ts';
	import {
		compartilharPlano,
		entrar,
		entrarNoPlanoCompartilhado,
		excluirPlanoCompartilhado,
		lerPlanoCompartilhado,
		observarUsuario,
		sairDoPlanoCompartilhado
	} from '#lib/conta.ts';
	import {
		planoDeJesus,
	planoHistoria,
		planoEstaConcluido,
		removerPlanoDaCopia,
		sincronizarConclusao
	} from '#lib/planos.ts';
	import { ehDono, observarRecursosDoApp } from '#lib/recursos.ts';
	import {
		copiaPlanosLocal,
		salvarPlanos,
		type CopiaPlanos,
		type PlanoDoUsuario
	} from '#lib/estado.ts';
	import CartaoDePlano from '../plano/CartaoDePlano.svelte';

	// A aba Meus Planos do Flutter (aba_dos_meus_planos.dart): o plano
	// fixo A Vida de Jesus sempre na frente, concluídos fora da lista
	// (moram no perfil), e o interruptor planoPersonalizado desliga a
	// aba inteira.
	let copia = $state<CopiaPlanos>({
		planos: [],
		planos_lidos: {},
		planos_concluidos: {},
		planos_recomecados: {}
	});
	let logado = $state(false);
	let uid = $state('');
	let nome = $state<string | null>(null);
	let verificandoConta = $state(true);
	let entrando = $state(false);
	let erroAoEntrar = $state('');
	let cronogramaAtivo = $state(true);
	let planoPersonalizadoAtivo = $state(true);
	let dono = $state(false);
	$effect(() =>
		observarRecursosDoApp((recursos) => {
			cronogramaAtivo = recursos.cronogramaAtivo !== false;
			planoPersonalizadoAtivo = recursos.planoPersonalizadoAtivo !== false;
			dono = ehDono();
		})
	);
	$effect(() => {
		let cancelar: (() => void) | undefined;
		observarUsuario((usuario) => {
			logado = Boolean(usuario);
			uid = usuario?.uid ?? '';
			nome = usuario?.nome ?? null;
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
		untrack(() => carregar());
	});

	// Só planos da Bíblia, com o fixo na frente (planosParaExibir).
	// Concluído sai daqui; "Fazer de novo" o traz de volta.
	// A História da Bíblia em Um Ano só existe na conta do Felipe,
	// dentro dos recursos extras: nenhum outro usuário a vê.
	const daOrigem = $derived([
		planoDeJesus,
		...(dono ? [planoHistoria] : []),
	planoHistoria,
		...copia.planos.filter((plano) => plano.origem !== 'biblioteca')
	]);
	const planos = $derived(
		daOrigem.filter((plano) => !planoEstaConcluido(plano, copia.planos_lidos[plano.id]))
	);

	function carregar() {
		copia = copiaPlanosLocal();
		// Conclusão em dia com os lidos: quem concluiu em outra tela ou
		// aparelho ganha a data aqui também.
		let mudou = sincronizarConclusao(copia, planoDeJesus);
		for (const plano of copia.planos) {
			if (sincronizarConclusao(copia, plano)) mudou = true;
		}
		if (mudou) salvarPlanos(copia);
		const id = new URLSearchParams(location.search).get('plano');
		if (!id) return;
		if (copia.planos.some((p) => p.id === id)) {
			goto(`${base}/plano/${encodeURIComponent(id)}`, { replaceState: true });
			return;
		}
		lerPlanoCompartilhado(id)
			.then(async (remoto) => {
				if (!remoto) return;
				// Entrar pelo link grava a própria participação sem zerar
				// progresso; sem conta ainda, a tela do plano tenta de novo.
				await entrarNoPlanoCompartilhado(remoto.id).catch(() => {});
				copia = {
					...copiaPlanosLocal(),
					planos: [
						...copiaPlanosLocal().planos.filter((p) => p.id !== remoto.id),
						{
							id: remoto.id,
							titulo: remoto.titulo,
							livros: remoto.livros,
							dias: remoto.dias,
							origem: remoto.origem,
							criadoEm: remoto.criadoEm,
							atualizadoEm: remoto.criadoEm,
							compartilhado: true,
							criadoPor: remoto.criadoPor,
							incluirDevocionais: remoto.incluirDevocionais,
							devocionalAntes: remoto.devocionalAntes,
							outrosParticipantes: remoto.outrosParticipantes,
							...(remoto.diasProprios ? { diasProprios: remoto.diasProprios } : {}),
							participantes: remoto.participantes
						} satisfies PlanoDoUsuario
					]
				};
				salvarPlanos(copia);
				goto(`${base}/plano/${encodeURIComponent(remoto.id)}`, { replaceState: true });
			})
			.catch(() => {});
	}

	// Compartilhar igual ao cartão do Flutter: só quem criou, nunca o
	// plano fixo; o primeiro compartilhar cria o documento na nuvem.
	async function compartilhar(plano: PlanoDoUsuario) {
		if (!uid) return;
		try {
			if (!plano.compartilhado) {
				await compartilharPlano(uid, plano, nome);
				copia = {
					...copia,
					planos: copia.planos.map((p) =>
						p.id === plano.id
							? {
									...p,
									compartilhado: true,
									criadoPor: uid,
									participantes: p.participantes?.length
										? p.participantes
										: [{ uid, lidos: copia.planos_lidos[p.id] ?? [] }]
								}
							: p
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
			mostrarAviso('Link do plano copiado');
		} catch (erro) {
			if (erro instanceof Error && erro.name === 'AbortError') return;
			mostrarErro('Não foi possível compartilhar');
		}
	}

	// Excluir/sair já confirmados no cartão: a nuvem vem antes do
	// espelho local (excluirPlano/sairDoPlano do Flutter); se ela
	// falhar, o plano fica e o aviso diz por quê.
	async function remover(plano: PlanoDoUsuario, modo: 'excluir' | 'sair') {
		if (plano.compartilhado) {
			try {
				if (modo === 'sair') await sairDoPlanoCompartilhado(plano.id);
				else await excluirPlanoCompartilhado(plano.id);
			} catch {
				mostrarErro(
					modo === 'sair'
						? 'Não foi possível sair agora. Verifique a conexão e tente de novo.'
						: 'Não foi possível excluir agora. Verifique a conexão e tente de novo.'
				);
				return;
			}
		}
		const proxima = { ...copia, planos: [...copia.planos] };
		removerPlanoDaCopia(proxima, plano.id);
		copia = proxima;
		salvarPlanos(copia);
	}
</script>

<svelte:head>
	<title>Meus planos | Tabernáculo</title>
	<meta name="description" content="Planos personalizados de leitura do Tabernáculo." />
</svelte:head>

<Barra titulo="Plano" />
{#if cronogramaAtivo}
	<nav class="abas" aria-label="Plano">
		<a class="aba" href="{base}/plano">Cronograma</a>
		<span class="aba ativa" aria-current="page">Meus planos</span>
	</nav>
{/if}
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
		<div class="cabecalho-lista">
			<p class="titulo-pequeno">Seus planos</p>
			<a class="botao botao-primario" href="{base}/plano/novo">
				<Icone nome="plus" tamanho={20} />
				Criar plano
			</a>
		</div>

		{#if planos.length === 0}
			<!-- Na Bíblia o fixo está sempre na lista: vazia é porque todos
			     foram concluídos e moram no perfil. -->
			<p class="vazio">
				{daOrigem.length === 0
					? 'Nenhum plano ainda: toque em Criar plano para escolher os livros'
					: 'Os planos concluídos ficam no seu perfil'}
			</p>
		{/if}

		{#each planos as plano (plano.id)}
			<CartaoDePlano
				{plano}
				lidos={(copia.planos_lidos[plano.id] ?? []).length}
				{uid}
				aoCompartilhar={compartilhar}
				aoRemover={remover}
			/>
		{/each}
	</div>
{/if}

<style>
	.pagina {
		padding: 12px 16px 112px;
	}
	.entrar-centro,
	.verificando-conta {
		min-height: calc(100dvh - 104px - env(safe-area-inset-top));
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
	.vazio {
		margin: 0 0 10px;
		font-size: 15px;
		line-height: 1.45;
		color: var(--texto-suave);
	}
</style>
