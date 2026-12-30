// Testes do gerador de páginas estáticas (tool/paginas_estaticas.mjs).
// Uso: node --test tool/paginas_estaticas.test.mjs
// Roda no deploy-web.yml antes do build: um faq.dart que o leitor não
// entende, ou uma página sem rewrite ou sem lugar no sitemap, para o deploy.

import {test} from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {dirname, join} from 'node:path';
import {fileURLToPath} from 'node:url';

import {SITE, escapar, gerarPagina, lerPerguntas, paginas} from './paginas_estaticas.mjs';

const RAIZ = join(dirname(fileURLToPath(import.meta.url)), '..');
const ler = (caminho) => readFileSync(join(RAIZ, caminho), 'utf8');

test('o FAQ público sai do faq.dart sem as perguntas do chat', () => {
  const fonte = ler('lib/telas/faq.dart');
  const publico = lerPerguntas(fonte);
  const comChat = lerPerguntas(fonte, {chat: true});
  assert.ok(publico.length >= 5, `só ${publico.length} perguntas`);
  assert.equal(comChat.length > publico.length, true);
  for (const {pergunta, resposta} of publico) {
    assert.ok(pergunta.endsWith('?'), `pergunta sem "?": ${pergunta}`);
    assert.ok(resposta.length > 10, `resposta curta para: ${pergunta}`);
    assert.doesNotMatch(resposta, /chat com IA/, `resposta do ramo do chat: ${pergunta}`);
  }
});

test('o leitor entende literais vizinhos, ternário, if e constante de texto, e recusa interpolação', () => {
  const fonte = `
List<(String, String)> _perguntas(bool chat) => [
  ('Um?', 'a ' 'b'),
  // comentário
  ('Dois?', chat ? 'com' : 'sem',),
  if (chat) ('Três?', 'só no chat'),
];`;
  assert.deepEqual(lerPerguntas(fonte), [
    {pergunta: 'Um?', resposta: 'a b'},
    {pergunta: 'Dois?', resposta: 'sem'},
  ]);
  assert.equal(lerPerguntas(fonte, {chat: true}).length, 3);
  const comConstante = `
const _extra = 'de fora';
_perguntas(bool chat) => [('Um?', 'olá $_extra e \${_extra}')];`;
  assert.deepEqual(lerPerguntas(comConstante), [
    {pergunta: 'Um?', resposta: 'olá de fora e de fora'},
  ]);
  assert.throws(
    () => lerPerguntas(`_perguntas(bool chat) => [('Um?', 'olá \${nome}')];`),
    /interpolação/,
  );
  assert.throws(() => lerPerguntas('sem a função'), /não achei/);
});

test('cada página troca título, descrição, canonical, Open Graph e o main', () => {
  const base = ler('web/index.html');
  for (const pagina of paginas()) {
    const html = gerarPagina(base, pagina);
    const url = SITE + pagina.rota;
    assert.ok(html.includes(`<title>${escapar(pagina.titulo)}</title>`));
    assert.ok(html.includes(`<link rel="canonical" href="${url}">`));
    assert.ok(html.includes(`<meta property="og:url" content="${url}">`));
    assert.ok(html.includes(`<meta name="description" content="${escapar(pagina.descricao)}">`));
    assert.equal(html.match(/<main>/g).length, 1);
    // O app continua abrindo: o resto do index.html vem junto.
    assert.ok(html.includes('flutter_bootstrap.js'));
    assert.ok(html.includes("register('/tabernaculo-flutter/firebase-messaging-sw.js'"));
    for (const bloco of html.matchAll(/<script type="application\/ld\+json">([\s\S]*?)<\/script>/g)) {
      JSON.parse(bloco[1].replaceAll('<\\/', '</'));
    }
  }
  const faq = gerarPagina(base, paginas().find((p) => p.rota === 'faq'));
  assert.ok(faq.includes('"@type": "FAQPage"'));
});

test('o sitemap lista a inicial e cada página, e nada além', () => {
  const sitemap = ler('web/sitemap.xml');
  const urls = [...sitemap.matchAll(/<loc>([^<]+)<\/loc>/g)].map((m) => m[1]);
  const esperadas = [SITE, ...paginas().map((p) => SITE + p.rota)];
  assert.deepEqual([...urls].sort(), [...esperadas].sort());
});

test('o firebase.json reescreve cada página antes do rewrite do app', () => {
  const {rewrites, headers} = JSON.parse(ler('firebase.json')).hosting;
  // Nos dois apps: o SvelteKit em /tabernaculo/ serve a página
  // pré-renderizada e o Flutter em /tabernaculo-flutter/ a gerada aqui,
  // sempre antes do rewrite geral de cada um.
  for (const app of ['/tabernaculo', '/tabernaculo-flutter']) {
    const doApp = rewrites.findIndex((r) => r.source === `${app}/**`);
    assert.ok(doApp >= 0, `falta o rewrite geral de ${app}`);
    for (const {rota} of paginas()) {
      const indice = rewrites.findIndex(
        (r) =>
          r.source === `${app}/${rota}` &&
          r.destination === `${app}/${rota}.html`,
      );
      assert.ok(indice >= 0, `falta o rewrite de ${app}/${rota}`);
      assert.ok(indice < doApp, `o rewrite de ${app}/${rota} vem depois do do app`);
    }
  }
  const semCache = headers.find((h) => h.source.includes('@(') && h.source.includes('faq'));
  assert.ok(semCache, 'falta o no-cache das páginas');
  for (const {rota} of paginas()) assert.ok(semCache.source.includes(rota));
});
