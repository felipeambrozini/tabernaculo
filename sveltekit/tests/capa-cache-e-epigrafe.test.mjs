import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import test from 'node:test';
const sw = readFileSync(new URL('../src/service-worker/index.ts', import.meta.url), 'utf8');
const dev = readFileSync(new URL('../src/lib/Devocional.svelte', import.meta.url), 'utf8');
const hoje = readFileSync(new URL('../src/routes/hoje/+page.svelte', import.meta.url), 'utf8');
test('capas e textos atualizam por trás do cache', () => {
	assert.match(sw, /ehTexto[\s\S]*waitUntil/);
});
test('livro do Devocional não mexe ao rolar', () => {
	assert.doesNotMatch(dev, /Parallax/);
});
test('espaço entre a aspa final e a referência', () => {
	assert.match(dev, /\.epigrafe-referencia \{\s*margin-left/);
	assert.match(hoje, /\.epigrafe-referencia \{\s*margin-left/);
});
