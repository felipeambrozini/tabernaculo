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
