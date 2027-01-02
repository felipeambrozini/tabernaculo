import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import test from 'node:test';

const ler = (caminho) => readFile(new URL(caminho, import.meta.url), 'utf8');

test('menu lateral: círculo segue o ponteiro e assenta no ativo', async () => {
	const layout = await ler('../src/routes/+layout.svelte');

	// Segue passar e tocar, solta no toque, sai e cancela assentando,
	// e o foco pelo teclado leva o círculo ao item focado.
	assert.match(layout, /onpointermove=\{seguirPonteiroNoTrilho\}/);
	assert.match(layout, /onpointerdown=\{seguirPonteiroNoTrilho\}/);
	assert.match(layout, /onpointerup=\{soltarPonteiroNoTrilho\}/);
	assert.match(layout, /onpointerleave=\{assentarDestaqueDoTrilho\}/);
	assert.match(layout, /onpointercancel=\{assentarDestaqueDoTrilho\}/);
	assert.match(layout, /onfocus=\{\(\) => focarItemDoTrilho\(indice\)\}/);
	assert.match(layout, /onfocusout=\{sairDoFocoDoTrilho\}/);

	// Assentado é o centro do ícone da aba ativa; seguindo, o centro
	// fica preso entre o primeiro e o último item do trilho.
	assert.match(layout, /const centroDoItem = \(indice: number\) => 30 \+ indice \* 64/);
	assert.match(layout, /destaqueDoPonteiro \?\?/);
	assert.match(layout, /centroDoItem\(indiceDaAbaAtiva\)/);
	assert.match(layout, /Math\.min\(\s*ultimo,\s*Math\.max\(primeiro, evento\.clientY - trilho\.top\)\s*\)/);

	// Só na tela larga e nunca com movimento reduzido.
	assert.match(layout, /window\.innerWidth < 720 \|\| reduzMovimento\(\)/);
	assert.match(layout, /\.destaque-lateral \{\s*display: none;/);
	assert.match(layout, /@media \(min-width: 720px\) \{[\s\S]*?\.destaque-lateral \{/);
	assert.match(
		layout,
		/@media \(prefers-reduced-motion: reduce\) \{[\s\S]*?\.destaque-lateral,[\s\S]*?transition: none;/
	);

	// Círculo na identidade couro e ouro, deslize dentro dos 300ms,
	// atrás do ícone e sem roubar o toque.
	assert.match(layout, /border-radius: 50%;/);
	assert.match(layout, /background: rgb\(from var\(--traco\) r g b \/ 0\.45\);/);
	assert.match(layout, /border: 1px solid rgb\(from var\(--metal\) r g b \/ 0\.35\);/);
	assert.match(layout, /transform: translateY\(calc\(var\(--destaque-y, 30px\) - 24px\)\);/);
	assert.match(layout, /transform 240ms cubic-bezier\(0\.33, 1, 0\.68, 1\)/);
	assert.match(layout, /pointer-events: none;/);
});

test('menu lateral: luz acende e cada ícone faz a animação dele, sem check genérico', async () => {
	const layout = await ler('../src/routes/+layout.svelte');

	// Luz dourada atrás do item ao passar, focar ou tocar, apagando
	// suave na saída pela transição do estado parado.
	assert.match(layout, /\.abas a::before \{[\s\S]*?radial-gradient\(/);
	assert.match(layout, /rgb\(from var\(--metal\) r g b \/ 0\.38\)/);
	assert.match(layout, /\.abas a:is\(:hover, :focus-visible, :active\)::before \{\s*opacity: 1;/);
	assert.match(layout, /opacity 260ms ease/);

	// Ícone aceso, com brilho dourado e cor de destaque.
	assert.match(layout, /\.abas a:is\(:hover, :focus-visible, :active\) \{\s*color: var\(--metal-claro\);/);
	assert.match(layout, /filter: drop-shadow\(0 0 6px rgb\(from var\(--metal\) r g b \/ 0\.65\)\);/);

	// Sem check genérico igual para todos: a animação é a de cada
	// ícone, não uma marca repetida no canto.
	assert.doesNotMatch(layout, /marca-do-item/);
	assert.doesNotMatch(layout, /<Icone nome="check"/);

	// Gesto próprio de cada destino, todos dentro dos 300ms.
	assert.match(layout, /a\.aba-hoje:is\(:hover[^}]*transform: rotate\(28deg\) scale\(1\.12\);/);
	assert.match(layout, /a\.aba-biblia:is\(:hover[^}]*rotateY\(-32deg\)/);
	assert.match(layout, /a\.aba-plano:is\(:hover[^}]*transform: scale\(1\.08\);/);
	// Plano marca um quadrado do calendário, Devocional traça a
	// escrita e Conversas sobe bolhas de pensamento: gesto de cada
	// aba, não marca genérica.
	assert.match(layout, /a\.aba-plano \.indicador::after \{[\s\S]*?width: 5px;[\s\S]*?background: var\(--metal-claro\);/);
	assert.match(layout, /a\.aba-plano:is\(:hover[^}]*\.indicador::after \{\s*opacity: 1;/);
	assert.match(layout, /a\.aba-devocional \.indicador::after \{[\s\S]*?transform: scaleX\(0\);/);
	assert.match(layout, /a\.aba-conversas \.indicador::after \{[\s\S]*?border-radius: 50%;[\s\S]*?box-shadow: -6px 6px/);
	assert.match(layout, /a\.aba-devocional:is\(:hover[^}]*transform: translate\(3px, -2px\) rotate\(-14deg\);/);
	assert.match(layout, /a\.aba-biblioteca:is\(:hover[^}]*rotateY\(32deg\)/);
	assert.match(layout, /a\.aba-conversas:is\(:hover[^}]*transform: scale\(1\.12\) rotate\(4deg\);/);
	assert.match(layout, /'aba-' \+ aba\.href\.slice\(1\)/);

	// Movimento reduzido desliga transição e gesto.
	assert.match(
		layout,
		/@media \(prefers-reduced-motion: reduce\) \{[\s\S]*?\.indicador > :global\(svg\) \{\s*transition: none;[\s\S]*?transform: none;/
	);
});
