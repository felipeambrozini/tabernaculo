<script lang="ts">
	import { goto } from '$app/navigation';
	import Barra from '#lib/Barra.svelte';
	import Celebracao from '#lib/Celebracao.svelte';
	import { altura, troca } from '#lib/movimento.ts';
	import MarcaDeLido from '#lib/MarcaDeLido.svelte';
	import NumeroQueConta from '#lib/NumeroQueConta.svelte';
	import Icone from '#lib/Icone.svelte';
	import { base } from '#lib/base.ts';
	import { fecharDepois } from '#lib/aviso.ts';
	import { entrar, observarUsuario } from '#lib/conta.ts';
	import { cronogramaDoPlano, planoAnualPorChave } from '#lib/dados.ts';
	import { alternarDiaLido, chaveDeLeitura, diaFoiLido, planoAnualDoAno } from '#lib/estado.ts';
	import {
		hrefDaFaixa,
		parametrosDoDiaDoCronograma,
		rotuloDoTrecho,
		type ItemDoDia
	} from '#lib/planos.ts';
	import { observarRecursosDoApp } from '#lib/recursos.ts';
	import AvisoComDesfazer from './AvisoComDesfazer.svelte';

	const hoje = new Date();
	const chaveHoje = `${String(hoje.getDate()).padStart(2, '0')}-${String(hoje.getMonth() + 1).padStart(2, '0')}`;
	let marcados = $state<Record<string, boolean>>({});
	// Dia pedido na URL (?dia=31-12, toque no lembrete de leitura):
	// abre nesse mês, com o dia expandido e rolado até ele.
	const diaPedido =
		typeof location !== 'undefined'
			? new URLSearchParams(location.search).get('dia')
			: null;
	const diaAlvo =
		diaPedido && /^\d{2}-\d{2}$/.test(diaPedido) ? diaPedido : chaveHoje;
	let mes = $state(Number(diaAlvo.split('-')[1]));
	let abertos = $state<Record<string, boolean>>({ [diaAlvo]: true });
	// Meses capitalizados, como a lista meses do Flutter.
	const meses = ['Janeiro','Fevereiro','Março','Abril','Maio','Junho','Julho','Agosto','Setembro','Outubro','Novembro','Dezembro'];
	let chavePlanoAnual = $state(planoAnualDoAno(hoje.getFullYear()));
	const planoAnual = $derived(planoAnualPorChave(chavePlanoAnual));
	const cronograma = $derived(cronogramaDoPlano(chavePlanoAnual, hoje.getFullYear()));
	const diasDoMes = $derived(cronograma.filter((dia) => Number(dia.date.split('-')[1]) === mes));
	// Sem conta nenhum dia aparece como lido, mesmo com marcas antigas
	// no aparelho (aba_do_cronograma.dart).
	let logado = $state(false);
	let verificandoConta = $state(true);
	// Interruptores do painel (abas_do_plano.dart): cronograma desligado
	// deixa só Meus planos, sem régua; os dois desligados, um aviso.
	let cronogramaAtivo = $state(true);
	let planoPersonalizadoAtivo = $state(true);
	$effect(() =>
		observarRecursosDoApp((recursos) => {
			cronogramaAtivo = recursos.cronogramaAtivo !== false;
			planoPersonalizadoAtivo = recursos.planoPersonalizadoAtivo !== false;
		})
	);
	$effect(() => {
		if (!cronogramaAtivo && planoPersonalizadoAtivo) {
			goto(`${base}/meus-planos`, { replaceState: true });
		}
	});
	const lidosNoMes = $derived(
		logado ? diasDoMes.filter((dia) => marcados[dia.date]).length : 0
	);

	$effect(() => {
		let cancelar: (() => void) | undefined;
		observarUsuario((usuario) => {
			logado = Boolean(usuario);
			verificandoConta = false;
			chavePlanoAnual = planoAnualDoAno(hoje.getFullYear());
			carregarMarcados();
		}).then((fn) => (cancelar = fn));
		return () => cancelar?.();
	});

	function carregarMarcados() {
		const inicial: Record<string, boolean> = {};
		for (const dia of cronograma) {
			inicial[dia.date] = diaFoiLido(
				chaveDeLeitura(hoje.getFullYear(), dia.date, chavePlanoAnual)
			);
		}
		marcados = inicial;
	}

	let jaRolou = false;
	$effect(() => {
		carregarMarcados();
		if (jaRolou) return;
		jaRolou = true;
		centralizarMes();
		// Salto até o dia a 15% da altura, como o alignment 0.15 do
		// Flutter; sem animação, para abrir já no dia. Repete no quadro
		// seguinte e pouco depois: chegando pelo toque na notificação, a
		// transição de rota ainda pode desfazer a primeira rolagem.
		const descerAteODia = () => {
			const alvo = document.getElementById(`dia-${diaAlvo}`);
			if (alvo) {
				window.scrollTo({
					top: alvo.getBoundingClientRect().top + window.scrollY - window.innerHeight * 0.15
				});
			}
		};
		descerAteODia();
		requestAnimationFrame(descerAteODia);
		setTimeout(descerAteODia, 350);
	});

	// A régua rola até o chip do mês escolhido e o centra nela
	// (_centralizarMes): sem isso, dezembro nascia fora da tela.
	function centralizarMes() {
		requestAnimationFrame(() => {
			const chip = document.getElementById(`mes-${mes}`);
			const regua = chip?.parentElement;
			if (!chip || !regua) return;
			// Só a régua rola, na horizontal; scrollIntoView puxaria a
			// página junto e desfaria o salto até hoje. A conta é pelos
			// retângulos na tela: chip.offsetLeft é medido do documento
			// (a régua não é ancestral posicionado) e em tela larga
			// somava a margem da coluna centrada e do trilho, jogando a
			// régua para o fim em qualquer mês da segunda metade.
			const caixaDoChip = chip.getBoundingClientRect();
			const caixaDaRegua = regua.getBoundingClientRect();
			regua.scrollTo({
				left:
					regua.scrollLeft +
					(caixaDoChip.left - caixaDaRegua.left) -
					(regua.clientWidth - chip.clientWidth) / 2,
				behavior: window.matchMedia('(prefers-reduced-motion: reduce)').matches
					? 'auto'
					: 'smooth'
			});
		});
	}

	function escolherMes(novo: number) {
		mes = novo;
		centralizarMes();
	}

	// A régua é um SingleChildScrollView horizontal no Flutter: no
	// toque e no trackpad o overflow-x já rola, mas com mouse a roda
	// vertical passava direto e arrastar não fazia nada, então em tela
	// larga os meses pareciam travados. A roda sobre a régua rola a
	// régua (nas pontas devolve a rolagem para a página) e arrastar
	// com o mouse acompanha o dedo, sem disparar o clique do chip.
	function rolagemHorizontal(regua: HTMLElement) {
		const naRoda = (evento: WheelEvent) => {
			if (regua.scrollWidth <= regua.clientWidth) return;
			let delta =
				Math.abs(evento.deltaX) > Math.abs(evento.deltaY) ? evento.deltaX : evento.deltaY;
			if (evento.deltaMode === 1) delta *= 16;
			if (evento.deltaMode === 2) delta *= regua.clientWidth;
			if (!delta) return;
			const noInicio = regua.scrollLeft <= 0 && delta < 0;
			const noFim = regua.scrollLeft >= regua.scrollWidth - regua.clientWidth - 1 && delta > 0;
			if (noInicio || noFim) return;
			evento.preventDefault();
			regua.scrollLeft += delta;
		};
		let arrastando = false;
		let moveu = false;
		let xInicial = 0;
		let rolagemInicial = 0;
		const aoDescer = (evento: PointerEvent) => {
			if (evento.pointerType !== 'mouse' || evento.button !== 0) return;
			arrastando = true;
			moveu = false;
			xInicial = evento.clientX;
			rolagemInicial = regua.scrollLeft;
		};
		const aoMover = (evento: PointerEvent) => {
			if (!arrastando) return;
			const distancia = evento.clientX - xInicial;
			if (!moveu && Math.abs(distancia) > 4) {
				moveu = true;
				regua.setPointerCapture(evento.pointerId);
			}
			if (moveu) regua.scrollLeft = rolagemInicial - distancia;
		};
		const aoSoltar = () => {
			arrastando = false;
		};
		const aoClicar = (evento: MouseEvent) => {
			if (!moveu) return;
			moveu = false;
			evento.preventDefault();
			evento.stopPropagation();
		};
		regua.addEventListener('wheel', naRoda, { passive: false });
		regua.addEventListener('pointerdown', aoDescer);
		regua.addEventListener('pointermove', aoMover);
		regua.addEventListener('pointerup', aoSoltar);
		regua.addEventListener('pointercancel', aoSoltar);
		regua.addEventListener('click', aoClicar, true);
		return () => {
			regua.removeEventListener('wheel', naRoda);
			regua.removeEventListener('pointerdown', aoDescer);
			regua.removeEventListener('pointermove', aoMover);
			regua.removeEventListener('pointerup', aoSoltar);
			regua.removeEventListener('pointercancel', aoSoltar);
			regua.removeEventListener('click', aoClicar, true);
		};
	}

	// Cada capítulo ganha o seu botão; faixa por versículo fica como
	// está, rotulada com o recorte inteiro e abrindo com o fim dele
	// destacado (Faixa.divididaPorCapitulo e Faixa.rotulo do Flutter).
	// O contexto do dia vai na URL para a Bíblia auto-marcar ao fim de
	// todos os capítulos (DiaDaLeitura.doCronograma).
	function botoesDoDia(dia: (typeof cronograma)[number]): { rotulo: string; href: string }[] {
		const itens: ItemDoDia[] = [];
		for (const faixa of dia.ranges) {
			if (faixa.fromVerse != null && faixa.toVerse != null) {
				itens.push({
					tipo: 'capitulo',
					livro: faixa.book,
					capitulo: faixa.fromChapter,
					deVersiculo: faixa.fromVerse,
					ateVersiculo: faixa.toVerse
				});
			} else {
				for (let capitulo = faixa.fromChapter; capitulo <= faixa.toChapter; capitulo++) {
					itens.push({ tipo: 'capitulo', livro: faixa.book, capitulo });
				}
			}
		}
		const parametros = parametrosDoDiaDoCronograma(
			chaveDeLeitura(hoje.getFullYear(), dia.date, chavePlanoAnual),
			itens
		);
		return itens.map((item) =>
			item.tipo === 'capitulo'
				? { rotulo: rotuloDoTrecho(item), href: hrefDaFaixa(item, parametros) }
				: { rotulo: '', href: '' }
		);
	}

	// Marcar sem conta só convida a entrar (convite_para_marcar.dart):
	// aviso de 8s com a ação Entrar, e o login certo marca o dia que a
	// pessoa queria marcar.
	let convite = $state<{ data: string; rotulo: string } | null>(null);
	let erroDoConvite = $state('');
	let entrando = $state(false);
	let relogioDoConvite: ReturnType<typeof setTimeout> | undefined;

	// Marcar/desmarcar com Desfazer (alternarLidoComDesfazer): um toque
	// errado num dia lido não custa o registro sem aviso.
	let avisoDesfazer = $state<{ data: string; texto: string } | null>(null);
	let relogioDoDesfazer: ReturnType<typeof setTimeout> | undefined;
	function alternarComDesfazer(data: string) {
		const estavaLido = marcados[data] ?? false;
		marcados = {
			...marcados,
			[data]: alternarDiaLido(chaveDeLeitura(hoje.getFullYear(), data, chavePlanoAnual))
		};
		avisoDesfazer = { data, texto: estavaLido ? 'Dia desmarcado' : 'Dia marcado como lido' };
		clearTimeout(relogioDoDesfazer);
		relogioDoDesfazer = fecharDepois(() => (avisoDesfazer = null));
	}
	function desfazerAlternancia() {
		if (!avisoDesfazer) return;
		const { data } = avisoDesfazer;
		avisoDesfazer = null;
		marcados = {
			...marcados,
			[data]: alternarDiaLido(chaveDeLeitura(hoje.getFullYear(), data, chavePlanoAnual))
		};
	}

	function alternar(data: string, rotulo: string) {
		if (verificandoConta) return;
		if (!logado) {
			convite = { data, rotulo };
			erroDoConvite = '';
			clearTimeout(relogioDoConvite);
			relogioDoConvite = fecharDepois(() => (convite = null));
			return;
		}
		alternarComDesfazer(data);
	}

	async function entrarEMarcar() {
		if (!convite || entrando) return;
		entrando = true;
		try {
			await entrar();
			const data = convite.data;
			convite = null;
			if (!marcados[data]) alternarComDesfazer(data);
		} catch {
			erroDoConvite = 'Não deu para entrar. Confira a conexão e tente de novo.';
		} finally {
			entrando = false;
		}
	}

</script>

<svelte:head>
	<title>Plano de leitura | Tabernáculo</title>
	<meta name="description" content="Cronograma de um ano para ler a Bíblia no Tabernáculo." />
	<meta property="og:title" content="Plano de leitura | Tabernáculo" />
</svelte:head>

<Barra titulo="Plano" />
{#if !cronogramaAtivo && !planoPersonalizadoAtivo}
	<div class="aviso-vazio">
		<Icone nome="calendarDays" tamanho={40} />
		<h2>Plano desativado temporariamente</h2>
		<p>O cronograma e os planos próprios voltam em breve</p>
	</div>
{:else if verificandoConta}
	<!-- Sem piscar não lido: enquanto a conta restaura, nada de lista
	     (aba_do_cronograma.dart mostra VerificandoConta). -->
	<p class="verificando-conta" role="status">
		<Icone nome="hourglassStart" tamanho={16} />
		Verificando sua conta
	</p>
{:else}
<!-- Abas do plano (abas_do_plano.dart): TabBar 48, labelLarge 14/600,
     escolhida em secondary com indicador primary de 2px. -->
<nav class="abas" aria-label="Plano">
	<span class="aba ativa" aria-current="page">Cronograma</span>
	<a class="aba" href="{base}/meus-planos">Meus planos</a>
</nav>
<!-- Cabecalho fora da largura de leitura, como a Column do
     aba_do_cronograma.dart. A regua de meses mora nos mesmos 720px
     centrados da lista de dias: em tela larga, cheia, ela nascia
     encostada a esquerda, longe da coluna. -->
<header class="cabecalho">
	<p class="titulo-pequeno">{planoAnual.titulo}</p>
<p class="descricao">{planoAnual.descricao}</p>
</header>

<!-- Regua de meses: rolagem horizontal, padding 12/8, vao de 8. O
     escolhido acende no metal cheio pelo aria-selected do chip. -->
<div class="meses" role="tablist" aria-label="Meses" {@attach rolagemHorizontal}>
	{#each meses as nome, indice}
		<button
			id="mes-{indice + 1}"
			class="chip"
			type="button"
			role="tab"
			aria-selected={mes === indice + 1}
			onclick={() => escolherMes(indice + 1)}
		>
			{nome}
		</button>
	{/each}
</div>

<div class="pagina">
	{#key mes}
	<ol class="dias" in:troca>
		<li class="contagem"><NumeroQueConta valor={lidosNoMes} formato={(n) => `${n} de ${diasDoMes.length} dias concluídos em ${meses[mes - 1]}`} /></li>
		{#each diasDoMes as dia (dia.date)}
			{const numero = $derived(Number(dia.date.split('-')[0]))}
			{const lido = $derived(logado && (marcados[dia.date] ?? false))}
			{const aberto = $derived(abertos[dia.date] ?? false)}
			<li id="dia-{dia.date}" class={{ cartao: true, dia: true, hoje: dia.date === chaveHoje }}>
				<Celebracao disparo={lido}>
				<button
					class="resumo"
					type="button"
					aria-expanded={aberto}
					aria-label="Dia {numero}, {dia.label}"
					onclick={() => (abertos = { ...abertos, [dia.date]: !aberto })}
				>
					<span class={{ numero: true, lido }}>{numero}</span>
					<span class={{ rotulo: true, lido }}>{dia.label}</span>
					<span class={{ chevron: true, aberto }}><Icone nome="chevronDown" tamanho={16} /></span>
				</button>
				{#if aberto}
					<div class="detalhe" transition:altura>
						<div class="faixas">
							{#each botoesDoDia(dia) as botao (botao.href + botao.rotulo)}
								<a class="botao faixa" href={botao.href}>
									<Icone nome="bookBible" tamanho={17} />
									{botao.rotulo}
								</a>
							{/each}
						</div>
						<button
							class="botao-quieto marcar"
							type="button"
							aria-pressed={lido}
							title={lido
								? `Desmarcar ${dia.label}`
								: logado
									? `Marcar ${dia.label} como lido`
									: `Entre na conta para marcar ${dia.label}`}
							onclick={() => alternar(dia.date, dia.label)}
						>
							<MarcaDeLido {lido} />
							{lido ? 'Dia lido' : 'Marcar como lido'}
						</button>
					</div>
				{/if}
				</Celebracao>
			</li>
		{/each}
	</ol>
	{/key}
</div>
{/if}

{#if avisoDesfazer}
	<AvisoComDesfazer
		texto={avisoDesfazer.texto}
		aoAgir={desfazerAlternancia}
		aoFechar={() => (avisoDesfazer = null)}
	/>
{/if}

{#if convite}
	<!-- Aviso do convite (mostrarAviso): superfície alta, fio do metal
	     cheio, raio 12, ação Entrar na cor de destaque. -->
	<aside class="convite" role="status">
		<p>{erroDoConvite || 'Entre para marcar a leitura'}</p>
		<button class="botao-quieto" type="button" disabled={entrando} onclick={entrarEMarcar}>
			Entrar
		</button>
		<button
			class="convite-fechar"
			type="button"
			aria-label="Fechar aviso"
			onclick={() => (convite = null)}
		>
			<Icone nome="xmark" tamanho={16} />
		</button>
	</aside>
{/if}

<style>
	/* A pagina do cronograma nao usa o respiro generico: cada bloco
	   carrega o padding do Flutter. */
	.pagina {
		padding: 0 0 112px;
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
		color: var(--texto-suave);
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

	.cabecalho {
		padding: 12px 16px 0;
	}
	.titulo-pequeno {
		margin: 0;
		font-size: 14px;
		font-weight: 600;
		color: var(--texto-suave);
	}
	.descricao {
		margin: 0;
		font-size: 13px;
		line-height: 1.45;
		color: var(--texto-suave);
	}

	/* A barra fina fica à vista: escondida, em tela larga nada dizia
	   que a régua rolava. Arrastar com o mouse também rola
	   (rolagemHorizontal), daí o cursor de mão. */
	.meses {
		display: flex;
		gap: 8px;
		width: min(100%, 720px);
		margin: 0 auto;
		overflow-x: auto;
		padding: 8px 12px;
		scrollbar-width: thin;
		cursor: grab;
		-webkit-user-select: none;
		user-select: none;
	}
	.meses:active {
		cursor: grabbing;
	}
	.meses .chip {
		flex: none;
	}

	.dias {
		list-style: none;
		margin: 0;
		padding: 12px 16px 32px;
		display: grid;
		gap: 10px;
	}
	.contagem {
		padding-bottom: 6px;
		font-size: 14px;
		font-weight: 600;
		color: var(--texto-suave);
	}

	/* Cartao de dia (cartao_de_dia.dart): padding 14/12/14/4,
	   hoje com fio primary cheio de 1.6. */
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
	.dia.hoje {
		border: 1.6px solid var(--metal);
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
		transition: background-color 200ms cubic-bezier(0.33, 1, 0.68, 1), color 200ms cubic-bezier(0.33, 1, 0.68, 1);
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
	/* bodyMedium do dia: desfaz o labelSmall global de .rotulo, cuja
	   caixa-alta vazava para o resumo do dia. */
	.rotulo {
		transition: color 200ms cubic-bezier(0.33, 1, 0.68, 1);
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
	.convite {
		position: fixed;
		left: 16px;
		right: 16px;
		bottom: calc(96px + env(safe-area-inset-bottom));
		z-index: 11;
		display: flex;
		align-items: center;
		gap: 8px;
		width: min(calc(100% - 32px), 688px);
		margin: 0 auto;
		padding: 8px 8px 8px 16px;
		border: 1px solid var(--traco);
		border-radius: 12px;
		background: var(--superficie-alta);
		color: var(--texto);
		font-size: 14px;
	}
	.convite p {
		flex: 1;
		margin: 0;
	}
	.convite-fechar {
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
	.convite-fechar:hover {
		background: rgb(from var(--metal) r g b / 0.05);
	}
	@media (prefers-reduced-motion: reduce) {
		.chevron {
			transition: none;
		}
	}
</style>
