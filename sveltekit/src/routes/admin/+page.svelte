<script lang="ts">
	import Barra from '#lib/Barra.svelte';
	import { base } from '#lib/base.ts';
	import { goto } from '$app/navigation';
	import Icone from '#lib/Icone.svelte';
	import Candeia from '#lib/Candeia.svelte';
	import {
		adicionarConvidado,
		gravarRecurso,
		migrarConvidados,
		observarConvidados,
		observarRecursos,
		observarUsuario,
		removerConvidado,
		validarEmailConvidado,
		type Usuario
	} from '#lib/conta.ts';

	// Painel admin: os mesmos 13 interruptores do Flutter, gravando em
	// config/recursos, e o acesso ilimitado liberado pelo e-mail no
	// documento privado privado/acessoIlimitado, que só o dono e o servidor
	// leem. Para o dono nada muda: a pessoa entra em contato, paga, e ele
	// libera pelo e-mail dela aqui, tenha ela conta ou não. Só a conta do
	// dono vê e entra; o firestore.rules barra o resto.
	const EMAIL_DO_ADMIN = 'felipe.anegrini@gmail.com';

	type Interruptor = {
		campo: string;
		titulo: string;
		subtitulo: string;
		rotuloDeErro: string;
		padrao: boolean;
	};

	// Campo ausente no documento vale o padrão do ConfigAdmin: ligado,
	// exceto loginAppleAtivo e recursosExtrasAtivo, que começam desligados.
	const INTERRUPTORES: Interruptor[] = [
		{
			campo: 'conversasAtivas',
			titulo: 'Conversas (chat)',
			subtitulo: 'Interruptor geral: desligado, ninguém conversa.',
			rotuloDeErro: 'Conversas',
			padrao: true
		},
		{
			campo: 'planoPersonalizadoAtivo',
			titulo: 'Planos personalizados',
			subtitulo:
				'A aba Meus planos, no Plano e na Biblioteca, e a criação de planos próprios.',
			rotuloDeErro: 'Planos personalizados',
			padrao: true
		},
		{
			campo: 'cronogramaAtivo',
			titulo: 'Cronograma anual',
			subtitulo: 'A aba Cronograma dentro do Plano e a Leitura de hoje na Hoje.',
			rotuloDeErro: 'Cronograma',
			padrao: true
		},
		{
			campo: 'manhaAtivo',
			titulo: 'Devocional da manhã',
			subtitulo: 'A leitura Manhã no Devocional e na Hoje.',
			rotuloDeErro: 'Manhã',
			padrao: true
		},
		{
			campo: 'noiteAtivo',
			titulo: 'Devocional da noite',
			subtitulo: 'A leitura Noite no Devocional e na Hoje.',
			rotuloDeErro: 'Noite',
			padrao: true
		},
		{
			campo: 'promessasAtivo',
			titulo: 'Promessas de Deus',
			subtitulo: 'A leitura Promessas no Devocional e na Hoje.',
			rotuloDeErro: 'Promessas',
			padrao: true
		},
		{
			campo: 'ouvirTextosAtivo',
			titulo: 'Ouvir textos',
			subtitulo:
				'O botão Ouvir na Bíblia, no devocional, nas introduções e nos livros da Biblioteca.',
			rotuloDeErro: 'Ouvir textos',
			padrao: true
		},
		{
			campo: 'bibliotecaAtiva',
			titulo: 'Biblioteca',
			subtitulo: 'A aba Biblioteca e o último livro aberto na Hoje.',
			rotuloDeErro: 'Biblioteca',
			padrao: true
		},
		{
			campo: 'comentarioNoCapituloAtivo',
			titulo: 'Comentário no capítulo',
			subtitulo: 'A opção de ver o comentário de Spurgeon abaixo de cada versículo.',
			rotuloDeErro: 'Comentário no capítulo',
			padrao: true
		},
		{
			campo: 'loginAppleAtivo',
			titulo: 'Login com Apple',
			subtitulo:
				'A opção "Entrar com Apple" na folha de entrar. Precisa da assinatura do Apple Developer e da configuração no Firebase.',
			rotuloDeErro: 'Login com Apple',
			padrao: false
		},
		{
			campo: 'interpreteAtivo',
			titulo: 'O Intérprete',
			subtitulo: 'O bloco no Devocional, o cartão da Hoje e os dois lembretes.',
			rotuloDeErro: 'O Intérprete',
			padrao: true
		},
		{
			campo: 'bibliotecaDivididaAtivo',
			titulo: 'Biblioteca dividida',
			subtitulo:
				'Livros e Sermões em abas para todos. Desligado, os demais veem a Biblioteca de sempre; a sua conta vê a dividida.',
			rotuloDeErro: 'Biblioteca dividida',
			padrao: true
		},
		{
			campo: 'recursosExtrasAtivo',
			titulo: 'Recursos extras',
			subtitulo:
				'A revista e os sermões, quando entrarem no app. Desligado, só a sua conta vê.',
			rotuloDeErro: 'Recursos extras',
			padrao: false
		}
	];

	let usuario = $state<Usuario | null | undefined>(undefined);
	const ehAdmin = $derived(usuario?.email?.trim().toLowerCase() === EMAIL_DO_ADMIN);

	let recursos = $state<Record<string, unknown> | null>(null);
	let recursosFalhou = $state(false);
	let convidados = $state<string[] | null>(null);
	let convitesAntigos = $state<string[]>([]);
	let convidadosFalhou = $state(false);
	let salvando = $state<string[]>([]);
	let migrando = $state(false);
	let aviso = $state<{ texto: string; tentarDeNovo?: () => void } | null>(null);
	let emailNovo = $state('');
	let adicionando = $state(false);
	let erroDoEmail = $state('');

	// As listas antigas, de quando moravam no documento público
	// config/recursos: só servem para oferecer a migração para o documento
	// privado. Campo presente, mesmo vazio, já oferece: enquanto ele estiver
	// no documento público, a regra nova não deixa o painel gravar nada.
	function emailsLegadosDe(campo: string): string[] {
		const cru = recursos?.[campo];
		if (!Array.isArray(cru)) return [];
		const vistos = new Set<string>();
		for (const item of cru) {
			if (typeof item !== 'string') continue;
			const email = item.trim().toLowerCase();
			if (!email || !email.includes('@') || email.includes('/')) continue;
			vistos.add(email);
			if (vistos.size >= 5000) break;
		}
		return [...vistos].sort();
	}
	const emailsLegados = $derived(emailsLegadosDe('emailsComConversas'));
	const emailsLegadosPlanos = $derived(emailsLegadosDe('emailsComPlanos'));
	const temMigracao = $derived(
		(recursos !== null &&
			('emailsComConversas' in recursos || 'emailsComPlanos' in recursos)) ||
			convitesAntigos.length > 0
	);

	function valorDe(interruptor: Interruptor): boolean {
		const valor = recursos?.[interruptor.campo];
		return typeof valor === 'boolean' ? valor : interruptor.padrao;
	}

	$effect(() => {
		let cancelar: (() => void) | undefined;
		let vivo = true;
		observarUsuario((atual) => (usuario = atual)).then((fn) => {
			if (vivo) cancelar = fn;
			else fn();
		});
		return () => {
			vivo = false;
			cancelar?.();
		};
	});

	// Link direto de quem não é o dono volta para a Hoje, sem mostrar
	// o motivo (redirect do main.dart).
	$effect(() => {
		if (usuario !== undefined && !ehAdmin) {
			void goto(`${base}/hoje`, { replaceState: true });
		}
	});

	// As escutas do painel só abrem para o dono: nenhuma outra conta
	// consegue listar os convidados, e nem tenta.
	$effect(() => {
		if (!ehAdmin) return;
		let vivo = true;
		const cancelamentos: (() => void)[] = [];
		observarRecursos(
			(atual) => {
				recursos = atual;
				recursosFalhou = false;
			},
			() => (recursosFalhou = true)
		).then((fn) => (vivo ? cancelamentos.push(fn) : fn()));
		observarConvidados(
			(atual, antigos) => {
				convidados = atual;
				convitesAntigos = antigos;
				convidadosFalhou = false;
			},
			() => (convidadosFalhou = true)
		).then((fn) => (vivo ? cancelamentos.push(fn) : fn()));
		return () => {
			vivo = false;
			for (const cancelar of cancelamentos) cancelar();
		};
	});

	// Diálogo de confirmação do aviso.dart: Cancelar quieto, ação primária.
	let dialogo: HTMLDialogElement | undefined = $state();
	let pedido = $state<{ titulo: string; conteudo: string; rotulo: string } | null>(null);
	let resolver: ((pode: boolean) => void) | null = null;

	function confirmar(titulo: string, conteudo: string, rotulo: string): Promise<boolean> {
		pedido = { titulo, conteudo, rotulo };
		return new Promise((resolve) => {
			resolver = resolve;
			queueMicrotask(() => dialogo?.showModal());
		});
	}

	function responder(pode: boolean) {
		const resolve = resolver;
		resolver = null;
		dialogo?.close();
		resolve?.(pode);
	}

	async function alternar(interruptor: Interruptor, novo: boolean) {
		if (salvando.includes(interruptor.campo)) return;
		// Desligar o chat corta todas as contas na hora: o único gesto da
		// tela que pede confirmação antes, como no Flutter.
		if (interruptor.campo === 'conversasAtivas' && !novo) {
			const pode = await confirmar(
				'Desligar conversas?',
				'O chat com Spurgeon e com Felipe para em todas as contas na hora.',
				'Desligar'
			);
			if (!pode) return;
		}
		salvando = [...salvando, interruptor.campo];
		try {
			await gravarRecurso(interruptor.campo, novo);
			aviso = null;
		} catch {
			aviso = {
				texto: `${interruptor.rotuloDeErro}: não foi possível salvar.`,
				tentarDeNovo: () => alternar(interruptor, novo)
			};
		} finally {
			salvando = salvando.filter((campo) => campo !== interruptor.campo);
		}
	}

	async function migrar() {
		if (migrando) return;
		migrando = true;
		try {
			await migrarConvidados(emailsLegados, emailsLegadosPlanos, convitesAntigos);
			aviso = { texto: 'Acesso migrado para o documento privado.' };
		} catch {
			aviso = { texto: 'Não foi possível migrar. Tente de novo.' };
		} finally {
			migrando = false;
		}
	}

	async function adicionar(evento: SubmitEvent) {
		evento.preventDefault();
		if (adicionando) return;
		// Erro de digitação volta para o campo, como no Flutter.
		try {
			validarEmailConvidado(emailNovo);
		} catch (erro) {
			erroDoEmail = erro instanceof Error ? erro.message : 'Isto não parece um e-mail.';
			return;
		}
		adicionando = true;
		erroDoEmail = '';
		try {
			await adicionarConvidado(emailNovo);
			emailNovo = '';
			aviso = { texto: 'E-mail liberado' };
		} catch {
			aviso = { texto: 'Não foi possível adicionar. Tente de novo.' };
		} finally {
			adicionando = false;
		}
	}

	async function remover(email: string) {
		const pode = await confirmar(
			'Remover acesso?',
			`${email} volta a ter só as mensagens grátis.`,
			'Remover'
		);
		if (!pode) return;
		try {
			await removerConvidado(email);
			aviso = { texto: 'Acesso removido' };
		} catch {
			aviso = { texto: 'Não foi possível remover. Tente de novo.' };
		}
	}
</script>

<svelte:head>
	<title>Administração | Tabernáculo</title>
	<meta name="robots" content="noindex" />
</svelte:head>

<Barra titulo="Administração" voltar="/perfil" />
{#if usuario === undefined}
	<p class="verificando-conta" role="status">
		<Icone nome="hourglassStart" tamanho={16} />
		Verificando sua conta
	</p>
{:else}
	<div class="pagina painel">
		{#if !usuario}
			<section class="vazio">
				<span class="vazio-icone"><Icone nome="lock" tamanho={44} /></span>
				<h2>Entre para continuar</h2>
				<p>O painel admin exige a conta do dono logada.</p>
			</section>
		{:else if !ehAdmin}
			<section class="vazio">
				<span class="vazio-icone"><Icone nome="lock" tamanho={44} /></span>
				<h2>Acesso restrito</h2>
				<p>Esta conta não tem acesso ao painel admin.</p>
			</section>
		{:else}
			<h2 class="display">Administração</h2>
			<hr class="filete64" />
			<p class="estado">
				{#if recursos}
					Sincronizado com a nuvem. Mudar aqui vale na hora, sem reimplantar.
				{:else if recursosFalhou}
					Não foi possível carregar a configuração.
				{:else}
					Carregando a configuração...
				{/if}
			</p>
			<h3 class="secao">Recursos</h3>
			{#if !recursos && !recursosFalhou}
				<!-- Sem a configuração, os switches mostravam o padrão ligado
				     como se fosse o estado real. Sem ela, só a espera. -->
				<p class="espera" role="status" aria-label="Carregando">
					<Candeia />
				</p>
			{:else if recursos}
				{#each INTERRUPTORES as interruptor (interruptor.campo)}
					{const valor = $derived(valorDe(interruptor))}
					{const gravando = $derived(salvando.includes(interruptor.campo))}
					<label class="interruptor">
						<span class="interruptor-textos">
							<span class="interruptor-titulo">{interruptor.titulo}</span>
							<span class="interruptor-sub">{interruptor.subtitulo}</span>
						</span>
						{#if gravando}
							<span class="giro" role="status" aria-label="Salvando"></span>
						{/if}
						<input
							type="checkbox"
							checked={valor}
							disabled={gravando}
							onchange={(evento) => {
								// O switch só anda quando a nuvem confirma, como
								// no Flutter: até lá, volta ao valor atual.
								evento.currentTarget.checked = valor;
								alternar(interruptor, !valor);
							}}
						/>
					</label>
				{/each}
			{/if}

			<hr class="filete64 filete-secao" />
			{#if temMigracao}
				<p class="estado">
					As listas antigas de e-mail ainda estão fora do documento privado.
					Migrar leva cada e-mail liberado para lá e apaga as listas do
					documento público. Ninguém perde o acesso.
				</p>
				<p class="acao-migrar">
					<button class="botao botao-primario" type="button" disabled={migrando} onclick={migrar}>
						{migrando ? 'Migrando...' : 'Migrar para o documento privado'}
					</button>
				</p>
			{/if}

			{#if convidadosFalhou}
				<p class="convidados-erro">Não foi possível carregar os convidados.</p>
			{:else}
				<h3 class="secao">E-mails com conversas sem limite</h3>
				<p class="legenda">
					{#if convidados === null}
						Carregando os convidados...
					{:else if convidados.length === 0}
						Ninguém liberado ainda.
					{:else}
						{convidados.length}
						{convidados.length === 1 ? 'conta liberada' : 'contas liberadas'}.
					{/if}
				</p>
				<form class="adicionar" novalidate onsubmit={adicionar}>
					<span class="campo-email">
						<input
							class="campo"
							{@attach (campo) => campo.focus()}
							type="email"
							bind:value={emailNovo}
							disabled={adicionando}
							placeholder="alguem@exemplo.com"
							aria-label="E-mail para liberar"
							aria-invalid={erroDoEmail ? 'true' : undefined}
							autocomplete="email"
							autocapitalize="none"
							autocorrect="off"
							spellcheck="false"
						/>
						{#if erroDoEmail}<span class="erro-campo">{erroDoEmail}</span>{/if}
					</span>
					<button class="botao botao-primario" type="submit" disabled={adicionando}>
						{#if adicionando}
							<span class="giro giro-botao" role="status" aria-label="Adicionando"></span>
						{:else}
							Adicionar
						{/if}
					</button>
				</form>
				{#each convidados ?? [] as email (email)}
					<div class="convidado">
						<span class="convidado-icone"><Icone nome="circleUser" tamanho={20} /></span>
						<span class="convidado-email">{email}</span>
						<button
							class="remover"
							type="button"
							aria-label="Remover acesso de {email}"
							title="Remover acesso de {email}"
							onclick={() => remover(email)}
						>
							<Icone nome="trash" tamanho={20} />
						</button>
					</div>
				{/each}
			{/if}

			{#if aviso}
				<p class="aviso" aria-live="polite">
					<span>{aviso.texto}</span>
					{#if aviso.tentarDeNovo}
						<button class="botao-quieto" type="button" onclick={aviso.tentarDeNovo}>
							Tentar de novo
						</button>
					{/if}
				</p>
			{/if}
		{/if}
	</div>
{/if}

<dialog
	class="confirmacao"
	bind:this={dialogo}
	aria-label={pedido?.titulo}
	onclose={() => {
		if (resolver) responder(false);
	}}
	onclick={(evento) => {
		if (evento.target === dialogo) responder(false);
	}}
>
	{#if pedido}
		<h2>{pedido.titulo}</h2>
		<p>{pedido.conteudo}</p>
		<div class="confirmacao-acoes">
			<button class="botao-quieto" type="button" onclick={() => responder(false)}>
				Cancelar
			</button>
			<button class="botao botao-primario" type="button" onclick={() => responder(true)}>
				{pedido.rotulo}
			</button>
		</div>
	{/if}
</dialog>

<style>
	/* ListView do painel: respiro 20/16/20/40; os 80 a mais embaixo são
	   a barra de abas fixa, que no Flutter fica fora do corpo. Sem
	   cartão: os interruptores moram direto na página. */
	.painel {
		padding: 16px 20px 120px;
	}

	/* displayMedium: Cinzel 28/700 no primary. */
	.display {
		font-size: 28px;
		font-weight: 700;
		line-height: 1.25;
	}

	/* TabernaculoFilete de 64: 2px, gradiente primary para outline,
	   8 acima e 8 abaixo nesta tela. */
	.filete64 {
		width: 64px;
		height: 2px;
		border: 0;
		border-radius: 1px;
		background: linear-gradient(90deg, var(--metal), var(--traco));
		margin: 8px 0;
	}

	/* Antes dos convidados: 24 acima, 16 abaixo. */
	.filete-secao {
		margin: 24px 0 16px;
	}

	/* Estado da sincronização em bodySmall: 13 no apoio. */
	.estado {
		margin: 0;
		font-size: 13px;
		line-height: 1.45;
		color: var(--texto-suave);
	}

	/* headlineSmall: Cinzel 19/600, 16 depois do estado. */
	.secao {
		margin: 16px 0 0;
		font-size: 19px;
		font-weight: 600;
		line-height: 1.25;
	}

	.espera {
		display: grid;
		place-items: center;
		margin: 0;
		padding: 24px 0;
		color: var(--metal);
	}

	/* TabernaculoInterruptor: SwitchListTile sem contentPadding, título
	   16, subtítulo no apoio e o switch encostado à direita, sem fio
	   entre as linhas. */
	.interruptor {
		display: flex;
		justify-content: space-between;
		align-items: center;
		gap: 16px;
		min-height: 56px;
		padding: 8px 0;
		cursor: pointer;
		-webkit-tap-highlight-color: transparent;
	}

	.interruptor-textos {
		display: grid;
		gap: 2px;
		min-width: 0;
	}

	.interruptor-titulo {
		font-size: 16px;
		line-height: 1.35;
	}

	.interruptor-sub {
		font-size: 14px;
		line-height: 1.4;
		color: var(--texto-suave);
	}

	/* O giro de 20 do salvando, à esquerda do switch. */
	.giro {
		flex: none;
		width: 20px;
		height: 20px;
		border: 2px solid rgb(from var(--metal) r g b / 0.3);
		border-top-color: var(--metal);
		border-radius: 999px;
		animation: girar 0.8s linear infinite;
	}

	.giro-botao {
		border-color: rgb(from var(--sobre-botao) r g b / 0.35);
		border-top-color: var(--sobre-botao);
	}

	@keyframes girar {
		to {
			transform: rotate(360deg);
		}
	}

	/* Switch do Material 3: trilho de 52x32 em pílula; desligado no
	   surfaceContainerHighest com fio de 2 do apoio e botão de 16 no
	   apoio; ligado no primary com botão de 24 no onPrimary. */
	.interruptor input {
		position: relative;
		flex: none;
		width: 52px;
		height: 32px;
		margin: 0;
		appearance: none;
		-webkit-appearance: none;
		border: 2px solid var(--texto-suave);
		border-radius: 999px;
		background: var(--superficie-alta);
		cursor: pointer;
		transition: background-color 140ms ease-out, border-color 140ms ease-out;
	}

	.interruptor input::after {
		content: '';
		position: absolute;
		left: 6px;
		top: 6px;
		width: 16px;
		height: 16px;
		border-radius: 999px;
		background: var(--texto-suave);
		transition: left 140ms ease-out, top 140ms ease-out, width 140ms ease-out,
			height 140ms ease-out, background-color 140ms ease-out;
	}

	.interruptor input:checked {
		border-color: var(--metal);
		background: var(--metal);
	}

	.interruptor input:checked::after {
		left: 22px;
		top: 2px;
		width: 24px;
		height: 24px;
		background: var(--sobre-botao);
	}

	.interruptor input:focus-visible {
		outline: 2px solid var(--metal);
		outline-offset: 2px;
	}

	.interruptor input:disabled {
		cursor: default;
		opacity: 0.6;
	}

	.acao-migrar {
		margin: 8px 0 16px;
	}

	/* Legenda dos convidados em bodySmall, 4 depois do título. */
	.legenda {
		margin: 4px 0 0;
		font-size: 13px;
		line-height: 1.45;
		color: var(--texto-suave);
	}

	.convidados-erro {
		margin: 0;
		font-size: 15px;
		line-height: 1.45;
	}

	/* Campo e Adicionar na mesma linha, vão de 8, 8 depois da legenda. */
	.adicionar {
		display: flex;
		align-items: flex-start;
		gap: 8px;
		margin-top: 8px;
	}

	.campo-email {
		flex: 1;
		min-width: 0;
		display: grid;
		gap: 4px;
	}

	.erro-campo {
		font-size: 13px;
		line-height: 1.4;
		color: var(--carmim);
	}

	.adicionar .botao {
		flex: none;
		min-height: 52px;
	}

	/* Linha do convidado: ListTile sem contentPadding, ícone no primary,
	   lixeira à direita. */
	.convidado {
		display: flex;
		align-items: center;
		gap: 16px;
		min-height: 56px;
	}

	.convidado-icone {
		display: grid;
		place-items: center;
		color: var(--metal);
	}

	.convidado-email {
		flex: 1;
		min-width: 0;
		overflow-wrap: anywhere;
		font-size: 16px;
		line-height: 1.35;
	}

	.remover {
		flex: none;
		display: grid;
		place-items: center;
		width: 48px;
		height: 48px;
		border: 0;
		border-radius: 999px;
		background: transparent;
		color: var(--texto);
		cursor: pointer;
		-webkit-tap-highlight-color: transparent;
	}

	.remover:hover {
		background: rgb(from var(--metal) r g b / 0.05);
	}

	.remover:focus-visible {
		outline: 2px solid var(--metal);
		outline-offset: 2px;
	}

	.aviso {
		display: flex;
		align-items: center;
		gap: 8px;
		margin: 16px 0 0;
		font-size: 14px;
		line-height: 1.45;
		color: var(--texto-suave);
	}

	/* TabernaculoAvisoVazio do acesso: lock de 44 no outline, 16 até o
	   título headlineSmall, 8 até o detalhe bodySmall. */
	.vazio {
		display: grid;
		justify-items: center;
		align-content: center;
		min-height: calc(100dvh - 56px - 80px - 16px);
		padding: 32px;
		text-align: center;
	}

	.vazio-icone {
		display: grid;
		place-items: center;
		color: var(--traco);
	}

	.vazio h2 {
		margin-top: 16px;
		font-size: 19px;
		font-weight: 600;
		line-height: 1.25;
	}

	.vazio p {
		margin: 8px 0 0;
		font-size: 13px;
		line-height: 1.45;
		color: var(--texto-suave);
	}

	/* AlertDialog do confirmar: título, conteúdo e Cancelar + ação à
	   direita. */
	.confirmacao {
		width: min(calc(100% - 48px), 420px);
		padding: 24px;
		border: 0;
		border-radius: 14px;
		background: var(--superficie);
		color: var(--texto);
	}

	.confirmacao::backdrop {
		background: rgb(0 0 0 / 0.5);
	}

	.confirmacao h2 {
		margin: 0;
		font-size: 19px;
		font-weight: 600;
		line-height: 1.25;
	}

	.confirmacao p {
		margin: 16px 0 0;
		font-size: 15px;
		line-height: 1.5;
		color: var(--texto-suave);
	}

	.confirmacao-acoes {
		display: flex;
		justify-content: flex-end;
		gap: 8px;
		margin-top: 24px;
	}

	@media (prefers-reduced-motion: reduce) {
		.interruptor input,
		.interruptor input::after {
			transition: none;
		}

		.giro {
			animation: none;
		}
	}
</style>
