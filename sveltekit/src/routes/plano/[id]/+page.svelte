<script lang="ts">
	import { untrack } from 'svelte';
	import { ehDono } from '#lib/recursos.ts';
	import { goto } from '$app/navigation';
	import { page } from '$app/state';
	import Barra from '#lib/Barra.svelte';
	import Celebracao from '#lib/Celebracao.svelte';
	import { altura } from '#lib/movimento.ts';
	import MarcaDeLido from '#lib/MarcaDeLido.svelte';
	import NumeroQueConta from '#lib/NumeroQueConta.svelte';
	import ProgressoFino from '#lib/ProgressoFino.svelte';
	import Icone from '#lib/Icone.svelte';
	import Candeia from '#lib/Candeia.svelte';
	import { base } from '#lib/base.ts';
	import {
		alinharRevisaoDoPlano,
		entrar,
		entrarNoPlanoCompartilhado,
		excluirPlanoCompartilhado,
		gravarDiaDoPlanoCompartilhado,
		lerPlanoCompartilhado,
		observarPlanoCompartilhado,
		observarUsuario,
		sairDoPlanoCompartilhado,
		zerarDiasDoPlanoCompartilhado,
		type PlanoCompartilhado
	} from '#lib/conta.ts';
	import { fecharDepois, mostrarAviso, mostrarErro } from '#lib/aviso.ts';
	import { fecharAoSair } from '#lib/dialogo.ts';
	import {
		alternarDiaDoPlanoNaCopia,
		blocosDoPlanoLongo,
		carregarIndiceDeDevocionais,
		diasMontadosDoPlano,
		ehPlanoFixo,
		hrefDaFaixa,
		hrefDoDevocional,
		listaDosLivros,
		nomeDoSlugDoPlano,
		origemDoPlano,
		parametrosDoDiaDoPlano,
		planoDeJesus,
		planoHistoria,
		descricaoDoPlanoHistoria,
		planoPorSemanas,
		podeEditarPlano,
		podeExcluirPlano,
		recomecarPlanoNaCopia,
		removerPlanoDaCopia,
		rotuloDoDevocional,
		rotuloDoTrecho,
		semanaDoDia,
		semanasCompletas,
		sincronizarConclusao,
		totalDeCapitulosDoPlano,
		type DiaMontado,
		type IndiceDeDevocionais
	} from '#lib/planos.ts';
	import {
		copiaPlanosLocal,
		salvarPlanos,
		type CopiaPlanos,
		type PlanoDoUsuario
	} from '#lib/estado.ts';
	import AvisoComDesfazer from '../AvisoComDesfazer.svelte';
	import DialogoDeConfirmacao from '../DialogoDeConfirmacao.svelte';

	// A tela de um plano (meu_plano.dart): cabeçalho com progresso,
	// participantes num plano compartilhado, Fazer de novo ao concluir,
	// menu de opções e os dias (agrupados recolhidos num plano longo,
	// com cabeçalhos de semana no Carisma).
	const id = $derived(page.params.id ?? '');

	let copia = $state<CopiaPlanos>({
		planos: [],
		planos_lidos: {},
		planos_concluidos: {},
		planos_recomecados: {}
	});
	let carregandoPlano = $state(true);
	let diasAbertos = $state<Record<number, boolean>>({});
	let blocosAbertos = $state<Record<number, boolean>>({});
	let indice = $state<IndiceDeDevocionais | null>(null);
	let menuAberto = $state(false);
	let logado = $state(false);
	let uid = $state('');
	let verificandoConta = $state(true);
	let confirmando = $state<'excluir' | 'sair' | 'refazer' | null>(null);

	const plano = $derived(
		id === planoDeJesus.id ? planoDeJesus : id === planoHistoria.id && ehDono() ? planoHistoria : copia.planos.find((p) => p.id === id)
	);
	const origem = $derived(plano ? origemDoPlano(plano) : 'biblia');
	const daBiblioteca = $derived(origem === 'biblioteca');
	const dias = $derived(plano ? diasMontadosDoPlano(plano, indice) : []);
	const lidos = $derived(plano ? (copia.planos_lidos[plano.id] ?? []) : []);
	const conjuntoLidos = $derived(new Set(lidos));
	const proximoDia = $derived(dias.find((dia) => !conjuntoLidos.has(dia.numero))?.numero ?? 0);
	const concluido = $derived(dias.length > 0 && dias.every((dia) => conjuntoLidos.has(dia.numero)));
	const porSemanas = $derived(plano ? planoPorSemanas(plano) : false);
	const blocos = $derived(blocosDoPlanoLongo(dias, porSemanas));
	const souCriador = $derived(
		Boolean(plano?.compartilhado && plano.criadoPor && plano.criadoPor === uid)
	);
	const temOutros = $derived(Boolean(plano?.compartilhado && plano.outrosParticipantes > 0));
	const participantes = $derived(plano?.compartilhado ? (plano.participantes ?? []) : []);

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
		untrack(() => carregar(planoId));
	});

	async function carregar(planoId: string) {
		carregandoPlano = true;
		copia = copiaPlanosLocal();
		if (planoId !== planoDeJesus.id && planoId !== planoHistoria.id && !copia.planos.some((p) => p.id === planoId)) {
			try {
				const remoto = await lerPlanoCompartilhado(planoId);
				if (remoto && id === planoId) {
					// Entrar pelo link grava a própria participação sem
					// zerar progresso (entrar do Flutter).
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
				}
			} catch {
				// Sem rede ou sem o documento: cai no aviso de não encontrado.
			}
		}
		if (id !== planoId) return;
		const atual =
			planoId === planoDeJesus.id ? planoDeJesus : planoId === planoHistoria.id && ehDono() ? planoHistoria : copia.planos.find((p) => p.id === planoId);
		if (atual) {
			// Concluir grava planos_concluidos; desmarcar tira a data.
			if (sincronizarConclusao(copia, atual)) salvarPlanos(copia);
			if (atual.incluirDevocionais && origemDoPlano(atual) === 'biblia') {
				carregarIndiceDeDevocionais()
					.then((carregado) => (indice = carregado))
					.catch(() => {});
			}
			const marcados = new Set(copia.planos_lidos[atual.id] ?? []);
			const montados = diasMontadosDoPlano(atual);
			const proximo = montados.find((dia) => !marcados.has(dia.numero))?.numero ?? 0;
			diasAbertos = proximo > 0 ? { [proximo]: true } : {};
			const blocosDoPlano = blocosDoPlanoLongo(montados, planoPorSemanas(atual));
			const indiceDoProximo = montados.findIndex((dia) => dia.numero === proximo);
			const blocoAberto =
				indiceDoProximo >= 0
					? blocosDoPlano.findIndex((b) => indiceDoProximo >= b.inicio && indiceDoProximo < b.fim)
					: blocosDoPlano.length - 1;
			blocosAbertos = blocoAberto >= 0 ? { [blocoAberto]: true } : {};
		}
		carregandoPlano = false;
	}

	// Plano compartilhado: assina o documento (deUmPlano do Flutter) e
	// espelha título, livros, dias, devocionais, participantes e os
	// próprios dias lidos. Revisão nova do criador zera a própria
	// entrada na nuvem antes de espelhar (alinharRevisao).
	let ultimaAlternancia = 0;
	$effect(() => {
		const atual = plano;
		if (!atual?.compartilhado || !logado || !uid) return;
		let cancelar: (() => void) | undefined;
		let vivo = true;
		observarPlanoCompartilhado(atual.id, (remoto) => {
			if (vivo && remoto) void aplicarDocumento(remoto);
		})
			.then((fn) => {
				if (vivo) cancelar = fn;
				else fn();
			})
			.catch(() => {});
		return () => {
			vivo = false;
			cancelar?.();
		};
	});

	async function aplicarDocumento(remoto: PlanoCompartilhado) {
		const minha = remoto.participantes.find((p) => p.uid === uid);
		let meusLidos = minha?.lidos ?? [];
		if (minha && remoto.revisao != null && minha.revisao !== remoto.revisao) {
			const recomecou = await alinharRevisaoDoPlano(remoto, minha).catch(() => false);
			meusLidos = [];
			if (recomecou) mostrarAviso('O plano mudou e seu progresso recomeçou');
		}
		const proxima = copiaPlanosLocal();
		const indice = proxima.planos.findIndex((p) => p.id === remoto.id);
		if (indice < 0) return;
		const local = proxima.planos[indice];
		proxima.planos[indice] = {
			...local,
			titulo: remoto.titulo,
			livros: remoto.livros,
			dias: remoto.dias,
			origem: remoto.origem,
			criadoPor: remoto.criadoPor,
			incluirDevocionais: remoto.incluirDevocionais,
			devocionalAntes: remoto.devocionalAntes,
			outrosParticipantes: remoto.outrosParticipantes,
			diasProprios: remoto.diasProprios,
			participantes: remoto.participantes
		};
		// Eco da própria marcação ainda a caminho não desfaz o toque.
		if (Date.now() - ultimaAlternancia > 1500) {
			const validos = meusLidos.filter((dia) => dia >= 1 && dia <= remoto.dias);
			proxima.planos_lidos = { ...proxima.planos_lidos, [remoto.id]: validos };
		}
		sincronizarConclusao(proxima, proxima.planos[indice]);
		copia = proxima;
		salvarPlanos(copia, false);
	}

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

	// Marcar/desmarcar com Desfazer, sincronizando a conclusão.
	let avisoDesfazer = $state<{ dia: number; texto: string } | null>(null);
	let relogioDoDesfazer: ReturnType<typeof setTimeout> | undefined;
	function alternarDia(dia: number) {
		if (!plano) return;
		const proxima = { ...copia };
		const lido = alternarDiaDoPlanoNaCopia(proxima, plano, dia);
		copia = proxima;
		salvarPlanos(copia);
		ultimaAlternancia = Date.now();
		if (plano.compartilhado) {
			// A própria entrada no documento acompanha o toque
			// (gravarDias do Flutter, arrayUnion/arrayRemove).
			gravarDiaDoPlanoCompartilhado(plano.id, dia, lido).catch(() => {
				// O erro toma o lugar do Desfazer, que fica no mesmo canto.
				avisoDesfazer = null;
				mostrarErro('Não foi possível guardar. Verifique a conexão e tente de novo.');
			});
		}
		avisoDesfazer = { dia, texto: lido ? 'Dia marcado como lido' : 'Dia desmarcado' };
		clearTimeout(relogioDoDesfazer);
		relogioDoDesfazer = fecharDepois(() => (avisoDesfazer = null));
	}
	function desfazerAlternancia() {
		if (!plano || !avisoDesfazer) return;
		const dia = avisoDesfazer.dia;
		avisoDesfazer = null;
		const proxima = { ...copia };
		const lido = alternarDiaDoPlanoNaCopia(proxima, plano, dia);
		copia = proxima;
		salvarPlanos(copia);
		ultimaAlternancia = Date.now();
		if (plano.compartilhado) {
			gravarDiaDoPlanoCompartilhado(plano.id, dia, lido).catch(() => {});
		}
	}

	async function copiarLink() {
		if (!plano) return;
		menuAberto = false;
		try {
			await navigator.clipboard.writeText(
				`${location.origin}${base}/plano/${encodeURIComponent(plano.id)}`
			);
			mostrarAviso('Link copiado');
		} catch {
			mostrarErro('Não foi possível copiar o link');
		}
	}

	// Excluir/sair: a nuvem vem antes do espelho local; se falhar, o
	// plano fica e o aviso diz por quê (planos_acoes.dart do Flutter).
	async function remover(modo: 'excluir' | 'sair') {
		if (!plano) return;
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
		salvarPlanos(proxima);
		goto(`${base}${daBiblioteca ? '/biblioteca' : '/meus-planos'}`);
	}

	// Fazer de novo: compartilhado zera só a própria entrada na nuvem,
	// antes do espelho local, senão o documento devolveria os dias.
	async function fazerDeNovo() {
		if (!plano) return;
		if (plano.compartilhado) {
			try {
				await zerarDiasDoPlanoCompartilhado(plano.id);
			} catch {
				mostrarErro('Não foi possível guardar. Verifique a conexão e tente de novo.');
				return;
			}
		}
		const proxima = { ...copia };
		recomecarPlanoNaCopia(proxima, plano.id);
		copia = proxima;
		salvarPlanos(copia);
		diasAbertos = { 1: true };
		blocosAbertos = blocos.length ? { 0: true } : {};
	}

	function lidosDoParticipante(lidosDoParticipante: number[]): number {
		return lidosDoParticipante.filter((dia) => dia >= 1 && dia <= dias.length).length;
	}

</script>

<svelte:head>
	<title>{plano ? `${plano.titulo} | Tabernáculo` : 'Plano | Tabernáculo'}</title>
	<meta name="description" content="Plano de leitura do Tabernáculo." />
</svelte:head>

<Barra titulo={plano?.titulo ?? 'Plano'} voltar={daBiblioteca ? '/biblioteca' : '/meus-planos'}>
	{#if plano && logado && !ehPlanoFixo(plano)}
		<div class="menu-wrap" {@attach menuAberto && fecharAoSair(() => (menuAberto = false))}>
			<button
				class="icone-menu"
				type="button"
				title="Opções do plano"
				aria-label="Opções do plano"
				aria-haspopup="menu"
				aria-expanded={menuAberto}
				onclick={() => (menuAberto = !menuAberto)}
			>
				<Icone nome="ellipsisVertical" tamanho={20} />
			</button>
			{#if menuAberto}
				<div class="menu" role="menu">
					{#if plano.compartilhado}
						<button type="button" role="menuitem" onclick={copiarLink}>
							<Icone nome="link" tamanho={16} />
							Copiar link do plano
						</button>
					{/if}
					{#if podeEditarPlano(plano) && (!plano.compartilhado || souCriador)}
						<a
							role="menuitem"
							href="{base}/plano/{encodeURIComponent(plano.id)}/editar"
							onclick={() => (menuAberto = false)}
						>
							<Icone nome="penToSquare" tamanho={16} />
							Editar plano
						</a>
					{/if}
					{#if plano.compartilhado && !souCriador}
						<button
							type="button"
							role="menuitem"
							onclick={() => {
								menuAberto = false;
								confirmando = 'sair';
							}}
						>
							<Icone nome="rightFromBracket" tamanho={16} />
							Sair do plano
						</button>
					{:else if podeExcluirPlano(plano)}
						<button
							type="button"
							role="menuitem"
							onclick={() => {
								menuAberto = false;
								confirmando = 'excluir';
							}}
						>
							<Icone nome="trash" tamanho={16} />
							Excluir plano
						</button>
					{/if}
				</div>
			{/if}
		</div>
	{/if}
</Barra>

{#snippet cartaoDoDia(dia: DiaMontado)}
	{const lido = $derived(conjuntoLidos.has(dia.numero))}
	{const aberto = $derived(diasAbertos[dia.numero] ?? false)}
	{const parametros = $derived(plano ? parametrosDoDiaDoPlano(plano.id, dia.numero, dia.itens) : '')}
	<li id="dia-do-plano-{dia.numero}" class="cartao dia">
		<button
			class="resumo"
			type="button"
			aria-expanded={aberto}
			aria-label="Dia {dia.numero}, {dia.titulo ?? dia.rotulo}"
			onclick={() => (diasAbertos = { ...diasAbertos, [dia.numero]: !aberto })}
		>
			<span class={{ numero: true, lido }}>{dia.numero}</span>
			<span class="textos-do-dia">
				{#if dia.titulo}<span class={{ 'titulo-do-dia': true, lido }}>{dia.titulo}</span>{/if}
				<span class={{ rotulo: true, lido }}>{dia.rotulo}</span>
			</span>
			<span class={{ chevron: true, aberto }}>
				<Icone nome="chevronDown" tamanho={16} />
			</span>
		</button>
		{#if aberto}
			<div class="detalhe">
				{#if dia.descricao}<p class="descricao-do-dia">{dia.descricao}</p>{/if}
				<div class="faixas">
					{#each dia.itens as item, i (i)}
						{#if item.tipo === 'capitulo'}
							<a class="botao faixa" href={hrefDaFaixa(item, parametros)}>
								<Icone nome="bookBible" tamanho={17} />
								{rotuloDoTrecho(item)}
							</a>
						{:else if item.tipo === 'biblioteca'}
							<a class="botao faixa" href="{base}/biblioteca/{item.livro}/{item.capitulo}">
								<Icone nome="bookBookmark" tamanho={17} />
								{nomeDoSlugDoPlano(item.livro, 'biblioteca')} {item.capitulo}
							</a>
						{:else}
							<a class="botao faixa" href={hrefDoDevocional(item)}>
								<Icone
									nome={item.devocional === 'promessas'
										? 'dove'
										: item.devocional === 'noite' || item.devocional === 'interpreteNoite'
											? 'moon'
											: item.devocional === 'manha'
												? 'sun'
												: 'bookOpen'}
									tamanho={17}
								/>
								{rotuloDoDevocional(item)}
							</a>
						{/if}
					{/each}
				</div>
				<button
					class="botao-quieto marcar"
					type="button"
					aria-pressed={lido}
					title={lido ? `Desmarcar ${dia.rotulo}` : `Marcar ${dia.rotulo} como lido`}
					onclick={() => alternarDia(dia.numero)}
				>
					<MarcaDeLido {lido} />
					{lido ? 'Dia lido' : 'Marcar como lido'}
				</button>
			</div>
		{/if}
	</li>
{/snippet}

{#snippet cabecalhoDaSemana(indice: number)}
	{const semana = $derived(semanaDoDia(dias[indice].numero))}
	{const daSemana = $derived(dias.slice(indice, indice + 7))}
	{const lidosNaSemana = $derived(daSemana.filter((dia) => conjuntoLidos.has(dia.numero)).length)}
	{const completa = $derived(lidosNaSemana >= daSemana.length)}
	<li class="semana" aria-label="Semana {semana}, {completa ? 'lida' : `${lidosNaSemana} de ${daSemana.length} dias lidos`}">
		<span class={{ 'titulo-semana': true, completa }}>Semana {semana}</span>
		<Celebracao disparo={completa}><span class={{ 'estado-semana': true, completa }}>
			<MarcaDeLido lido={completa} tamanho={16} />
			{#if completa}Semana lida{:else}<NumeroQueConta valor={lidosNaSemana} formato={(n) => `${n} de ${daSemana.length} dias`} />{/if}
		</span></Celebracao>
	</li>
{/snippet}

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
		{#if concluido}
			<button class="botao fazer-de-novo" type="button" onclick={() => (confirmando = 'refazer')}>
				<Icone nome="arrowRotateLeft" tamanho={16} />
				Fazer de novo
			</button>
		{/if}

		<section class="cartao cabecalho" aria-label="Resumo de {plano.titulo}">
			{#if plano.id === planoHistoria.id}
				<p class="livros-do-plano">{descricaoDoPlanoHistoria}</p>
			{:else}
				<p class="livros-do-plano">{listaDosLivros(plano.livros, origem)}</p>
			{/if}
			<p class="meta">
				{porSemanas ? `${Math.ceil(plano.dias / 7)} semanas · ` : ''}{plano.dias} dias · {totalDeCapitulosDoPlano(plano)} capítulos
			</p>
			<p class="lidos">
				<NumeroQueConta valor={lidos.length} formato={(n) => `${n} de ${dias.length} dias lidos`} />{porSemanas
					? ` · ${semanasCompletas(conjuntoLidos, dias.length)} de ${Math.ceil(dias.length / 7)} semanas lidas`
					: ''}
			</p>
			<Celebracao disparo={lidos.length}>
				<ProgressoFino fracao={dias.length ? lidos.length / dias.length : 0} rotulo="Progresso de {plano.titulo}" altura={8} />
			</Celebracao>
		</section>

		{#if participantes.length}
			<section class="cartao participantes" aria-label="Participantes">
				<h2>Participantes ({participantes.length})</h2>
				{#each participantes as participante (participante.uid)}
					{const lidosDele = $derived(
						participante.uid === uid ? lidos.length : lidosDoParticipante(participante.lidos)
					)}
					<div class="participante">
						<div class="linha-participante">
							<span class="nome-participante">{participante.nome?.trim() || 'Participante'}</span>
							{#if participante.uid === plano.criadoPor}<span class="selo-criador">criador</span>{/if}
							{#if participante.uid === uid}<span class="selo-voce">Você</span>{/if}
							<span class="contagem-participante"><NumeroQueConta valor={lidosDele} formato={(n) => `${n}/${dias.length}`} /></span>
						</div>
						<ProgressoFino fracao={dias.length ? lidosDele / dias.length : 0} rotulo="Progresso de {participante.nome?.trim() || 'Participante'}" altura={8} />
					</div>
				{/each}
			</section>
		{/if}

		{#if blocos.length}
			<div class="blocos">
				{#each blocos as bloco, indiceDoBloco (bloco.inicio)}
					{const aberto = $derived(blocosAbertos[indiceDoBloco] ?? false)}
					{const diasDoBloco = $derived(dias.slice(bloco.inicio, bloco.fim))}
					{const lidosNoBloco = $derived(diasDoBloco.filter((dia) => conjuntoLidos.has(dia.numero)).length)}
					<section class="cartao bloco">
						<button
							class="resumo-bloco"
							type="button"
							aria-expanded={aberto}
							onclick={() =>
								(blocosAbertos = { ...blocosAbertos, [indiceDoBloco]: !aberto })}
						>
							<span class="textos-bloco">
								<span class="titulo-bloco">{bloco.titulo}</span>
								<span class="subtitulo-bloco">
									<NumeroQueConta valor={lidosNoBloco} formato={(n) => `${n} de ${diasDoBloco.length} dias concluídos`} />
								</span>
							</span>
							<span class={{ chevron: true, aberto }}>
								<Icone nome="chevronDown" tamanho={16} />
							</span>
						</button>
						{#if aberto}
							<ol class="dias dias-do-bloco" transition:altura>
								{#each diasDoBloco as dia, j (dia.numero)}
									{#if porSemanas && (bloco.inicio + j) % 7 === 0}
										{@render cabecalhoDaSemana(bloco.inicio + j)}
									{/if}
									{@render cartaoDoDia(dia)}
								{/each}
							</ol>
						{/if}
					</section>
				{/each}
			</div>
		{:else}
			<ol class="dias">
				{#each dias as dia, i (dia.numero)}
					{#if porSemanas && i % 7 === 0}
						{@render cabecalhoDaSemana(i)}
					{/if}
					{@render cartaoDoDia(dia)}
				{/each}
			</ol>
		{/if}
	</div>
{/if}

{#if avisoDesfazer}
	<AvisoComDesfazer
		texto={avisoDesfazer.texto}
		aoAgir={desfazerAlternancia}
		aoFechar={() => (avisoDesfazer = null)}
	/>
{/if}

{#if confirmando === 'refazer'}
	<DialogoDeConfirmacao
		aberto
		titulo="Fazer o plano de novo?"
		conteudo="Seu progresso volta a zero."
		rotuloDaAcao="Fazer de novo"
		aoConfirmar={() => {
			confirmando = null;
			fazerDeNovo();
		}}
		aoCancelar={() => (confirmando = null)}
	/>
{:else if confirmando === 'excluir' && temOutros}
	<DialogoDeConfirmacao
		aberto
		titulo="Excluir plano?"
		conteudo="Este plano tem outros participantes. Excluir para todos apaga o plano e o progresso de cada um. Essa ação não pode ser desfeita. Sair remove a sua participação e mantém o plano para os outros."
		rotuloDaAcao="Excluir para todos"
		rotuloExtra="Sair do plano"
		aoConfirmar={() => {
			confirmando = null;
			remover('excluir');
		}}
		aoExtra={() => {
			confirmando = null;
			remover('sair');
		}}
		aoCancelar={() => (confirmando = null)}
	/>
{:else if confirmando === 'excluir' && plano}
	<DialogoDeConfirmacao
		aberto
		titulo="Excluir plano?"
		conteudo={plano.compartilhado
			? 'O plano será apagado para todos os participantes, junto com o progresso de cada um. Essa ação não pode ser desfeita.'
			: 'O plano e o progresso dele serão apagados. Essa ação não pode ser desfeita.'}
		rotuloDaAcao="Excluir"
		aoConfirmar={() => {
			confirmando = null;
			remover('excluir');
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
			remover('sair');
		}}
		aoCancelar={() => (confirmando = null)}
	/>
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
	.menu-wrap {
		position: relative;
	}
	.icone-menu {
		display: grid;
		place-items: center;
		width: 48px;
		height: 48px;
		border: 0;
		border-radius: 12px;
		background: transparent;
		color: var(--metal);
		cursor: pointer;
	}
	.menu {
		position: absolute;
		top: calc(100% + 4px);
		right: 0;
		z-index: 20;
		display: grid;
		min-width: 240px;
		padding: 8px;
		border: 1px solid var(--traco);
		border-radius: 12px;
		background: var(--superficie-alta);
		box-shadow: 0 12px 32px var(--sombra);
	}
	.menu button,
	.menu a {
		display: flex;
		align-items: center;
		gap: 12px;
		min-height: 48px;
		padding: 8px 12px;
		border: 0;
		border-radius: 8px;
		background: transparent;
		color: var(--texto);
		font-size: 15px;
		text-align: left;
		text-decoration: none;
		cursor: pointer;
	}
	.menu button:hover,
	.menu a:hover {
		background: rgb(from var(--metal) r g b / 0.08);
	}
	.fazer-de-novo {
		margin-bottom: 10px;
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
	.participantes {
		padding: 16px;
		margin-bottom: 10px;
	}
	.participantes h2 {
		margin: 0 0 8px;
		font-size: 14px;
		font-weight: 600;
		color: var(--texto-suave);
	}
	.participante {
		margin-bottom: 10px;
	}
	.linha-participante {
		display: flex;
		align-items: center;
		gap: 8px;
		font-size: 15px;
	}
	.nome-participante {
		flex: 1;
	}
	.selo-criador {
		font-size: 11px;
		letter-spacing: 0.04em;
		text-transform: uppercase;
		color: var(--texto-suave);
	}
	.selo-voce {
		padding: 2px 8px;
		border-radius: 10px;
		background: rgb(from var(--metal) r g b / 0.12);
		font-size: 11px;
		font-weight: 600;
		color: var(--metal-claro);
	}
	.contagem-participante {
		font-size: 13px;
		font-weight: 600;
	}
	.blocos {
		display: grid;
		gap: 10px;
	}
	.bloco {
		padding: 0;
	}
	.resumo-bloco {
		display: flex;
		align-items: center;
		width: 100%;
		min-height: 64px;
		padding: 10px 14px;
		border: 0;
		border-radius: 14px;
		background: transparent;
		color: var(--texto);
		text-align: left;
		cursor: pointer;
	}
	.textos-bloco {
		flex: 1;
		display: grid;
		gap: 2px;
	}
	.titulo-bloco {
		font-size: 16px;
		font-weight: 600;
	}
	.subtitulo-bloco {
		font-size: 13px;
		color: var(--texto-suave);
	}
	.dias {
		list-style: none;
		margin: 0;
		padding: 0;
		display: grid;
		gap: 10px;
	}
	.dias-do-bloco {
		padding: 0 10px 10px;
	}
	.semana {
		display: flex;
		flex-wrap: wrap;
		align-items: center;
		justify-content: space-between;
		gap: 8px;
		padding: 14px 4px 2px;
	}
	.titulo-semana {
		font-size: 16px;
		font-weight: 600;
		color: var(--metal);
	}
	.titulo-semana.completa,
	.estado-semana.completa {
		color: var(--metal-claro);
	}
	.estado-semana {
		transition: color 200ms cubic-bezier(0.33, 1, 0.68, 1);
		display: inline-flex;
		align-items: center;
		gap: 8px;
		font-size: 13px;
		font-weight: 600;
		color: var(--texto-suave);
	}
	.dia {
		padding: 12px 14px 4px;
		transition:
			background-color 140ms cubic-bezier(0.33, 1, 0.68, 1),
			box-shadow 140ms cubic-bezier(0.33, 1, 0.68, 1);
	}
	.dia:hover {
		background-image: linear-gradient(
			rgb(from var(--metal) r g b / 0.05),
			rgb(from var(--metal) r g b / 0.05)
		);
		box-shadow: inset 0 0 0 1px rgb(from var(--metal) r g b / 0.65);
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
	.textos-do-dia {
		flex: 1;
		display: grid;
		gap: 2px;
	}
	.titulo-do-dia {
		font-size: 15px;
		font-weight: 600;
		line-height: 1.45;
	}
	.titulo-do-dia.lido {
		color: var(--texto-suave);
	}
	.rotulo {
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
	.descricao-do-dia {
		margin: 0 0 10px;
		font-size: 14px;
		line-height: 1.5;
		color: var(--texto-suave);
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
		.chevron {
			transition: none;
		}
	}
</style>
