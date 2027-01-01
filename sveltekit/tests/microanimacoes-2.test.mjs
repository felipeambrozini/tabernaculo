import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import test from 'node:test';

const ler = (caminho) => readFile(new URL(caminho, import.meta.url), 'utf8');

test('sete microanimações novas, reduzido desliga', async () => {
	const ajustes = await ler('../src/lib/Ajustes.svelte');
	assert.match(ajustes, /startViewTransition/);
	assert.match(ajustes, /reduzMovimento/);
	const css = await ler('../src/app.css');
	assert.match(css, /tema-escorrendo::view-transition-new/);
	assert.match(css, /tema-escorre 300ms/);

	const contador = await ler('../src/lib/NumeroQueConta.svelte');
	assert.match(contador, /coluna/);
	assert.match(contador, /prefers-reduced-motion/);

	const marca = await ler('../src/lib/MarcaDeLido.svelte');
	assert.match(marca, /stroke-dashoffset/);

	const deslizar = await ler('../src/lib/DeslizarParaAcao.svelte');
	assert.match(deslizar, /premirParaConfirmar/);
	assert.match(deslizar, /touch-action: pan-y/);

	const aviso = await ler('../src/lib/Aviso.svelte');
	assert.match(aviso, /MAXIMO_NA_PILHA = 3/);

	const micro = await ler('../src/lib/microanimacoes.ts');
	assert.match(micro, /export function dobra/);

	const formulario = await ler('../src/routes/plano/FormularioDePlano.svelte');
	assert.match(formulario, /levantada/);
	assert.match(formulario, /animate:flip/);
});
