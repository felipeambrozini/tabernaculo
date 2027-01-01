import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import test from 'node:test';

const ler = (caminho) => readFile(new URL(caminho, import.meta.url), 'utf8');
const citacoes = await ler('../src/lib/citacoes.ts');
const titulos = JSON.parse(await ler('../src/lib/gerado/titulos-sermoes-citados.json'));

test('citação de sermão sublinha o título inteiro, com vírgula dentro dele', () => {
	// Introdução de Gênesis: a vírgula de "Cristo, o vencedor de
	// Satanás" cortava o link em "Sermão 1326: Cristo".
	assert.equal(titulos['1326'], 'Cristo, o vencedor de Satanás');
	assert.equal(titulos['542'], 'Paulo, a sua capa e os seus livros');
	assert.equal(titulos['1777'], 'A exaltação de Ester, ou: Quem sabe?');
	assert.equal(titulos['1500'], 'Número 1.500, ou Levantando a serpente de bronze');
	assert.match(citacoes, /titulosCitados\[achado\[1\]\]/);
	assert.match(citacoes, /paragrafo\.startsWith\(exato, inicioDoTitulo\)/);
});

test('sem título exato, o link vai até a frase retomar, não até a vírgula', () => {
	assert.match(citacoes, /function fimDoTitulo/);
	assert.match(citacoes, /function retomaFrase/);
	// A regra antiga parava na primeira vírgula do título.
	assert.doesNotMatch(citacoes, /\[\^\.,;!\?\(\)"\]/);
});
