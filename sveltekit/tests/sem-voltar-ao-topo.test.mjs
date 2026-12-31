import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import test from 'node:test';

test('sem botão de voltar ao topo, ele atrapalhava a leitura', async () => {
	const layout = await readFile(new URL('../src/routes/+layout.svelte', import.meta.url), 'utf8');
	assert.doesNotMatch(layout, /voltar-ao-topo|Voltar ao topo|mostrarTopo/);
});
