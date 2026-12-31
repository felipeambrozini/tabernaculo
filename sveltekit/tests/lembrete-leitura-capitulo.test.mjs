import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import test from 'node:test';

const lembretes = readFileSync(new URL('../src/lib/lembretes.ts', import.meta.url), 'utf8');
const plano = readFileSync(new URL('../src/routes/plano/+page.svelte', import.meta.url), 'utf8');

test('um capítulo abre direto na Bíblia, dois ou mais no Cronograma do dia', () => {
	assert.match(lembretes, /planoDoDia\(hoje, plano\)/);
	assert.match(lembretes, /if \(itens\.length > 1\) return `\/plano\?dia=\$\{dia\.date\}`;/);
	assert.match(lembretes, /return `\/biblia\/\$\{primeiro\.livro\}\/\$\{primeiro\.capitulo\}/);
});

test('Cronograma abre no dia pedido, expandido e rolado até ele', () => {
	assert.match(plano, /get\('dia'\)/);
	assert.match(plano, /\[diaAlvo\]: true/);
	assert.match(plano, /getElementById\(`dia-\$\{diaAlvo\}`\)/);
	assert.match(plano, /setTimeout\(descerAteODia, 350\)/);
});
