import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import test from 'node:test';

const biblioteca = readFileSync(
	new URL('../src/routes/biblioteca/+page.svelte', import.meta.url),
	'utf8'
);
const hoje = readFileSync(new URL('../src/routes/hoje/+page.svelte', import.meta.url), 'utf8');

test('botão no topo, ao lado da lupa, alterna lista e blocos em todas', () => {
	// Na barra de cima, antes da lupa: na linha da busca da estante
	// parecia valer só para aquela seção.
	assert.ok(
		biblioteca.indexOf("aria-label={emBlocos ? 'Ver em lista' : 'Ver em blocos'}") <
			biblioteca.indexOf('aria-label="Buscar"'),
		'botão de blocos antes da lupa, no topo'
	);
	assert.equal(
		biblioteca.match(/aria-label=\{emBlocos \? 'Ver em lista' : 'Ver em blocos'\}/g).length,
		1
	);
	assert.match(biblioteca, /aria-label=\{emBlocos \? 'Ver em lista' : 'Ver em blocos'\}/);
	assert.match(biblioteca, /tabernaculo:biblioteca-em-blocos/);
	assert.match(biblioteca, /"em-blocos": emBlocos/);
	assert.match(biblioteca, /\.lista-obras\.em-blocos \{[^}]*grid-template-columns/);
});

test('Hoje sem conta não põe a leitura em absoluto sobre os cartões', () => {
	assert.doesNotMatch(hoje, /\.leitura-hoje\.sem-conta \.leitura-visivel \{[^}]*position: absolute/);
	assert.match(hoje, /\.leitura-hoje\.sem-conta \.progresso \{\s*visibility: hidden;/);
});
