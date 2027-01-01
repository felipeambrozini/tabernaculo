import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import test from 'node:test';
import { enderecoGuardado } from '../src/lib/audio-guardado.ts';

const voz = readFileSync(new URL('../src/lib/voz.ts', import.meta.url), 'utf8');
const url = 'https://audio.exemplo/biblia/joao/3.mp3';

function comCache(t, guardados) {
	const antes = globalThis.caches;
	globalThis.caches = {
		open: async (nome) => {
			assert.equal(nome, 'tabernaculo-audios');
			return { match: async (chave) => guardados.get(chave) };
		}
	};
	t.after(() => (globalThis.caches = antes));
}

test('áudio baixado vira endereço local com o mesmo conteúdo', async (t) => {
	comCache(
		t,
		new Map([[url, new Response('som', { headers: { 'content-type': 'audio/mpeg' } })]])
	);
	const endereco = await enderecoGuardado(url);
	assert.match(endereco, /^blob:/);
	t.after(() => URL.revokeObjectURL(endereco));
	const resposta = await fetch(endereco);
	assert.equal(await resposta.text(), 'som');
	assert.equal(resposta.headers.get('content-type'), 'audio/mpeg');
});

test('sem download ou sem Cache Storage, segue pela internet', async (t) => {
	comCache(t, new Map());
	assert.equal(await enderecoGuardado(url), null);
	globalThis.caches = undefined;
	assert.equal(await enderecoGuardado(url), null);
});

test('todo áudio passa pelo carregar, que procura o baixado antes da rede', () => {
	assert.match(voz, /const fonte = \(await enderecoGuardado\(url\)\) \?\? url;/);
	assert.equal(voz.match(/\.src = /g).length, 1);
	assert.equal(voz.match(/await carregar\(/g).length, 3);
});

test('a posição do áudio anterior não vaza para o novo', () => {
	// O timeupdate da pausa pedida pelo app traz a posição velha: sem a
	// guarda ele encerrava o trecho do versículo sem tocar.
	assert.match(voz, /'timeupdate', \(\) => \{[^}]*if \(encerrando\) return;/);
});
