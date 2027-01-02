<script lang="ts">
	import { base } from '#lib/base.ts';
	import {
		buscarJson,
		catalogo,
		chaveDoDia,
		obraPorSlug,
		planoDoDia
	} from '#lib/dados.ts';
	import {
		alternarDiaLido,
		chaveDeLeitura,
		copiaPlanosLocal,
		diaFoiLido,
		diasLidos,
		diasLidosNoAno,
		planoAnualDoAno,
		salvarPlanos,
		type CopiaPlanos,
		type PlanoDoUsuario
	} from '#lib/estado.ts';
	import {
		alternarDiaDoPlanoNaCopia,
		carregarIndiceDeDevocionais,
		diasMontadosDoPlano,
		hrefDaFaixa,
		hrefDoDevocional,
		parametrosDoDiaDoCronograma,
		parametrosDoDiaDoPlano,
		planoDeJesus,
		planoEstaConcluido,
		rotuloDoDevocional,
		rotuloDoTrecho,
		type DiaMontado,
		type IndiceDeDevocionais,
		type ItemDoDia
	} from '#lib/planos.ts';
	import {
		ativarLembretes,
		gravarDiaDoPlanoSeCompartilhado,
		observarUsuario,
		pedirPermissaoDeLembretes,
		type Usuario
	} from '#lib/conta.ts';
	import { observarRecursosDoApp, type Recursos } from '#lib/recursos.ts';
	import {
		concluidosEmDoPlano,
		dataLocalDeHoje,
		escolherDiaDoPlanoNaHoje,
		type DiaDoPlanoFixado
	} from '#lib/dia-do-plano-na-hoje.ts';
	import {
		instalacaoDisponivel,
		instalarComoApp,
		lembretesPedemInstalar,
		observarInstalacao
	} from '#lib/instalacao.ts';
	import {
		gravarCadastroDeLembretes,
		lerCadastroDeLembretes
	} from '#lib/lembretes.ts';
	import { linkDaReferencia, referenciaPorExtenso, trechosDaReferencia } from '#lib/referencias.ts';
	import { paresDaEpigrafe, type ParDaEpigrafe } from '#lib/epigrafe.ts';
	import { mostrarAviso, mostrarErro, duracaoDeAvisoAutomatico } from '#lib/aviso.ts';
	import { abrirFolhaDeEntrar } from '#lib/entrar.ts';
	import Icone from '#lib/Icone.svelte';
	import Ajustes from '#lib/Ajustes.svelte';
	import Esqueleto from '#lib/Esqueleto.svelte';
	import Celebracao from '#lib/Celebracao.svelte';
	import MarcaDeLido from '#lib/MarcaDeLido.svelte';
	import NumeroQueConta from '#lib/NumeroQueConta.svelte';
	import ProgressoFino from '#lib/ProgressoFino.svelte';
	import Capa from '#lib/Capa.svelte';
	import Parallax from '#lib/Parallax.svelte';
	import { troca } from '#lib/movimento.ts';

	type Leitura = { referencia: string; versiculo: string; devocional: string; titulo?: string };
	type ManhaNoite = { manha: Leitura; noite: Leitura };
	type Promessa = Leitura & { titulo: string };
	type Interprete = {
		manha: { titulo: string; referencia: string };
		noite: { titulo: string; referencia: string };
	};
	type Periodo = 'manha' | 'noite';

	const hoje = new Date();
	const chave = chaveDoDia(hoje);
	// Data completa do aparelho: é ela que prende o dia do plano
	// personalizado na Hoje até o dia seguinte, como o anual. Estado,
	// não constante: o app aberto ou restaurado depois da meia-noite
	// tem de virar o cartão, não continuar preso no dia da montagem.
	let dataDeHoje = $state(dataLocalDeHoje(hoje));
	let chavePlanoAnual = $state(planoAnualDoAno(hoje.getFullYear()));
	const plano = $derived(planoDoDia(hoje, chavePlanoAnual));
	const periodoDaHora: Periodo = hoje.getHours() < 18 ? 'manha' : 'noite';
	const saudacao =
		hoje.getHours() < 6 ? 'Boa noite' : hoje.getHours() < 12 ? 'Bom dia' : hoje.getHours() < 18 ? 'Boa tarde' : 'Boa noite';
	// dataLonga do Flutter: "30 de dezembro", sem o dia da semana.
	const meses = [
		'janeiro', 'fevereiro', 'março', 'abril', 'maio', 'junho',
		'julho', 'agosto', 'setembro', 'outubro', 'novembro', 'dezembro'
	];
	const dataLonga = `${hoje.getDate()} de ${meses[hoje.getMonth()]}`;
	let usuario = $state<Usuario | null>(null);
	// Até a conta responder quem é, a Hoje mostra o esqueleto: sem isto,
	// quem está logado vê o layout de sem conta (Entrar, sem foto nem
	// progresso) a cada recarga, até o Firebase confirmar a sessão.
	let contaConhecida = $state(false);
	let lidos = $state(0);
	let diaLido = $state(false);
	// diasDoAno do Flutter: o total do progresso segue o ano, 366 no bissexto.
	const ano = hoje.getFullYear();
	const totalDias = (ano % 4 === 0 && ano % 100 !== 0) || ano % 400 === 0 ? 366 : 365;
	// Cartão "Instalar como app" (cartao_de_instalar.dart): aparece fora
	// do app instalado, sem depender do convite do navegador, e só até o
	// "Agora não", que fica guardado neste navegador.
	let podeInstalar = $state(false);
	let instalarDispensado = $state(true);
	let recursos = $state<Recursos>({});
	let ajudaDispensada = $state(true);
	// Cartão "Lembrete diário" (cartao_de_lembrete.dart), na mesma vaga
	// do convite de instalar, depois do "Como usar".
	let lembreteDispensado = $state(true);
	let lembretesAtivos = $state(false);
	let temDiaLido = $state(false);
	let ligandoLembretes = $state(false);

	// Cada prévia carrega por si (previa_da_leitura.dart): a falha de uma
	// não derruba as outras, e cada cartão tem a sua espera e o seu erro.
	let manhaNoite = $state<ManhaNoite | null>(null);
	let erroManhaNoite = $state(false);
	let tentativaManhaNoite = $state(0);
	let promessa = $state<Promessa | null>(null);
	let erroPromessa = $state(false);
	let tentativaPromessa = $state(0);
	let interprete = $state<Interprete | null>(null);
	let erroInterprete = $state(false);
	let tentativaInterprete = $state(0);
	let paresDestaque = $state<ParDaEpigrafe[]>([]);
	let paresPromessa = $state<ParDaEpigrafe[]>([]);

	// A leitura da hora pode estar desligada no painel: o destaque cai
	// para a outra leitura do período que continuar ligada, e some se
	// as duas estiverem fora do ar. O Intérprete exige a leitura da
	// hora ligada, mesmo quando o destaque caiu para a outra.
	const leituraAtiva = (periodo: Periodo) =>
		recursos[periodo === 'manha' ? 'manhaAtivo' : 'noiteAtivo'] !== false;
	const periodoDestaque = $derived<Periodo | null>(
		leituraAtiva(periodoDaHora)
			? periodoDaHora
			: leituraAtiva('manha')
				? 'manha'
				: leituraAtiva('noite')
					? 'noite'
					: null
	);
	const leituraDestaque = $derived(
		periodoDestaque && manhaNoite ? manhaNoite[periodoDestaque] : null
	);

	$effect(() => {
		void tentativaManhaNoite;
		let vivo = true;
		erroManhaNoite = false;
		buscarJson<ManhaNoite>(`/dados/devocionais/manha_noite/${chave}.json`)
			.then((dados) => {
				if (vivo) manhaNoite = dados;
			})
			.catch(() => {
				if (vivo) erroManhaNoite = true;
			});
		return () => {
			vivo = false;
		};
	});
	$effect(() => {
		void tentativaPromessa;
		let vivo = true;
		erroPromessa = false;
		buscarJson<Promessa>(`/dados/devocionais/promessas/${chave}.json`)
			.then((dados) => {
				if (vivo) promessa = dados;
			})
			.catch(() => {
				if (vivo) erroPromessa = true;
			});
		return () => {
			vivo = false;
		};
	});
	$effect(() => {
		void tentativaInterprete;
		let vivo = true;
		erroInterprete = false;
		buscarJson<Interprete>(`/dados/devocionais/interprete/${chave}.json`)
			.then((dados) => {
				if (vivo) interprete = dados;
			})
			.catch(() => {
				if (vivo) erroInterprete = true;
			});
		return () => {
			vivo = false;
		};
	});
	$effect(() => {
		const leitura = leituraDestaque;
		paresDestaque = [];
		if (!leitura) return;
		let vivo = true;
		paresDaEpigrafe(leitura).then((pares) => {
			if (vivo) paresDestaque = pares;
		});
		return () => {
			vivo = false;
		};
	});
	$effect(() => {
		const leitura = promessa;
		paresPromessa = [];
		if (!leitura) return;
		let vivo = true;
		paresDaEpigrafe(leitura).then((pares) => {
			if (vivo) paresPromessa = pares;
		});
		return () => {
			vivo = false;
		};
	});

	// Planos em andamento e Seus livros, relidos quando o estado pessoal
	// muda (marcar aqui, sincronizar, voltar de outra tela).
	let copiaPlanos = $state<CopiaPlanos | null>(null);
	// Dia de cada plano preso à data em que a Hoje o mostrou, só neste
	// aparelho: o dia concluído fica mostrando "Dia lido" e o cartão só
	// muda à meia-noite, se o anterior foi completado. Não vai para a
	// cópia sincronizada nem para o compartilhado.
	let diasFixados = $state<Record<string, DiaDoPlanoFixado>>({});
	let indiceDeDevocionais = $state<IndiceDeDevocionais | null>(null);
	type LivroEmLeitura = {
		slug: string;
		titulo: string;
		subtitulo: string;
		capa: string | null;
		capitulo: number;
		capitulos: number;
		lidos: number;
		em: number;
	};
	let livrosEmLeitura = $state<LivroEmLeitura[]>([]);

	function relerPessoal() {
		dataDeHoje = dataLocalDeHoje();
		ajudaDispensada = localStorage.getItem('tabernaculo:ajuda-dispensada') === '1';
		lembreteDispensado =
			localStorage.getItem('tabernaculo:convite-de-lembrete-dispensado') === '1';
		lembretesAtivos = lerCadastroDeLembretes().ativo;
		temDiaLido = diasLidos().length > 0;
		// Cópia local: relerPessoal roda dentro de $effect (montagem e
		// retorno da conta), e ler copiaPlanos logo depois de gravá-lo
		// fazia o efeito se disparar sem parar, objeto novo a cada
		// volta, até effect_update_depth_exceeded. Ler a cópia local
		// quebra o ciclo, como no Ajustes.
		const copia = copiaPlanosLocal();
		copiaPlanos = copia;
		// Prende o dia de hoje de cada plano em andamento: o dia
		// concluído fica no cartão até virar o dia, nunca o próximo
		// pendente no mesmo dia; a virada só traz o próximo se o
		// anterior foi completado.
		let fixados: Record<string, DiaDoPlanoFixado> = {};
		try {
			const gravados = JSON.parse(
				localStorage.getItem('tabernaculo:dia-do-plano-na-hoje') ?? '{}'
			) as Record<string, DiaDoPlanoFixado>;
			if (gravados && typeof gravados === 'object') fixados = gravados;
		} catch {}
		let fixadosMudaram = false;
		for (const item of [planoDeJesus, ...copia.planos]) {
			const dias = diasMontadosDoPlano(item, indiceDeDevocionais);
			if (!dias.length) continue;
			const marcados = new Set(copia.planos_lidos[item.id] ?? []);
			const quantos = dias.filter((dia) => marcados.has(dia.numero)).length;
			const atual = fixados[item.id];
			const escolha = escolherDiaDoPlanoNaHoje(
				dias,
				marcados,
				atual,
				dataDeHoje,
				concluidosEmDoPlano(item.id)
			);
			if (atual?.data === dataDeHoje && escolha?.dia.numero === atual.numero) continue;
			// Plano não começado não ganha cartão; plano concluído
			// prende o último dia hoje e sai na virada, quando a
			// escolha volta nula e o fixado velho é apagado.
			if (quantos === 0 || !escolha) {
				if (atual) {
					delete fixados[item.id];
					fixadosMudaram = true;
				}
				continue;
			}
			fixados[item.id] = escolha.fixado;
			fixadosMudaram = true;
		}
		if (fixadosMudaram) {
			try {
				localStorage.setItem('tabernaculo:dia-do-plano-na-hoje', JSON.stringify(fixados));
			} catch {}
		}
		diasFixados = fixados;
		if (
			!indiceDeDevocionais &&
			[planoDeJesus, ...copia.planos].some((item) => item.incluirDevocionais)
		) {
			carregarIndiceDeDevocionais()
				.then((indice) => (indiceDeDevocionais = indice))
				.catch(() => {});
		}
		// Seus livros do mais recente ao mais antigo (livrosEmLeitura do
		// Flutter, pelo carimbo da posição); sem carimbo, depois dos
		// carimbados, na ordem do catálogo.
		livrosEmLeitura = catalogo.flatMap((obra) => {
			const capitulo = Number(localStorage.getItem(`tabernaculo:livro:${obra.slug}`) ?? 0);
			if (!(capitulo > 0)) return [];
			let lidosDoLivro = 0;
			try {
				const lista = JSON.parse(
					localStorage.getItem(`tabernaculo:livro-lidos:${obra.slug}`) ?? '[]'
				) as number[];
				lidosDoLivro = lista.filter(
					(numero) => Number.isInteger(numero) && numero > 0 && numero <= obra.capitulos
				).length;
			} catch {}
			return [
				{
					slug: obra.slug,
					titulo: obra.titulo,
					subtitulo: obra.subtitulo,
					capa: obra.capa,
					capitulo: Math.min(capitulo, obra.capitulos),
					capitulos: obra.capitulos,
					lidos: lidosDoLivro,
					em: Number(localStorage.getItem(`tabernaculo:livro-em:${obra.slug}`) ?? 0) || 0
				}
			];
		}).sort((a, b) => b.em - a.em);
		lidos = diasLidosNoAno(ano, chavePlanoAnual);
		if (plano) diaLido = diaFoiLido(chaveDeLeitura(ano, plano.date, chavePlanoAnual));
	}
	$effect(() => {
		relerPessoal();
		const ouvir = () => relerPessoal();
		// Voltar ao app depois da meia-noite relê com a data nova: o
		// cartão do plano vira sem precisar fechar e abrir de novo.
		const aoVoltar = () => {
			if (!document.hidden) relerPessoal();
		};
		window.addEventListener('tabernaculo:estado-pessoal', ouvir);
		document.addEventListener('visibilitychange', aoVoltar);
		window.addEventListener('focus', ouvir);
		return () => {
			window.removeEventListener('tabernaculo:estado-pessoal', ouvir);
			document.removeEventListener('visibilitychange', aoVoltar);
			window.removeEventListener('focus', ouvir);
		};
	});

	// Só planos começados, o fixo primeiro (planosParaExibir do
	// Flutter), com o dia preso à data de hoje como o anual: o dia
	// concluído mostra "Dia lido" no mesmo cartão e o próximo só
	// entra à meia-noite, se o anterior foi completado. Plano todo
	// lido só fica com o fixado de hoje; sem ele, já virou o dia.
	const planosEmAndamento = $derived.by(() => {
		if (!copiaPlanos) return [];
		const resultado: {
			plano: PlanoDoUsuario;
			dias: DiaMontado[];
			proximo: DiaMontado;
			lidos: number;
			lido: boolean;
		}[] = [];
		for (const item of [planoDeJesus, ...copiaPlanos.planos]) {
			const dias = diasMontadosDoPlano(item, indiceDeDevocionais);
			if (!dias.length) continue;
			const marcados = new Set(copiaPlanos.planos_lidos[item.id] ?? []);
			const quantos = dias.filter((dia) => marcados.has(dia.numero)).length;
			const fixado = diasFixados[item.id];
			const escolha = escolherDiaDoPlanoNaHoje(
				dias,
				marcados,
				fixado,
				dataDeHoje,
				concluidosEmDoPlano(item.id)
			);
			if (!escolha) continue;
			// Sem fixado de hoje, plano não começado não ganha cartão e
			// plano todo lido não volta: o último dia só fica no dia
			// em que foi preso, até a meia-noite.
			if (quantos === 0 && fixado?.data !== dataDeHoje) continue;
			if (quantos >= dias.length && fixado?.data !== dataDeHoje) continue;
			resultado.push({
				plano: item,
				dias,
				proximo: escolha.dia,
				lidos: quantos,
				lido: marcados.has(escolha.dia.numero)
			});
		}
		return resultado;
	});

	function dispensarAjuda() {
		localStorage.setItem('tabernaculo:ajuda-dispensada', '1');
		ajudaDispensada = true;
	}
	$effect(() => observarRecursosDoApp((r) => (recursos = r)));
	$effect(() => {
		instalarDispensado =
			localStorage.getItem('tabernaculo:convite-de-instalar-dispensado') === '1';
		podeInstalar = instalacaoDisponivel();
		return observarInstalacao(() => (podeInstalar = instalacaoDisponivel()));
	});
	function dispensarInstalar() {
		localStorage.setItem('tabernaculo:convite-de-instalar-dispensado', '1');
		instalarDispensado = true;
	}
	const conviteDeInstalarNaTela = $derived(ajudaDispensada && podeInstalar && !instalarDispensado);
	const mostrarLembrete = $derived(
		ajudaDispensada &&
			typeof window !== 'undefined' &&
			'Notification' in window &&
			!lembretesAtivos &&
			!lembreteDispensado &&
			temDiaLido &&
			!conviteDeInstalarNaTela &&
			!lembretesPedemInstalar()
	);
	function dispensarLembrete() {
		localStorage.setItem('tabernaculo:convite-de-lembrete-dispensado', '1');
		lembreteDispensado = true;
	}
	async function ligarLembretes() {
		if (ligandoLembretes) return;
		ligandoLembretes = true;
		try {
			if (!(await pedirPermissaoDeLembretes())) {
				mostrarErro(
					'Permissão de notificação negada. Ative em Configurações do aparelho para usar os lembretes.'
				);
				return;
			}
			const cadastro = lerCadastroDeLembretes();
			gravarCadastroDeLembretes({ ...cadastro, ativo: true });
			lembretesAtivos = true;
			await ativarLembretes(cadastro);
			mostrarAviso('Lembretes ligados');
		} catch {
			mostrarErro(
				'Notification' in window && Notification.permission === 'denied'
					? 'Permissão de notificação negada. Ative em Configurações do aparelho para usar os lembretes.'
					: 'Não deu para ligar os lembretes neste aparelho. Confira a conexão e tente de novo.'
			);
		} finally {
			ligandoLembretes = false;
		}
	}

	$effect(() => {
		let cancelar: (() => void) | undefined;
		observarUsuario((atual) => {
			usuario = atual;
			contaConhecida = true;
			chavePlanoAnual = planoAnualDoAno(hoje.getFullYear());
			relerPessoal();
		}).then((fn) => (cancelar = fn));
		// Se a conta nunca responder, o esqueleto não pode prender a
		// página: depois de 4s ela abre como sem conta.
		const limite = setTimeout(() => (contaConhecida = true), 4000);
		return () => {
			cancelar?.();
			clearTimeout(limite);
		};
	});

	// Marcar como lido: com conta alterna o dia e avisa com Desfazer;
	// sem conta, convida a entrar e conclui a marca depois do login,
	// salvo se a sincronização já trouxe o dia como lido
	// (cartao_leitura_progresso.dart).
	function marcarDia() {
		if (!plano) return;
		const chaveDoDiaLido = chaveDeLeitura(ano, plano.date, chavePlanoAnual);
		if (!usuario) {
			mostrarAviso('Entre para marcar a leitura', {
				rotuloDeAcao: 'Entrar',
				aoAgir: () =>
					abrirFolhaDeEntrar(() => {
						if (diaFoiLido(chaveDoDiaLido)) {
							relerPessoal();
							return;
						}
						diaLido = alternarDiaLido(chaveDoDiaLido);
						lidos = diasLidosNoAno(ano, chavePlanoAnual);
						temDiaLido = true;
						avisarDiaMarcado(diaLido);
					}),
				duracao: duracaoDeAvisoAutomatico
			});
			return;
		}
		diaLido = alternarDiaLido(chaveDoDiaLido);
		lidos = diasLidosNoAno(ano, chavePlanoAnual);
		temDiaLido = diasLidos().length > 0;
		avisarDiaMarcado(diaLido);
	}
	function avisarDiaMarcado(marcado: boolean) {
		if (!plano) return;
		const chaveDoDiaLido = chaveDeLeitura(ano, plano.date, chavePlanoAnual);
		mostrarAviso(marcado ? 'Dia marcado como lido' : 'Dia desmarcado', {
			rotuloDeAcao: 'Desfazer',
			aoAgir: () => {
				diaLido = alternarDiaLido(chaveDoDiaLido);
				lidos = diasLidosNoAno(ano, chavePlanoAnual);
				temDiaLido = diasLidos().length > 0;
			},
			duracao: duracaoDeAvisoAutomatico
		});
	}

	// Marcar o dia do plano no cartão, com Desfazer
	// (alternarDiaDoPlanoComDesfazer do Flutter).
	function alternarDiaDoPlano(item: PlanoDoUsuario, numero: number) {
		const copia = copiaPlanosLocal();
		const marcado = alternarDiaDoPlanoNaCopia(copia, item, numero);
		salvarPlanos(copia);
		gravarDiaDoPlanoSeCompartilhado(item, numero, marcado).catch(() => {});
		copiaPlanos = copia;
		mostrarAviso(
			marcado
				? planoEstaConcluido(item, copia.planos_lidos[item.id])
					? `Você concluiu o plano ${item.titulo}`
					: `Dia ${numero} de ${item.titulo} marcado como lido`
				: `Dia ${numero} de ${item.titulo} desmarcado`,
			{
				rotuloDeAcao: 'Desfazer',
				aoAgir: () => {
					const atual = copiaPlanosLocal();
					const desfeito = alternarDiaDoPlanoNaCopia(atual, item, numero);
					salvarPlanos(atual);
					gravarDiaDoPlanoSeCompartilhado(item, numero, desfeito).catch(() => {});
					copiaPlanos = atual;
				},
				duracao: duracaoDeAvisoAutomatico
			}
		);
	}

	// textoCorrido do Flutter: o texto inteiro numa linha só; o corte em
	// cinco linhas e o desvanecimento são do desenho, não do texto.
	function textoCorrido(texto: string): string {
		return texto.replace(/\s+/g, ' ').trim();
	}

	// Botões da leitura do dia (faixa.dart): faixa por capítulo dividida,
	// um botão por capítulo; faixa por versículo fica um botão só, com
	// o recorte e o contexto do dia para o auto-marcar.
	const itensDeHoje = $derived.by<ItemDoDia[]>(() => {
		if (!plano) return [];
		const itens: ItemDoDia[] = [];
		for (const faixa of plano.ranges) {
			if (faixa.fromVerse != null && faixa.toVerse != null) {
				itens.push({
					tipo: 'capitulo',
					livro: faixa.book,
					capitulo: faixa.fromChapter,
					deVersiculo: faixa.fromVerse,
					ateVersiculo: faixa.toVerse
				});
				continue;
			}
			for (let capitulo = faixa.fromChapter; capitulo <= faixa.toChapter; capitulo++) {
				itens.push({ tipo: 'capitulo', livro: faixa.book, capitulo });
			}
		}
		return itens;
	});
	const parametrosDeHoje = $derived(
		plano ? parametrosDoDiaDoCronograma(chaveDeLeitura(ano, plano.date, chavePlanoAnual), itensDeHoje) : ''
	);

	const primeiroNome = $derived(usuario?.nome?.trim().split(/\s+/)[0] ?? null);
</script>

<svelte:head>
	<title>Hoje | Tabernáculo</title>
	<meta property="og:title" content="Hoje | Tabernáculo" />
</svelte:head>

{#snippet epigrafe(pares: ParDaEpigrafe[])}
	{#each pares as par}
		<p class="epigrafe">
			{#if par.versiculo}<span class="epigrafe-texto">"{par.versiculo}"</span> {/if}{#if par.referencia}
				{#if par.href}<a
						class="epigrafe-referencia"
						href={par.href}
						aria-label="Abrir {par.referencia} na Bíblia">{par.referencia}</a
					>{:else}<span class="epigrafe-referencia">{par.referencia}</span>{/if}
			{/if}
		</p>
	{/each}
{/snippet}

{#snippet previaErro(aoTentar: () => void)}
	<p class="carregando" role="alert">Não foi possível carregar esta leitura</p>
	<div class="ler-tudo">
		<button class="botao-quieto" type="button" onclick={aoTentar}>Tentar de novo</button>
	</div>
{/snippet}

<div class="pagina">
{#if !contaConhecida}
	<!-- Esqueleto enquanto a conta carrega: cabeçalho e cartões no
	     formato da Hoje, sem o layout de sem conta piscando antes. -->
	<div class="cabecalho" aria-hidden="true">
		<span class="avatar-esqueleto"></span>
		<div class="saudacao"><Esqueleto linhas={2} alturaDaLinha={18} espaco={8} /></div>
	</div>
	<section class="cartao"><Esqueleto linhas={4} /></section>
	<section class="cartao"><Esqueleto linhas={4} /></section>
	<section class="cartao"><Esqueleto linhas={3} /></section>
{:else}
	<!-- Cabeçalho da Hoje do Flutter: foto e nome de quem entrou, saudação,
	     data longa, Entrar para quem não entrou e ajustes no fim. Entrar
	     abre a folha de login, não navega para o Perfil. -->
	<div class="cabecalho">
		{#if usuario}
			<a class="avatar" href="{base}/perfil" aria-label="Abrir perfil">
				{#if usuario.foto}
					<img src={usuario.foto} alt="" />
				{:else}
					<span>{(primeiroNome ?? '?').slice(0, 1).toUpperCase()}</span>
				{/if}
			</a>
		{/if}
		<Parallax classe="saudacao">
			<h1>{primeiroNome ? `${saudacao}, ${primeiroNome}` : saudacao}</h1>
			<p class="data">{dataLonga}</p>
		</Parallax>
		{#if !usuario}
			<button class="botao entrar" type="button" onclick={() => abrirFolhaDeEntrar()}>
				<Icone nome="rightToBracket" tamanho={16} />
				Entrar
			</button>
		{/if}
		<Ajustes />
	</div>

	{#if !ajudaDispensada}
		<section class="cartao previa" aria-labelledby="como-usar">
			<div class="cartao-cabecalho">
				<h2 id="como-usar">Como usar</h2>
				<span class="acessorio"><Icone nome="bookOpenReader" tamanho={20} /></span>
			</div>
			<p>Aqui você lê a Bíblia, em tradução própria da King James 1611, e os devocionais e livros de Charles Spurgeon. Há uma leitura para cada dia do ano, e tudo é gratuito.</p>
			<p>Na Bíblia, deslize o dedo para virar o capítulo; com mouse e teclado, use as setas.</p>
			<p>O Devocional tem Manhã, Noite e Promessas de Deus. Até as 18h ele abre na Manhã, e depois na Noite.</p>
			{#if !usuario}
				<p><a class="botao" href="{base}/ler/joao/1?versiculos=1-18">Começar por João 1</a></p>
			{/if}
			<div class="ler-tudo">
				<a class="botao-quieto" href="{base}/sobre">Ver tudo</a>
				<button class="botao-quieto" type="button" onclick={dispensarAjuda}>Entendi</button>
			</div>
		</section>
	{:else}
		{#if conviteDeInstalarNaTela}
			<section class="cartao instalar" aria-labelledby="instalar">
				<div class="cartao-cabecalho">
					<h2 id="instalar">Instalar como app</h2>
					<span class="acessorio"><Icone nome="mobileScreen" tamanho={20} /></span>
				</div>
				<p class="instalar-texto">O Tabernáculo ganha ícone como os outros apps e abre em janela própria, sem passar por loja. Se preferir depois, a opção fica em Sobre.</p>
				<div class="instalar-acoes">
					<button class="botao-quieto" type="button" title="Esconde este convite; a opção continua em Sobre" onclick={dispensarInstalar}>Agora não</button>
					<button class="botao" type="button" title="Instala o Tabernáculo como app" onclick={instalarComoApp}>Instalar</button>
				</div>
			</section>
		{/if}

		{#if mostrarLembrete}
			<section class="cartao instalar" aria-labelledby="lembrete">
				<div class="cartao-cabecalho">
					<h2 id="lembrete">Lembrete diário</h2>
					<span class="acessorio"><Icone nome="bell" tamanho={20} /></span>
				</div>
				<p class="instalar-texto">Receba um aviso no horário da leitura do dia e de cada devocional. Para mudar os horários ou desligar, toque em Ajustes e ajuda.</p>
				<div class="instalar-acoes">
					<button class="botao-quieto" type="button" title="Esconde este convite; os lembretes continuam em Ajustes e ajuda" onclick={dispensarLembrete}>Agora não</button>
					<button class="botao" type="button" title="Pede a permissão de notificação e liga os avisos" disabled={ligandoLembretes} onclick={ligarLembretes}>Ligar lembretes</button>
				</div>
			</section>
		{/if}
	{/if}

	{#if plano && recursos.cronogramaAtivo !== false}
		<!-- TabernaculoCartaoLeituraProgresso: filete, título, rótulo do dia,
		     um botão secundário por capítulo (faixa por versículo inteira)
		     e o progresso do ano. -->
		<Celebracao disparo={usuario && diaLido ? lidos : null}>
		<section class={["cartao", "leitura-hoje", { "sem-conta": !usuario }]} aria-labelledby="leitura">
			<div class="leitura-visivel">
				<hr class="filete-metal" />
				<h2 id="leitura">Leitura de hoje</h2>
				<p class="rotulo-leitura">{plano.label}</p>
				<div class="faixas">
					{#each itensDeHoje as item}
						{#if item.tipo === 'capitulo'}
							<a class="botao faixa" href={hrefDaFaixa(item, parametrosDeHoje)}>
								<Icone nome="bookBible" tamanho={17} />
								{rotuloDoTrecho(item)}
							</a>
						{/if}
					{/each}
				</div>
				<div class="marcar">
					<button
						class="botao-quieto"
						type="button"
						aria-pressed={usuario ? diaLido : undefined}
						title={usuario
							? diaLido
								? `Desmarcar ${plano.label}`
								: `Marcar ${plano.label} como lido`
							: 'Entre para marcar a leitura'}
						onclick={marcarDia}
					>
						<MarcaDeLido lido={!!usuario && diaLido} />
						{usuario && diaLido ? 'Dia lido' : 'Marcar como lido'}
					</button>
				</div>
			</div>
			<!-- Sem conta o progresso não aparece, mas guarda a altura: o
			     cartão fica do tamanho do de quem tem conta. -->
			<div class="progresso" aria-hidden={!usuario} inert={!usuario}>
				<hr class="filete-metal" />
				<div class="progresso-linha">
					<p class="progresso-rotulo">Progresso do ano</p>
					<p class="progresso-conta"><strong><NumeroQueConta valor={lidos} /></strong> <span>de {totalDias} dias</span></p>
				</div>
				<ProgressoFino fracao={totalDias ? lidos / totalDias : 0} rotulo="Progresso do ano" altura={8} />
			</div>
		</section>
		</Celebracao>
	{/if}

	{#if usuario && recursos.planoPersonalizadoAtivo !== false && planosEmAndamento.length}
		<!-- Planos em andamento: um cartão inteiro, ou lista horizontal de
		     cartões de 320 com a barra visível. -->
		{#snippet cartaoDoPlano(entrada: (typeof planosEmAndamento)[number])}
			{let parametros = $derived(parametrosDoDiaDoPlano(entrada.plano.id, entrada.proximo.numero, entrada.proximo.itens))}
			<Celebracao disparo={entrada.lidos}>
			<section class="cartao leitura-hoje cartao-plano" aria-label={entrada.plano.titulo}>
				<hr class="filete-metal" />
				<h2>{entrada.plano.titulo}</h2>
				<p class="rotulo-leitura">{entrada.proximo.rotulo}</p>
				<div class="faixas">
					{#each entrada.proximo.itens as item}
						{#if item.tipo === 'capitulo'}
							<a class="botao faixa" href={hrefDaFaixa(item, parametros)}>
								<Icone nome="bookBible" tamanho={17} />
								{rotuloDoTrecho(item)}
							</a>
						{:else if item.tipo === 'biblioteca'}
							<a class="botao faixa" href="{base}/biblioteca/{item.livro}/{item.capitulo}">
								<Icone nome="bookOpen" tamanho={17} />
								{obraPorSlug(item.livro)?.titulo ?? item.livro} {item.capitulo}
							</a>
						{:else}
							<a class="botao faixa" href={hrefDoDevocional(item)}>
								<Icone
									nome={item.devocional === 'manha' || item.devocional === 'interpreteManha'
										? 'sun'
										: item.devocional === 'promessas'
											? 'dove'
											: item.devocional === 'noite' || item.devocional === 'interpreteNoite'
												? 'moon'
												: 'bookOpen'}
									tamanho={17}
								/>
								{rotuloDoDevocional(item)}
							</a>
						{/if}
					{/each}
				</div>
				<div class="marcar">
					<button
						class="botao-quieto"
						type="button"
						aria-pressed={entrada.lido}
						title={entrada.lido
							? `Desmarcar ${entrada.proximo.rotulo}`
							: `Marcar ${entrada.proximo.rotulo} como lido`}
						onclick={() => alternarDiaDoPlano(entrada.plano, entrada.proximo.numero)}
					>
						<MarcaDeLido lido={entrada.lido} />
						{entrada.lido ? 'Dia lido' : 'Marcar como lido'}
					</button>
				</div>
				<div class="progresso">
					<hr class="filete-metal" />
					<div class="progresso-linha">
						<p class="progresso-rotulo">Progresso do plano</p>
						<p class="progresso-conta"><strong><NumeroQueConta valor={entrada.lidos} /></strong> <span>de {entrada.dias.length} dias</span></p>
					</div>
					<ProgressoFino fracao={entrada.dias.length ? entrada.lidos / entrada.dias.length : 0} rotulo="Progresso do plano" altura={8} />
				</div>
			</section>
			</Celebracao>
		{/snippet}
		{#if planosEmAndamento.length === 1}
			{@render cartaoDoPlano(planosEmAndamento[0])}
		{:else}
			<div class="fila-horizontal">
				{#each planosEmAndamento as entrada (entrada.plano.id)}
					<div class="fila-item fila-plano">{@render cartaoDoPlano(entrada)}</div>
				{/each}
			</div>
		{/if}
	{/if}

	<!-- TabernaculoPreviaDaLeitura em destaque: a leitura da hora, ou a
	     outra ativa quando ela está desligada, ganha o filete. Espera e
	     erro são dela, sem derrubar as outras prévias. -->
	{#if periodoDestaque}
		<section class="cartao previa" aria-labelledby="devocional">
			<div class="cartao-cabecalho">
				<h2 id="devocional">Devocional {periodoDestaque === 'manha' ? 'da manhã' : 'da noite'}</h2>
				<span class="acessorio"><Icone nome={periodoDestaque === 'manha' ? 'solidSun' : 'solidMoon'} tamanho={20} /></span>
			</div>
			<hr class="filete-metal" />
			{#if leituraDestaque}
				{@render epigrafe(paresDestaque)}
				<p class="trecho" in:troca>{textoCorrido(leituraDestaque.devocional)}</p>
				<div class="ler-tudo">
					<a class="botao-quieto" href="{base}/devocional?leitura={periodoDestaque}&livro=manha-e-noite">
						<Icone nome="arrowRight" tamanho={16} />
						Ler tudo
					</a>
				</div>
			{:else if erroManhaNoite}
				{@render previaErro(() => tentativaManhaNoite++)}
			{:else}
				<p class="carregando" aria-live="polite">Carregando...</p>
			{/if}
		</section>
	{/if}

	{#if leituraAtiva(periodoDaHora) && recursos.interpreteAtivo !== false}
		<section class="cartao previa" aria-labelledby="interprete">
			<div class="cartao-cabecalho">
				<h2 id="interprete">O Intérprete {periodoDaHora === 'manha' ? 'da manhã' : 'da noite'}</h2>
				<span class="acessorio"><Icone nome={periodoDaHora === 'manha' ? 'solidSun' : 'solidMoon'} tamanho={20} /></span>
			</div>
			{#if interprete}
				<p class="titulo-leitura" in:troca>{interprete[periodoDaHora].titulo}</p>
				<p class="referencia-interprete">
					{#each trechosDaReferencia(interprete[periodoDaHora].referencia) as passagem, indice}
						{#if indice > 0}<br />{/if}<a
							class="epigrafe-referencia"
							href={linkDaReferencia(passagem)}
							aria-label="Abrir {referenciaPorExtenso(passagem)} na Bíblia"
							>{referenciaPorExtenso(passagem)}</a
						>
					{/each}
				</p>
				<div class="ler-tudo">
					<a class="botao-quieto" href="{base}/devocional?leitura={periodoDaHora}&livro=interprete">
						<Icone nome="arrowRight" tamanho={16} />
						Ler tudo
					</a>
				</div>
			{:else if erroInterprete}
				{@render previaErro(() => tentativaInterprete++)}
			{:else}
				<Esqueleto linhas={3} />
			{/if}
		</section>
	{/if}

	{#if recursos.promessasAtivo !== false}
		<section class="cartao previa" aria-labelledby="promessa">
			<div class="cartao-cabecalho">
				<h2 id="promessa">Promessas de Deus</h2>
				<span class="acessorio"><Icone nome="dove" tamanho={20} /></span>
			</div>
			{#if promessa}
				<p class="titulo-leitura" in:troca>{promessa.titulo}</p>
				{@render epigrafe(paresPromessa)}
				<p class="trecho" in:troca>{textoCorrido(promessa.devocional)}</p>
				<div class="ler-tudo">
					<a class="botao-quieto" href="{base}/devocional?leitura=promessas">
						<Icone nome="arrowRight" tamanho={16} />
						Ler tudo
					</a>
				</div>
			{:else if erroPromessa}
				{@render previaErro(() => tentativaPromessa++)}
			{:else}
				<p class="carregando" aria-live="polite">Carregando...</p>
			{/if}
		</section>
	{/if}

	{#if usuario && recursos.bibliotecaAtiva !== false && livrosEmLeitura.length}
		<!-- Seus livros: um cartão inteiro, ou título e lista horizontal
		     de cartões de 290. Abre na posição salva. -->
		{#snippet cartaoDoLivro(livro: LivroEmLeitura, compacto: boolean)}
			<a class="cartao cartao-livro" href="{base}/biblioteca/{livro.slug}/{livro.capitulo}">
				{#if livro.capa}
					<Capa classe="capa-livro" src="{base}{livro.capa}" slug={livro.slug} raio={6} />
				{/if}
				<span class="livro-textos">
					<span class={['livro-titulo', { compacto }]}>{livro.titulo}</span>
					{#if !compacto && livro.subtitulo}
						<span class="livro-subtitulo">{livro.subtitulo}</span>
					{/if}
					{#if livro.lidos > 0}
						<ProgressoFino fracao={livro.capitulos ? livro.lidos / livro.capitulos : 0} rotulo="Progresso de {livro.titulo}" />
						<span class="livro-progresso"><NumeroQueConta valor={livro.lidos} formato={(n) => `${n} de ${livro.capitulos} capítulos lidos`} /></span>
					{:else}
						<span class="livro-progresso">Leitura começada</span>
					{/if}
				</span>
			</a>
		{/snippet}
		{#if livrosEmLeitura.length === 1}
			{@render cartaoDoLivro(livrosEmLeitura[0], false)}
		{:else}
			<h2 class="seus-livros-titulo">Seus livros</h2>
			<div class="fila-horizontal">
				{#each livrosEmLeitura as livro (livro.slug)}
					<div class="fila-item fila-livro">{@render cartaoDoLivro(livro, true)}</div>
				{/each}
			</div>
		{/if}
	{/if}
{/if}
</div>

<style>
	/* Respiros da Hoje: cabeçalho, 20, cartões separados por 16. */
	/* Sem gap extra: o respiro de 14 é só depois do avatar, como no
	   Flutter; Entrar e ajustes encostam no fim. */
	.cabecalho {
		display: flex;
		align-items: center;
		margin-bottom: 20px;
	}
	:global(.saudacao) {
		flex: 1;
		min-width: 0;
	}
	h1 {
		font-size: 22px;
		font-weight: 600;
	}
	.data {
		margin: 4px 0 0;
		color: var(--texto-suave);
		font-size: 13px;
		line-height: 1.45;
	}
	.avatar {
		flex: none;
		margin-right: 14px;
		width: 60px;
		height: 60px;
		border-radius: 50%;
		overflow: hidden;
		display: grid;
		place-items: center;
		background: var(--superficie-alta);
		color: var(--metal);
		font-family: 'Cinzel', serif;
		font-size: 22px;
		font-weight: 600;
		text-decoration: none;
	}
	.avatar-esqueleto {
		flex: none;
		margin-right: 14px;
		width: 60px;
		height: 60px;
		border-radius: 50%;
		background: var(--superficie-alta);
	}
	.avatar img {
		width: 100%;
		height: 100%;
		object-fit: cover;
	}
	.entrar {
		flex: none;
	}
	section {
		margin-top: 16px;
	}
	.cabecalho + section,
	.instalar + section {
		margin-top: 0;
	}
	.acessorio {
		flex: none;
		display: grid;
		place-items: center;
		color: var(--metal);
	}

	/* TabernaculoCartaoDeInstalar e o do lembrete, na mesma vaga. */
	.instalar {
		margin-bottom: 16px;
	}
	.instalar-texto {
		margin: 0;
		font-size: 15px;
		line-height: 1.6;
	}
	.instalar-acoes {
		display: flex;
		flex-wrap: wrap;
		justify-content: flex-end;
		align-items: center;
		gap: 8px;
		margin-top: 8px;
	}
	.instalar-acoes .botao:disabled {
		opacity: 0.38;
		cursor: default;
	}

	/* Cartão da leitura de hoje e o do plano: padding de 20. */
	.leitura-hoje {
		position: relative;
		padding: 20px;
	}
	.marcar {
		display: flex;
		flex-wrap: wrap;
		align-items: center;
		gap: 4px 8px;
		margin-top: 10px;
	}
	.marcar .botao-quieto {
		margin-left: -12px;
	}
	/* Sem conta: o progresso invisível, no fluxo, guarda a altura do
	   cartão de quem tem conta. Nada de absoluto aqui: a altura do
	   cartão era só a do progresso, e os botões da leitura vazavam
	   por cima dos cartões de baixo. */
	.leitura-hoje.sem-conta .progresso {
		visibility: hidden;
	}
	.leitura-hoje .filete-metal {
		margin: 0 0 12px;
	}
	.leitura-hoje h2 {
		font-size: 18px;
	}
	.rotulo-leitura {
		margin: 8px 0 0;
		font-size: 17px;
		line-height: 1.6;
	}
	.faixas {
		display: flex;
		flex-wrap: wrap;
		gap: 8px;
		margin-top: 12px;
	}
	.progresso .filete-metal {
		margin: 0 0 14px;
	}
	.progresso-linha {
		display: flex;
		flex-wrap: wrap;
		justify-content: space-between;
		align-items: center;
		gap: 4px 8px;
	}
	.progresso-rotulo {
		margin: 0;
		font-size: 12px;
		line-height: 1.4;
		color: var(--texto-suave);
	}
	.progresso-conta {
		margin: 0;
		display: flex;
		align-items: baseline;
		gap: 6px;
	}
	.progresso-conta strong {
		font-size: 16px;
		font-weight: 600;
		color: var(--metal);
	}
	.progresso-conta span {
		font-size: 13px;
		color: var(--texto-suave);
	}
	/* TabernaculoProgressoFino: trilho alto, fio do metal, raio de 3. */

	/* Listas horizontais de planos e livros: cartões lado a lado com a
	   barra visível, respiro de 8, altura acompanhando o maior. */
	.fila-horizontal {
		display: flex;
		gap: 8px;
		margin-top: 16px;
		padding-bottom: 12px;
		overflow-x: auto;
		scrollbar-width: thin;
	}
	.fila-item {
		flex: none;
		display: flex;
	}
	.fila-item > :global(*) {
		flex: 1;
		margin-top: 0;
	}
	.fila-plano {
		width: 320px;
		max-width: calc(100vw - 48px);
	}
	.fila-livro {
		width: 290px;
		max-width: calc(100vw - 48px);
	}

	/* TabernaculoCartaoDaObra: capa à esquerda, título, subtítulo e o
	   progresso; compacto corta o título em duas linhas, sem subtítulo. */
	.cartao-livro {
		display: flex;
		margin-top: 16px;
		align-items: center;
		gap: 14px;
		padding: 16px;
		color: inherit;
		text-decoration: none;
	}
	:global(.capa-livro) {
		flex: none;
		height: 104px;
		aspect-ratio: 3 / 4;
		object-fit: cover;
		border-radius: 3px;
	}
	.livro-textos {
		flex: 1;
		min-width: 0;
		display: grid;
		gap: 4px;
	}
	.livro-titulo {
		font-family: 'Cinzel', serif;
		font-size: 18px;
		font-weight: 600;
		line-height: 1.25;
		color: var(--metal);
	}
	.livro-titulo.compacto {
		display: -webkit-box;
		-webkit-box-orient: vertical;
		-webkit-line-clamp: 2;
		line-clamp: 2;
		overflow: hidden;
	}
	.livro-subtitulo {
		font-size: 13px;
		line-height: 1.45;
		color: var(--texto-suave);
	}
	.livro-progresso {
		font-size: 12px;
		line-height: 1.4;
		color: var(--texto-suave);
	}
	.seus-livros-titulo {
		margin: 16px 0 0;
		font-size: 16px;
	}
	.seus-livros-titulo + .fila-horizontal {
		margin-top: 8px;
	}

	/* Prévias: título da leitura, epígrafe corrida e trecho de cinco linhas
	   que desvanece na última, como TabernaculoComFadeAoFim. */
	.previa .filete-metal {
		margin: 0 0 12px;
	}
	.titulo-leitura {
		margin: 0 0 8px;
		font-size: 16px;
		font-weight: 600;
		line-height: 1.45;
		color: var(--metal);
	}
	.epigrafe {
		margin: 8px 0;
	}
	.titulo-leitura + .epigrafe {
		margin-top: 0;
	}
	.epigrafe-texto {
		font-size: calc(15px * var(--escala-leitura, 1));
		font-style: italic;
		line-height: 1.6;
		color: var(--metal-claro);
	}
	/* Sublinhada sempre, sem letter-spacing, como no Flutter. */
	.epigrafe-referencia {
		margin-left: 0.35em;
		font-size: 14px;
		font-weight: 600;
		line-height: 1.6;
		text-transform: uppercase;
		color: var(--metal-claro);
		text-decoration: underline;
	}
	.trecho {
		margin: 0;
		font-size: calc(15px * var(--escala-leitura, 1));
		line-height: 1.6;
		display: -webkit-box;
		-webkit-box-orient: vertical;
		-webkit-line-clamp: 5;
		line-clamp: 5;
		overflow: hidden;
		-webkit-mask-image: linear-gradient(to bottom, black 82%, rgb(0 0 0 / 0.55) 95%, transparent 100%);
		mask-image: linear-gradient(to bottom, black 82%, rgb(0 0 0 / 0.55) 95%, transparent 100%);
	}
	.referencia-interprete {
		margin: 0;
		font-size: 15px;
		line-height: 1.6;
		color: var(--texto-suave);
	}
	.ler-tudo {
		display: flex;
		justify-content: flex-end;
		margin-top: 10px;
	}
	.carregando {
		margin: 0;
		font-size: 15px;
	}
	@media (prefers-reduced-motion: reduce) {
	}
</style>
