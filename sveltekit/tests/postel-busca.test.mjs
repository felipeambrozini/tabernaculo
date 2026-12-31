import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import test from 'node:test';

// O resolvedor vive em dados.ts (com imports de JSON gerado); aqui a
// regra Postel é conferida no texto e os exemplos, no cânon gerado.
const dados = readFileSync(new URL('../src/lib/dados.ts', import.meta.url), 'utf8');
const canon = JSON.parse(
	readFileSync(new URL('../src/lib/gerado/canon.json', import.meta.url), 'utf8')
);

test('Postel descola letra de número e jo é João', () => {
	assert.match(dados, /replace\(\/\(\[a-z\]\)\(\\d\)\/g/);
	const jo = canon.find((l) => l.abrev.toLowerCase() === 'jo');
	assert.equal(jo.slug, 'joao');
	for (const [abrev, slug] of [['jn', 'jonas'], ['jl', 'joel'], ['js', 'josue']]) {
		assert.equal(canon.find((l) => l.abrev.toLowerCase() === abrev)?.slug, slug);
	}
	assert.equal(canon.find((l) => l.slug === 'salmos').capitulos, 150);
	assert.equal(canon.find((l) => l.abrev.replace(/\s/g, '').toLowerCase() === '1co').slug, '1corintios');
});
