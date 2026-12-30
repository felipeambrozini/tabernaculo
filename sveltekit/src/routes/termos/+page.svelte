<script lang="ts">
	import Barra from '#lib/Barra.svelte';
	import { observarRecursosDoApp } from '#lib/recursos.ts';

	// Termos de serviço (termos.dart): índice com rolagem até a seção e
	// as nove seções, com as variantes sem chat quando as Conversas
	// estão desligadas no painel.
	let chat = $state(true);
	$effect(() => observarRecursosDoApp((r) => (chat = r.conversasAtivas !== false)));
	const emailDeContato = (import.meta.env.VITE_EMAIL_DE_CONTATO as string | undefined) ?? '';

	const indice = [
		'O serviço',
		'Conta e conteúdo do usuário',
		'Idade mínima',
		'Uso aceitável',
		'Isenção de responsabilidade',
		'Encerramento',
		'Alterações',
		'Lei e foro',
		'Contato'
	];
	function idDaSecao(titulo: string): string {
		return titulo
			.normalize('NFD')
			.replace(/[\u0300-\u036f]/g, '')
			.toLowerCase()
			.replace(/[^a-z0-9]+/g, '-');
	}
	function rolarAte(titulo: string) {
		const alvo = document.getElementById(idDaSecao(titulo));
		if (!alvo) return;
		const reduzir = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
		alvo.scrollIntoView({ behavior: reduzir ? 'auto' : 'smooth' });
		alvo.focus({ preventScroll: true });
	}
</script>

<svelte:head>
	<title>Termos de serviço | Tabernáculo</title>
	<meta name="description" content="Termos de uso do Tabernáculo." />
</svelte:head>

<Barra titulo="Termos de serviço" voltar="/hoje" />
<article class="pagina texto">
	<h2 class="display">Termos de serviço</h2>
	<hr class="filete64" />
	<p>
		Ao usar este aplicativo você concorda com o que segue. Ele é gratuito, sem anúncio e mantido
		por uma única pessoa como projeto pessoal.
	</p>
	<p class="indice-titulo">Nesta página</p>
	<nav class="indice" aria-label="Nesta página">
		{#each indice as titulo (titulo)}
			<button class="botao-quieto" type="button" onclick={() => rolarAte(titulo)}>{titulo}</button>
		{/each}
	</nav>

	<section id={idDaSecao('O serviço')} tabindex="-1">
		<h3>O serviço</h3>
		<p>
			{#if chat}
				O aplicativo oferece Bíblia, devocionais, plano de leitura, notas, busca, leitura em voz
				alta e conversas com personas de inteligência artificial. Como o projeto é mantido por uma
				pessoa só, o serviço pode falhar ou ficar fora do ar de vez em quando, e o conteúdo pode
				mudar ou ser descontinuado a qualquer momento, sem aviso prévio.
			{:else}
				O aplicativo oferece Bíblia, devocionais, plano de leitura, notas, busca e leitura em voz
				alta. Como o projeto é mantido por uma pessoa só, o serviço pode falhar ou ficar fora do
				ar de vez em quando, e o conteúdo pode mudar ou ser descontinuado a qualquer momento, sem
				aviso prévio.
			{/if}
		</p>
	</section>

	<section id={idDaSecao('Conta e conteúdo do usuário')} tabindex="-1">
		<h3>Conta e conteúdo do usuário</h3>
		<p>
			{#if chat}
				Ler não exige conta. Guardar o cronograma, os planos, o progresso dos livros, os favoritos
				e as notas exige entrar com uma conta Google ou Apple, que também sincroniza as conversas
				na nuvem. Você é responsável pelo conteúdo que escreve em anotações e conversas. Planos de
				leitura compartilhados expõem o progresso a quem participa do mesmo plano.
			{:else}
				Ler não exige conta. Guardar o cronograma, os planos, o progresso dos livros, os favoritos
				e as notas exige entrar com uma conta Google ou Apple. Você é responsável pelo conteúdo que
				escreve em anotações. Planos de leitura compartilhados expõem o progresso a quem participa
				do mesmo plano.
			{/if}
		</p>
	</section>

	<section id={idDaSecao('Idade mínima')} tabindex="-1">
		<h3>Idade mínima</h3>
		<p>
			As conversas com inteligência artificial são só para maiores de 18 anos, por exigência dos
			termos do serviço de inteligência artificial usado. O restante do aplicativo pode ser usado
			por menores de 18 anos com o acompanhamento dos pais ou responsáveis.
		</p>
	</section>

	<section id={idDaSecao('Uso aceitável')} tabindex="-1">
		<h3>Uso aceitável</h3>
		<p>
			O aplicativo não deve ser usado para fins ilegais, para tentar comprometer sua segurança ou a
			de terceiros, nem para automatizar acesso em volume que sobrecarregue a infraestrutura do
			serviço.
		</p>
	</section>

	<section id={idDaSecao('Isenção de responsabilidade')} tabindex="-1">
		<h3>Isenção de responsabilidade</h3>
		<p>
			O conteúdo é fornecido "como está". As respostas das conversas e os comentários e introduções
			da Bíblia de Estudo são escritos com inteligência artificial, podem conter erros e não
			substituem orientação pastoral, médica ou psicológica. O criador não se responsabiliza por
			decisões tomadas com base no que está no aplicativo, nem por perdas decorrentes de
			indisponibilidade do serviço.
		</p>
	</section>

	<section id={idDaSecao('Encerramento')} tabindex="-1">
		<h3>Encerramento</h3>
		<p>
			Você pode parar de usar o aplicativo e apagar sua conta a qualquer momento, como descrito na
			política de privacidade. O criador pode encerrar o serviço ou contas que violem estes termos.
		</p>
	</section>

	<section id={idDaSecao('Alterações')} tabindex="-1">
		<h3>Alterações</h3>
		<p>
			Estes termos podem ser atualizados; o uso continuado do aplicativo após uma mudança implica
			aceitação da nova versão.
		</p>
	</section>

	<section id={idDaSecao('Lei e foro')} tabindex="-1">
		<h3>Lei e foro</h3>
		<p>
			Estes termos seguem as leis do Brasil. Fica eleito o foro da comarca de Campinas, SP, para
			resolver qualquer questão sobre eles, sem prejuízo do direito de quem usa o aplicativo de
			recorrer ao foro do próprio domicílio.
		</p>
	</section>

	<section id={idDaSecao('Contato')} tabindex="-1">
		<h3>Contato</h3>
		<p>
			{#if emailDeContato}
				Dúvidas sobre estes termos podem ser enviadas para
				<a href="mailto:{emailDeContato}">{emailDeContato}</a>.
			{:else}
				Dúvidas sobre estes termos podem ser enviadas pelos canais listados em Sobre.
			{/if}
		</p>
	</section>
</article>

<style>
	.texto {
		padding: 16px 20px 120px;
	}
	.display {
		font-size: 28px;
		font-weight: 700;
		line-height: 1.25;
	}
	.filete64 {
		width: 64px;
		height: 2px;
		border: 0;
		border-radius: 1px;
		background: linear-gradient(90deg, var(--metal), var(--traco));
		margin: 8px 0 16px;
	}
	p {
		margin: 0 0 16px;
		font-size: 17px;
		line-height: 1.7;
	}
	.indice-titulo {
		margin-bottom: 4px;
		font-size: 14px;
		font-weight: 600;
		color: var(--metal-claro);
	}
	.indice {
		display: flex;
		flex-wrap: wrap;
		gap: 4px;
		margin-bottom: 8px;
	}
	section {
		margin-top: 32px;
		scroll-margin-top: 72px;
		outline: none;
	}
	section h3 {
		margin: 0 0 10px;
		font-size: 19px;
	}
	a {
		color: var(--metal-claro);
	}
</style>
