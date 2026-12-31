import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import test from 'node:test';

const dados = readFileSync(new URL('../src/lib/dados.ts', import.meta.url), 'utf8');
const devocional = readFileSync(new URL('../src/lib/Devocional.svelte', import.meta.url), 'utf8');
const promessa = JSON.parse(readFileSync(new URL('../../assets/devocionais/promessas/31-12.json', import.meta.url), 'utf8'));

test('Promessas de 31-12 tem versículo base, como no original', () => {
	assert.equal(promessa.referencia, 'Salmo 73:24');
	assert.match(promessa.versiculo, /guiarás com o teu conselho/);
});

test('Salmo no singular resolve e a epígrafe não depende só dos pares', () => {
	assert.match(dados, /item\.slug === 'salmos' && nome === 'salmo'/);
	assert.match(devocional, /pares\[leitura\]\?\.length/);
	assert.match(devocional, /in:troca=\{\{ y: 0 \}\}/);
});
