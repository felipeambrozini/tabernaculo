import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import test from 'node:test';

// Pilha falsa do navegador: entradas com estado, push/replace/back.
function instalarHistorico(estadoInicial) {
	const entradas = [{ estado: estadoInicial, url: '/tabernaculo/sobre' }];
	let indice = 0;
	globalThis.location = { href: entradas[0].url };
	globalThis.history = {
		get state() {
			return entradas[indice].estado;
		},
		pushState(estado, _titulo, url) {
			entradas.splice(indice + 1);
			entradas.push({ estado, url });
			indice++;
			globalThis.location.href = url;
		},
		replaceState(estado, _titulo, url) {
			entradas[indice] = { estado, url };
			globalThis.location.href = url;
		},
		back() {
			if (indice > 0) indice--;
			globalThis.location.href = entradas[indice].url;
			return entradas[indice].estado;
		}
	};
	return { entradas, indice: () => indice };
}

const meta = (historyIndex, resetIndex) => ({
	'sveltekit:metadata': { historyIndex, resetIndex }
});

test('sem tela embaixo, a guarda planta uma entrada com a reserva da seta', async () => {
	const pilha = instalarHistorico(meta(100, 100));
	const { armarGuardaDoVoltar, guardaArmada, podeVoltar } = await import(
		'../src/lib/voltar.ts'
	);
	assert.equal(podeVoltar(), false);
	assert.equal(armarGuardaDoVoltar('/hoje'), '/hoje');
	assert.equal(pilha.entradas.length, 2);
	assert.equal(guardaArmada(), '/hoje');
	// A entrada guarda o estado do SvelteKit: o popstate dela não
	// navega por conta própria, quem leva à reserva é o layout.
	assert.deepEqual(pilha.entradas[1].estado['sveltekit:metadata'], {
		historyIndex: 100,
		resetIndex: 100
	});
	// Voltar do Android estoura a guarda e cai na entrada sem marca.
	const estadoAoVoltar = globalThis.history.back();
	assert.equal(guardaArmada(estadoAoVoltar), null);
});

test('com tela embaixo não há guarda, o pop de verdade espelha a seta', async () => {
	const pilha = instalarHistorico(meta(101, 100));
	const { armarGuardaDoVoltar, podeVoltar } = await import('../src/lib/voltar.ts');
	assert.equal(podeVoltar(), true);
	assert.equal(armarGuardaDoVoltar('/hoje'), null);
	assert.equal(pilha.entradas.length, 1);
});

test('seta que muda de destino atualiza a marca sem empilhar outra entrada', async () => {
	const pilha = instalarHistorico(meta(100, 100));
	const { armarGuardaDoVoltar, guardaArmada } = await import('../src/lib/voltar.ts');
	armarGuardaDoVoltar('/biblioteca/obra');
	armarGuardaDoVoltar('/biblia/genesis/1');
	assert.equal(pilha.entradas.length, 2);
	assert.equal(guardaArmada(), '/biblia/genesis/1');
});

test('toda tela com seta registra a reserva e o layout ouve o estouro', async () => {
	const barra = await readFile(new URL('../src/lib/Barra.svelte', import.meta.url), 'utf8');
	assert.match(barra, /registrarReservaDoVoltar\(voltar\)/);
	const ler = await readFile(
		new URL('../src/routes/ler/[livro]/[capitulo]/+page.svelte', import.meta.url),
		'utf8'
	);
	assert.match(ler, /registrarReservaDoVoltar\('\/hoje'\)/);
	const conversas = await readFile(
		new URL('../src/routes/conversas/+page.svelte', import.meta.url),
		'utf8'
	);
	assert.match(conversas, /registrarReservaDoVoltar\(/);
	// A chave antiga do estado não volta: ela fazia a seta empurrar.
	assert.doesNotMatch(conversas, /\['sveltekit:history'\]/);
	const layout = await readFile(new URL('../src/routes/+layout.svelte', import.meta.url), 'utf8');
	assert.match(layout, /observarReservaDoVoltar/);
	assert.match(layout, /armarGuardaDoVoltar\(reserva\)/);
	assert.match(layout, /addEventListener\('popstate', aoEstourar\)/);
	assert.match(layout, /goto\(`\$\{base\}\$\{destino\}`, \{ replaceState: true \}\)/);
});
