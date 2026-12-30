import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import test from 'node:test';

const canon = JSON.parse(
	await readFile(new URL('../src/lib/gerado/canon.json', import.meta.url), 'utf8')
);
const catalogo = JSON.parse(
	await readFile(new URL('../src/lib/gerado/catalogo.json', import.meta.url), 'utf8')
);
const cronograma = JSON.parse(
	await readFile(new URL('../src/lib/gerado/cronograma.json', import.meta.url), 'utf8')
);

test('cânon completo com 66 livros e 1189 capítulos', () => {
	assert.equal(canon.length, 66);
	assert.equal(
		canon.reduce((total, livro) => total + livro.capitulos, 0),
		1189
	);
});

test('estante pública com 48 obras, 38 Livros e 10 Sermões', () => {
	assert.equal(catalogo.length, 48);
	assert.equal(catalogo.filter((obra) => obra.secao === 'livros').length, 38);
	assert.equal(catalogo.filter((obra) => obra.secao === 'sermoes').length, 10);
});

test('cronograma anual com 365 dias', () => {
	assert.equal(cronograma.length, 365);
});
