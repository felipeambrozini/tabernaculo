import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import test from 'node:test';
import { diaLocal, duracaoDaAberturaCompleta, esperaDaAbertura } from '../src/lib/abertura.ts';

test('primeira vez do dia espera a abertura inteira', () => {
	assert.equal(duracaoDaAberturaCompleta, 1500);
	assert.equal(esperaDaAbertura(null, '2026-12-30', 200, false), duracaoDaAberturaCompleta - 200);
	assert.equal(
		esperaDaAbertura('2026-12-29', '2026-12-30', 0, false),
		duracaoDaAberturaCompleta
	);
});

test('nas próximas do dia a abertura sai rápida', () => {
	assert.equal(esperaDaAbertura('2026-12-30', '2026-12-30', 200, false), 0);
});

test('menos movimento nunca espera, e carregamento lento não espera de novo', () => {
	assert.equal(esperaDaAbertura(null, '2026-12-30', 200, true), 0);
	assert.equal(esperaDaAbertura(null, '2026-12-30', duracaoDaAberturaCompleta + 500, false), 0);
});

test('dia local, não UTC: virada do dia no fuso de quem usa', () => {
	assert.equal(diaLocal(new Date(2026, 11, 30, 23, 59)), '2026-12-30');
	assert.equal(diaLocal(new Date(2027, 0, 1, 0, 1)), '2027-01-01');
});

test('abertura nunca trava: saída de emergência no fim da animação', () => {
	const html = readFileSync(new URL('../src/app.html', import.meta.url), 'utf8');
	assert.match(html, /getElementById\('carregando'\)\?\.remove\(\);[\s\S]*?\}, 1500\);/);
});

test('navegação é rede primeiro, para o HTML velho não travar a abertura', () => {
	const sw = readFileSync(new URL('../src/service-worker.ts', import.meta.url), 'utf8');
	const navegacao = sw.indexOf("evento.request.mode === 'navigate'");
	const cachePrimeiro = sw.indexOf('const guardado = await cache.match(evento.request);', navegacao);
	assert.ok(navegacao > -1 && cachePrimeiro > navegacao);
	assert.match(sw.slice(navegacao, cachePrimeiro), /await fetch\(evento\.request\)/);
});
