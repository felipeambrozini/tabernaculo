#!/usr/bin/env node
// Páginas estáticas por rota do Tabernáculo.
//
// O app é desenhado em canvas: rastreador e ferramenta de IA só leem o HTML
// que o Hosting entrega. Sem isto, /sobre, /faq, /privacidade e /termos
// entregavam o mesmo index.html, com o título e o canonical da página
// inicial, e o buscador tratava as quatro como cópia dela.
//
// Roda no deploy, depois do `flutter build web` (ver deploy-web.yml): para
// cada página, copia o index.html do build trocando título, descrição,
// canonical, Open Graph e o bloco main do <noscript>, e grava <rota>.html ao
// lado dele. O firebase.json reescreve /tabernaculo-flutter/<rota> para esse
// arquivo; o canonical continua apontando para /tabernaculo/<rota>, onde o
// SvelteKit serve a mesma página pré-renderizada.
// O app abre igual, porque o resto do HTML (bootstrap, service worker,
// beacon de erro) é o mesmo.
//
// O FAQ sai do próprio lib/telas/faq.dart (_perguntas, sem as do chat, que só
// aparecem para convidados): mudou a pergunta no app, muda aqui no deploy
// seguinte. Literais vizinhos, `chat ? a : b`, `if (chat)` e `$constante`, com
// a constante de texto declarada por `const` no arquivo, são entendidos;
// qualquer outro formato falha e o deploy para, em vez de publicar FAQ errado.
//
// Uso: node tool/paginas_estaticas.mjs [pasta do build]   (padrão build/web)

import {readFileSync, writeFileSync} from 'node:fs';
import {dirname, join, resolve} from 'node:path';
import {fileURLToPath} from 'node:url';

const RAIZ = join(dirname(fileURLToPath(import.meta.url)), '..');
export const SITE = 'https://www.felipeambrozini.com.br/tabernaculo/';

/// Escapa texto para HTML (conteúdo e valor de atributo).
export function escapar(texto) {
  return String(texto)
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;');
}

// ---------------------------------------------------------------------------
// Leitor da lista _perguntas do faq.dart
// ---------------------------------------------------------------------------

/// Lê os literais de texto vizinhos a partir de [i], como o Dart junta
/// 'a ' 'b', resolvendo `$nome` e `${nome}` pelas [constantes] já lidas.
/// Para no primeiro que não é literal e devolve o texto e onde parou.
function literais(fonte, i, constantes) {
  let texto = '';
  for (;;) {
    while (i < fonte.length && /\s/.test(fonte[i])) i++;
    if (fonte.startsWith('//', i)) {
      const fim = fonte.indexOf('\n', i);
      i = fim < 0 ? fonte.length : fim;
      continue;
    }
    if (fonte[i] !== "'" && fonte[i] !== '"') return {texto, fim: i};
    const aspa = fonte[i++];
    while (i < fonte.length && fonte[i] !== aspa) {
      if (fonte[i] === '\n') throw new Error('faq.dart: texto sem fim');
      if (fonte[i] === '$') {
        const lido = interpolar(fonte, i, constantes);
        texto += lido.valor;
        i = lido.fim;
        continue;
      }
      if (fonte[i] === '\\') {
        const proximo = fonte[i + 1];
        texto += proximo === 'n' ? '\n' : proximo;
        i += 2;
        continue;
      }
      texto += fonte[i++];
    }
    if (i >= fonte.length) throw new Error('faq.dart: texto sem fim');
    i++;
  }
}

/// O valor de `$nome` ou `${nome}` em [i], só para constante de texto
/// declarada no arquivo, e sem expressão dentro das chaves.
function interpolar(fonte, i, constantes) {
  const recusar = () =>
    new Error('faq.dart: interpolação em _perguntas, que este leitor não entende');
  let j = i + 1;
  const chaves = fonte[j] === '{';
  if (chaves) j++;
  const nome = /^[A-Za-z_][A-Za-z0-9_]*/.exec(fonte.slice(j, j + 64));
  if (!nome) throw recusar();
  j += nome[0].length;
  if (chaves) {
    if (fonte[j] !== '}') throw recusar();
    j++;
  }
  if (!constantes.has(nome[0])) throw recusar();
  return {valor: constantes.get(nome[0]), fim: j};
}

/// As constantes de texto do faq.dart (`const nome = '...';`), na ordem do
/// arquivo: uma constante só enxerga as declaradas antes dela.
function constantesDeTexto(fonte) {
  const constantes = new Map();
  for (const achado of fonte.matchAll(/^const\s+([A-Za-z_][A-Za-z0-9_]*)\s*=\s*/gm)) {
    const {texto} = literais(fonte, achado.index + achado[0].length, constantes);
    constantes.set(achado[1], texto);
  }
  return constantes;
}

/// Quebra o trecho de Dart que começa logo depois do `[` da lista em fichas,
/// até o `]` que a fecha. Literais vizinhos viram um só, como no Dart.
function fichas(fonte, inicio, constantes) {
  const lista = [];
  let i = inicio;
  let profundidade = 0;
  while (i < fonte.length) {
    const c = fonte[i];
    if (/\s/.test(c)) {
      i++;
      continue;
    }
    if (fonte.startsWith('//', i)) {
      const fim = fonte.indexOf('\n', i);
      i = fim < 0 ? fonte.length : fim;
      continue;
    }
    if (c === "'" || c === '"') {
      const {texto, fim} = literais(fonte, i, constantes);
      i = fim;
      const anterior = lista[lista.length - 1];
      if (anterior?.tipo === 'texto') {
        anterior.valor += texto;
      } else {
        lista.push({tipo: 'texto', valor: texto});
      }
      continue;
    }
    if (c === '(' || c === '[') {
      profundidade++;
      lista.push({tipo: c});
      i++;
      continue;
    }
    if (c === ')' || c === ']') {
      if (c === ']' && profundidade === 0) return lista;
      profundidade--;
      lista.push({tipo: c});
      i++;
      continue;
    }
    if (c === ',' || c === '?' || c === ':') {
      lista.push({tipo: c});
      i++;
      continue;
    }
    const nome = /^[A-Za-z_][A-Za-z0-9_]*/.exec(fonte.slice(i, i + 64));
    if (nome) {
      lista.push({tipo: 'nome', valor: nome[0]});
      i += nome[0].length;
      continue;
    }
    throw new Error(`faq.dart: "${c}" inesperado na lista _perguntas`);
  }
  throw new Error('faq.dart: lista _perguntas sem fim');
}

/// As perguntas e respostas de `_perguntas(chat)` do faq.dart, na ordem da
/// tela. Entende literais (inclusive vizinhos), `chat ? a : b`, `if (chat)` e
/// `$constante` de texto declarada no arquivo.
export function lerPerguntas(fonte, {chat = false} = {}) {
  const assinatura = '_perguntas(bool chat) => [';
  const inicio = fonte.indexOf(assinatura);
  if (inicio < 0) throw new Error('faq.dart: não achei _perguntas(bool chat)');
  const lista = fichas(fonte, inicio + assinatura.length, constantesDeTexto(fonte));
  let p = 0;

  const esperar = (tipo, valor) => {
    const ficha = lista[p++];
    if (!ficha || ficha.tipo !== tipo || (valor && ficha.valor !== valor)) {
      throw new Error(
        `faq.dart: esperava ${valor ?? tipo} em _perguntas, achei ` +
          `${ficha ? ficha.valor ?? ficha.tipo : 'o fim'}`,
      );
    }
    return ficha;
  };

  const expressao = () => {
    const ficha = lista[p];
    if (ficha?.tipo === 'texto') {
      p++;
      return ficha.valor;
    }
    if (ficha?.tipo === 'nome' && ficha.valor === 'chat') {
      p++;
      esperar('?');
      const comChat = expressao();
      esperar(':');
      const semChat = expressao();
      return chat ? comChat : semChat;
    }
    throw new Error(
      `faq.dart: expressão que este leitor não entende em _perguntas ` +
        `(${ficha ? ficha.valor ?? ficha.tipo : 'fim'})`,
    );
  };

  const item = () => {
    const ficha = lista[p];
    if (ficha?.tipo === 'nome' && ficha.valor === 'if') {
      p++;
      esperar('(');
      esperar('nome', 'chat');
      esperar(')');
      const dentro = item();
      return chat ? dentro : null;
    }
    esperar('(');
    const pergunta = expressao();
    esperar(',');
    const resposta = expressao();
    if (lista[p]?.tipo === ',') p++;
    esperar(')');
    return {pergunta, resposta};
  };

  const perguntas = [];
  while (p < lista.length) {
    const lida = item();
    if (lida) perguntas.push(lida);
    if (p < lista.length) esperar(',');
  }
  if (perguntas.length === 0) throw new Error('faq.dart: _perguntas vazia');
  return perguntas;
}

// ---------------------------------------------------------------------------
// Páginas
// ---------------------------------------------------------------------------

/// As páginas de texto com URL própria. `rota` é a do go_router, sem barra.
/// O sitemap.xml lista a inicial e estas (o teste confere).
export function paginas(raiz = RAIZ) {
  const perguntas = lerPerguntas(
    readFileSync(join(raiz, 'lib/telas/faq.dart'), 'utf8'),
  );
  return [
    {
      rota: 'sobre',
      titulo: 'Sobre o Tabernáculo',
      descricao:
        'Fontes do texto, créditos e os canais de Felipe Ambrozini, criador ' +
        'do Tabernáculo.',
      corpo:
        '<h1>Sobre</h1>\n' +
        '<p>Fontes do texto, créditos e os canais de Felipe Ambrozini, ' +
        'criador do Tabernáculo.</p>',
    },
    {
      rota: 'faq',
      titulo: 'Perguntas frequentes sobre o Tabernáculo',
      descricao:
        'Respostas sobre custo, tradução da Bíblia, uso sem internet, conta ' +
        'e privacidade do Tabernáculo.',
      corpo:
        '<h1>Perguntas frequentes</h1>\n' +
        perguntas
          .map(
            ({pergunta, resposta}) =>
              `<h2>${escapar(pergunta)}</h2>\n<p>${escapar(resposta)}</p>`,
          )
          .join('\n'),
      dados: {
        '@context': 'https://schema.org',
        '@type': 'FAQPage',
        mainEntity: perguntas.map(({pergunta, resposta}) => ({
          '@type': 'Question',
          name: pergunta,
          acceptedAnswer: {'@type': 'Answer', text: resposta},
        })),
      },
    },
    {
      rota: 'privacidade',
      titulo: 'Política de privacidade do Tabernáculo',
      descricao:
        'O que o Tabernáculo guarda, onde e por quê, e como apagar seus dados.',
      corpo:
        '<h1>Política de privacidade</h1>\n' +
        '<p>O que o Tabernáculo guarda, onde e por quê, e como apagar seus ' +
        'dados.</p>',
    },
    {
      rota: 'termos',
      titulo: 'Termos de serviço do Tabernáculo',
      descricao:
        'Condições de uso do Tabernáculo: conta, idade mínima, uso aceitável ' +
        'e responsabilidades.',
      corpo:
        '<h1>Termos de serviço</h1>\n' +
        '<p>Condições de uso do Tabernáculo: conta, idade mínima, uso ' +
        'aceitável e responsabilidades.</p>',
    },
  ];
}

/// Troca o trecho que casa com [padrao] (exatamente uma vez) por [novo].
function trocarUmaVez(html, padrao, novo, nome) {
  const achados = html.match(new RegExp(padrao.source, 'g')) ?? [];
  if (achados.length !== 1) {
    throw new Error(`index.html: ${nome} aparece ${achados.length} vezes`);
  }
  return html.replace(padrao, () => novo);
}

/// O index.html de [base] com o cabeçalho e o main do <noscript> de [pagina].
export function gerarPagina(base, pagina) {
  const url = SITE + pagina.rota;
  const titulo = escapar(pagina.titulo);
  const descricao = escapar(pagina.descricao);
  let html = base;
  html = trocarUmaVez(html, /<title>[^<]*<\/title>/, `<title>${titulo}</title>`, 'title');
  html = trocarUmaVez(
    html,
    /<meta name="description" content="[^"]*">/,
    `<meta name="description" content="${descricao}">`,
    'description',
  );
  html = trocarUmaVez(
    html,
    /<link rel="canonical" href="[^"]*">/,
    `<link rel="canonical" href="${url}">`,
    'canonical',
  );
  html = trocarUmaVez(
    html,
    /<meta property="og:title" content="[^"]*">/,
    `<meta property="og:title" content="${titulo}">`,
    'og:title',
  );
  html = trocarUmaVez(
    html,
    /<meta property="og:description" content="[^"]*">/,
    `<meta property="og:description" content="${descricao}">`,
    'og:description',
  );
  html = trocarUmaVez(
    html,
    /<meta property="og:url" content="[^"]*">/,
    `<meta property="og:url" content="${url}">`,
    'og:url',
  );
  html = trocarUmaVez(
    html,
    /<main>[\s\S]*?<\/main>/,
    `<main>\n${pagina.corpo}\n<p>O Tabernáculo precisa de JavaScript para abrir.</p>\n</main>`,
    'main',
  );
  if (pagina.dados) {
    // `<\/` evita que um "</script>" dentro de uma resposta feche o bloco.
    const json = JSON.stringify(pagina.dados, null, 2).replaceAll('</', '<\\/');
    html = trocarUmaVez(
      html,
      /<\/head>/,
      `<script type="application/ld+json">\n${json}\n</script>\n</head>`,
      '</head>',
    );
  }
  return html;
}

function principal() {
  const build = resolve(process.argv[2] ?? join(RAIZ, 'build/web'));
  const base = readFileSync(join(build, 'index.html'), 'utf8');
  for (const pagina of paginas()) {
    const arquivo = join(build, `${pagina.rota}.html`);
    writeFileSync(arquivo, gerarPagina(base, pagina));
    console.log(`ok ${pagina.rota}.html`);
  }
}

if (process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  principal();
}
