import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import test from 'node:test';

const biblioteca = readFileSync(
	new URL('../src/routes/biblioteca/+page.svelte', import.meta.url),
	'utf8'
);
const hoje = readFileSync(new URL('../src/routes/hoje/+page.svelte', import.meta.url), 'utf8');

test('botão no topo, ao lado da lupa, alterna lista e blocos em todas', () => {
	// Na barra de cima, antes da lupa: na linha da busca da estante
	// parecia valer só para aquela seção.
	assert.ok(
		biblioteca.indexOf("aria-label={emBlocos ? 'Ver em lista' : 'Ver em blocos'}") <
			biblioteca.indexOf('aria-label="Buscar"'),
		'botão de blocos antes da lupa, no topo'
	);
	assert.equal(
		biblioteca.match(/aria-label=\{emBlocos \? 'Ver em lista' : 'Ver em blocos'\}/g).length,
		1
	);
	assert.match(biblioteca, /aria-label=\{emBlocos \? 'Ver em lista' : 'Ver em blocos'\}/);
	assert.match(biblioteca, /tabernaculo:biblioteca-em-blocos/);
	assert.match(biblioteca, /"em-blocos": emBlocos/);
	assert.match(biblioteca, /\.lista-obras\.em-blocos \{[^}]*grid-template-columns/);
});

test('em blocos o compartilhar não encosta na capa', () => {
	// Faixa de 52 no topo do cartão: o botão de 48 no canto fica
	// acima da capa centrada, com respiro, sem encolher o toque.
	assert.match(
		biblioteca,
		/\.lista-obras\.em-blocos \.conteudo-obra \{[^}]*padding: 52px 16px 16px;/
	);
	assert.match(
		biblioteca,
		/\.lista-obras\.em-blocos \.compartilhar \{\s*position: absolute;\s*top: 4px;\s*right: 4px;/
	);
	assert.match(biblioteca, /\.compartilhar \{[^}]*width: 48px;\s*height: 48px;/);
});

test('Hoje sem conta não põe a leitura em absoluto sobre os cartões', () => {
	assert.doesNotMatch(hoje, /\.leitura-hoje\.sem-conta \.leitura-visivel \{[^}]*position: absolute/);
	assert.match(hoje, /\.leitura-hoje\.sem-conta \.progresso \{\s*visibility: hidden;/);
});

test('deslizar para fora da borda fecha o livro e volta à Biblioteca', () => {
	const ler = (caminho) => readFileSync(new URL(caminho, import.meta.url), 'utf8');
	const capitulo = ler('../src/routes/biblioteca/[obra]/[capitulo]/+page.svelte');
	const sons = ler('../src/lib/sons.ts');
	assert.match(capitulo, /if \(deslizando\) \{\s*livroFechando\(\);\s*void goto\(`\$\{base\}\/biblioteca`\);/);
	// O som só existe para esse gesto, e cala com animações reduzidas.
	assert.match(sons, /prefers-reduced-motion: reduce/);
});

test('voltar do sistema fecha o livro no sumário, sem cair na Hoje', () => {
	const ler = (caminho) => readFileSync(new URL(caminho, import.meta.url), 'utf8');
	const capitulo = ler('../src/routes/biblioteca/[obra]/[capitulo]/+page.svelte');
	assert.match(capitulo, /beforeNavigate\(\(\{ type, from, cancel \}\) => \{/);
	// Consulta decide pela URL de origem: no popstate o estado derivado
	// pode já apontar para o destino, sem o ?consulta=1.
	assert.match(capitulo, /from\?\.url\.searchParams\.get\('consulta'\) === '1'/);
	assert.match(capitulo, /goto\(`\$\{base\}\/biblioteca\/\$\{slug\}`, \{ replaceState: true \}\)/);
});

test('seções da Biblioteca sobem juntas quando a barra some ao rolar', () => {
	// Grudadas a 56px com a barra oculta, o conteúdo vazava por cima
	// das seções e parecia que o arrasto as arrastava junto.
	const ler = (caminho) => readFileSync(new URL(caminho, import.meta.url), 'utf8');
	const layout = ler('../src/routes/+layout.svelte');
	assert.match(
		layout,
		/main\.barras-ocultas :global\(\.abas-secao\) \{\s*transform: translateY\(calc\(-56px - env\(safe-area-inset-top\)\)\);/
	);
	assert.match(
		biblioteca,
		/\.abas-secao \{[^}]*top: calc\(56px \+ env\(safe-area-inset-top\)\);[^}]*transition: transform 0\.25s ease;/
	);
});

test('voltar de uma obra cai na seção em que estava, não em Livros', () => {
	// A seção é estado da página e a página remonta ao voltar da
	// obra: sem guardar na sessão, Sermões virava Livros.
	assert.match(biblioteca, /sessionStorage\.setItem\('tabernaculo:biblioteca-secao', nova\)/);
	assert.match(biblioteca, /sessionStorage\.getItem\('tabernaculo:biblioteca-secao'\)/);
	assert.match(biblioteca, /onclick=\{\(\) => escolherSecao\('sermoes'\)\}/);
	// A guarda espera conta e recursos, senão Revista restaurada
	// cai em Livros antes de o dono ser conhecido.
	assert.match(biblioteca, /if \(!usuarioConhecido \|\| !recursosConhecidos\) return;/);
});

test('respiro da busca ao primeiro cartão igual ao entre os cartões', () => {
	// A margem de cima da lista colapsa com a de baixo da busca:
	// vale a maior, então ela precisa ser o separador inteiro, 12
	// nas obras (Livros, Revista e Sermões, a mesma lista) e 10
	// nos planos, como o vão entre os cartões de cada lista.
	assert.match(biblioteca, /\.lista-obras \{\s*display: grid;\s*gap: 12px;\s*margin-top: 12px;/);
	assert.match(biblioteca, /\.lista-planos \{\s*display: grid;\s*gap: 10px;\s*margin-top: 10px;/);
});
