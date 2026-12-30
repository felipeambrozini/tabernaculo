#!/usr/bin/env node
// Smoke test do Tabernáculo publicado.
//
// Roda depois do deploy (ver .github/workflows/deploy-web.yml) e responde a
// uma pergunta só: o que está no ar é o build que acabou de ser publicado, e
// o caminho do app (shell, service worker, offline, API de erro) responde como
// o esperado? Não é um teste de navegador: sem Playwright, só HTTP — o que
// pega deploy quebrado, cache velho e rewrite ausente, que é o que mais
// acontece.
//
// Uso:
//   node tool/smoke_web.mjs
//   SMOKE_BUILD_ID=<sha> node tool/smoke_web.mjs
//   SMOKE_BASE_URL=http://localhost:5000 node tool/smoke_web.mjs
//
// Com SMOKE_BUILD_ID, espera o service worker publicado conter o SHA antes de
// checar o resto: é o sinal de que o Hosting já está servindo o build novo, e
// evita falha por propagação de CDN.

const BASE = (process.env.SMOKE_BASE_URL || 'https://www.felipeambrozini.com.br')
  .replace(/\/+$/, '');
// Transição feita: o SvelteKit mora em /tabernaculo e o Flutter em
// /tabernaculo-flutter. O /tabernaculo-v2 de teste só responde a despedida.
const APP = '/tabernaculo';
const FLUTTER = '/tabernaculo-flutter';
const BUILD_ID = process.env.SMOKE_BUILD_ID || '';
const ESPERA_MS = Number(process.env.SMOKE_ESPERA_MS || 5000);
const TENTATIVAS = Number(process.env.SMOKE_TENTATIVAS || 24);

let falhas = 0;

function ok(nome) {
  console.log(`ok    ${nome}`);
}

function falhou(nome, detalhe) {
  falhas++;
  console.log(`FALHA ${nome}\n      ${detalhe}`);
}

function conferir(condicao, mensagem) {
  if (!condicao) throw new Error(mensagem);
}

async function pedir(caminho, opcoes = {}) {
  return fetch(BASE + caminho, {
    redirect: 'manual',
    signal: AbortSignal.timeout(60000),
    ...opcoes,
  });
}

async function esperar(descricao, verificacao) {
  let ultimo;
  for (let tentativa = 1; tentativa <= TENTATIVAS; tentativa++) {
    try {
      await verificacao();
      return;
    } catch (erro) {
      ultimo = erro;
      if (tentativa < TENTATIVAS) {
        await new Promise((resolver) => setTimeout(resolver, ESPERA_MS));
      }
    }
  }
  throw new Error(
    `${descricao} não ficou pronto em ${(TENTATIVAS * ESPERA_MS) / 1000}s: ` +
    `${ultimo?.message ?? ultimo}`,
  );
}

async function caso(nome, verificacao) {
  try {
    await verificacao();
    ok(nome);
  } catch (erro) {
    falhou(nome, erro.message);
  }
}

// O build novo chega ao CDN alguns segundos depois do deploy. O worker tem o
// SHA do commit no corpo (substituído no CI), então ele é o marcador exato.
if (BUILD_ID) {
  try {
    await esperar('o build novo no ar', async () => {
      const resposta = await pedir(`${FLUTTER}/firebase-messaging-sw.js`);
      conferir(resposta.ok, `status ${resposta.status}`);
      const texto = await resposta.text();
      conferir(texto.includes(BUILD_ID), 'service worker ainda é o anterior');
    });
    ok(`build ${BUILD_ID.slice(0, 12)} já está no ar`);
  } catch (erro) {
    falhou('build novo no ar', erro.message);
  }
}

await caso('página inicial responde com HTML e metadados', async () => {
  const resposta = await pedir(`${APP}/`);
  conferir(resposta.status === 200, `status ${resposta.status}`);
  conferir(
    (resposta.headers.get('content-type') || '').includes('text/html'),
    'content-type não é HTML',
  );
  const html = await resposta.text();
  conferir(html.includes('lang="pt-BR"'), 'falta lang="pt-BR"');
  conferir(html.includes('manifest.webmanifest'), 'falta o manifest');
  conferir(
    !html.includes('flutter_bootstrap.js'),
    'a inicial ainda é o Flutter, não o SvelteKit',
  );
  conferir(
    (resposta.headers.get('cache-control') || '').includes('no-cache'),
    'index.html sem no-cache',
  );
  conferir(
    resposta.headers.get('x-content-type-options') === 'nosniff',
    'falta X-Content-Type-Options',
  );
  conferir(
    (resposta.headers.get('content-security-policy') || '')
      .includes("frame-ancestors 'none'"),
    'falta a CSP de frame-ancestors',
  );
  conferir(
    (resposta.headers.get('strict-transport-security') || '')
      .includes('max-age='),
    'falta HSTS',
  );
});

await caso('bootstrap do Flutter é o próprio, sem o service worker dele', async () => {
  const resposta = await pedir(`${FLUTTER}/flutter_bootstrap.js`);
  conferir(resposta.status === 200, `status ${resposta.status}`);
  const texto = await resposta.text();
  // O loader do Flutter carrega a biblioteca inteira no arquivo e cita
  // `serviceWorkerSettings` no código dela; o que importa é a chamada final,
  // que é a nossa e vai sem settings. Procurar a string no arquivo daria
  // falso negativo em todo build.
  conferir(
    /_flutter\.loader\.load\(\s*\)\s*;?\s*$/.test(texto),
    'o load() final não é o nosso, sem serviceWorkerSettings',
  );
});

await caso('manifest PWA tem escopo, idioma e ícones', async () => {
  const resposta = await pedir(`${APP}/manifest.webmanifest`);
  conferir(resposta.status === 200, `status ${resposta.status}`);
  const manifest = await resposta.json();
  conferir(manifest.lang === 'pt-BR', 'lang ausente ou diferente de pt-BR');
  conferir(typeof manifest.scope === 'string', 'falta scope');
  conferir(manifest.display === 'standalone', 'display não é standalone');
  // Dois ícones de propósito: o de verdade em 192 (lançador) e o vazio em
  // 512 (splash do Android nasce só na cor do tema). Sem maskable, para a
  // splash não preferir o desenho. Ver README, "Ícone, splash e fontes".
  const icones = Array.isArray(manifest.icons) ? manifest.icons : [];
  conferir(
    icones.some((i) => i.src === 'icons/Icon-192.png') &&
      icones.some((i) => i.src.startsWith('icons/Icon-vazio-512.png')),
    'faltam o ícone do lançador ou o vazio da splash',
  );
  // A escolha do ícone na instalação: um manifesto por desenho, mesmo id e
  // escopo, cada um com o seu vazio de splash na cor do fundo.
  for (const [arquivo, lancador, vazio, fundo] of [
    ['manifest-escuro.webmanifest', 'icons/Icon-192.png',
      'icons/Icon-vazio-512.png', '#2E1B10'],
    ['manifest-claro.webmanifest', 'icons/Icon-claro-192.png',
      'icons/Icon-vazio-claro-512.png', '#F7F1E3'],
  ]) {
    const r = await pedir(`${APP}/${arquivo}`);
    conferir(r.status === 200, `${arquivo}: status ${r.status}`);
    const m = await r.json();
    conferir(m.id === manifest.id && m.scope === manifest.scope,
      `${arquivo}: id ou escopo diferente do manifest.json`);
    conferir(m.background_color === fundo,
      `${arquivo}: background_color ${m.background_color}`);
    const lista = Array.isArray(m.icons) ? m.icons : [];
    conferir(
      lista.some((i) => i.src === lancador) &&
        lista.some((i) => i.src.startsWith(vazio)) &&
        !lista.some((i) => (i.purpose || '').includes('maskable')),
      `${arquivo}: ícones fora do esperado`,
    );
  }
});

await caso('precache_manifest.json lista o build com hash', async () => {
  const resposta = await pedir(`${FLUTTER}/precache_manifest.json`);
  conferir(resposta.status === 200, `status ${resposta.status}`);
  const manifesto = await resposta.json();
  conferir(
    Array.isArray(manifesto.entries) && manifesto.entries.length > 100,
    'manifesto vazio ou pequeno demais',
  );
  const principal = manifesto.entries.find((entrada) =>
    /^main\.dart\.[0-9a-f]+\.js$/.test(entrada.url));
  conferir(principal, 'main.dart com hash não está no manifesto');
  const comHash = manifesto.entries.filter((entrada) => entrada.urlHashed);
  conferir(comHash.length > 100, 'quase nada tem hash de conteúdo');

  // O arquivo principal precisa existir e ser servido como imutável; sem
  // isso, o cache offline guarda um nome que o Hosting não serve.
  const arquivo = await pedir(`${FLUTTER}/${principal.url}`, {method: 'HEAD'});
  conferir(arquivo.status === 200, `main.dart: status ${arquivo.status}`);
  conferir(
    (arquivo.headers.get('cache-control') || '').includes('immutable'),
    'main.dart com hash não é imutável',
  );
});

await caso('service worker do SvelteKit tem push e cache offline', async () => {
  const resposta = await pedir(`${APP}/service-worker.js`);
  conferir(resposta.status === 200, `status ${resposta.status}`);
  conferir(
    (resposta.headers.get('content-type') || '').includes('javascript'),
    'content-type não é JavaScript',
  );
  conferir(
    (resposta.headers.get('cache-control') || '').includes('no-cache'),
    'worker sem no-cache',
  );
  const texto = await resposta.text();
  conferir(texto.includes('push'), 'falta o handler de push');
  conferir(texto.includes('fetch'), 'falta o handler de cache offline');
  // O worker de despedida do Flutter no mesmo endereço: é ele que tira o
  // registro antigo do escopo /tabernaculo/ de quem tinha o PWA instalado.
  const despedida = await pedir(`${APP}/firebase-messaging-sw.js`);
  conferir(despedida.status === 200, `despedida: status ${despedida.status}`);
  conferir(
    (await despedida.text()).includes('unregister'),
    'falta o worker de despedida do Flutter',
  );
});

await caso('service worker do Flutter tem push e cache offline', async () => {
  const resposta = await pedir(`${FLUTTER}/firebase-messaging-sw.js`);
  conferir(resposta.status === 200, `status ${resposta.status}`);
  conferir(
    (resposta.headers.get('content-type') || '').includes('javascript'),
    'content-type não é JavaScript',
  );
  conferir(
    (resposta.headers.get('cache-control') || '').includes('no-cache'),
    'worker sem no-cache',
  );
  const texto = await resposta.text();
  conferir(
    texto.includes('firebase-messaging-compat'),
    'falta o SDK de mensagens',
  );
  conferir(
    texto.includes("addEventListener('fetch'"),
    'falta o handler de cache offline',
  );
  conferir(
    texto.includes('precache_manifest.json'),
    'o worker não usa o manifesto do build',
  );
  conferir(
    !texto.includes('__FIREBASE_API_KEY_WEB__'),
    'os secrets do Firebase não foram preenchidos no worker',
  );
});

// Rota interna sem HTML próprio cai no shell do SvelteKit (o 200.html do
// adapter-static, pelo rewrite /tabernaculo/** do firebase.json). O título
// da Hoje só nasce no cliente, quando a página monta: o shell cru não tem
// <title> da rota, e cobrar isso aqui reprova um deploy são. O que o smoke
// prova é que quem responde é o shell do SvelteKit, com a abertura e o
// manifesto dele, e não o Flutter nem um 404 do Hosting.
await caso('rota interna cai no shell do app', async () => {
  const resposta = await pedir(`${APP}/hoje`);
  conferir(resposta.status === 200, `status ${resposta.status}`);
  conferir(
    (resposta.headers.get('content-type') || '').includes('text/html'),
    'rota interna não devolve HTML',
  );
  const html = await resposta.text();
  conferir(
    html.includes('id="carregando"') && html.includes('manifest.webmanifest'),
    'não é o shell do SvelteKit',
  );
  conferir(
    !html.includes('flutter_bootstrap.js'),
    'a rota interna ainda abre o Flutter',
  );
});

// Cada página de texto tem HTML próprio nos dois apps: no SvelteKit é a
// página pré-renderizada, com o título dela; no Flutter é a gerada por
// tool/paginas_estaticas.mjs, com canonical apontando para /tabernaculo/.
for (const rota of ['sobre', 'faq', 'privacidade', 'termos']) {
  await caso(`/${rota} abre no SvelteKit com título próprio`, async () => {
    const resposta = await pedir(`${APP}/${rota}`);
    conferir(resposta.status === 200, `status ${resposta.status}`);
    conferir(
      (resposta.headers.get('cache-control') || '').includes('no-cache'),
      'sem no-cache',
    );
    const html = await resposta.text();
    conferir(
      /<title>[^<]+ \| Tabernáculo<\/title>/.test(html),
      'não é a página pré-renderizada do SvelteKit',
    );
    conferir(
      !html.includes('flutter_bootstrap.js'),
      'a página ainda abre o Flutter',
    );
  });
  await caso(`/tabernaculo-flutter/${rota} tem canonical para o app`, async () => {
    const resposta = await pedir(`${FLUTTER}/${rota}`);
    conferir(resposta.status === 200, `status ${resposta.status}`);
    const html = await resposta.text();
    conferir(
      html.includes(`<link rel="canonical" href="https://www.felipeambrozini.com.br/tabernaculo/${rota}">`),
      'canonical não aponta para /tabernaculo/',
    );
    conferir(html.includes('flutter_bootstrap.js'), 'não abre o Flutter');
    if (rota === 'faq') conferir(html.includes('FAQPage'), 'falta o FAQPage');
  });
}

// O endereço de teste acabou: /tabernaculo-v2/ só leva ao mesmo caminho em
// /tabernaculo/, e o worker de lá é o de despedida que se desregistra.
await caso('/tabernaculo-v2 só responde a despedida', async () => {
  const resposta = await pedir('/tabernaculo-v2/hoje');
  conferir(resposta.status === 200, `status ${resposta.status}`);
  const html = await resposta.text();
  conferir(
    html.includes("replace(/^\\/tabernaculo-v2"),
    'não é a página de despedida do endereço de teste',
  );
  const worker = await pedir('/tabernaculo-v2/service-worker.js');
  conferir(worker.status === 200, `worker: status ${worker.status}`);
  conferir(
    (await worker.text()).includes('unregister'),
    'falta o worker de despedida do endereço de teste',
  );
});

await caso('página de links responde com a foto', async () => {
  let resposta = await pedir('/links');
  // O Hosting pode mandar /links para /links/ antes de servir o index.html.
  if ([301, 302].includes(resposta.status)) resposta = await pedir('/links/');
  conferir(resposta.status === 200, `status ${resposta.status}`);
  const html = await resposta.text();
  conferir(html.includes('/links/felipe.webp'), 'não é a página de links');
  const foto = await pedir('/links/felipe.webp');
  conferir(foto.status === 200, `foto: status ${foto.status}`);
});

await caso('API de erro está publicada pelo rewrite', async () => {
  // GET de propósito: a Function responde 405 JSON, o que prova o rewrite e a
  // Function juntos. Um 404 aqui costuma ser a Function ainda subindo.
  let ultima = null;
  for (let tentativa = 1; tentativa <= 12; tentativa++) {
    const resposta = await pedir(`${APP}/api/erro`);
    if (resposta.status === 405) {
      conferir(
        (resposta.headers.get('content-type') || '').includes('application/json'),
        '405 sem JSON',
      );
      return;
    }
    ultima = resposta.status;
    await new Promise((resolver) => setTimeout(resolver, ESPERA_MS));
  }
  throw new Error(`status ${ultima} (esperado 405)`);
});

await caso('robots.txt e sitemap continuam na raiz', async () => {
  const robots = await pedir('/robots.txt');
  conferir(robots.status === 200, `robots: status ${robots.status}`);
  conferir((await robots.text()).includes('Sitemap:'), 'robots sem sitemap');
  const sitemap = await pedir('/sitemap.xml');
  conferir(sitemap.status === 200, `sitemap: status ${sitemap.status}`);
});

// A raiz do apex já caiu no "Site Not Found" porque o 301 do firebase.json
// não alcançou o domínio ligado depois. O index.html de fallback na raiz do
// public precisa responder e mandar para o app em qualquer domínio.
await caso('raiz do domínio cai no app', async () => {
  const resposta = await pedir('/');
  // Tanto o 301 do firebase.json quanto o index.html de fallback são válidos.
  conferir([200, 301].includes(resposta.status), `status ${resposta.status}`);
  if (resposta.status === 200) {
    const html = await resposta.text();
    conferir(html.includes('/tabernaculo/'), 'a raiz não aponta para o app');
  } else {
    conferir(
      (resposta.headers.get('location') || '').includes('/tabernaculo/'),
      'o redirecionamento da raiz não aponta para o app',
    );
  }
});

// O apex foi o domínio que ficou sem o 301 (ver comentário no workflow). Checar
// só o www não pegaria a regressão. Em execução local não há apex para testar.
const hostname = new URL(BASE).hostname;
if (hostname.endsWith('felipeambrozini.com.br')) {
  const apex = hostname.replace(/^www\./, '');
  await caso('raiz do apex não cai no Site Not Found', async () => {
    const resposta = await fetch(`https://${apex}/`, {
      redirect: 'follow',
      signal: AbortSignal.timeout(60000),
    });
    conferir(resposta.status === 200, `status ${resposta.status}`);
    const html = await resposta.text();
    conferir(
      html.includes('manifest.webmanifest'),
      'a raiz do apex não abre o app',
    );
  });
}

// Sem este arquivo, ou com o que o Hosting gerava sozinho (só o pacote
// antigo), o Android não verifica o App Link e os links abrem no navegador.
await caso('assetlinks.json autoriza o app Android', async () => {
  const resposta = await pedir('/.well-known/assetlinks.json');
  conferir(resposta.status === 200, `status ${resposta.status}`);
  conferir(
    (resposta.headers.get('content-type') || '').includes('application/json'),
    'content-type não é JSON',
  );
  const declaracoes = await resposta.json();
  conferir(
    declaracoes.some(
      (d) => d.target?.package_name === 'com.felipeambrozini.tabernaculo',
    ),
    'falta o pacote com.felipeambrozini.tabernaculo',
  );
});

console.log(falhas === 0 ? '\nSite publicado ok.' : `\n${falhas} falha(s).`);
process.exit(falhas === 0 ? 0 : 1);
