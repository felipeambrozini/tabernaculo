import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import test from 'node:test';

const pagina = readFileSync(
	new URL('../src/routes/biblia/[livro]/[capitulo]/+page.svelte', import.meta.url),
	'utf8'
);

test('tela acompanha o áudio do capítulo inteiro, proporcional ao tempo', () => {
	// Só a sessão do capítulo, nunca o trecho do mini player do versículo.
	assert.match(pagina, /!voz\.trecho/);
	assert.match(pagina, /voz\.chave === `biblia\/\$\{data\.livro\.slug\}\/\$\{data\.capitulo\}\.mp3`/);
	assert.match(pagina, /atual\.posicao \/ duracao/);
	assert.match(pagina, /inicio \+ \(fim - inicio\) \* fracao/); assert.match(pagina, /estadoDaVoz\(\)/);
});

test('rolagem manual pausa o acompanhamento até o próximo play', () => {
	assert.match(pagina, /addEventListener\('wheel', manual/);
	assert.match(pagina, /addEventListener\('touchmove', manual/);
	assert.match(pagina, /acompanhamentoPausado = true/);
	assert.match(pagina, /tocandoCapitulo && !estavaTocandoCapitulo\) \{/);
	assert.match(pagina, /acompanhamentoPausado = false/);
});

test('movimento reduzido desliga a suavidade da rolagem', () => {
	assert.match(pagina, /prefers-reduced-motion: reduce/);
});

test('ao iniciar, a tela desce para o primeiro versículo', () => {
	assert.match(pagina, /voz\.posicao < 2/);
	assert.match(pagina, /querySelector\('\.versiculos \.linha'\)/);
});
