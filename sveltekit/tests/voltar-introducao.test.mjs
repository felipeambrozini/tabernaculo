import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import test from 'node:test';

test('voltar do sermão citado restaura a rolagem da introdução', async () => {
	const layout = await readFile(new URL('../src/routes/+layout.svelte', import.meta.url), 'utf8');
	// popstate não é mais excluído da restauração, e ela tenta de novo
	// enquanto o conteúdo assíncrono ainda não deu altura à página.
	assert.doesNotMatch(layout, /type === 'popstate'\) return/);
	assert.match(layout, /alcancavel/);
	const introducao = await readFile(
		new URL('../src/lib/IntroducaoDeLivro.svelte', import.meta.url),
		'utf8'
	);
	assert.match(introducao, /guardarRolagem/);
	assert.match(introducao, /alcancavel/);
});

test('sermão citado abre direto em consulta e volta à introdução', async () => {
	const citacoes = await readFile(new URL('../src/lib/citacoes.ts', import.meta.url), 'utf8');
	// Sem o salto do /consultar na pilha do histórico.
	assert.match(citacoes, /\/biblioteca\/\$\{destino\.obra\}\/\$\{destino\.capitulo\}\?consulta=1/);
	assert.doesNotMatch(citacoes, /\/consultar\//);
	const capitulo = await readFile(
		new URL('../src/routes/biblioteca/[obra]/[capitulo]/+page.svelte', import.meta.url),
		'utf8'
	);
	// Popstate decide pela URL de origem e a seta usa a origem guardada.
	assert.match(capitulo, /from\?\.url\.searchParams\.get\('consulta'\)/);
	assert.match(capitulo, /origemDaConsulta/);
	const layout = await readFile(new URL('../src/routes/+layout.svelte', import.meta.url), 'utf8');
	// Navegação cancelada não congela a transição de rota.
	assert.match(layout, /navegacao\.complete\.catch/);
});

test('sermão em consulta não fica aberto na aba Biblioteca', async () => {
	const layout = await readFile(new URL('../src/routes/+layout.svelte', import.meta.url), 'utf8');
	// Sair do capítulo em consulta de volta à introdução não grava o
	// sermão na memória da aba: tocar em Biblioteca depois cai onde
	// a pessoa estava, não no sermão citado.
	assert.match(
		layout,
		/from\.url\.searchParams\.get\('consulta'\) !== '1'\) memoriaDeAba\.set/
	);
});
