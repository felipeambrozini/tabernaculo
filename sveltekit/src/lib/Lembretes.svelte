<script lang="ts">
	// Seção Lembretes da folha de ajustes (_SecaoDeLembretes de
	// folha_de_ajustes.dart), também usada no Perfil: um interruptor
	// para todos, o aviso de permissão revogada e um horário por
	// leitura, alterado no relógio. Ordem pedida por Felipe: Leitura,
	// Manhã e Noite, Promessas e O Intérprete.
	import Icone from '#lib/Icone.svelte';
	import Relogio from '#lib/Relogio.svelte';
	import {
		ativarLembretes,
		contaConfigurada,
		desativarLembretes,
		lerRecursos,
		pedirPermissaoDeLembretes
	} from '#lib/conta.ts';
	import { instalarComoApp, lembretesPedemInstalar } from '#lib/instalacao.ts';
	import {
		gravarCadastroDeLembretes,
		horariosPadrao,
		lerCadastroDeLembretes
	} from '#lib/lembretes.ts';

	// Quem monta a seção num expansível (Ajustes) recebe o resumo e o
	// estado para o cabeçalho, como o ExpansionTile do Flutter.
	let {
		aoResumir
	}: { aoResumir?: (resumo: string, ativo: boolean) => void } = $props();

	type Chave = 'leitura' | 'manha' | 'noite' | 'promessas' | 'interpreteManha' | 'interpreteNoite';
	type Horarios = Record<Chave, number>;

	// Padrões do Estado do Flutter: 6h nas leituras da manhã, 18h nas
	// da noite.
	const padrao: Horarios = { ...horariosPadrao };
	const linhas: { chave: Chave; titulo: string; interprete?: boolean }[] = [
		{ chave: 'leitura', titulo: 'Leitura do Dia' },
		{ chave: 'manha', titulo: 'Manhã' },
		{ chave: 'noite', titulo: 'Noite' },
		{ chave: 'promessas', titulo: 'Promessas' },
		{ chave: 'interpreteManha', titulo: 'O Intérprete da Manhã', interprete: true },
		{ chave: 'interpreteNoite', titulo: 'O Intérprete da Noite', interprete: true }
	];

	let ativo = $state(false);
	let horarios = $state<Horarios>({ ...padrao });
	let ocupado = $state(false);
	let aviso = $state('');
	let interpreteAtivo = $state(true);
	let permissao = $state<NotificationPermission | 'indisponivel'>('indisponivel');
	let pedeInstalar = $state(false);

	const linhasVisiveis = $derived(linhas.filter((linha) => !linha.interprete || interpreteAtivo));
	$effect(() => {
		aoResumir?.(
			ativo
				? `Avisar no horário · ${interpreteAtivo ? 6 : 4} horários`
				: pedeInstalar
					? 'No iPhone, pedem o app instalado'
					: 'Avisar no horário do devocional',
			ativo
		);
	});

	function gravar() {
		// Com carimbo, para a cópia da conta sincronizar ativo e
		// horários sem desfazer a mudança mais nova de outro aparelho.
		gravarCadastroDeLembretes({ ativo, ...horarios });
	}

	function relerCadastro() {
		const cadastro = lerCadastroDeLembretes();
		ativo = cadastro.ativo;
		horarios = {
			leitura: cadastro.leitura,
			manha: cadastro.manha,
			noite: cadastro.noite,
			promessas: cadastro.promessas,
			interpreteManha: cadastro.interpreteManha,
			interpreteNoite: cadastro.interpreteNoite
		};
		permissao = 'Notification' in window ? Notification.permission : 'indisponivel';
		// iPhone na aba do navegador: o Safari não entrega push fora do
		// app instalado (lembretesPedemInstalar do Flutter).
		pedeInstalar = lembretesPedemInstalar();
		if (contaConfigurada) {
			lerRecursos()
				.then((recursos) => {
					interpreteAtivo = recursos.interpreteAtivo !== false;
				})
				.catch(() => {});
		}
	}
	$effect(() => {
		relerCadastro();
		window.addEventListener('tabernaculo:lembretes-importados', relerCadastro);
		return () =>
			window.removeEventListener('tabernaculo:lembretes-importados', relerCadastro);
	});

	// alternarLembretes do Flutter: pede a permissão, liga e a lista de
	// horários aparece na hora; o cadastro no servidor vai depois, e se
	// ele falhar os lembretes continuam ligados com o aviso, em vez de o
	// interruptor ficar ligado sem lista nenhuma.
	async function ligar() {
		ocupado = true;
		aviso = '';
		try {
			if (!(await pedirPermissaoDeLembretes())) {
				permissao = 'Notification' in window ? Notification.permission : 'indisponivel';
				aviso =
					'Permissão de notificação negada. Ative em Configurações do aparelho para usar os lembretes.';
				return;
			}
			ativo = true;
			permissao = 'granted';
			gravar();
			await ativarLembretes(horarios);
		} catch {
			permissao = 'Notification' in window ? Notification.permission : 'indisponivel';
			aviso =
				permissao === 'denied'
					? 'Permissão de notificação negada. Ative em Configurações do aparelho para usar os lembretes.'
					: 'Não deu para ligar os lembretes neste aparelho. Confira a conexão e tente de novo.';
		} finally {
			ocupado = false;
		}
	}

	async function alternar(novo: boolean) {
		if (novo) {
			await ligar();
			return;
		}
		ocupado = true;
		aviso = '';
		ativo = false;
		gravar();
		try {
			await desativarLembretes();
		} catch {
			aviso = 'Os lembretes desligaram neste aparelho, mas o cadastro não saiu. Confira a conexão.';
		} finally {
			ocupado = false;
		}
	}

	async function escolherHorario(chave: Chave, minutos: number) {
		horarios = { ...horarios, [chave]: minutos };
		gravar();
		if (!ativo) return;
		// Horário novo reagenda de verdade (aplicarHorarioDeLembrete).
		ocupado = true;
		aviso = '';
		try {
			await ativarLembretes(horarios);
		} catch {
			aviso = 'O horário mudou neste aparelho, mas não deu para reagendar. Confira a conexão.';
		} finally {
			ocupado = false;
		}
	}
</script>

{#if !ativo && pedeInstalar}
	<button class="linha" type="button" onclick={instalarComoApp}>
		<span class="linha-texto">
			<span class="linha-titulo">Instalar para receber lembretes</span>
			<span class="linha-sub">
				No iPhone, os lembretes só chegam com o app instalado na tela de início. Toque para ver como.
			</span>
		</span>
		<span class="linha-icone"><Icone nome="mobileScreen" tamanho={20} /></span>
	</button>
{:else}
	<label class="interruptor">
		<span class="linha-texto">
			<span class="linha-titulo">Avisar no horário do devocional</span>
			<span class="linha-sub">Um horário para cada leitura</span>
		</span>
		<input
			type="checkbox"
			role="switch"
			checked={ativo}
			disabled={ocupado}
			onchange={(evento) => alternar(evento.currentTarget.checked)}
		/>
	</label>
{/if}

{#if ativo && permissao !== 'granted'}
	<div class="linha">
		<span class="linha-icone"><Icone nome="bellSlash" tamanho={20} /></span>
		<span class="linha-texto">
			<span class="linha-titulo">Notificações sem permissão neste aparelho</span>
			<span class="linha-sub">
				Os lembretes estão ligados, mas o aparelho não deixou avisar. Toque para ativar de novo.
			</span>
		</span>
		<button class="botao-quieto" type="button" disabled={ocupado} onclick={ligar}>Ativar</button>
	</div>
{/if}

{#if ativo}
	{#each linhasVisiveis as linha (linha.chave)}
		<div class="linha linha-horario">
			<span class="linha-texto"><span class="linha-titulo">{linha.titulo}</span></span>
			<Relogio
				titulo={linha.titulo}
				minutos={horarios[linha.chave]}
				aoEscolher={(minutos) => escolherHorario(linha.chave, minutos)}
			/>
		</div>
	{/each}
{/if}

{#if aviso}
	<p class="aviso" role="alert">{aviso}</p>
{/if}


<style>
	/* ListTile e SwitchListTile da folha: sem respiro lateral, título 16,
	   subtítulo 14 na cor de apoio, alvo de 56. */
	.linha,
	.interruptor {
		display: flex;
		align-items: center;
		gap: 16px;
		width: 100%;
		min-height: 56px;
		padding: 8px 0;
		border: 0;
		border-radius: 12px;
		background: transparent;
		color: var(--texto);
		text-align: left;
	}
	button.linha {
		cursor: pointer;
	}
	button.linha:hover { background: rgb(from var(--metal) r g b / 0.05); }
	button.linha:active { background: rgb(from var(--metal) r g b / 0.12); }
	.interruptor {
		cursor: pointer;
	}
	.linha-texto {
		flex: 1;
		display: grid;
		min-width: 0;
	}
	.linha-titulo {
		font-size: 16px;
		line-height: 1.45;
	}
	.linha-sub {
		font-size: 14px;
		line-height: 1.45;
		color: var(--texto-suave);
	}
	.linha-icone {
		flex: none;
		display: grid;
		place-items: center;
		width: 24px;
		color: var(--metal);
	}
	.linha-horario {
		padding: 4px 0;
	}
	/* Switch do Material: trilho 52x32, escolhido no metal (o mesmo do
	   Perfil). */
	.interruptor input {
		appearance: none;
		flex: none;
		width: 52px;
		height: 32px;
		margin: 0;
		border: 2px solid var(--texto-suave);
		border-radius: 16px;
		background: var(--superficie-alta);
		position: relative;
		cursor: pointer;
		transition: background-color 0.14s ease-out, border-color 0.14s ease-out;
	}
	.interruptor input::after {
		content: '';
		position: absolute;
		top: 50%;
		left: 6px;
		width: 16px;
		height: 16px;
		border-radius: 50%;
		background: var(--texto-suave);
		transform: translateY(-50%);
		transition: left 0.14s ease-out, width 0.14s ease-out, height 0.14s ease-out,
			background-color 0.14s ease-out;
	}
	.interruptor input:checked {
		border-color: var(--metal);
		background: var(--metal);
	}
	.interruptor input:checked::after {
		left: 24px;
		width: 24px;
		height: 24px;
		background: var(--sobre-botao);
	}
	.interruptor input:focus-visible {
		outline: 2px solid var(--metal);
		outline-offset: 2px;
	}
	.interruptor input:disabled {
		opacity: 0.38;
		cursor: default;
	}
	.aviso {
		margin: 8px 0;
		font-size: 14px;
		line-height: 1.45;
		color: var(--erro);
	}
	@media (prefers-reduced-motion: reduce) {
		.interruptor input,
		.interruptor input::after {
			transition: none;
		}
	}
</style>
