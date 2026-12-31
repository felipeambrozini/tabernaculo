import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import test from 'node:test';

const css = readFileSync(new URL('../src/app.css', import.meta.url), 'utf8');

test('folha aberta não encadeia a rolagem para a tela de trás', () => {
	assert.match(css, /html:has\(\.veu\)/);
	assert.match(css, /\.veu \.folha,\s*\.folha-rolagem \{\s*overscroll-behavior: contain;/);
});
