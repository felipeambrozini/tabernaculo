import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import test from 'node:test';

// Badge da notificação (Felipe, 02/01/2027): silhueta vetorial do
// Tabernáculo, monocromática, que o Android tinge conforme o tema —
// não a logo sólida. O badge anterior era um limiar da logo e saía
// fragmentado na barra de status.

test('badge é silhueta vetorial branca, renderizada em PNG 96', async () => {
	const svg = await readFile(new URL('../icones/Icon-badge.svg', import.meta.url), 'utf8');
	assert.match(svg, /viewBox="0 0 96 96"/);
	assert.match(svg, /fill="#ffffff"/);
	// Uma cor só: nenhum outro preenchimento entra na silhueta.
	assert.equal(svg.match(/fill="/g).length, 1);

	const png = await readFile(new URL('../icones/Icon-badge-96.png', import.meta.url));
	// Assinatura PNG e dimensões no IHDR: 96x96.
	assert.deepEqual([...png.subarray(0, 8)], [137, 80, 78, 71, 13, 10, 26, 10]);
	assert.equal(png.readUInt32BE(16), 96);
	assert.equal(png.readUInt32BE(20), 96);
});

test('notificação usa o badge de silhueta, não a logo sólida', async () => {
	const sw = await readFile(
		new URL('../src/service-worker/index.ts', import.meta.url),
		'utf8'
	);
	assert.match(sw, /badge: 'icons\/Icon-badge-96\.png'/);
});
