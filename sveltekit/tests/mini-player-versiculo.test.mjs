import assert from 'node:assert/strict';
import { readFileSync, readdirSync } from 'node:fs';
import test from 'node:test';

test('tempos de todos os livros e trecho no player', () => {
	const arquivos = readdirSync(new URL('../dados-fonte/tempos/', import.meta.url));
	assert.equal(arquivos.length, 66);
	const salmos = JSON.parse(
		readFileSync(new URL('../dados-fonte/tempos/salmos.json', import.meta.url), 'utf8')
	);
	assert.equal(salmos['23'].length, 6);
	assert.deepEqual(salmos['23'][0], [4.09, 6.83]);
	const voz = readFileSync(new URL('../src/lib/voz.ts', import.meta.url), 'utf8');
	assert.match(voz, /export async function alternarTrecho/);
	assert.match(voz, /fimDoTrecho/);
});
