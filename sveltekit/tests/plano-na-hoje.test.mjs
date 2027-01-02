import assert from 'node:assert/strict';
import test from 'node:test';
import { readFile } from 'node:fs/promises';

const { escolherDiaDoPlanoNaHoje } = await import('../src/lib/dia-do-plano-na-hoje.ts');

const dias = [1, 2, 3].map((numero) => ({ numero, itens: [], rotulo: `Dia ${numero}` }));

test('dia concluído fica na Hoje e só muda à meia-noite', () => {
	// Provérbios em 31 dias: concluiu o dia 1 hoje fora da Hoje, sem
	// fixado, com a data da conclusão registrada ao marcar. O cartão
	// nasce no dia 1 concluído, não no 2 para marcar.
	const escolha = escolherDiaDoPlanoNaHoje(dias, new Set([1]), undefined, '2027-01-01', {
		1: '2027-01-01'
	});
	assert.equal(escolha.dia.numero, 1);
	assert.deepEqual(escolha.fixado, { data: '2027-01-01', numero: 1 });

	// Fixado já preso no próximo pendente no mesmo dia da conclusão
	// volta para o dia concluído.
	const presoNoProximo = escolherDiaDoPlanoNaHoje(
		dias,
		new Set([1]),
		{ data: '2027-01-01', numero: 2 },
		'2027-01-01',
		{ 1: '2027-01-01' }
	);
	assert.equal(presoNoProximo.dia.numero, 1);
	assert.deepEqual(presoNoProximo.fixado, { data: '2027-01-01', numero: 1 });

	// À meia-noite, completado o anterior, entra o dia 2.
	const amanha = escolherDiaDoPlanoNaHoje(dias, new Set([1]), escolha.fixado, '2027-01-02', {
		1: '2027-01-01'
	});
	assert.equal(amanha.dia.numero, 2);
	assert.deepEqual(amanha.fixado, { data: '2027-01-02', numero: 2, veioDaVirada: true });

	// O dia que veio da virada não volta para o concluído no mesmo
	// dia, mesmo ainda pendente com o anterior marcado.
	const mesmoDia = escolherDiaDoPlanoNaHoje(dias, new Set([1]), amanha.fixado, '2027-01-02');
	assert.equal(mesmoDia.dia.numero, 2);

	// Marcou o dia 2: continua o dia 2, agora lido, sem pular para o 3.
	const depois = escolherDiaDoPlanoNaHoje(dias, new Set([1, 2]), amanha.fixado, '2027-01-02', {
		2: '2027-01-02'
	});
	assert.equal(depois.dia.numero, 2);

	// Desmarcou: continua o mesmo dia.
	const desmarcado = escolherDiaDoPlanoNaHoje(dias, new Set([1]), amanha.fixado, '2027-01-02');
	assert.equal(desmarcado.dia.numero, 2);

	// Dia seguinte: entra o próximo não lido.
	const virada = escolherDiaDoPlanoNaHoje(dias, new Set([1, 2]), amanha.fixado, '2027-01-03');
	assert.equal(virada.dia.numero, 3);
});

test('concluído ontem vira hoje mesmo sem fixado de ontem', () => {
	// O caso do Felipe em 02/01/2027: fez Provérbios 1 ontem, o
	// aparelho não tinha o fixado de ontem (reinstalação e login de
	// novo) e o cartão ficou preso no dia 1 com Dia lido. Sem
	// registro de conclusão hoje, a virada acontece.
	const semFixado = escolherDiaDoPlanoNaHoje(dias, new Set([1]), undefined, '2027-01-02');
	assert.equal(semFixado.dia.numero, 2);
	assert.deepEqual(semFixado.fixado, {
		data: '2027-01-02',
		numero: 2,
		veioDaVirada: true
	});

	// Com a data de ontem registrada, idem.
	const comRegistro = escolherDiaDoPlanoNaHoje(dias, new Set([1]), undefined, '2027-01-02', {
		1: '2027-01-01'
	});
	assert.equal(comRegistro.dia.numero, 2);

	// E o aparelho já preso hoje no dia concluído pela lógica antiga
	// se corrige sozinho, sem esperar outra meia-noite.
	const presoHoje = escolherDiaDoPlanoNaHoje(
		dias,
		new Set([1]),
		{ data: '2027-01-02', numero: 1 },
		'2027-01-02'
	);
	assert.equal(presoHoje.dia.numero, 2);
	assert.deepEqual(presoHoje.fixado, { data: '2027-01-02', numero: 2, veioDaVirada: true });

	// Preso hoje no pendente com o anterior concluído ontem: o
	// pendente é o dia da virada e fica.
	const pendenteHoje = escolherDiaDoPlanoNaHoje(
		dias,
		new Set([1]),
		{ data: '2027-01-02', numero: 2 },
		'2027-01-02',
		{ 1: '2027-01-01' }
	);
	assert.equal(pendenteHoje.dia.numero, 2);
	assert.equal(pendenteHoje.fixado.veioDaVirada, true);
});

test('não completou o anterior: o dia fica, quantos dias passarem', () => {
	const fixado = { data: '2027-01-02', numero: 2, veioDaVirada: true };
	const atrasado = escolherDiaDoPlanoNaHoje(dias, new Set([1]), fixado, '2027-01-03');
	assert.equal(atrasado.dia.numero, 2);
	assert.deepEqual(atrasado.fixado, { data: '2027-01-03', numero: 2, veioDaVirada: true });

	const maisAtrasado = escolherDiaDoPlanoNaHoje(dias, new Set([1]), atrasado.fixado, '2027-01-05');
	assert.equal(maisAtrasado.dia.numero, 2);
});

test('plano concluído fica no último dia hoje e sai na virada', () => {
	// Concluiu o último dia hoje sem fixado: fica o dia concluído.
	const escolha = escolherDiaDoPlanoNaHoje(dias, new Set([1, 2, 3]), undefined, '2027-01-01', {
		3: '2027-01-01'
	});
	assert.equal(escolha.dia.numero, 3);
	assert.deepEqual(escolha.fixado, { data: '2027-01-01', numero: 3 });

	const hoje = escolherDiaDoPlanoNaHoje(dias, new Set([1, 2, 3]), escolha.fixado, '2027-01-01', {
		3: '2027-01-01'
	});
	assert.equal(hoje.dia.numero, 3);
	assert.equal(
		escolherDiaDoPlanoNaHoje(dias, new Set([1, 2, 3]), escolha.fixado, '2027-01-02'),
		null
	);

	// Todo lido sem conclusão de hoje não volta ao cartão.
	assert.equal(escolherDiaDoPlanoNaHoje(dias, new Set([1, 2, 3]), undefined, '2027-01-02'), null);
});

test('cartão do plano na Hoje mostra Dia lido como o anual', async () => {
	const hoje = await readFile(new URL('../src/routes/hoje/+page.svelte', import.meta.url), 'utf8');
	assert.match(hoje, /tabernaculo:dia-do-plano-na-hoje/);
	assert.match(hoje, /<MarcaDeLido lido=\{entrada\.lido\} \/>/);
	assert.match(hoje, /\{entrada\.lido \? 'Dia lido' : 'Marcar como lido'\}/);
	// Plano todo lido sem fixado de hoje não volta ao cartão.
	assert.match(hoje, /quantos >= dias\.length && fixado\?\.data !== dataDeHoje/);
	// A escolha recebe as datas de conclusão e a data é relida ao
	// voltar ao app, para o cartão virar depois da meia-noite.
	assert.match(hoje, /concluidosEmDoPlano\(item\.id\)/);
	assert.match(hoje, /let dataDeHoje = \$state\(dataLocalDeHoje\(hoje\)\)/);
	assert.match(hoje, /visibilitychange/);
});

test('marcar o dia registra a data da conclusão', async () => {
	const planos = await readFile(new URL('../src/lib/planos.ts', import.meta.url), 'utf8');
	assert.match(planos, /registrarDiaDoPlanoConcluido\(plano\.id, dia, lido\)/);
	const leitura = await readFile(
		new URL('../src/routes/biblioteca/leitura.ts', import.meta.url),
		'utf8'
	);
	assert.match(leitura, /registrarDiaDoPlanoConcluido\(marcado\.planoId, marcado\.dia, true\)/);
	assert.match(leitura, /registrarDiaDoPlanoConcluido\(planoId, dia, false\)/);
});
