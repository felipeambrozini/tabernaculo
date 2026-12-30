import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import test from 'node:test';

const ler = (caminho) => readFile(new URL(caminho, import.meta.url), 'utf8');

test('Enter manda a mensagem e Shift+Enter quebra a linha', async () => {
	const pagina = await ler('../src/routes/conversas/+page.svelte');
	assert.match(pagina, /evento\.key === 'Enter' && !evento\.shiftKey/);
	assert.match(pagina, /evento\.preventDefault\(\);\s+enviar\(\);/);
});

test('persona Felipe responde direto, sem pedir dados de entrada', async () => {
	const instrucoes = await ler('../dados-fonte/instrucoes-do-felipe.txt');
	assert.match(instrucoes, /Responder direto, sem pedir entrada/);
	assert.match(instrucoes, /"devocional para hoje"/);
	assert.doesNotMatch(instrucoes, /peça que o texto seja colado/);
	assert.doesNotMatch(instrucoes, /peça que cole na conversa/);
	assert.doesNotMatch(instrucoes, /confirme quais são Versículos Base/);
});
