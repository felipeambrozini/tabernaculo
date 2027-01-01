import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import test from 'node:test';

const ler = (caminho) => readFileSync(new URL(caminho, import.meta.url), 'utf8');
const lib = ler('../src/lib/acompanhar-audio.ts');
const capitulo = ler('../src/routes/biblia/[livro]/[capitulo]/+page.svelte');
const devocional = ler('../src/lib/Devocional.svelte');
const biblioteca = ler('../src/routes/biblioteca/[obra]/[capitulo]/+page.svelte');
const voz = ler('../src/lib/voz.ts');
const layout = ler('../src/routes/+layout.svelte');

test('tela acompanha o áudio inteiro, proporcional ao tempo', () => {
	assert.match(lib, /!voz\.trecho/);
	assert.match(lib, /voz\.posicao \/ duracao/);
	assert.match(lib, /inicio \+ \(fim - inicio\) \* fracao/);
	assert.match(lib, /estadoDaVoz\(\)/);
});

test('rolagem manual pausa o acompanhamento até o próximo play', () => {
	assert.match(lib, /addEventListener\('wheel', manual/);
	assert.match(lib, /addEventListener\('touchmove', manual/);
	assert.match(lib, /pausado = true/);
	assert.match(lib, /voz\?\.chave && !estavaTocando/);
	assert.match(lib, /pausado = false/);
});

test('movimento reduzido desliga a suavidade da rolagem', () => {
	assert.match(lib, /prefers-reduced-motion: reduce/);
});

test('ao iniciar, a tela desce para o início do texto', () => {
	assert.match(lib, /voz\.posicao < 2/);
	assert.match(capitulo, /querySelector\('\.versiculos \.linha'\)/);
});

test('capítulo, devocionais e biblioteca usam o mesmo acompanhamento', () => {
	assert.match(capitulo, /acompanharAudio\(\{/);
	assert.match(devocional, /acompanharAudio\(\{/);
	assert.match(devocional, /devocionais\/manha_e_noite\/manha\/\$\{chave\}\.mp3/);
	assert.match(devocional, /devocionais\/promessas_de_deus\/\$\{chave\}\.mp3/);
	assert.match(devocional, /devocionais\/o_interprete\/noite\/\$\{chave\}\.mp3/);
	assert.match(devocional, /data-texto-do-audio/);
	assert.match(biblioteca, /acompanharAudio\(\{/);
	assert.match(biblioteca, /biblioteca\/\$\{data\.obra\.pasta \?\? data\.obra\.secao\}/);
});

test('sair da tela para o áudio do devocional e da biblioteca', () => {
	assert.match(voz, /pararVozAoSairDaLeitura/);
	assert.match(voz, /estado\.chave\.startsWith\('devocionais\/'\)/);
	assert.match(voz, /estado\.chave\.startsWith\('biblioteca\/'\)/);
	assert.match(layout, /pararVozAoSairDaLeitura\(de,/);
});

test('devocional desce para o cartão e depois para a primeira linha', () => {
	assert.match(lib, /etapas/);
	assert.match(devocional, /data-cartao-do-audio/);
	assert.match(devocional, /querySelector\('p, h3'\)/);
});

test('biblioteca desce para a primeira linha do livro', () => {
	assert.match(biblioteca, /article\.capitulo \.texto p/);
});

test('introdução desce para a primeira linha e acompanha', () => {
	const introducao = ler('../src/lib/IntroducaoDeLivro.svelte');
	assert.match(introducao, /acompanharAudio\(\{/);
	assert.match(introducao, /biblia\/introducoes\/\$\{livro\.slug\}\.mp3/);
	assert.match(introducao, /secoes\(\)\?\.querySelector\('p'\)/);
	assert.match(introducao, /data-introducao=\{livro\.slug\}/);
});

test('sair da tela para o áudio da introdução', () => {
	assert.match(voz, /estado\.chave\.startsWith\('biblia\/introducoes\/'\)/);
});
