<script lang="ts">
	import { base } from '#lib/base.ts';
	import { buscarJson, catalogo, chaveDoDia, livroPorSlug, obraPorSlug, planoAnualPorChave, planoDoDia, resolverReferencia } from '#lib/dados.ts';
	import { alternarDiaLido, chaveDeLeitura, copiaPlanosLocal, diaFoiLido, diasLidosNoAno, planoAnualDoAno } from '#lib/estado.ts';
	import { diasDoPlano } from '#lib/planos.ts';
	import { observarUsuario, type Usuario } from '#lib/conta.ts';
	import { observarRecursosDoApp, type Recursos } from '#lib/recursos.ts';
	import { instalacaoDisponivel, instalarComoApp, observarInstalacao } from '#lib/instalacao.ts';
	import Icone from '#lib/Icone.svelte';
	import Ajustes from '#lib/Ajustes.svelte';
	import Esqueleto from '#lib/Esqueleto.svelte';

	type Leitura = { referencia: string; versiculo: string; devocional: string; titulo?: string };
	type ManhaNoite = { manha: Leitura; noite: Leitura };
	type Promessa = Leitura & { titulo: string };
	type Interprete = {
		manha: { titulo: string; referencia: string };
		noite: { titulo: string; referencia: string };
	};

	const hoje = new Date();
	const chave = chaveDoDia(hoje);
	let chavePlanoAnual = $state(planoAnualDoAno(hoje.getFullYear()));
	const plano = $derived(planoDoDia(hoje, chavePlanoAnual));
	const planoAnual = $derived(planoAnualPorChave(chavePlanoAnual));
	const periodo = hoje.getHours() < 18 ? 'manha' : 'noite';
	const saudacao =
		hoje.getHours() < 6 ? 'Boa noite' : hoje.getHours() < 12 ? 'Bom dia' : hoje.getHours() < 18 ? 'Boa tarde' : 'Boa noite';
	// dataLonga do Flutter: "30 de dezembro", sem o dia da semana.
	const meses = [
		'janeiro', 'fevereiro', 'março', 'abril', 'maio', 'junho',
		'julho', 'agosto', 'setembro', 'outubro', 'novembro', 'dezembro'
	];
	const dataLonga = `${hoje.getDate()} de ${meses[hoje.getMonth()]}`;
	let devocional = $state<Leitura | null>(null);
	let promessa = $state<Promessa | null>(null);
	let interprete = $state<Interprete | null>(null);
	let usuario = $state<Usuario | null>(null);
	// Até a conta responder quem é, a Hoje mostra o esqueleto: sem isto,
	// quem está logado vê o layout de sem conta (Entrar, sem foto nem
	// progresso) a cada recarga, até o Firebase confirmar a sessão.
	let contaConhecida = $state(false);
	let lidos = $state(0);
	let diaLido = $state(false);
	let avisoEntrar = $state(false);
	let carregando = $state(true);
	let erro = $state('');
	let tentativa = $state(0);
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
	let planosEmAndamento = $state<{ id: string; titulo: string; lidos: number; total: number; proximo: number }[]>([]);
	let livrosEmLeitura = $state<{ slug: string; titulo: string; capitulo: number; capitulos: number }[]>([]);
	$effect(() => {
		ajudaDispensada = localStorage.getItem('tabernaculo:ajuda-dispensada') === '1';
		const copia = copiaPlanosLocal();
		planosEmAndamento = copia.planos.flatMap((plano) => {
			const total = diasDoPlano(plano).length;
			const lidos = copia.planos_lidos[plano.id] ?? [];
			if (!lidos.length || lidos.length >= total) return [];
			const proximo = Array.from({ length: total }, (_, i) => i + 1).find((dia) => !lidos.includes(dia)) ?? total;
			return [{ id: plano.id, titulo: plano.titulo, lidos: lidos.length, total, proximo }];
		});
		livrosEmLeitura = catalogo.flatMap((obra) => {
			const capitulo = Number(localStorage.getItem(`tabernaculo:livro:${obra.slug}`) ?? 0);
			return capitulo > 0 ? [{ slug: obra.slug, titulo: obra.titulo, capitulo, capitulos: obra.capitulos }] : [];
		});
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

	$effect(() => {
		let cancelar: (() => void) | undefined;
		observarUsuario((atual) => { usuario = atual; contaConhecida = true; chavePlanoAnual = planoAnualDoAno(hoje.getFullYear()); }).then((fn) => (cancelar = fn));
		// Se a conta nunca responder, o esqueleto não pode prender a
		// página: depois de 4s ela abre como sem conta.
		const limite = setTimeout(() => (contaConhecida = true), 4000);
		return () => {
			cancelar?.();
			clearTimeout(limite);
		};
	});

	$effect(() => {
		void tentativa;
		chavePlanoAnual = planoAnualDoAno(hoje.getFullYear());
		lidos = diasLidosNoAno(ano, chavePlanoAnual);
		if (plano) diaLido = diaFoiLido(chaveDeLeitura(ano, plano.date, chavePlanoAnual));
		carregando = true;
		erro = '';
		let vivo = true;
		Promise.all([
			buscarJson<ManhaNoite>(`/dados/devocionais/manha_noite/${chave}.json`),
			buscarJson<Promessa>(`/dados/devocionais/promessas/${chave}.json`),
			buscarJson<Interprete>(`/dados/devocionais/interprete/${chave}.json`).catch(() => null)
		])
			.then(([mn, pr, inter]) => {
				if (!vivo) return;
				devocional = mn[periodo];
				promessa = pr;
				interprete = inter;
				carregando = false;
			})
			.catch(() => {
				if (!vivo) return;
				carregando = false;
				erro = 'Não foi possível carregar as leituras de hoje.';
			});
		return () => {
			vivo = false;
		};
	});

	// Marcar como lido: com conta alterna o dia do plano; sem conta o dia
	// nunca aparece lido e o toque convida a entrar, como no Flutter.
	function alternarLido() {
		if (!plano) return;
		if (!usuario) {
			avisoEntrar = true;
			return;
		}
		diaLido = alternarDiaLido(chaveDeLeitura(ano, plano.date, chavePlanoAnual));
		lidos = diasLidosNoAno(ano, chavePlanoAnual);
	}

	// textoCorrido do Flutter: o texto inteiro numa linha só; o corte em
	// cinco linhas e o desvanecimento são do desenho, não do texto.
	function textoCorrido(texto: string): string {
		return texto.replace(/\s+/g, ' ').trim();
	}

	// Referência por extenso, Salmo no singular (nomeNaReferencia do
	// Flutter); passagem que o canon não resolve segue como veio.
	function referenciaPorExtenso(referencia: string): string {
		return referencia
			.split('; ')
			.map((passagem) => {
				const resolvida = resolverReferencia(passagem);
				if (!resolvida) return passagem;
				const nome = resolvida.livro.nome === 'Salmos' ? 'Salmo' : resolvida.livro.nome;
				const resto = passagem.match(/\d+:\d.*$/)?.[0] ?? String(resolvida.capitulo);
				return `${nome} ${resto}`;
			})
			.join('; ');
	}

	function linkDaReferencia(referencia: string): string {
		const resolvida = resolverReferencia(referencia);
		return resolvida
			? `${base}/biblia/${resolvida.livro.slug}/${resolvida.capitulo}${resolvida.versiculo ? `?v=${resolvida.versiculo}` : ''}`
			: `${base}/biblia`;
	}

	// Faixa.divididaPorCapitulo: cada capítulo ganha o seu botão.
	const capitulosDeHoje = $derived.by(() => {
		if (!plano) return [];
		const botoes: { slug: string; nome: string; capitulo: number }[] = [];
		for (const faixa of plano.ranges) {
			const livro = livroPorSlug(faixa.book);
			if (!livro) continue;
			for (let capitulo = faixa.fromChapter; capitulo <= faixa.toChapter; capitulo++) {
				botoes.push({ slug: livro.slug, nome: livro.nome, capitulo });
			}
		}
		return botoes;
	});

	const primeiroNome = $derived(usuario?.nome?.trim().split(/\s+/)[0] ?? null);
</script>

<svelte:head>
	<title>Hoje | Tabernáculo</title>
	<meta property="og:title" content="Hoje | Tabernáculo" />
</svelte:head>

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
	     data longa, Entrar para quem não entrou e ajustes no fim. -->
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
		<div class="saudacao">
			<h1>{primeiroNome ? `${saudacao}, ${primeiroNome}` : saudacao}</h1>
			<p class="data">{dataLonga}</p>
		</div>
		{#if !usuario}
			<a class="botao entrar" href="{base}/perfil">
				<Icone nome="rightToBracket" tamanho={16} />
				Entrar
			</a>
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
	{/if}

	{#if ajudaDispensada && podeInstalar && !instalarDispensado}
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

	{#if plano && recursos.cronogramaAtivo !== false}
		<!-- TabernaculoCartaoLeituraProgresso: filete, título, rótulo do dia,
		     um botão secundário por capítulo e o progresso do ano. -->
		<section class={["cartao", "leitura-hoje", { "sem-conta": !usuario }]} aria-labelledby="leitura">
			<div class="leitura-visivel">
				<hr class="filete-metal" />
				<h2 id="leitura">Leitura de hoje</h2>
				<p class="rotulo-leitura">{plano.label}</p>
				<div class="espaco"></div>
				<div class="faixas">
					{#each capitulosDeHoje as faixa}
						<a class="botao faixa" href="{base}/biblia/{faixa.slug}/{faixa.capitulo}">
							<Icone nome="bookBible" tamanho={17} />
							{faixa.nome} {faixa.capitulo}
						</a>
					{/each}
				</div>
				<div class="espaco"></div>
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
						onclick={alternarLido}
					>
						<Icone nome={usuario && diaLido ? 'circleCheck' : 'circle'} tamanho={14} />
						{usuario && diaLido ? 'Dia lido' : 'Marcar como lido'}
					</button>
					{#if avisoEntrar && !usuario}
						<span class="aviso-entrar" aria-live="polite">
							Entre para marcar a leitura
							<a href="{base}/perfil">Entrar</a>
						</span>
					{/if}
				</div>
			</div>
			<!-- Sem conta o progresso não aparece, mas guarda a altura: o
			     cartão fica do tamanho do de quem tem conta, com os blocos
			     visíveis espalhados por ela. -->
			<div class="progresso" aria-hidden={!usuario} inert={!usuario}>
				<hr class="filete-metal" />
				<div class="progresso-linha">
					<p class="progresso-rotulo">Progresso do ano</p>
					<p class="progresso-conta"><strong>{lidos}</strong> <span>de {totalDias} dias</span></p>
				</div>
				<div class="trilho" role="progressbar" aria-label="Progresso do ano" aria-valuenow={Math.round((lidos / totalDias) * 100)} aria-valuemin="0" aria-valuemax="100">
					<div class="preenchido" style="width: {Math.round((lidos / totalDias) * 100)}%"></div>
				</div>
			</div>
		</section>
	{/if}

	{#if recursos.planoPersonalizadoAtivo !== false && planosEmAndamento.length}
		<section class="cartao previa" aria-labelledby="planos-andamento">
			<div class="cartao-cabecalho"><h2 id="planos-andamento">Planos em andamento</h2></div>
			{#each planosEmAndamento as plano (plano.id)}
				<p><a href="{base}/plano/{plano.id}"><strong>{plano.titulo}</strong></a><br />
				<span class="suave">Próximo: dia {plano.proximo} · {plano.lidos} de {plano.total} dias</span></p>
			{/each}
		</section>
	{/if}

	<!-- TabernaculoPreviaDaLeitura em destaque: a leitura da hora ganha o
	     filete sob o título. -->
	{#if devocional && recursos[periodo === 'manha' ? 'manhaAtivo' : 'noiteAtivo'] !== false}
		<section class="cartao previa" aria-labelledby="devocional">
			<div class="cartao-cabecalho">
				<h2 id="devocional">Devocional {periodo === 'manha' ? 'da manhã' : 'da noite'}</h2>
				<span class="acessorio"><Icone nome={periodo === 'manha' ? 'sun' : 'moon'} tamanho={20} /></span>
			</div>
			<hr class="filete-metal" />
			{#if devocional.titulo}
				<p class="titulo-leitura">{devocional.titulo}</p>
			{/if}
			<p class="epigrafe">
				<span class="epigrafe-texto">"{devocional.versiculo}" </span><a class="epigrafe-referencia" href={linkDaReferencia(devocional.referencia)} aria-label="Abrir {referenciaPorExtenso(devocional.referencia)} na Bíblia">{referenciaPorExtenso(devocional.referencia)}</a>
			</p>
			<p class="trecho">{textoCorrido(devocional.devocional)}</p>
			<div class="ler-tudo">
				<a class="botao-quieto" href="{base}/devocional?leitura={periodo}">
					<Icone nome="arrowRight" tamanho={16} />
					Ler tudo
				</a>
			</div>
		</section>
	{:else}
		<!-- Carregando e erro mantêm o cartão da prévia, com Tentar de novo. -->
		<section class="cartao previa" aria-labelledby="devocional">
			<div class="cartao-cabecalho">
				<h2 id="devocional">Devocional {periodo === 'manha' ? 'da manhã' : 'da noite'}</h2>
				<span class="acessorio"><Icone nome={periodo === 'manha' ? 'sun' : 'moon'} tamanho={20} /></span>
			</div>
			<hr class="filete-metal" />
			{#if erro}
				<p class="carregando" role="alert">{erro}</p>
				<div class="ler-tudo">
					<button class="botao-quieto" type="button" onclick={() => tentativa++}>Tentar de novo</button>
				</div>
			{:else}
				<Esqueleto linhas={4} />
			{/if}
		</section>
	{/if}

	{#if interprete && recursos.interpreteAtivo !== false}
		<section class="cartao previa" aria-labelledby="interprete">
			<div class="cartao-cabecalho">
				<h2 id="interprete">O Intérprete {periodo === 'manha' ? 'da manhã' : 'da noite'}</h2>
				<span class="acessorio"><Icone nome={periodo === 'manha' ? 'sun' : 'moon'} tamanho={20} /></span>
			</div>
			<p class="titulo-leitura">{interprete[periodo].titulo}</p>
			<p class="referencia-interprete">
				{#each interprete[periodo].referencia.split('; ') as passagem, indice}
					{#if indice > 0}<br />{/if}<a
						class="epigrafe-referencia"
						href={linkDaReferencia(passagem)}
						aria-label="Abrir {referenciaPorExtenso(passagem)} na Bíblia"
						>{referenciaPorExtenso(passagem)}</a
					>
				{/each}
			</p>
			<div class="ler-tudo">
				<a class="botao-quieto" href="{base}/devocional?leitura={periodo}&livro=interprete">
					<Icone nome="arrowRight" tamanho={16} />
					Ler tudo
				</a>
			</div>
		</section>
	{/if}

	{#if promessa && recursos.promessasAtivo !== false}
		<section class="cartao previa" aria-labelledby="promessa">
			<div class="cartao-cabecalho">
				<h2 id="promessa">Promessas de Deus</h2>
				<span class="acessorio"><Icone nome="dove" tamanho={20} /></span>
			</div>
			<p class="titulo-leitura">{promessa.titulo}</p>
			<p class="epigrafe">
				<span class="epigrafe-texto">"{promessa.versiculo}" </span><a class="epigrafe-referencia" href={linkDaReferencia(promessa.referencia)} aria-label="Abrir {referenciaPorExtenso(promessa.referencia)} na Bíblia">{referenciaPorExtenso(promessa.referencia)}</a>
			</p>
			<p class="trecho">{textoCorrido(promessa.devocional)}</p>
			<div class="ler-tudo">
				<a class="botao-quieto" href="{base}/devocional?leitura=promessas">
					<Icone nome="arrowRight" tamanho={16} />
					Ler tudo
				</a>
			</div>
		</section>
	{/if}
	{#if usuario && recursos.bibliotecaAtiva !== false && livrosEmLeitura.length}
		<section class="cartao previa" aria-labelledby="seus-livros">
			<div class="cartao-cabecalho"><h2 id="seus-livros">Seus livros</h2></div>
			{#each livrosEmLeitura as livro (livro.slug)}
				<p><a href="{base}/biblioteca/{livro.slug}/{livro.capitulo}"><strong>{livro.titulo}</strong></a><br />
				<span class="suave">Capítulo {livro.capitulo} de {livro.capitulos}</span></p>
			{/each}
		</section>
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
	.saudacao {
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

	/* TabernaculoCartaoDeInstalar. */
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

	/* Cartão da leitura de hoje: padding de 20. */
	.leitura-hoje {
		position: relative;
		padding: 20px;
	}
	.espaco {
		display: none;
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
	.aviso-entrar {
		display: inline-flex;
		align-items: center;
		gap: 8px;
		font-size: 13px;
		color: var(--texto-suave);
	}
	.aviso-entrar a {
		color: var(--metal-claro);
		font-weight: 600;
	}
	/* Sem conta: o progresso invisível define a altura e os blocos
	   visíveis se espalham por ela, sem vazio morto embaixo. */
	.leitura-hoje.sem-conta .progresso {
		visibility: hidden;
	}
	.leitura-hoje.sem-conta .leitura-visivel {
		position: absolute;
		inset: 20px;
		display: flex;
		flex-direction: column;
		align-items: flex-start;
	}
	.leitura-hoje.sem-conta .espaco {
		display: block;
		flex: 1;
	}
	.leitura-hoje.sem-conta .faixas {
		margin-top: 0;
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
	.progresso {
		margin-top: 14px;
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
	.trilho {
		height: 6px;
		margin-top: 8px;
		border-radius: 3px;
		background: var(--superficie-alta);
		overflow: hidden;
	}
	.preenchido {
		height: 100%;
		background: var(--metal);
		transition: width 0.25s ease-out;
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
		font-size: 15px;
		font-style: italic;
		line-height: 1.6;
		color: var(--metal-claro);
	}
	/* Sublinhada sempre, sem letter-spacing, como no Flutter. */
	.epigrafe-referencia {
		font-size: 14px;
		font-weight: 600;
		line-height: 1.6;
		text-transform: uppercase;
		color: var(--metal-claro);
		text-decoration: underline;
	}
	.trecho {
		margin: 0;
		font-size: 15px;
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
		.preenchido {
			transition: none;
		}
	}
</style>
