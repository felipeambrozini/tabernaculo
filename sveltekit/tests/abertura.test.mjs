import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import test from 'node:test';
import {
	abaDaRota,
	destinoDepoisDaAbertura,
	diaLocal,
	duracaoDaAberturaCompleta,
	esperaDaAbertura,
	modoDaAbertura,
	modosDaAbertura
} from '../src/lib/abertura.ts';

test('padrão é a primeira do dia, e valor torto volta ao padrão', () => {
	assert.equal(modoDaAbertura(null), 'primeira-do-dia');
	assert.equal(modoDaAbertura('primeira-do-dia'), 'primeira-do-dia');
	assert.equal(modoDaAbertura('sempre'), 'sempre');
	assert.equal(modoDaAbertura('nunca'), 'nunca');
	assert.equal(modoDaAbertura('as-vezes'), 'primeira-do-dia');
	assert.deepEqual(
		modosDaAbertura.map((opcao) => opcao.rotulo),
		['Sempre', 'Primeira do dia', 'Nunca']
	);
});

test('primeira vez do dia espera a abertura inteira', () => {
	assert.equal(duracaoDaAberturaCompleta, 1500);
	assert.equal(
		esperaDaAbertura('primeira-do-dia', null, '2026-12-30', 200, false),
		duracaoDaAberturaCompleta - 200
	);
	assert.equal(
		esperaDaAbertura('primeira-do-dia', '2026-12-29', '2026-12-30', 0, false),
		duracaoDaAberturaCompleta
	);
});

test('nas próximas do dia a abertura sai rápida', () => {
	assert.equal(esperaDaAbertura('primeira-do-dia', '2026-12-30', '2026-12-30', 200, false), 0);
});

test('sempre espera a abertura inteira, mesmo já tendo visto hoje', () => {
	assert.equal(
		esperaDaAbertura('sempre', '2026-12-30', '2026-12-30', 200, false),
		duracaoDaAberturaCompleta - 200
	);
	assert.equal(esperaDaAbertura('sempre', null, '2026-12-30', 0, false), duracaoDaAberturaCompleta);
});

test('nunca não espera, nem na primeira vez do dia', () => {
	assert.equal(esperaDaAbertura('nunca', null, '2026-12-30', 0, false), 0);
	assert.equal(esperaDaAbertura('nunca', '2026-12-29', '2026-12-30', 200, false), 0);
});

test('menos movimento nunca espera, em nenhum modo', () => {
	for (const modo of ['sempre', 'primeira-do-dia', 'nunca']) {
		assert.equal(esperaDaAbertura(modo, null, '2026-12-30', 200, true), 0, modo);
	}
});

test('carregamento lento não espera de novo', () => {
	assert.equal(
		esperaDaAbertura('primeira-do-dia', null, '2026-12-30', duracaoDaAberturaCompleta + 500, false),
		0
	);
	assert.equal(
		esperaDaAbertura('sempre', null, '2026-12-30', duracaoDaAberturaCompleta + 500, false),
		0
	);
});

test('dia local, não UTC: virada do dia no fuso de quem usa', () => {
	assert.equal(diaLocal(new Date(2026, 11, 30, 23, 59)), '2026-12-30');
	assert.equal(diaLocal(new Date(2027, 0, 1, 0, 1)), '2027-01-01');
});

test('abertura nunca trava: saída de emergência no fim da animação', () => {
	const html = readFileSync(new URL('../src/app.html', import.meta.url), 'utf8');
	assert.match(html, /getElementById\('carregando'\)\?\.remove\(\);[\s\S]*?\}, 6000\);/);
	// O relógio começa no primeiro quadro pintado, não na navegação:
	// contar da navegação cortava a abertura antes dos 1,5s do gif.
	assert.match(html, /requestAnimationFrame\(function \(\) \{\s*window\.tabernaculoAberturaInicio = performance\.now\(\);/);
	const layout = readFileSync(new URL('../src/routes/+layout.svelte', import.meta.url), 'utf8');
	assert.match(layout, /tabernaculoAberturaInicio/);
});

test('no modo nunca a abertura nem aparece: o app.html a esconde antes de pintar', () => {
	const html = readFileSync(new URL('../src/app.html', import.meta.url), 'utf8');
	assert.match(html, /localStorage\.getItem\('tabernaculo-abertura'\) === 'nunca'/);
	assert.match(html, /:root\[data-abertura='nunca'\] #carregando \{ display: none; \}/);
});

test('navegação é rede primeiro, para o HTML velho não travar a abertura', () => {
	const sw = readFileSync(new URL('../src/service-worker/index.ts', import.meta.url), 'utf8');
	const navegacao = sw.indexOf("evento.request.mode === 'navigate'");
	const cachePrimeiro = sw.indexOf('const guardado =', navegacao);
	assert.ok(navegacao > -1 && cachePrimeiro > navegacao);
	// Sem cache HTTP: a rota não é .html e vinha com max-age de uma
	// hora, então o fetch comum devolvia o HTML do build anterior.
	assert.match(sw.slice(navegacao, cachePrimeiro), /cache: 'no-store'/);
});

test('precache fura o cache HTTP e a geração anterior fica de reserva', () => {
	const sw = readFileSync(new URL('../src/service-worker/index.ts', import.meta.url), 'utf8');
	assert.match(sw, /new Request\(caminho, \{ cache: 'reload' \}\)/);
	assert.match(sw, /geracoes\.at\(-2\)/);
	assert.match(sw, /caches\.match\(evento\.request\)/);
});

test('rotas dos dois apps sem cache HTTP, assets imutáveis depois vencem', () => {
	const firebase = JSON.parse(readFileSync(new URL('../../firebase.json', import.meta.url), 'utf8'));
	const regras = firebase.hosting.headers;
	const indice = (fonte) => regras.findIndex((regra) => regra.source === fonte);
	assert.ok(indice('/tabernaculo-flutter/**') > -1);
	assert.ok(indice('/tabernaculo/**') > -1);
	// A última regra que casa vence: assets com hash continuam imutáveis.
	assert.ok(indice('**/assets/**') > indice('/tabernaculo-flutter/**'));
});

test('layout nunca montar recarrega uma vez, sem laço', () => {
	const html = readFileSync(new URL('../src/app.html', import.meta.url), 'utf8');
	assert.match(html, /window\.tabernaculoMontado/);
	assert.match(html, /tabernaculo:recarga-abertura/);
	const layout = readFileSync(new URL('../src/routes/+layout.svelte', import.meta.url), 'utf8');
	assert.match(layout, /tabernaculoMontado = true/);
});

test('GIF de 1,5s roda uma vez só e sai para a Hoje com esqueleto', () => {
	const html = readFileSync(new URL('../src/app.html', import.meta.url), 'utf8');
	// Ao carregar, conta 1,5s, congela no quadro final e tira a
	// abertura: o loop infinito do arquivo nunca recomeça.
	assert.match(html, /tabernaculoAberturaGifTerminou = true/);
	assert.match(html, /video\.src = poster;\s*document\.getElementById\('carregando'\)\?\.remove\(\);\s*\}, 1500\);/);
	const hoje = readFileSync(new URL('../src/routes/hoje/+page.svelte', import.meta.url), 'utf8');
	assert.match(hoje, /\{#if !contaConhecida\}[\s\S]*?<Esqueleto/);
	const layout = readFileSync(new URL('../src/routes/+layout.svelte', import.meta.url), 'utf8');
	assert.match(layout, /if \(jaSaiu\) return;/);
});

test('abertura em tela cheia sem faixa sólida, sem cover cortando a cena', () => {
	const html = readFileSync(new URL('../src/app.html', import.meta.url), 'utf8');
	// Mídia 9:16 em celular ~9:19,5: cover cortava colunas e nome,
	// contain puro deixava faixa chapada (Felipe, 01/01/2027).
	assert.match(html, /#carregando img,\s*#carregando video \{[^}]*object-fit: contain;/);
	assert.doesNotMatch(html, /#carregando (?:img|video)[^{]*\{[^}]*object-fit: cover;/);
	// Em retrato amplia 12%: só corta couro das laterais, a cena
	// essencial (7% a 93% da largura) fica inteira, e as bordas
	// esmaecem no fundo, sem emenda dura.
	assert.match(html, /@media \(orientation: portrait\) \{[\s\S]*?transform: scale\(1\.12\);/);
	assert.match(html, /mask-image: linear-gradient\(to bottom, transparent/);
	// O que sobra ao redor é o poster desfocado preenchendo a tela
	// inteira atrás da cena, nunca a cor chapada do #carregando.
	assert.match(html, /#carregando::before \{[^}]*background-size: cover;[^}]*filter: blur\(24px\)/);
	assert.match(html, /#carregando::before \{[^}]*z-index: 0;/);
	assert.match(html, /#carregando img,\s*#carregando video \{[^}]*z-index: 1;/);
});

test('tela larga usa a abertura 16:9, celular em pé a vertical', () => {
	const html = readFileSync(new URL('../src/app.html', import.meta.url), 'utf8');
	// Computador (paisagem) toca abertura-{dark,light}-larga nos
	// mesmos modos: MP4 de 10s na primeira do dia, GIF de 1,5s nas
	// outras, quadro final .jpg no menos movimento.
	assert.match(html, /var larga = window\.matchMedia\('\(orientation: landscape\)'\)\.matches;/);
	assert.match(html, /var base = '\/tabernaculo\/abertura-' \+ nome \+ \(larga \? '-larga' : ''\);/);
	assert.match(html, /var poster = larga \? base \+ '\.jpg' : base \+ '-poster\.webp';/);
	assert.match(html, /filme\.src = larga \? base \+ '\.mp4' : base \+ '-longa\.mp4';/);
	assert.match(html, /video\.src = base \+ '\.gif';/);
	// O fundo desfocado em paisagem também é o quadro final largo.
	assert.match(html, /@media \(orientation: landscape\) \{[\s\S]*?abertura-dark-larga\.jpg/);
	assert.match(html, /@media \(orientation: landscape\) \{[\s\S]*?abertura-light-larga\.jpg/);
});

test('depois da abertura volta para a última aba, primeira do dia vai para Hoje', () => {
	assert.equal(destinoDepoisDaAbertura(false, '/biblioteca', '/hoje'), '/biblioteca');
	assert.equal(destinoDepoisDaAbertura(false, '/hoje', '/hoje'), null);
	assert.equal(destinoDepoisDaAbertura(false, null, '/'), null);
	assert.equal(destinoDepoisDaAbertura(false, '/admin', '/hoje'), null);
	assert.equal(destinoDepoisDaAbertura(true, '/biblioteca', '/'), '/hoje');
	assert.equal(destinoDepoisDaAbertura(true, '/biblioteca', '/hoje'), null);
	// Link direto manda na tela dele.
	assert.equal(destinoDepoisDaAbertura(false, '/biblioteca', '/biblia/joao/1'), null);
	assert.equal(abaDaRota('/meus-planos'), '/plano');
	assert.equal(abaDaRota('/biblioteca/livro/1'), '/biblioteca');
	assert.equal(abaDaRota('/perfil'), null);
});
