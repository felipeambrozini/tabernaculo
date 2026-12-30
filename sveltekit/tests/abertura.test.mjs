import assert from 'node:assert/strict';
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
