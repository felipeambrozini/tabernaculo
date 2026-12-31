import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import test from 'node:test';

const ler = (caminho) => readFile(new URL(caminho, import.meta.url), 'utf8');

test('título da barra encolhe para caber, reticências só no limite', async () => {
	const barra = await ler('../src/lib/Barra.svelte');
	const biblia = await ler('../src/routes/biblia/[livro]/[capitulo]/+page.svelte');
	const encolher = await ler('../src/lib/encolher-texto.ts');
	// Data do Devocional e título da obra da Biblioteca moram na Barra;
	// o nome do livro da Bíblia, no seletor do capítulo.
	assert.match(barra, /\{@attach encolherParaCaber\}/);
	assert.match(biblia, /class="titulo-texto" data-titulo-texto \{@attach encolherParaCaber\}/);
	assert.match(encolher, /Math\.max\(11,/);
	// A Cinzel chegando depois da primeira medida não muda a caixa, só
	// o texto: sem remediar no loadingdone, BIBLIOTECA e a data do
	// Devocional cortavam a última letra tendo espaço sobrando.
	assert.match(encolher, /addEventListener\?\.\('loadingdone', ajustar\)/);
	// Título fixo no centro da barra inteira, sem andar para a
	// esquerda ao abrir: a medida é no tamanho cheio da letra e o
	// título não é observado, senão cada ajuste dispara o próximo.
	assert.match(encolher, /texto\.style\.fontSize = '20px';/);
	assert.doesNotMatch(encolher, /observador\.observe\(titulo\)/);
	// Respiro de sp8 até o desenho do ícone: entrar os 12 do respiro
	// do IconButton encostava o título no ícone.
	assert.match(encolher, /encostado \+ 4/);
});

test('título da obra em blocos não corta em duas linhas', async () => {
	const biblioteca = await ler('../src/routes/biblioteca/+page.svelte');
	assert.doesNotMatch(biblioteca, /line-clamp: 2;/);
});
