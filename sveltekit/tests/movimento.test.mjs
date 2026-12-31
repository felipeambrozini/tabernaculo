import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import test from 'node:test';

const ler = (caminho) => readFile(new URL(caminho, import.meta.url), 'utf8');

test('blocos de movimento existem com a gramática do DESIGN', async () => {
	const movimento = await ler('../src/lib/movimento.ts');
	assert.match(movimento, /prefers-reduced-motion/);
	assert.match(movimento, /export function troca/);
	assert.match(movimento, /export function altura/);
	assert.match(movimento, /export function pulsoDaReferencia/);
	assert.match(movimento, /ehViradaDeCapitulo/);

	for (const bloco of [
		'MarcaDeLido',
		'Celebracao',
		'NumeroQueConta',
		'ProgressoFino',
		'Capa',
		'Parallax'
	]) {
		const fonte = await ler(`../src/lib/${bloco}.svelte`);
		assert.ok(fonte.length > 200, bloco);
	}

	const marca = await ler('../src/lib/MarcaDeLido.svelte');
	assert.match(marca, /350/);
	const celebracao = await ler('../src/lib/Celebracao.svelte');
	assert.match(celebracao, /650/);
	assert.match(celebracao, /length: 14/);
});

test('rota direcional, capa voando e capítulo parado', async () => {
	const layout = await ler('../src/routes/+layout.svelte');
	assert.match(layout, /onNavigate/);
	assert.match(layout, /startViewTransition/);
	assert.match(layout, /ehViradaDeCapitulo\(de, para\)/);
	assert.match(layout, /data-capa-voando/);
	assert.match(layout, /viewTransitionName/);

	const css = await ler('../src/app.css');
	assert.match(css, /::view-transition-old\(root\)/);
	assert.match(css, /data-sentido='ida'/);
	assert.match(css, /data-sentido='volta'/);
});

test('folhas, diálogos, tema, chip e reduzido no CSS global', async () => {
	const css = await ler('../src/app.css');
	assert.match(css, /dialog\[open\]/);
	assert.match(css, /dialog\[open\]\.saindo/);
	assert.match(css, /dialog::backdrop/);
	assert.match(css, /@property --fundo/);
	assert.match(css, /\.chip \{[^}]*transition:/s);
	assert.match(css, /@media \(prefers-reduced-motion: reduce\) \{[^}]*animation-duration: 0\.01ms/s);
	assert.match(css, /\.pulso-referencia/);
});

test('sino de conclusão só ao marcar', async () => {
	const sons = await ler('../src/lib/sons.ts');
	assert.match(sons, /export function sinoDeConclusao/);
	assert.match(sons, /659\.25/);
	assert.match(sons, /880/);

	const estado = await ler('../src/lib/estado.ts');
	assert.match(estado, /if \(lido\) sinoDeConclusao\(\)/);
	const planos = await ler('../src/lib/planos.ts');
	assert.match(planos, /if \(lido\) sinoDeConclusao\(\)/);
	const livros = await ler('../src/lib/livros.ts');
	assert.match(livros, /if \(marcar\) sinoDeConclusao\(\)/);
});

test('pontinhos sobem e typewriter sem streaming', async () => {
	const conversas = await ler('../src/routes/conversas/+page.svelte');
	assert.match(conversas, /animation: pontinho 900ms/);
	assert.match(conversas, /translateY\(-4px\)/);
	assert.match(conversas, /trechosRecebidos <= 1/);
	assert.match(conversas, /duracaoDoTypewriter/);
});
