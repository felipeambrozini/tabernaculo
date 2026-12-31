import assert from 'node:assert/strict';
import { readFile, readdir } from 'node:fs/promises';
import test from 'node:test';

const ler = (caminho) => readFile(new URL(caminho, import.meta.url), 'utf8');

test('toda leitura dos três devocionais tem temas para o filtro', async () => {
	for (const pasta of ['manha_noite', 'promessas', 'interprete']) {
		const nomes = (await readdir(new URL(`../../assets/devocionais/${pasta}`, import.meta.url)))
			.filter((nome) => nome.endsWith('.json') && nome !== 'indice.json');
		assert.equal(nomes.length, 366, pasta);
		for (const nome of nomes) {
			const conteudo = JSON.parse(await ler(`../../assets/devocionais/${pasta}/${nome}`));
			const itens = pasta === 'promessas' ? [conteudo] : [conteudo.manha, conteudo.noite];
			for (const item of itens) {
				assert.ok(Array.isArray(item.temas) && item.temas.length >= 1 && item.temas.length <= 3, `${pasta}/${nome}`);
			}
		}
	}
});

test('busca de devocionais filtra por tema, com funil e folha como a Biblioteca', async () => {
	const busca = await ler('../src/routes/busca/+page.svelte');
	assert.match(busca, /filtroTema/);
	assert.match(busca, /class="folha-temas"/);
	assert.match(busca, /a\.temas\.includes\(filtroTema\)/);
	const preparar = await ler('../scripts/preparar-dados.mjs');
	assert.match(preparar, /item\.temas \?\? \[\]/);
});

test('chip Manhã e Noite filtra o livro inteiro, como O Intérprete', async () => {
	const busca = await ler('../src/routes/busca/+page.svelte');
	assert.match(busca, /rotulo: 'Manhã e Noite'/);
	assert.match(busca, /filtroLeitura === 'manha_noite'/);
});

test('um filtro por devocional, sem chips Manhã e Noite separados', async () => {
	const busca = await ler('../src/routes/busca/+page.svelte');
	assert.doesNotMatch(busca, /rotulo: 'Manhã',|rotulo: 'Noite',/);
	assert.match(busca, /rotulo: 'Manhã e Noite'/);
	assert.match(busca, /rotulo: 'Promessas de Deus'/);
	assert.match(busca, /rotulo: 'O Intérprete'/);
});
