import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import test from 'node:test';

const voz = readFileSync(new URL('../src/lib/voz.ts', import.meta.url), 'utf8');
const player = readFileSync(new URL('../src/lib/Player.svelte', import.meta.url), 'utf8');

test('pausa do app só arma a bandeira com o áudio tocando', () => {
	// Pausar quem já está pausado não gera evento: a bandeira armada
	// engolia a pausa seguinte do usuário e o player não voltava mais.
	assert.match(voz, /encerrando = !elemento\.paused;/);
	assert.doesNotMatch(voz, /encerrando = true;/);
});

test('parado por baixo do estado, o toque retoma em vez de pausar o nada', () => {
	assert.match(voz, /if \(elemento\.paused\) await retomar\(elemento\);/);
});

test('erro no meio deixa a sessão pausada e retomável', () => {
	assert.match(voz, /pausado: true,\s*\n\s*preparando: false,\s*\n\s*erro: 'Não foi possível tocar o áudio/);
	assert.match(voz, /elemento\.load\(\);/);
});

test('ampulheta anima a areia caindo e vira no fim, igual ao Flutter', () => {
	assert.match(player, /hourglassStart/);
	assert.match(player, /hourglassHalf/);
	assert.match(player, /hourglassEnd/);
	assert.match(player, /@keyframes ampulheta-virar/);
	assert.match(player, /rotate\(180deg\)/);
});

test('rótulo do player encolhe até caber em vez de cortar', () => {
	assert.match(player, /encolherParaCaber/);
	assert.match(player, /\{#key visivel\}/);
});
