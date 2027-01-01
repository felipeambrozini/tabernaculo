<script lang="ts">
	// Folha de ajustes inteira (folha_de_ajustes.dart do Flutter), na
	// mesma ordem: o que se ajusta na leitura (tamanho do texto,
	// aparência, animação de abertura, palavras de Deus em vermelho,
	// comentário junto do texto, navegação e ouvir em sequência), o
	// filete, o que é do app inteiro (lembretes, áudio offline, textos
	// offline) e Sobre e
	// ajuda, com Administração só para a conta do dono.
	import { base } from '#lib/base.ts';
	import Icone from '#lib/Icone.svelte';
	import Lembretes from '#lib/Lembretes.svelte';
	import SecoesOffline from '#lib/SecoesOffline.svelte';
	import {
		aplicarPreferencias,
		escalasDeLeitura,
		gravarPreferencias,
		lerPreferencias,
		rotulosDeEscala,
		type Preferencias
	} from '#lib/preferencias.ts';
	import {
		chaveDaDuracaoDaAbertura,
		chaveDoModoDaAbertura,
		modoDaAbertura,
		modosDaAbertura,
		type ModoDaAbertura
	} from '#lib/abertura.ts';
	import { contaConfigurada, ehConvidado, lerRecursos, observarUsuario } from '#lib/conta.ts';
	import { reduzMovimento } from '#lib/movimento.ts';
	import { conversasForaDoMenu, definirConversasForaDoMenu } from '#lib/estado.ts';

	type ModoDoTema = 'sistema' | 'claro' | 'escuro';
	let folha: HTMLDialogElement | undefined = $state();
	let tema = $state<ModoDoTema>('sistema');
	let abertura = $state<ModoDaAbertura>('primeira-do-dia');
	let aberturaLonga = $state(true);
	let prefs = $state<Preferencias>({
		escalaDeLeitura: 1.0,
		letraVermelha: true,
		comentarioNoTexto: false,
		reproducaoContinua: false,
		setasDoRodape: true
	});
	let toque = $state(false);
	// Interruptores do painel (config/recursos): padrão ligado, como no
	// ConfigAdmin do Flutter, até o documento chegar.
	let comentarioAtivo = $state(true);
	let ouvirAtivo = $state(true);
	let interpreteAtivo = $state(true);
	let ehAdmin = $state(false);
	let resumoLembretes = $state('Avisar no horário do devocional');
	let lembretesAtivos = $state(false);
	let lembretesAbertos = $state(false);
	let avisoSetas = $state('');
	let foraDoMenu = $state(false);
	let semLimite = $state(false);

	// A preferência gravada pousa no <html> já na montagem, para a
	// leitura atrás da folha nascer no tamanho e nas cores escolhidos.
	$effect(() => {
		// Ler de volta o estado recém-gravado dentro do próprio efeito o
		// fazia se disparar sem parar (objeto novo a cada volta), até
		// estourar a profundidade e cair na página de erro: a tela
		// ficava eternamente em "Redirecionando…". A cópia local quebra
		// o ciclo.
		const lidas = lerPreferencias();
		prefs = lidas;
		aplicarPreferencias(lidas);
		toque = window.matchMedia('(pointer: coarse)').matches;
		if (contaConfigurada) {
			lerRecursos()
				.then((recursos) => {
					comentarioAtivo = recursos.comentarioNoCapituloAtivo !== false;
					ouvirAtivo = recursos.ouvirTextosAtivo !== false;
					interpreteAtivo = recursos.interpreteAtivo !== false;
				})
				.catch(() => {});
			let cancelar: (() => void) | undefined;
			observarUsuario((usuario) => {
				ehAdmin = usuario?.email?.trim().toLowerCase() === 'felipe.anegrini@gmail.com';
				semLimite = ehAdmin;
				if (usuario?.email && !ehAdmin) {
					ehConvidado(usuario.email)
						.then((v) => (semLimite = v))
						.catch(() => {});
				}
			})
				.then((fn) => (cancelar = fn))
				.catch(() => {});
			return () => cancelar?.();
		}
	});

	function abrirAjustes() {
		const modo = document.documentElement.dataset.modoTema;
		tema = modo === 'claro' || modo === 'escuro' ? modo : 'sistema';
		try {
			abertura = modoDaAbertura(localStorage.getItem(chaveDoModoDaAbertura));
			aberturaLonga = localStorage.getItem(chaveDaDuracaoDaAbertura) !== 'curta';
		} catch {
			abertura = 'primeira-do-dia';
		}
		prefs = lerPreferencias();
		// Lembretes abertos de saída só com eles ligados, como o
		// initiallyExpanded do Flutter.
		lembretesAbertos = lembretesAtivos;
		foraDoMenu = conversasForaDoMenu();
		avisoSetas = '';
		folha?.showModal();
	}

	function escolherTema(modo: ModoDoTema, evento?: MouseEvent) {
		tema = modo;
		const raiz = document.documentElement;
		const resolvido =
			modo === 'sistema'
				? window.matchMedia('(prefers-color-scheme: light)').matches
					? 'claro'
					: 'escuro'
				: modo;
		const aplicar = () => {
			raiz.dataset.modoTema = modo;
			raiz.dataset.theme = resolvido;
			localStorage.setItem('tabernaculo-tema', modo);
			document
				.querySelector('meta[name="theme-color"]')
				?.setAttribute('content', resolvido === 'claro' ? '#F7F1E3' : '#2E1B10');
		};
		// Tema que escorre (Felipe, 01/01/2027): o tema novo se espalha
		// em círculo a partir do botão tocado, em 300 ms. Sem suporte ou
		// com movimento reduzido, troca na hora, como antes.
		const comTransicao = document as Document & {
			startViewTransition?: (troca: () => void) => { finished: Promise<void> };
		};
		if (!evento || resolvido === raiz.dataset.theme || reduzMovimento() || !comTransicao.startViewTransition) {
			aplicar();
			return;
		}
		const caixa = (evento.currentTarget as HTMLElement).getBoundingClientRect();
		raiz.style.setProperty('--tema-x', `${caixa.left + caixa.width / 2}px`);
		raiz.style.setProperty('--tema-y', `${caixa.top + caixa.height / 2}px`);
		raiz.classList.add('tema-escorrendo');
		comTransicao
			.startViewTransition(aplicar)
			.finished.finally(() => raiz.classList.remove('tema-escorrendo'));
	}

	// Como o tema, a abertura é escolha do aparelho, fora das
	// preferências de leitura: quem a lê é o app.html e o layout, na
	// próxima abertura do app.
	function escolherAbertura(modo: ModoDaAbertura) {
		abertura = modo;
		try {
			localStorage.setItem(chaveDoModoDaAbertura, modo);
		} catch {}
	}

	function escolherDuracaoDaAbertura(longa: boolean) {
		aberturaLonga = longa;
		try {
			localStorage.setItem(chaveDaDuracaoDaAbertura, longa ? 'longa' : 'curta');
		} catch {}
	}

	function mudarPrefs(mudanca: Partial<Preferencias>) {
		prefs = { ...prefs, ...mudanca };
		gravarPreferencias(prefs);
	}

	function mudarSetas(novo: boolean) {
		mudarPrefs({ setasDoRodape: novo });
		// Ao esconder, avisa do que fica para virar o capítulo, como o
		// mostrarAviso do Flutter.
		avisoSetas = novo
			? ''
			: toque
				? 'Setas escondidas. Para virar o capítulo, deslize o dedo para o lado.'
				: 'Setas escondidas. Para virar o capítulo sem elas: setas do teclado, Enter ou espaço.';
	}
</script>

<button class="icone" type="button" aria-label="Ajustes e ajuda" title="Ajustes e ajuda" onclick={abrirAjustes}>
	<Icone nome="sliders" tamanho={24} />
</button>

<dialog
	class="folha"
	bind:this={folha}
	aria-label="Ajustes e ajuda"
	onclick={(evento) => {
		if (evento.target === folha) folha?.close();
	}}
>
	<span class="alca" aria-hidden="true"></span>

	<h2 class="folha-titulo primeira">Tamanho do texto</h2>
	<div class="modos">
		{#each escalasDeLeitura as escala, indice (escala)}
			<button
				class="chip"
				type="button"
				aria-pressed={prefs.escalaDeLeitura === escala}
				onclick={() => mudarPrefs({ escalaDeLeitura: escala })}
			>
				{rotulosDeEscala[indice]}
			</button>
		{/each}
	</div>
	<p class="amostra" style="font-size: {17 * prefs.escalaDeLeitura}px">
		O texto de leitura fica deste tamanho.
	</p>

	<h2 class="folha-titulo">Aparência</h2>
	<div class="modos">
		<button class="chip" type="button" aria-pressed={tema === 'sistema'} onclick={(evento) => escolherTema('sistema', evento)}>Automático</button>
		<button class="chip" type="button" aria-pressed={tema === 'claro'} onclick={(evento) => escolherTema('claro', evento)}>Claro</button>
		<button class="chip" type="button" aria-pressed={tema === 'escuro'} onclick={(evento) => escolherTema('escuro', evento)}>Escuro</button>
	</div>

	<h2 class="folha-titulo">Animação de abertura</h2>
	<div class="modos">
		{#each modosDaAbertura as opcao (opcao.modo)}
			<button
				class="chip"
				type="button"
				aria-pressed={abertura === opcao.modo}
				onclick={() => escolherAbertura(opcao.modo)}
			>
				{opcao.rotulo}
			</button>
		{/each}
	</div>
	{#if ehAdmin}
	<div class="modos">
		<button class="chip" type="button" aria-pressed={aberturaLonga} onclick={() => escolherDuracaoDaAbertura(true)}>10 segundos</button>
		<button class="chip" type="button" aria-pressed={!aberturaLonga} onclick={() => escolherDuracaoDaAbertura(false)}>1,5 segundo</button>
	</div>
	{/if}

	<label class="interruptor">
		<span class="linha-texto">
			<span class="linha-titulo">Palavras de Deus em vermelho</span>
			<span class="linha-sub">
				Na Bíblia, as falas de Deus Pai, de Jesus e do Espírito Santo aparecem em vermelho.
			</span>
		</span>
		<input
			type="checkbox"
			role="switch"
			checked={prefs.letraVermelha}
			onchange={(evento) => mudarPrefs({ letraVermelha: evento.currentTarget.checked })}
		/>
	</label>

	{#if comentarioAtivo}
		<label class="interruptor">
			<span class="linha-texto">
				<span class="linha-titulo">Comentário junto do texto</span>
				<span class="linha-sub">
					Mostra o comentário no estilo de Spurgeon abaixo de cada versículo. Desligado, ele fica
					ao tocar no versículo.
				</span>
			</span>
			<input
				type="checkbox"
				role="switch"
				checked={prefs.comentarioNoTexto}
				onchange={(evento) => mudarPrefs({ comentarioNoTexto: evento.currentTarget.checked })}
			/>
		</label>
	{/if}

	<h2 class="folha-titulo">Navegação</h2>
	<label class="interruptor">
		<span class="linha-texto">
			<span class="linha-titulo">Setas para virar o capítulo</span>
			<span class="linha-sub">
				{#if toque}
					Os botões ‹ › no rodapé da Bíblia e dos livros. Sem elas, deslize o dedo para o lado para
					virar o capítulo. Com leitor de tela, deixe ligadas.
				{:else}
					Os botões ‹ › no rodapé da Bíblia e dos livros. Sem elas, o teclado vira o capítulo:
					setas esquerda e direita, Enter ou espaço.
				{/if}
			</span>
		</span>
		<input
			type="checkbox"
			role="switch"
			checked={prefs.setasDoRodape}
			onchange={(evento) => mudarSetas(evento.currentTarget.checked)}
		/>
	</label>
	{#if avisoSetas}
		<p class="aviso" aria-live="polite">{avisoSetas}</p>
	{/if}

	{#if ouvirAtivo}
		<label class="interruptor">
			<span class="linha-texto">
				<span class="linha-titulo">Ouvir capítulos em sequência</span>
				<span class="linha-sub">
					Ao terminar um capítulo da Bíblia, o próximo começa sozinho. Desligado, cada capítulo
					termina em silêncio.
				</span>
			</span>
			<input
				type="checkbox"
				role="switch"
				checked={prefs.reproducaoContinua}
				onchange={(evento) => mudarPrefs({ reproducaoContinua: evento.currentTarget.checked })}
			/>
		</label>
	{/if}

	<hr class="filete-metal filete-folha" />

	<details class="expansivel" bind:open={lembretesAbertos}>
		<summary>
			<span class="expansivel-icone"><Icone nome="bell" tamanho={18} /></span>
			<span class="linha-texto">
				<span class="linha-titulo">Lembretes</span>
				<span class="linha-sub">{resumoLembretes}</span>
			</span>
			<span class="expansivel-seta"><Icone nome="chevronDown" tamanho={18} /></span>
		</summary>
		<div class="expansivel-corpo">
			<h3 class="secao-titulo">Lembretes</h3>
			<Lembretes
				aoResumir={(resumo, ativo) => {
					resumoLembretes = resumo;
					lembretesAtivos = ativo;
				}}
			/>
		</div>
	</details>

	<SecoesOffline {ouvirAtivo} {interpreteAtivo} />

	{#if foraDoMenu && !semLimite}
		<button
			class="item-folha item-botao"
			type="button"
			onclick={() => {
				folha?.close();
				definirConversasForaDoMenu(false);
				foraDoMenu = false;
			}}
		>
			<span class="item-icone"><Icone nome="comments" tamanho={20} /></span>
			<span class="item-texto"><span class="item-titulo">Devolver Conversas ao menu</span></span>
		</button>
	{/if}

	<h2 class="folha-titulo">Sobre e ajuda</h2>
	<nav aria-label="Sobre e ajuda">
		<a class="item-folha" href="{base}/sobre" onclick={() => folha?.close()}>
			<span class="item-icone"><Icone nome="circleInfo" tamanho={20} /></span>
			<span class="item-texto">
				<span class="item-titulo">Sobre</span>
				<span class="item-sub">Fontes do texto, canais e privacidade</span>
			</span>
		</a>
		<a class="item-folha" href="{base}/faq" onclick={() => folha?.close()}>
			<span class="item-icone"><Icone nome="circleQuestion" tamanho={20} /></span>
			<span class="item-texto"><span class="item-titulo">Perguntas frequentes</span></span>
		</a>
		<a class="item-folha" href="{base}/privacidade" onclick={() => folha?.close()}>
			<span class="item-icone"><Icone nome="shieldHalved" tamanho={20} /></span>
			<span class="item-texto"><span class="item-titulo">Política de privacidade</span></span>
		</a>
		{#if ehAdmin}
			<a class="item-folha" href="{base}/admin" onclick={() => folha?.close()}>
				<span class="item-icone"><Icone nome="screwdriverWrench" tamanho={20} /></span>
				<span class="item-texto">
					<span class="item-titulo">Administração</span>
					<span class="item-sub">Recursos e acessos ao chat</span>
				</span>
			</a>
		{/if}
	</nav>
</dialog>

<style>
	.icone {
		flex: none;
		display: grid;
		place-items: center;
		width: 48px;
		height: 48px;
		border: 0;
		border-radius: 999px;
		background: transparent;
		color: var(--metal);
		cursor: pointer;
		-webkit-tap-highlight-color: transparent;
		transition: background-color 140ms ease-out;
	}
	.icone:hover { background: rgb(from var(--metal) r g b / 0.05); }
	.icone:focus-visible { background: rgb(from var(--metal) r g b / 0.08); outline: 1px solid var(--metal); outline-offset: -1px; }
	.icone:active { background: rgb(from var(--metal) r g b / 0.16); }
	/* Folha de baixo (bottomSheetTheme): superfície do cartão, só o
	   topo arredondado em 14, alça de arraste do Material. Teto de
	   9/16 da tela, como a folha sem isScrollControlled do Flutter: o
	   conteúdo rola o que não couber em vez de crescer até a tela
	   inteira no celular. */
	.folha {
		position: fixed;
		inset: auto 0 0;
		width: min(100%, 720px);
		max-height: calc(100dvh * 9 / 16);
		margin: 0 auto;
		padding: 8px 20px calc(8px + env(safe-area-inset-bottom));
		border: 0;
		border-radius: 14px 14px 0 0;
		background: var(--superficie);
		color: var(--texto);
		overflow-y: auto;
	}
	.folha::backdrop {
		background: rgb(0 0 0 / 0.5);
	}
	.alca {
		display: block;
		width: 32px;
		height: 4px;
		margin: 0 auto 8px;
		border-radius: 2px;
		background: var(--texto-suave);
		opacity: 0.4;
	}
	.folha-titulo {
		margin: 24px 0 12px;
		font-size: 19px;
	}
	.folha-titulo.primeira {
		margin-top: 8px;
	}
	.secao-titulo {
		margin: 24px 0 4px;
		font-size: 19px;
	}
	.modos {
		display: flex;
		flex-wrap: wrap;
		gap: 8px;
		padding: 8px 0;
	}
	/* Amostra do tamanho escolhido (bodyLarge escalado). */
	.amostra {
		margin: 12px 0 4px;
		line-height: 1.6;
	}
	.filete-folha {
		width: 64px;
		margin: 24px 0 0;
	}
	.aviso {
		margin: 4px 0 8px;
		font-size: 14px;
		line-height: 1.45;
		color: var(--texto-suave);
	}

	/* SwitchListTile da folha, e o cabeçalho do ExpansionTile. */
	.interruptor {
		display: flex;
		align-items: center;
		gap: 16px;
		min-height: 56px;
		padding: 8px 0;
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
	.expansivel > summary {
		display: flex;
		align-items: center;
		gap: 16px;
		min-height: 56px;
		padding: 8px 0;
		border-radius: 12px;
		cursor: pointer;
		list-style: none;
	}
	.expansivel > summary::-webkit-details-marker { display: none; }
	.expansivel > summary:hover { background: rgb(from var(--metal) r g b / 0.05); }
	.expansivel-icone {
		flex: none;
		display: grid;
		place-items: center;
		width: 24px;
		color: var(--metal);
	}
	.expansivel-seta {
		flex: none;
		display: grid;
		place-items: center;
		color: var(--texto-suave);
		transition: transform 0.14s ease-out;
	}
	.expansivel[open] > summary .expansivel-seta { transform: rotate(180deg); }
	.expansivel-corpo { padding-bottom: 8px; }

	.item-folha {
		display: flex;
		align-items: center;
		gap: 16px;
		min-height: 56px;
		padding: 8px 0;
		border-radius: 12px;
		color: var(--texto);
		text-decoration: none;
	}
	.item-botao {
		width: 100%;
		border: 0;
		background: transparent;
		font: inherit;
		text-align: left;
		cursor: pointer;
	}
	.item-folha:hover {
		background: rgb(from var(--metal) r g b / 0.05);
	}
	.item-folha:active {
		background: rgb(from var(--metal) r g b / 0.12);
	}
	.item-icone {
		flex: none;
		display: grid;
		place-items: center;
		width: 24px;
		color: var(--metal);
	}
	.item-texto {
		flex: 1;
		display: grid;
		min-width: 0;
	}
	.item-titulo {
		font-size: 16px;
		line-height: 1.45;
	}
	.item-sub {
		font-size: 14px;
		line-height: 1.45;
		color: var(--texto-suave);
	}

	/* O efeito das escolhas na leitura atrás da folha, pelos atributos
	   que preferencias.ts pousa no <html>: a escala multiplica o texto
	   corrido (versículos, devocional e .leitura), a letra vermelha
	   apaga, o comentário some de baixo do versículo e as setas do
	   rodapé saem. */
	:global(:root .versiculos p),
	:global(:root .texto p),
	:global(:root .versiculo-interprete),
	:global(:root .leitura) {
		font-size: calc(17px * var(--escala-leitura, 1)) !important;
	}
	:global(:root[data-letra-vermelha='false'] .fala-divina) {
		color: inherit !important;
	}
	:global(:root[data-comentario-no-texto='false'] .versiculos > aside.comentario) {
		display: none !important;
	}
	:global(:root[data-setas-do-rodape='false'] .barra-de-capitulo) {
		display: none !important;
	}
	@media (prefers-reduced-motion: reduce) {
		.interruptor input,
		.interruptor input::after,
		.expansivel-seta {
			transition: none;
		}
	}
</style>
