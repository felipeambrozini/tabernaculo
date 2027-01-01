<script lang="ts">
	import { base } from '#lib/base.ts';
	import { livroFechando } from '#lib/sons.ts';
	import { centrarTituloNaBarra, encolherParaCaber } from '#lib/encolher-texto.ts';
	import { buscarJson, canon, normalizar, planoDoDia, type ChavePlanoAnual, type LivroCanon } from '#lib/dados.ts';
	import {
		alternarMarcacao,
		copiaPlanosLocal,
		definirDiaLido,
		diaFoiLido,
		marcacoes,
		registrarCapituloDoDia,
		registrarUltimaLeitura,
		salvarPlanos
	} from '#lib/estado.ts';
	import {
		alternarDiaDoPlanoNaCopia,
		planoDeJesus,
		planoEstaConcluido,
		sincronizarConclusao
	} from '#lib/planos.ts';
	import { gravarDiaDoPlanoSeCompartilhado, observarUsuario } from '#lib/conta.ts';
	import IntroducaoDeLivro from '#lib/IntroducaoDeLivro.svelte';
	import BaixarAudioDoLivro from '#lib/BaixarAudioDoLivro.svelte';
	import { faixaDoEndereco } from '#lib/faixa.ts';
	import { nomeNaReferencia } from '#lib/referencias.ts';
	import { compartilharCartao } from '#lib/cartao-imagem.ts';
	import { fecharDepois, mostrarAviso, mostrarErro, duracaoDeAvisoAutomatico } from '#lib/aviso.ts';
	import { abrirFolhaDeEntrar } from '#lib/entrar.ts';
	import AvisoComDesfazer from '../../../plano/AvisoComDesfazer.svelte';
	import Icone from '#lib/Icone.svelte';
	import Player from '#lib/Player.svelte';
	import { alternarTrecho, disponibilidadeDoAudio, encerrarVoz, estadoDaVoz, observarVoz, type EstadoDaVoz } from '#lib/voz.ts';
	import Ajustes from '#lib/Ajustes.svelte';
	import IndicadorDeVoz from '#lib/IndicadorDeVoz.svelte';
	import Esqueleto from '#lib/Esqueleto.svelte';
	import AcoesDeLeitura from '#lib/AcoesDeLeitura.svelte';
	import { altura, pulsoDaReferencia, troca } from '#lib/movimento.ts';
	import { observarRecursosDoApp } from '#lib/recursos.ts';
	import { lerPreferencias } from '#lib/preferencias.ts';
	import { goto } from '$app/navigation';
	import type { PageData } from './$types';

	let { data }: { data: PageData } = $props();
	let comentarios = $state<Record<string, string>>({});
	let comentariosCarregando = $state(true);
	let versiculoSelecionado = $state<number | null>(null);
	let selecionados = $state<Set<number>>(new Set());
	let folhaAberta = $state(false);
	let relogioLongo: ReturnType<typeof setTimeout> | undefined;
	// O clique que o navegador dispara ao soltar depois do toque longo
	// não pode desfazer a seleção que o toque longo acabou de abrir.
	let ignorarCliqueAte = 0;
	let toqueLongoX = 0;
	let toqueLongoY = 0;
	let nota = $state('');
	let marcados = $state<Set<number>>(new Set());
	let notas = $state<Record<number, string>>({});
	let logado = $state(false);
	let comentarioAtivo = $state(true);
	let comentarioNoTexto = $state(false);
	$effect(() => {
		comentarioNoTexto = lerPreferencias().comentarioNoTexto;
		const ouvir = (e: Event) => (comentarioNoTexto = (e as CustomEvent).detail.comentarioNoTexto);
		window.addEventListener('tabernaculo:preferencias', ouvir);
		const parar = observarRecursosDoApp((r) => (comentarioAtivo = r.comentarioNoCapituloAtivo));
		return () => { window.removeEventListener('tabernaculo:preferencias', ouvir); parar(); };
	});
	// Mini player do versículo: tempos [inicio, fim] de cada versículo no
	// áudio do capítulo, carregados por livro.
	let tempos = $state<[number, number][]>([]);
	// Sem rede e sem o áudio do capítulo baixado, o botão do versículo
	// não aparece: não promete o que não pode tocar.
	let audioDoCapitulo = $state(true);
	$effect(() => {
		const caminho = `biblia/${data.livro.slug}/${data.capitulo}.mp3`;
		const checar = () =>
			void disponibilidadeDoAudio(caminho).then((r) => (audioDoCapitulo = r === 'existe'));
		checar();
		window.addEventListener('online', checar);
		window.addEventListener('offline', checar);
		return () => {
			window.removeEventListener('online', checar);
			window.removeEventListener('offline', checar);
		};
	});
	let estadoVoz = $state<EstadoDaVoz | null>(null);
	$effect(() => observarVoz((e) => (estadoVoz = e)));
	$effect(() => {
		const slug = data.livro.slug;
		const capitulo = data.capitulo;
		tempos = [];
		buscarJson<Record<string, [number, number][]>>(`/dados/tempos/${slug}.json`)
			.then((doLivro) => {
				if (data.livro.slug === slug && data.capitulo === capitulo)
					tempos = doLivro[String(capitulo)] ?? [];
			})
			.catch(() => {});
	});
	function ouvirVersiculo(numero: string, evento: Event) {
		evento.stopPropagation();
		const trecho = tempos[Number(numero) - 1];
		if (!trecho) return;
		void alternarTrecho(
			`biblia/${data.livro.slug}/${data.capitulo}.mp3`,
			`${data.livro.nome} ${data.capitulo}:${numero}`,
			trecho[0],
			trecho[1]
		);
	}
	// Acompanhamento do áudio do capítulo inteiro: a tela desce na
	// proporção do tempo decorrido sobre a duração total, mapeada na
	// faixa dos versículos. Não é o trecho do versículo (trecho fica de
	// fora). Rolar na mão pausa o acompanhamento até o próximo play ou
	// até trocar de capítulo, para a tela nunca brigar com o usuário.
	let acompanhamentoPausado = false;
	let estavaTocandoCapitulo = false;
	let capituloAcompanhado = '';
	let quadroDeRolagem = 0;
	let rolagemProgramada: number | null = null;
	function pararQuadroDeRolagem() {
		if (quadroDeRolagem) cancelAnimationFrame(quadroDeRolagem);
		quadroDeRolagem = 0;
	}
	function pausarAcompanhamento(evento?: Event) {
		// Rolar dentro de folha ou diálogo não é rolar o capítulo.
		const alvo = evento?.target as Element | null;
		if (folhaAberta || alvo?.closest?.('dialog')) return;
		acompanhamentoPausado = true;
		pararQuadroDeRolagem();
	}
	$effect(() => {
		// Toque no play gera touchmove miúdo: só pausa se a tela andou.
		let toqueY = 0;
		const manual = (evento: Event) => {
			if (evento.type === 'touchmove' && Math.abs(window.scrollY - toqueY) < 8) return;
			pausarAcompanhamento(evento);
		};
		const comecouToque = () => (toqueY = window.scrollY);
		const tecla = (evento: KeyboardEvent) => {
			if (['ArrowDown', 'ArrowUp', 'PageDown', 'PageUp', 'Home', 'End'].includes(evento.key))
				pausarAcompanhamento(evento);
		};
		window.addEventListener('wheel', manual, { passive: true });
		window.addEventListener('touchstart', comecouToque, { passive: true });
		window.addEventListener('touchmove', manual, { passive: true });
		window.addEventListener('keydown', tecla);
		return () => {
			window.removeEventListener('wheel', manual);
			window.removeEventListener('touchstart', comecouToque);
			window.removeEventListener('touchmove', manual);
			window.removeEventListener('keydown', tecla);
			pararQuadroDeRolagem();
		};
	});
	$effect(() => {
		const chaveDoCapitulo = `${data.livro.slug}/${data.capitulo}`;
		if (chaveDoCapitulo !== capituloAcompanhado) {
			capituloAcompanhado = chaveDoCapitulo;
			acompanhamentoPausado = false;
			estavaTocandoCapitulo = false;
			rolagemProgramada = null;
			pararQuadroDeRolagem();
		}
		const voz = estadoVoz;
		const tocandoCapitulo =
			!!voz &&
			!voz.trecho &&
			voz.chave === `biblia/${data.livro.slug}/${data.capitulo}.mp3` &&
			voz.tocando;
		// Próximo play religa o acompanhamento que a rolagem manual pausou.
		if (tocandoCapitulo && !estavaTocandoCapitulo) {
			acompanhamentoPausado = false;
			// Ao iniciar o áudio do capítulo, a tela desce para a posição
			// do primeiro versículo e dali acompanha (Felipe, 01/01/2027).
			// Retomar no meio não volta ao começo: o acompanhamento já
			// leva à posição do tempo decorrido.
			if (voz.posicao < 2) {
				const primeiro = document.querySelector('.versiculos .linha');
				if (primeiro) {
					const destino = Math.max(
						0,
						primeiro.getBoundingClientRect().top + window.scrollY - 72
					);
					rolagemProgramada = destino;
					window.scrollTo({
						top: destino,
						behavior: matchMedia('(prefers-reduced-motion: reduce)').matches
							? 'auto'
							: 'smooth'
					});
				}
			}
		}
		estavaTocandoCapitulo = tocandoCapitulo;
		if (!tocandoCapitulo || acompanhamentoPausado || folhaAberta) {
			pararQuadroDeRolagem();
			return;
		}
		// Laço próprio lendo a sessão a cada quadro: depender só do
		// timeupdate (4x por segundo, e nem sempre com duração finita
		// em MP3 transmitido) fazia a tela não descer em produção.
		const quadro = () => {
			const atual = estadoDaVoz();
			if (acompanhamentoPausado || folhaAberta || !atual.tocando || atual.trecho ||
				atual.chave !== `biblia/${data.livro.slug}/${data.capitulo}.mp3`) {
				quadroDeRolagem = 0;
				return;
			}
			const duracao = Number.isFinite(atual.duracao) && atual.duracao > 0
				? atual.duracao
				: (tempos[tempos.length - 1]?.[1] ?? 0);
			const versiculos = document.querySelector('.versiculos');
			if (versiculos && duracao > 0) {
				const caixa = versiculos.getBoundingClientRect();
				const inicio = Math.max(0, caixa.top + window.scrollY - 72);
				const fim = Math.max(inicio, caixa.bottom + window.scrollY - window.innerHeight + 96);
				const fracao = Math.min(1, Math.max(0, atual.posicao / duracao));
				const destino = inicio + (fim - inicio) * fracao;
				const reduz = matchMedia('(prefers-reduced-motion: reduce)').matches;
				const y = reduz ? destino : window.scrollY + (destino - window.scrollY) * 0.08;
				if (Math.abs(y - window.scrollY) > 0.5) {
					rolagemProgramada = y;
					window.scrollTo(0, y);
				}
			}
			quadroDeRolagem = requestAnimationFrame(quadro);
		};
		pararQuadroDeRolagem();
		quadroDeRolagem = requestAnimationFrame(quadro);
		return () => pararQuadroDeRolagem();
	});
	let versiculoDestaque = $state(0);
	let versiculoFinalDestaque = $state(0);
	// Contexto do dia (DiaDaLeitura): aberto pelo cronograma ou por um
	// plano, chegar ao fim de todos os capítulos marca o dia.
	let contaResolvida = $state(false);
	let avisoDoDia = $state<{ texto: string; rotulo: string; aoAgir: () => void } | null>(null);
	let relogioDoAvisoDoDia: ReturnType<typeof setTimeout> | undefined;
	function mostrarAvisoDoDia(texto: string, rotulo: string, aoAgir: () => void) {
		avisoDoDia = { texto, rotulo, aoAgir };
		clearTimeout(relogioDoAvisoDoDia);
		relogioDoAvisoDoDia = fecharDepois(() => (avisoDoDia = null));
	}
	function marcarDiaDoCronograma(chave: string) {
		if (diaFoiLido(chave)) return;
		definirDiaLido(chave, true);
		// "Leitura do dia marcada como lida. Amanhã: <rótulo>".
		let texto = 'Leitura do dia marcada como lida';
		const partes = chave.match(/^(?:([a-z_]+):)?(\d{4})-(\d{2})-(\d{2})$/);
		if (partes) {
			const amanha = new Date(Number(partes[2]), Number(partes[3]) - 1, Number(partes[4]) + 1);
			const diaSeguinte = planoDoDia(amanha, (partes[1] as ChavePlanoAnual) ?? 'tabernaculo');
			if (diaSeguinte) texto += `. Amanhã: ${diaSeguinte.label}`;
		}
		mostrarAvisoDoDia(texto, 'Desfazer', () => {
			avisoDoDia = null;
			definirDiaLido(chave, false);
		});
	}
	function marcarDiaDoPlano(planoId: string, numero: number) {
		const copia = copiaPlanosLocal();
		const plano =
			planoId === planoDeJesus.id ? planoDeJesus : copia.planos.find((p) => p.id === planoId);
		if (!plano || (copia.planos_lidos[planoId] ?? []).includes(numero)) return;
		alternarDiaDoPlanoNaCopia(copia, plano, numero);
		sincronizarConclusao(copia, plano);
		salvarPlanos(copia);
		gravarDiaDoPlanoSeCompartilhado(plano, numero, true).catch(() => {});
		mostrarAvisoDoDia(
			planoEstaConcluido(plano, copia.planos_lidos[planoId])
				? `Você concluiu o plano ${plano.titulo}`
				: `Dia ${numero} de ${plano.titulo} marcado como lido`,
			'Desfazer',
			() => {
			avisoDoDia = null;
			const atual = copiaPlanosLocal();
			alternarDiaDoPlanoNaCopia(atual, plano, numero);
			sincronizarConclusao(atual, plano);
				salvarPlanos(atual);
				gravarDiaDoPlanoSeCompartilhado(plano, numero, false).catch(() => {});
			}
		);
	}
	let tocarAoAbrir = $state(false);
	const primeiroVersiculo = $derived(Object.values(data.versiculos)[0] ?? '');

	$effect(() => {
		const slug = data.livro.slug;
		const capitulo = data.capitulo;
		// Trocar de capítulo limpa seleção, folha, nota e comentários do
		// anterior (biblia_controlador.dart); a introdução é estado local
		// do componente, remontado pela chave do livro.
		selecionados = new Set();
		versiculoSelecionado = null;
		folhaAberta = false;
		nota = '';
		comentarios = {};
		comentariosCarregando = true;
		let vivo = true;
		buscarJson<{ capitulos: Record<string, Record<string, string>> }>(
			`/dados/biblia/comentarios/${slug}.json`
		)
			.then((dados) => {
				if (vivo) comentarios = dados.capitulos[String(capitulo)] ?? {};
			})
			.catch(() => {
				if (vivo) comentarios = {};
			})
			.finally(() => {
				if (vivo) comentariosCarregando = false;
			});
		const parametros = new URLSearchParams(location.search);
		// Só grava o destaque, nunca o lê aqui: ler o estado que o próprio
		// efeito grava o dispara de novo, sem fim, e o leitor caía.
		const faixa = faixaDoEndereco(parametros);
		versiculoDestaque = faixa.de;
		versiculoFinalDestaque = faixa.ate;
		tocarAoAbrir = parametros.get('tocar') === '1';
		registrarUltimaLeitura(data.livro.slug, data.capitulo);
		atualizarMarcados();
		// No quadro seguinte, depois de a navegação devolver a rolagem ao topo.
		if (faixa.de) {
			requestAnimationFrame(() => {
				if (vivo) document.getElementById(`v${faixa.de}`)?.scrollIntoView({ block: 'center' });
			});
		}
		let cancelar: (() => void) | undefined;
		observarUsuario((u) => {
			logado = u !== null;
			contaResolvida = true;
		}).then((fn) => (cancelar = fn));
		// Vigia do fim: rolou até perto do fim do capítulo (ou ele cabe
		// na tela e ficou aberto), registra o capítulo no dia.
		const capitulosDoDia = (parametros.get('capitulos') ?? '').split(',').filter(Boolean);
		const esteCapitulo = `${data.livro.slug}.${data.capitulo}`;
		const chaveCronograma = parametros.get('diaDoCronograma');
		const planoId = parametros.get('plano');
		const diaDoPlano = Number(parametros.get('diaDoPlano'));
		let registrou = false;
		let esperaSemRolagem: ReturnType<typeof setTimeout> | undefined;
		const registrar = () => {
			if (registrou || !contaResolvida) return;
			registrou = true;
			if (!logado) {
				// Sem conta nada é guardado; o andamento fica só na memória
				// e o convite sai quando o dia inteiro termina.
				if (chaveCronograma) {
					const memoria = window as unknown as {
						__lidosSemConta?: Record<string, string[]>;
					};
					memoria.__lidosSemConta ??= {};
					const lidosSemConta = new Set(memoria.__lidosSemConta[chaveCronograma] ?? []);
					lidosSemConta.add(esteCapitulo);
					memoria.__lidosSemConta[chaveCronograma] = [...lidosSemConta];
					if (!capitulosDoDia.every((capitulo) => lidosSemConta.has(capitulo))) return;
					delete memoria.__lidosSemConta[chaveCronograma];
					mostrarAvisoDoDia('Entre para guardar a leitura do dia', 'Entrar', () => {
						avisoDoDia = null;
						abrirFolhaDeEntrar(() => {
							const completo = registrarCapituloDoDia(
									`cronograma:${chaveCronograma}`,
									esteCapitulo,
									capitulosDoDia
								);
								if (completo) marcarDiaDoCronograma(chaveCronograma);
						});
					});
				}
				return;
			}
			if (chaveCronograma) {
				if (
					registrarCapituloDoDia(`cronograma:${chaveCronograma}`, esteCapitulo, capitulosDoDia)
				) {
					marcarDiaDoCronograma(chaveCronograma);
				}
			} else if (planoId && diaDoPlano > 0) {
				if (registrarCapituloDoDia(`plano:${planoId}:${diaDoPlano}`, esteCapitulo, capitulosDoDia)) {
					marcarDiaDoPlano(planoId, diaDoPlano);
				}
			}
		};
		const aoRolar = () => {
			const fim = document.documentElement.scrollHeight - window.innerHeight;
			if (fim <= 0 || window.scrollY >= fim - 240) registrar();
		};
		if (capitulosDoDia.includes(esteCapitulo) && (chaveCronograma || planoId)) {
			window.addEventListener('scroll', aoRolar, { passive: true });
			// Capítulo que cabe na tela: 20s aberto conta como lido
			// (TabernaculoVigiaDoFim.esperaSemRolagem).
			esperaSemRolagem = setTimeout(() => {
				if (document.documentElement.scrollHeight - window.innerHeight <= 0) registrar();
			}, 20000);
		}
		return () => {
			vivo = false;
			cancelar?.();
			window.removeEventListener('scroll', aoRolar);
			clearTimeout(esperaSemRolagem);
		};
	});

	function atualizarMarcados() {
		const doCapitulo = marcacoes().filter(
			(m) => m.livro === data.livro.slug && m.capitulo === data.capitulo
		);
		marcados = new Set(doCapitulo.map((m) => m.versiculo));
		notas = Object.fromEntries(
			doCapitulo.filter((m) => m.nota?.trim()).map((m) => [m.versiculo, m.nota])
		);
	}
	function selecionar(numero: string) {
		if (Date.now() < ignorarCliqueAte) return;
		const versiculo = Number(numero);
		if (selecionados.size) {
			const proximos = new Set(selecionados);
			if (proximos.has(versiculo)) proximos.delete(versiculo);
			else proximos.add(versiculo);
			selecionados = proximos;
			return;
		}
		versiculoSelecionado = versiculo;
		nota =
			marcacoes().find(
				(m) => m.livro === data.livro.slug && m.capitulo === data.capitulo && m.versiculo === versiculo
			)?.nota ?? '';
		folhaAberta = true;
	}
	// Toque longo em qualquer ponto do versículo abre a multi-seleção,
	// como o onLongPress da linha inteira no Flutter; dentro dela, o
	// toque simples marca e desmarca. Arrastar cancela: rolagem e
	// deslize de capítulo não viram seleção.
	function comecarLongo(numero: string, evento: PointerEvent) {
		if (selecionados.size) return;
		clearTimeout(relogioLongo);
		toqueLongoX = evento.clientX;
		toqueLongoY = evento.clientY;
		relogioLongo = setTimeout(() => {
			selecionados = new Set([Number(numero)]);
			folhaAberta = false;
			ignorarCliqueAte = Date.now() + 700;
		}, 550);
	}
	function moverLongo(evento: PointerEvent) {
		if (Math.hypot(evento.clientX - toqueLongoX, evento.clientY - toqueLongoY) > 12)
			clearTimeout(relogioLongo);
	}
	function cancelarLongo() { clearTimeout(relogioLongo); }
	function menuLongo(numero: string, evento: Event) {
		// Botão direito no computador é o toque longo dele.
		evento.preventDefault();
		if (!selecionados.size) selecionados = new Set([Number(numero)]);
		ignorarCliqueAte = Date.now() + 700;
	}
	// Referência juntando vizinhos em faixa, como referenciaDeVersiculos
	// do Flutter: 16, 17, 18 e 20 viram "João 3:16-18, 20".
	function referenciaSelecionada(numeros: number[]): string {
		const trechos: string[] = [];
		for (let i = 0; i < numeros.length; i++) {
			let fim = i;
			while (fim + 1 < numeros.length && numeros[fim + 1] === numeros[fim] + 1) fim++;
			trechos.push(fim > i ? `${numeros[i]}-${numeros[fim]}` : `${numeros[i]}`);
			i = fim;
		}
		return `${nomeNaReferencia(data.livro)} ${data.capitulo}:${trechos.join(', ')}`;
	}
	// O que Copiar e Compartilhar da barra levam, como textoCitado do
	// Flutter: citação entre aspas, referência e link do primeiro.
	function textoCitadoDaSelecao(): string {
		const numeros = [...selecionados].sort((a, b) => a - b);
		const texto = numeros.map((n) => data.versiculos[String(n)] ?? '').join(' ');
		const link = `${location.origin}${base}/ler/${data.livro.slug}/${data.capitulo}?versiculos=${numeros[0]}`;
		return `"${texto}"\n${referenciaSelecionada(numeros)}\n${link}`;
	}
	function favoritarSelecionado() {
		if (!versiculoSelecionado) return;
		alternarMarcacao({
			livro: data.livro.slug, capitulo: data.capitulo,
			versiculo: versiculoSelecionado, nota: nota.trim(), em: Date.now()
		});
		atualizarMarcados();
	}
	function anotarSelecionado(textoNota: string) {
		if (!versiculoSelecionado) return;
		nota = textoNota;
		const existente = marcacoes().find((m) => m.livro === data.livro.slug && m.capitulo === data.capitulo && m.versiculo === versiculoSelecionado);
		if (!existente || existente.nota !== textoNota) favoritarSelecionado();
	}
	async function copiarSelecionados() {
		try {
			await navigator.clipboard.writeText(textoCitadoDaSelecao());
			selecionados = new Set();
			mostrarAviso('Versículos copiados');
		} catch {
			mostrarErro('Não foi possível copiar');
		}
	}
	async function compartilharSelecionados() {
		const numeros = [...selecionados].sort((a, b) => a - b);
		const texto = numeros.map((n) => data.versiculos[String(n)] ?? '').join(' ');
		try {
			const resultado = await compartilharCartao({
				texto: `"${texto}"`,
				referencia: referenciaSelecionada(numeros),
				link: `${location.origin}${base}/ler/${data.livro.slug}/${data.capitulo}?versiculos=${numeros[0]}`,
				textoParaAcompanhar: textoCitadoDaSelecao()
			});
			if (resultado === 'copiado') mostrarAviso('Versículos copiados');
			selecionados = new Set();
		} catch (erro) {
			if (!(erro instanceof Error && erro.name === 'AbortError'))
				mostrarErro('Não foi possível compartilhar');
		}
	}

	function segmentos(numero: string, texto: string): { texto: string; divina: boolean }[] {
		const faixas = [...(data.falas[numero] ?? [])].sort((a, b) => a[0] - b[0]);
		if (!faixas.length) return [{ texto, divina: false }];
		const partes: { texto: string; divina: boolean }[] = [];
		let posicao = 0;
		for (const [inicio, fim] of faixas) {
			if (inicio > posicao) partes.push({ texto: texto.slice(posicao, inicio), divina: false });
			partes.push({ texto: texto.slice(inicio, fim), divina: true });
			posicao = Math.max(posicao, fim);
		}
		if (posicao < texto.length) partes.push({ texto: texto.slice(posicao), divina: false });
		return partes;
	}

	// Seletor em duas etapas que se substituem (TabernaculoSeletorDeLivro):
	// folha inferior de 75% da altura, abre já na grade do livro aberto,
	// título vira o nome do livro e "Todos os livros" volta à lista.
	const grupos = [
		{ nome: 'Pentateuco', ultimo: 'deuteronomio' },
		{ nome: 'Livros Históricos', ultimo: 'ester' },
		{ nome: 'Livros Poéticos', ultimo: 'cantares' },
		{ nome: 'Profetas Maiores', ultimo: 'daniel' },
		{ nome: 'Profetas Menores', ultimo: 'malaquias' },
		{ nome: 'Evangelhos', ultimo: 'joao' },
		{ nome: 'Histórico (Atos)', ultimo: 'atos' },
		{ nome: 'Epístolas Paulinas', ultimo: 'hebreus' },
		{ nome: 'Epístolas Gerais', ultimo: 'judas' },
		{ nome: 'Profético (Apocalipse)', ultimo: 'apocalipse' }
	];
	function livrosDoGrupo(indice: number): LivroCanon[] {
		const inicio = indice === 0 ? 0 : canon.findIndex((l) => l.slug === grupos[indice - 1].ultimo) + 1;
		const fim = canon.findIndex((l) => l.slug === grupos[indice].ultimo) + 1;
		return canon.slice(inicio, fim);
	}

	let folha = $state<HTMLDialogElement | null>(null);
	let escolhido = $state<LivroCanon | null>(null);
	let buscaDoSeletor = $state('');
	let grupo = $state<number | null>(null);

	const achados = $derived.by(() => {
		const termo = normalizar(buscaDoSeletor);
		if (!termo) return null;
		const baseDaBusca = grupo === null ? canon : livrosDoGrupo(grupo);
		return baseDaBusca.filter(
			(l) => normalizar(l.nome).includes(termo) || normalizar(l.abrev).includes(termo)
		);
	});

	// Barra de cima escolhe o livro; título do capítulo, o capítulo.
	function abrirSeletor(livro: LivroCanon | null = null) {
		escolhido = livro;
		buscaDoSeletor = '';
		grupo = null;
		folha?.showModal();
	}

	function irPara(livro: LivroCanon, capitulo: number) {
		folha?.close();
		goto(`${base}/biblia/${livro.slug}/${capitulo}`);
	}

	function escolherLivro(livro: LivroCanon) {
		// Livro de um capítulo só vai direto, sem grade de um número.
		if (livro.capitulos === 1) irPara(livro, 1);
		else escolhido = livro;
	}
	// Deslize horizontal troca o capítulo (biblia.dart + alca_de_deslize),
	// só deslizar, sem mexer na página, como na Biblioteca: ela fica
	// parada sob o dedo e o capítulo troca ao soltar. Velocidade de
	// 250 px/s vence se a vertical não dominar por 2,5x; sem velocidade,
	// precisa deslizar mais de 40% da largura. Depois da troca, aviso
	// com Desfazer.
	// Deslizar para fora da borda, em Gênesis 1 ou em Apocalipse 22,
	// fecha a Bíblia como na Biblioteca: som de livro fechando e volta
	// à Hoje, sem perder o lugar da leitura.
	let deslizeX = 0;
	let deslizeY = 0;
	let deslizeInicio = 0;
	let deslizando = $state(false);
	let deslizeUsado = $state(true);
	$effect(() => {
		deslizeUsado = localStorage.getItem('tabernaculo:deslize-de-capitulo-usado') === '1';
	});
	function comecarDeslize(evento: PointerEvent) {
		if (evento.pointerType !== 'touch') return;
		deslizeX = evento.clientX;
		deslizeY = evento.clientY;
		deslizeInicio = performance.now();
		deslizando = true;
	}
	function terminarDeslize(evento: PointerEvent) {
		if (!deslizando || evento.pointerType !== 'touch') return;
		deslizando = false;
		const dx = evento.clientX - deslizeX;
		const dy = evento.clientY - deslizeY;
		const segundos = Math.max((performance.now() - deslizeInicio) / 1000, 0.001);
		const velocidade = dx / segundos;
		if (Math.abs(dx) > 12) ignorarCliqueAte = Date.now() + 700;
		const trocou =
			(Math.abs(velocidade) >= 250 && Math.abs(dy) * 2.5 <= Math.abs(dx)) ||
			Math.abs(dx) > window.innerWidth * 0.4;
		if (!trocou) return;
		const destino = dx < 0 ? data.proximo : data.anterior;
		if (!destino) {
			livroFechando();
			void goto(`${base}/hoje`);
			return;
		}
		localStorage.setItem('tabernaculo:deslize-de-capitulo-usado', '1');
		deslizeUsado = true;
		const volta = { livro: data.livro.slug, capitulo: data.capitulo, nome: data.livro.nome };
		void goto(`${base}/biblia/${destino.livro}/${destino.capitulo}`);
		mostrarAviso(`${destino.nome} ${destino.capitulo}`, {
			rotuloDeAcao: 'Desfazer',
			aoAgir: () => void goto(`${base}/biblia/${volta.livro}/${volta.capitulo}`),
			duracao: duracaoDeAvisoAutomatico
		});
	}
	// Cancelamento é o navegador tomando o gesto para rolar a página
	// (touch-action: pan-y): nunca vira capítulo. Avaliar o deslize
	// aqui trocava o capítulo na rolagem vertical, porque o
	// pointercancel chega sem as coordenadas do dedo (0,0) e o dx
	// calculado passava dos 40% da largura.
	function cancelarDeslize() {
		deslizando = false;
	}
	function aoTeclar(evento: KeyboardEvent) {
		const alvo = evento.target as HTMLElement | null;
		if ((evento.ctrlKey || evento.metaKey) && evento.key.toLowerCase() === 'f') {
			evento.preventDefault();
			void goto(`${base}/busca?aba=biblia&voltar=/biblia/${data.livro.slug}/${data.capitulo}`);
			return;
		}
		if (alvo && ['INPUT', 'TEXTAREA', 'SELECT'].includes(alvo.tagName)) return;
		if (evento.key === 'ArrowRight' && data.proximo)
			void goto(`${base}/biblia/${data.proximo.livro}/${data.proximo.capitulo}`);
		if (evento.key === 'ArrowLeft' && data.anterior)
			void goto(`${base}/biblia/${data.anterior.livro}/${data.anterior.capitulo}`);
	}
</script>
<svelte:window onkeydown={aoTeclar} />

<svelte:head>
	<title>{data.livro.nome} {data.capitulo} | Tabernáculo</title>
	<meta name="description" content={primeiroVersiculo} />
	<meta property="og:title" content="{data.livro.nome} {data.capitulo} | Tabernáculo" />
	<meta property="og:description" content={primeiroVersiculo} />
</svelte:head>

<!-- AppBar da TelaBiblia: título-seletor Cinzel 20 com chevronDown de 20
     a 8px, ações busca, favoritos/notas (só com conta) e ajustes. -->
<header class="barra-capitulo" {@attach centrarTituloNaBarra}>
	<span class="lado"></span>
	<button
		class="titulo-seletor"
		data-titulo-barra
		type="button"
		title="Escolher livro"
		aria-haspopup="dialog"
		onclick={() => abrirSeletor()}
	>
		<span class="titulo-texto" data-titulo-texto {@attach encolherParaCaber}>{data.livro.nome}</span>
		<Icone nome="chevronDown" tamanho={20} />
	</button>
	<span class="lado acoes">
		<IndicadorDeVoz />
		<a class="acao-barra" href="{base}/busca" aria-label="Buscar" title="Buscar">
			<Icone nome="magnifyingGlass" tamanho={24} />
		</a>
		{#if logado}
			<a class="acao-barra" href="{base}/notas?aba=biblia" aria-label="Favoritos e notas" title="Favoritos e notas">
				<Icone nome="bookmark" tamanho={24} />
			</a>
		{/if}
		<Ajustes />
	</span>
</header>

<!-- Folha do seletor: 75% da altura, sem sombra, alça de deslize. -->
<dialog
	class="folha-seletor"
	bind:this={folha}
	aria-label="Escolher livro e capítulo"
	onclick={(evento) => {
		if (evento.target === folha) folha?.close();
	}}
>
	<div class="folha-corpo">
		<div class="alca" aria-hidden="true"></div>
		<h2 class="folha-titulo" aria-live="polite">{escolhido ? escolhido.nome : 'Escolha o livro'}</h2>
		<hr class="filete-metal filete-folha" />
		{#if escolhido}
			<div class="folha-rolagem">
				<BaixarAudioDoLivro livro={escolhido} />
				<div class="capitulos-grade">
					{#each Array.from({ length: escolhido.capitulos }, (_, i) => i + 1) as capitulo}
						<button
							type="button"
							class={{ atual: escolhido.slug === data.livro.slug && capitulo === data.capitulo }}
							aria-label="Capítulo {capitulo}"
							aria-current={escolhido.slug === data.livro.slug && capitulo === data.capitulo ? 'true' : undefined}
							onclick={() => escolhido && irPara(escolhido, capitulo)}>{capitulo}</button
						>
					{/each}
				</div>
			</div>
		{:else}
			<div class="busca-seletor">
				<span class="prefixo" aria-hidden="true"><Icone nome="magnifyingGlass" tamanho={24} /></span>
				<input
					class="campo"
					type="text"
					inputmode="search"
					placeholder="Buscar livro"
					aria-label="Buscar livro"
					autocomplete="off"
					bind:value={buscaDoSeletor}
				/>
			</div>
			<div class="folha-rolagem">
				<div class="fileira-grupos" role="group" aria-label="Filtrar por grupo">
					<button
						type="button"
						class="chip"
						aria-pressed={grupo === null}
						onclick={() => (grupo = null)}>Todos</button
					>
					{#each grupos as g, indice}
						<button
							type="button"
							class="chip"
							aria-pressed={grupo === indice}
							onclick={() => (grupo = indice)}>{g.nome}</button
						>
					{/each}
				</div>
				{#if achados}
					{#if achados.length}
						<div class="grade-livros achados">
							{#each achados as livro (livro.slug)}
								<button
									type="button"
									class="chip"
									aria-pressed={livro.slug === data.livro.slug}
									onclick={() => escolherLivro(livro)}>{livro.nome}</button
								>
							{/each}
						</div>
					{:else}
						<p class="sem-livro" aria-live="polite">
							Nenhum livro com "{buscaDoSeletor.trim()}"{#if grupo !== null}
								em {grupos[grupo].nome}{/if}
						</p>
						{#if grupo !== null}
							<button class="botao-quieto" type="button" onclick={() => (grupo = null)}>
								Buscar na Bíblia inteira
							</button>
						{/if}
					{/if}
				{:else if grupo !== null}
					<h3 class="titulo-secao">{grupos[grupo].nome}</h3>
					<div class="grade-livros">
						{#each livrosDoGrupo(grupo) as livro (livro.slug)}
							<button
								type="button"
								class="chip"
								aria-pressed={livro.slug === data.livro.slug}
								onclick={() => escolherLivro(livro)}>{livro.nome}</button
							>
						{/each}
					</div>
				{:else}
					{#each [{ chave: 'antigo', titulo: 'Antigo Testamento' }, { chave: 'novo', titulo: 'Novo Testamento' }] as testamento}
						<h3 class="titulo-secao">{testamento.titulo}</h3>
						<div class="grade-livros">
							{#each canon.filter((l) => l.testamento === testamento.chave) as livro (livro.slug)}
								<button
									type="button"
									class="chip"
									aria-pressed={livro.slug === data.livro.slug}
									onclick={() => escolherLivro(livro)}>{livro.nome}</button
								>
							{/each}
						</div>
					{/each}
				{/if}
			</div>
		{/if}
	</div>
</dialog>

<!-- TabernaculoLeitorDaBiblia: padding 20/8/20/32, cartão de abertura,
     título formal no capítulo 1, displayMedium, filete, voz, título do
     capítulo e versículos com o comentário inline. -->
<!-- Alça de deslize na borda esquerda, só em aparelho de toque: mais
     forte na primeira vez, sutil depois, nunca some. -->
<span
	class={['alca-de-deslize', { 'primeira-vez': !deslizeUsado }]}
	title="Deslize para trocar capítulo"
	aria-hidden="true"
>
	<Icone nome="gripVertical" tamanho={deslizeUsado ? 14 : 20} />
</span>

<article
	class="pagina leitor"
	onpointerdown={comecarDeslize}
	onpointerup={terminarDeslize}
	onpointercancel={cancelarDeslize}
>
	{#key data.livro.slug}
		<IntroducaoDeLivro livro={data.livro} />
	{/key}

	{#if data.capitulo === 1}
		<p class="titulo-formal">{data.tituloFormal}</p>
	{/if}
	<h1 class="referencia">
		<button
			class="referencia-botao"
			type="button"
			title="Escolher capítulo"
			aria-haspopup="dialog"
			onclick={() => abrirSeletor(data.livro)}
		>
			{data.livro.nome} {data.capitulo}
			<Icone nome="chevronDown" tamanho={24} />
		</button>
	</h1>
	<hr class="filete-metal filete-leitor" />
	<div class="voz">
		<Player
			caminho="biblia/{data.livro.slug}/{data.capitulo}.mp3"
			titulo="{data.livro.nome} {data.capitulo}"
			proximo={data.proximo ? `/biblia/${data.proximo.livro}/${data.proximo.capitulo}` : undefined}
			tocarAoAbrir={tocarAoAbrir}
		/>
	</div>
	{#if data.titulo}<p class="titulo-capitulo">{data.titulo}</p>{/if}

	<p class="so-leitor" id="dica-de-selecao">Toque longo para selecionar vários</p>
	<div class="versiculos">
		{#each Object.entries(data.versiculos) as [numero, texto] (numero)}
			<!-- A linha inteira é o alvo, como o InkWell do Flutter: tocar
			     no texto abre a folha de ações; toque longo abre a
			     multi-seleção e, dentro dela, o toque marca e desmarca.
			     O número é o botão de verdade: quem usa teclado ou leitor
			     de tela chega às ações por ele, e o versículo segue sendo
			     texto, que o leitor lê. O clique dele sobe até a linha. -->
			<div
				id="v{numero}"
				class={{
					linha: true,
					destaque: versiculoDestaque > 0 && Number(numero) >= versiculoDestaque && Number(numero) <= versiculoFinalDestaque,
					'fora-da-faixa': versiculoDestaque > 0 && (Number(numero) < versiculoDestaque || Number(numero) > versiculoFinalDestaque),
					marcado: logado && marcados.has(Number(numero)),
					selecionado: selecionados.has(Number(numero))
				}}
				{@attach pulsoDaReferencia(versiculoDestaque > 0 && Number(numero) >= versiculoDestaque && Number(numero) <= versiculoFinalDestaque ? `${versiculoDestaque}-${versiculoFinalDestaque}` : null)}
				role="presentation"
				onclick={() => selecionar(numero)}
				onpointerdown={(evento) => comecarLongo(numero, evento)}
				onpointermove={moverLongo}
				onpointerup={cancelarLongo}
				onpointercancel={cancelarLongo}
				onpointerleave={cancelarLongo}
				oncontextmenu={(evento) => menuLongo(numero, evento)}
			>
				<p class="texto-versiculo">
					<button
						type="button"
						class="numero"
						aria-pressed={selecionados.size ? selecionados.has(Number(numero)) : undefined}
						aria-label="{selecionados.size ? 'Marcar' : 'Ações de'} {data.livro.nome} {data.capitulo}:{numero}"
						aria-describedby={selecionados.size ? undefined : 'dica-de-selecao'}>{numero}</button
					>{#if audioDoCapitulo && tempos[Number(numero) - 1]}<button
							type="button"
							class="ouvir-versiculo"
							aria-label="Ouvir {data.livro.nome} {data.capitulo}:{numero}"
							onclick={(evento) => ouvirVersiculo(numero, evento)}
							onpointerdown={(evento) => evento.stopPropagation()}
						>
							<Icone
								nome={estadoVoz?.chave ===
									`biblia/${data.livro.slug}/${data.capitulo}.mp3#${tempos[Number(numero) - 1][0]}` &&
								estadoVoz.tocando
									? 'pause'
									: 'play'}
								tamanho={11}
							/>
						</button>{#if estadoVoz?.trecho &&
							estadoVoz.chave ===
								`biblia/${data.livro.slug}/${data.capitulo}.mp3#${tempos[Number(numero) - 1][0]}`}<button
								type="button"
								class="ouvir-versiculo"
								aria-label="Parar de ouvir {data.livro.nome} {data.capitulo}:{numero}"
								onclick={(evento) => {
									evento.stopPropagation();
									encerrarVoz();
								}}
								onpointerdown={(evento) => evento.stopPropagation()}
							>
								<Icone nome="stop" tamanho={11} />
							</button>{/if}{/if}{#if logado && marcados.has(Number(numero))}<span class="marca" aria-hidden="true"
							><Icone nome="solidBookmark" tamanho={11} /></span
						>{/if}{#each segmentos(numero, texto) as parte}{#if parte.divina}<span class="fala-divina"
								>{parte.texto}</span
							>{:else}{parte.texto}{/if}{/each}
				</p>
				{#if logado && notas[Number(numero)]}
					<p class="nota-versiculo" in:altura>
						<span class="nota-icone" aria-hidden="true"><Icone nome="penToSquare" tamanho={15} /></span>
						<span>{notas[Number(numero)]}</span>
					</p>
				{/if}
			</div>
			{#if comentarioAtivo && comentarioNoTexto && comentarios[numero]}
				<aside class="comentario" aria-label="Comentário no estilo de Spurgeon">
					<Player
						caminho="biblia/comentarios/{data.livro.slug}/{data.capitulo}-{numero}.mp3"
						titulo="{data.livro.nome} {data.capitulo}:{numero}, comentário"
						oQueOuvir="o comentário"
						mostrarSemRede={false}
					/>
					<p>{comentarios[numero]}</p>
				</aside>
			{/if}
		{/each}
	</div>

	<AcoesDeLeitura
		bind:aberto={folhaAberta}
		titulo={versiculoSelecionado ? `${nomeNaReferencia(data.livro)} ${data.capitulo}:${versiculoSelecionado}` : ''}
		texto={versiculoSelecionado
			? `"${data.versiculos[String(versiculoSelecionado)] ?? ''}"\n${nomeNaReferencia(data.livro)} ${data.capitulo}:${versiculoSelecionado}`
			: ''}
		textoCompleto={versiculoSelecionado
			? `"${data.versiculos[String(versiculoSelecionado)] ?? ''}"\n${nomeNaReferencia(data.livro)} ${data.capitulo}:${versiculoSelecionado}\n${typeof location !== 'undefined' ? location.origin : ''}${base}/ler/${data.livro.slug}/${data.capitulo}?versiculos=${versiculoSelecionado}`
			: ''}
		link={versiculoSelecionado ? `${typeof location !== 'undefined' ? location.origin : ''}${base}/ler/${data.livro.slug}/${data.capitulo}?versiculos=${versiculoSelecionado}` : undefined}
		cartao={versiculoSelecionado
			? {
					texto: `"${data.versiculos[String(versiculoSelecionado)] ?? ''}"`,
					referencia: `${nomeNaReferencia(data.livro)} ${data.capitulo}:${versiculoSelecionado}`
				}
			: undefined}
		comentario={comentarioAtivo && versiculoSelecionado
			? {
					texto: comentarios[String(versiculoSelecionado)] ?? '',
					carregando: comentariosCarregando,
					juntoAoTexto: comentarioNoTexto,
					caminhoAudio: `biblia/comentarios/${data.livro.slug}/${data.capitulo}-${versiculoSelecionado}.mp3`,
					tituloAudio: `${data.livro.nome} ${data.capitulo}:${versiculoSelecionado}, comentário`,
					referencia: `${nomeNaReferencia(data.livro)} ${data.capitulo}:${versiculoSelecionado}`
				}
			: undefined}
		{logado}
		favoritado={versiculoSelecionado ? marcados.has(versiculoSelecionado) : false}
		notaInicial={nota}
		aoFavoritar={favoritarSelecionado}
		aoAnotar={anotarSelecionado}
	/>
	{#if selecionados.size}
		<!-- Barra da seleção do Flutter: cancelar, quantos versículos,
		     copiar e compartilhar, encostada embaixo sobre a barra das
		     abas, largura inteira. -->
		<div class="barra-selecao" role="toolbar" in:troca={{ y: 16 }} out:troca={{ y: 16, milissegundos: 180 }} aria-label="Versículos selecionados">
			<button
				type="button"
				aria-label="Cancelar seleção"
				title="Cancelar seleção"
				onclick={() => (selecionados = new Set())}
			>
				<Icone nome="xmark" tamanho={24} />
			</button>
			<span class="contagem" aria-live="polite">
				{selecionados.size === 1 ? '1 versículo' : `${selecionados.size} versículos`}
			</span>
			<button type="button" aria-label="Copiar" title="Copiar" onclick={copiarSelecionados}>
				<Icone nome="copy" tamanho={24} />
			</button>
			<button
				type="button"
				aria-label="Compartilhar"
				title="Compartilhar"
				onclick={compartilharSelecionados}
			>
				<Icone nome="arrowUpFromBracket" tamanho={24} />
			</button>
		</div>
	{/if}
	{#if avisoDoDia}
		<AvisoComDesfazer
			texto={avisoDoDia.texto}
			rotuloDaAcao={avisoDoDia.rotulo}
			aoAgir={avisoDoDia.aoAgir}
			aoFechar={() => (avisoDoDia = null)}
		/>
	{/if}

	{#if data.proximo}
		<p class="proximo">
			<a class="botao" href="{base}/biblia/{data.proximo.livro}/{data.proximo.capitulo}">
				<span>Próximo: {data.proximo.nome} {data.proximo.capitulo}</span>
				<Icone nome="arrowRight" tamanho={16} />
			</a>
		</p>
	{/if}

	<!-- TabernaculoBarraDeCapitulo: chevrons nas pontas, padding 12/4. -->
	<nav class="barra-de-capitulo" aria-label="Capítulos vizinhos">
		{#if data.anterior}
			<a
				class="chevron-capitulo"
				href="{base}/biblia/{data.anterior.livro}/{data.anterior.capitulo}"
				aria-label="Capítulo anterior: {data.anterior.nome} {data.anterior.capitulo}"
				title="Capítulo anterior"
			>
				<Icone nome="chevronLeft" tamanho={24} />
			</a>
		{:else}
			<span class="chevron-capitulo desligado" aria-hidden="true"
				><Icone nome="chevronLeft" tamanho={24} /></span
			>
		{/if}
		{#if data.proximo}
			<a
				class="chevron-capitulo"
				href="{base}/biblia/{data.proximo.livro}/{data.proximo.capitulo}"
				aria-label="Próximo capítulo: {data.proximo.nome} {data.proximo.capitulo}"
				title="Próximo capítulo"
			>
				<Icone nome="chevronRight" tamanho={24} />
			</a>
		{:else}
			<span class="chevron-capitulo desligado" aria-hidden="true"
				><Icone nome="chevronRight" tamanho={24} /></span
			>
		{/if}
	</nav>
</article>

<style>
	/* TabernaculoBarraDaSelecao: tom mais alto, fio em cima, sem sombra,
	   acima da barra das abas (64) e da área segura. */
	.barra-selecao {
		position: fixed; left: 0; right: 0;
		bottom: calc(64px + env(safe-area-inset-bottom)); z-index: 30;
		display: flex; align-items: center; gap: 4px;
		padding: 4px 8px;
		border-top: 1px solid var(--traco);
		background: var(--superficie-alta);
	}
	.barra-selecao .contagem { flex: 1; min-width: 0; font-size: 16px; font-weight: 600; }
	.barra-selecao button {
		display: grid; place-items: center; width: 48px; height: 48px; flex: none;
		border: 0; border-radius: 999px; background: transparent;
		color: var(--metal); font: inherit; cursor: pointer;
	}
	.barra-selecao button:hover { background: rgb(from var(--metal) r g b / 0.05); }
	.barra-selecao button:active { background: rgb(from var(--metal) r g b / 0.16); }
	/* Igual à Barra: lados na largura do conteúdo, título-seletor
	   centrado na barra inteira pelo centrarTituloNaBarra. */
	.barra-capitulo {
		position: sticky;
		top: 0;
		z-index: 9;
		display: grid;
		grid-template-columns: auto minmax(0, 1fr) auto;
		align-items: center;
		min-height: 56px;
		padding: 0 8px;
		background: var(--fundo);
	}
	.acoes {
		display: flex;
		justify-content: flex-end;
	}
	.titulo-seletor {
		justify-self: start;
		min-width: 0;
		max-width: 100%;
		display: flex;
		align-items: center;
		gap: 8px;
		min-height: 48px;
		padding: 0 12px;
		border: 0;
		border-radius: 12px;
		background: transparent;
		color: var(--metal);
		cursor: pointer;
	}
	.referencia-botao {
		display: inline-flex;
		align-items: center;
		gap: 8px;
		border: 0;
		background: transparent;
		color: inherit;
		font: inherit;
		cursor: pointer;
		padding: 0;
	}
	.titulo-seletor:hover { background: rgb(from var(--metal) r g b / 0.05); }
	.titulo-seletor:active { background: rgb(from var(--metal) r g b / 0.12); }
	.titulo-texto {
		min-width: 0;
		font-family: 'Cinzel', serif;
		font-size: 20px;
		font-weight: 600;
		line-height: 1.25;
		white-space: nowrap;
		overflow: hidden;
		text-overflow: ellipsis;
	}
	.acao-barra {
		display: grid;
		place-items: center;
		width: 48px;
		height: 48px;
		border-radius: 50%;
		color: var(--metal);
		text-decoration: none;
	}
	.acao-barra:hover { background: rgb(from var(--metal) r g b / 0.05); }
	.acao-barra:active { background: rgb(from var(--metal) r g b / 0.16); }

	/* Folha inferior do tema: surfaceContainer, topo arredondado de 14,
	   elevação 0, alça de deslize; aqui com 75% da altura da tela. */
	.folha-seletor {
		width: min(720px, 100%);
		height: 75dvh;
		max-height: 75dvh;
		margin: auto auto 0;
		padding: 0;
		border: 0;
		border-radius: 14px 14px 0 0;
		background: var(--superficie);
		color: var(--texto);
		box-shadow: none;
	}
	.folha-seletor::backdrop { background: rgb(0 0 0 / 0.54); }
	.folha-corpo {
		display: flex;
		flex-direction: column;
		height: 100%;
	}
	.alca {
		width: 32px;
		height: 4px;
		margin: 8px auto 0;
		border-radius: 2px;
		background: rgb(from var(--texto-suave) r g b / 0.4);
		flex: none;
	}
	/* headlineSmall centrado, sp12 no topo, filete a 8. */
	.folha-titulo {
		margin-top: 12px;
		font-size: 19px;
		text-align: center;
		padding: 0 16px;
	}
	.filete-folha { margin: 8px auto 0; }
	.folha-rolagem {
		overflow-y: auto;
		padding: 0 16px 16px;
		flex: 1;
	}
	.busca-seletor {
		position: relative;
		display: flex;
		align-items: center;
		margin: 10px 16px 4px;
		flex: none;
	}
	.busca-seletor .campo { padding-left: 48px; }
	.prefixo {
		position: absolute;
		left: 0;
		display: grid;
		place-items: center;
		width: 48px;
		color: var(--texto-suave);
		pointer-events: none;
	}
	/* Fileira dos grupos do cânon: rola de lado, chips com vão de 8. */
	.fileira-grupos {
		display: flex;
		gap: 8px;
		overflow-x: auto;
		padding: 10px 0 14px;
		scrollbar-width: thin;
	}
	.fileira-grupos .chip { flex: none; }
	.titulo-secao {
		padding: 12px 4px 8px;
		font-family: 'Montserrat', system-ui, sans-serif;
		font-size: 14px;
		font-weight: 600;
		color: var(--texto-suave);
	}
	.grade-livros {
		display: flex;
		flex-wrap: wrap;
		gap: 8px;
	}
	.grade-livros.achados { margin-top: 12px; }
	.sem-livro {
		padding: 24px 4px 8px;
		margin: 0;
		font-size: 15px;
		line-height: 1.5;
	}
	/* _GradeDeCapitulos: células de até 64 que esticam para fechar a
	   largura, quadradas, vão de 8, atual em metal cheio. */
	.capitulos-grade {
		display: grid;
		grid-template-columns: repeat(auto-fill, minmax(52px, 1fr));
		gap: 8px;
		padding-top: 8px;
	}
	.capitulos-grade button {
		display: grid;
		place-items: center;
		aspect-ratio: 1;
		border: 1px solid rgb(from var(--traco) r g b / 0.5);
		border-radius: 12px;
		background: var(--superficie-alta);
		color: var(--texto);
		font-size: 15px;
		cursor: pointer;
	}
	.capitulos-grade button:hover { background-image: linear-gradient(rgb(from var(--metal) r g b / 0.05), rgb(from var(--metal) r g b / 0.05)); }
	.capitulos-grade button:active { background-image: linear-gradient(rgb(from var(--metal) r g b / 0.12), rgb(from var(--metal) r g b / 0.12)); }
	.capitulos-grade button.atual {
		background: var(--metal);
		border-color: var(--metal);
		color: var(--sobre-botao);
		font-weight: 600;
	}

	.leitor { padding-inline: 20px; touch-action: pan-y;
		transition: background-color 200ms cubic-bezier(0.33, 1, 0.68, 1), color 200ms cubic-bezier(0.33, 1, 0.68, 1), box-shadow 200ms cubic-bezier(0.33, 1, 0.68, 1); }

	/* Título formal só no capítulo 1: bodySmall itálico, sp4 abaixo. */
	.titulo-formal {
		margin: 0 0 4px;
		font-size: 13px;
		font-style: italic;
		line-height: 1.45;
		color: var(--texto-suave);
	}
	/* displayMedium: Cinzel 28/700; filete a 8, voz a 14 do filete. */
	.referencia {
		font-size: 28px;
		font-weight: 700;
	}
	.filete-leitor { margin: 8px 0 14px; }
	.voz :global(.player) { margin: 0; }
	.titulo-capitulo {
		margin: 12px 0 0;
		font-size: 15px;
		font-style: italic;
		line-height: 1.5;
		color: var(--texto-suave);
	}
	.versiculos { margin-top: 16px; }

	/* TabernaculoLinhaDeVersiculo: padding 12/6, raio 12, bodyLarge
	   17/1,6, sem borda em repouso; o fio só entra no selecionado. */
	.versiculos .linha {
		margin: 0;
		padding: 12px 6px;
		border-radius: 12px;
		font-size: 17px;
		line-height: 1.6;
		cursor: pointer;
		/* Sem seleção de palavras nem balão do sistema: o toque longo é
		   a multi-seleção de versículos, como no Flutter. */
		user-select: none;
		-webkit-user-select: none;
		-webkit-touch-callout: none;
		/* pan-y: a rolagem vertical é do navegador, o arrasto horizontal
		   chega como pointer para virar o capítulo. */
		touch-action: pan-y;
		-webkit-tap-highlight-color: transparent;
	}
	/* O foco mora no número, mas quem acende é a linha inteira. */
	.versiculos .linha:has(> .texto-versiculo > .numero:focus-visible) { outline: 2px solid var(--metal); outline-offset: -2px; }
	.versiculos .linha:hover { background: rgb(from var(--metal) r g b / 0.04); }
	.versiculos .linha.marcado { background: rgb(from var(--traco) r g b / 0.18); }
	.versiculos .linha.destaque { background: rgb(from var(--metal) r g b / 0.16); }
	.versiculos .linha.selecionado {
		background: var(--superficie-alta);
		box-shadow: inset 0 0 0 1.5px var(--metal);
	}
	/* Desenho de 26, alvo de 48 (Fitts): o ::after cresce em volta. */
	.ouvir-versiculo {
		position: relative;
		display: inline-flex;
		align-items: center;
		justify-content: center;
		width: 26px;
		height: 26px;
		margin-right: 8px;
		padding: 0;
		border: 1px solid var(--divisor);
		border-radius: 999px;
		background: var(--superficie);
		color: var(--metal);
		vertical-align: middle;
		cursor: pointer;
	}
	.ouvir-versiculo::after {
		content: '';
		position: absolute;
		inset: -14px -11px -8px;
	}
	.ouvir-versiculo:active { background: rgb(from var(--metal) r g b / 0.12); }
	/* Parar vem colado em Ouvir: o vão afasta os dois alvos. */
	.ouvir-versiculo + .ouvir-versiculo { margin-left: 14px; }
	.numero {
		position: relative;
		z-index: 1;
		padding: 0;
		margin-right: 6px;
		border: 0;
		background: none;
		color: var(--metal);
		font: inherit;
		font-size: calc(12px * var(--escala-rotulo));
		font-weight: 700;
		line-height: 1.6;
		cursor: pointer;
	}
	.numero:focus-visible { outline: none; }
	.marca {
		display: inline-block;
		margin-right: 6px;
		color: var(--metal);
		vertical-align: middle;
	}
	.fala-divina { color: var(--carmim); }

	.texto-versiculo { margin: 0; }
	/* Fora do recorte esmaecido, mas legível (leitor_da_biblia.dart):
	   texto a 75%, fala divina a 80% fora e 90% dentro do destaque,
	   número fora da faixa na cor suave. */
	.versiculos .linha.fora-da-faixa { color: rgb(from var(--texto) r g b / 0.75); }
	.versiculos .linha.fora-da-faixa .numero { color: var(--texto-suave); }
	.versiculos .linha.fora-da-faixa .fala-divina { color: rgb(from var(--carmim) r g b / 0.8); }
	.versiculos .linha.destaque .fala-divina { color: rgb(from var(--carmim) r g b / 0.9); }
	/* Nota sob o versículo: ícone do metal e texto itálico suave. */
	.nota-versiculo {
		display: flex;
		align-items: flex-start;
		gap: 6px;
		margin: 6px 0 0;
		font-size: 13px;
		font-style: italic;
		line-height: 1.5;
		color: var(--texto-suave);
	}
	.nota-icone {
		flex: none;
		margin-top: 2px;
		color: var(--metal);
	}

	/* Alça de deslize (alca_de_deslize.dart): borda esquerda, gradiente
	   do metal para transparente, só em aparelho de toque. */
	.alca-de-deslize {
		display: none;
	}
	@media (pointer: coarse) {
		/* Igual ao Flutter: faixa de 24 na altura inteira, gradiente
		   fraco (0.06, primeira vez 0.12) e pontos esmaecidos (0.22,
		   primeira vez 0.5). A caixa curta e forte de antes vazava
		   sobre o player como uma grade de pontos. */
		.alca-de-deslize {
			position: fixed;
			left: 0;
			top: 0;
			bottom: 0;
			z-index: 8;
			display: grid;
			place-items: center;
			width: 24px;
			color: rgb(from var(--metal) r g b / 0.22);
			background: linear-gradient(to right, rgb(from var(--metal) r g b / 0.06), transparent);
			pointer-events: none;
			transition: color 200ms cubic-bezier(0.33, 1, 0.68, 1), background 200ms cubic-bezier(0.33, 1, 0.68, 1);
		}
		.alca-de-deslize.primeira-vez {
			color: rgb(from var(--metal) r g b / 0.5);
			background: linear-gradient(to right, rgb(from var(--metal) r g b / 0.12), transparent);
		}
	}
	/* Comentário inline: caixa de citação sem fundo, fio de 3 do metal,
	   bodySmall 13/1,5 na cor de apoio, sp8 acima do versículo. */
	.comentario {
		margin: 8px 6px 12px;
		padding-left: 12px;
		border-left: 3px solid var(--metal);
	}
	.comentario :global(.player) { margin: 0 0 8px; }
	.comentario p {
		margin: 0;
		font-size: 13px;
		line-height: 1.5;
		color: var(--texto-suave);
	}

	.proximo {
		margin: 24px 0 0;
		text-align: center;
	}
	.barra-de-capitulo {
		display: flex;
		justify-content: space-between;
		margin: 8px -8px 0;
		padding: 4px 12px;
	}
	.chevron-capitulo {
		display: grid;
		place-items: center;
		width: 48px;
		height: 48px;
		border-radius: 50%;
		color: var(--metal);
		text-decoration: none;
	}
	a.chevron-capitulo:hover { background: rgb(from var(--metal) r g b / 0.05); }
	a.chevron-capitulo:active { background: rgb(from var(--metal) r g b / 0.16); }
	.chevron-capitulo.desligado {
		color: var(--texto);
		opacity: 0.38;
	}
</style>
