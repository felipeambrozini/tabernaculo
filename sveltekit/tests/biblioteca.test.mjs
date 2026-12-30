import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import test from 'node:test';

const biblioteca = readFileSync(
	new URL('../src/routes/biblioteca/+page.svelte', import.meta.url),
	'utf8'
);
const hoje = readFileSync(new URL('../src/routes/hoje/+page.svelte', import.meta.url), 'utf8');

test('botão ao lado da busca alterna lista e blocos, guardando a escolha', () => {
	assert.match(biblioteca, /aria-label=\{emBlocos \? 'Ver em lista' : 'Ver em blocos'\}/);
	assert.match(biblioteca, /tabernaculo:biblioteca-em-blocos/);
	assert.match(biblioteca, /"em-blocos": emBlocos/);
	assert.match(biblioteca, /\.lista-obras\.em-blocos \{[^}]*grid-template-columns/);
});

test('Hoje sem conta não põe a leitura em absoluto sobre os cartões', () => {
	assert.doesNotMatch(hoje, /\.leitura-hoje\.sem-conta \.leitura-visivel \{[^}]*position: absolute/);
	assert.match(hoje, /\.leitura-hoje\.sem-conta \.progresso \{\s*visibility: hidden;/);
});
