import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import test from 'node:test';

const ler = (caminho) => readFileSync(new URL(caminho, import.meta.url), 'utf8');

test('textos baixados ficam no cache que a atualização do app não apaga', () => {
	// Escolher qualquer cache tabernaculo-* caía no do build, que o
	// service worker apaga depois de duas versões.
	const secoes = ler('../src/lib/SecoesOffline.svelte');
	assert.match(secoes, /return caches\.open\('tabernaculo-textos'\);/);
	assert.doesNotMatch(secoes, /startsWith\('tabernaculo-'\)/);
	assert.match(ler('../src/service-worker/index.ts'), /chave !== 'tabernaculo-textos'/);
});
