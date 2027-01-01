import assert from 'node:assert/strict';
import test from 'node:test';
import { readFile } from 'node:fs/promises';

const { escolherDiaDoPlanoNaHoje } = await import('../src/lib/dia-do-plano-na-hoje.ts');

const dias = [1, 2, 3].map((numero) => ({ numero, itens: [], rotulo: `Dia ${numero}` }));

test('plano personalizado na Hoje: concluir não avança, só no dia seguinte', () => {
	// Provérbios em 31 dias: dia 1 lido, a Hoje mostra o dia 2 e prende.
	const escolha = escolherDiaDoPlanoNaHoje(dias, new Set([1]), undefined, '2027-01-01');
	assert.equal(escolha.dia.numero, 2);
	assert.deepEqual(escolha.fixado, { data: '2027-01-01', numero: 2 });

	// Marcou o dia 2: continua o dia 2, agora lido, sem pular para o 3.
	const depois = escolherDiaDoPlanoNaHoje(dias, new Set([1, 2]), escolha.fixado, '2027-01-01');
	assert.equal(depois.dia.numero, 2);

	// Desmarcou: continua o mesmo dia.
	const desmarcado = escolherDiaDoPlanoNaHoje(dias, new Set([1]), escolha.fixado, '2027-01-01');
	assert.equal(desmarcado.dia.numero, 2);

	// Dia seguinte: entra o próximo não lido.
	const amanha = escolherDiaDoPlanoNaHoje(dias, new Set([1, 2]), escolha.fixado, '2027-01-02');
	assert.equal(amanha.dia.numero, 3);
	assert.deepEqual(amanha.fixado, { data: '2027-01-02', numero: 3 });

	// Não leu: amanhã continua o mesmo dia.
	const atrasado = escolherDiaDoPlanoNaHoje(dias, new Set([1]), escolha.fixado, '2027-01-02');
	assert.equal(atrasado.dia.numero, 2);
});

test('plano concluído hoje fica no cartão; concluído antes sai', () => {
	const fixado = { data: '2027-01-01', numero: 3 };
	const hoje = escolherDiaDoPlanoNaHoje(dias, new Set([1, 2, 3]), fixado, '2027-01-01');
	assert.equal(hoje.dia.numero, 3);
	assert.equal(
		escolherDiaDoPlanoNaHoje(dias, new Set([1, 2, 3]), fixado, '2027-01-02'),
		null
	);
});

test('cartão do plano na Hoje mostra Dia lido como o anual', async () => {
	const hoje = await readFile(new URL('../src/routes/hoje/+page.svelte', import.meta.url), 'utf8');
	assert.match(hoje, /tabernaculo:dia-do-plano-na-hoje/);
	assert.match(hoje, /<MarcaDeLido lido=\{entrada\.lido\} \/>/);
	assert.match(hoje, /\{entrada\.lido \? 'Dia lido' : 'Marcar como lido'\}/);
});
