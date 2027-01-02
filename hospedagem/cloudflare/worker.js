// Worker do Tabernáculo no Cloudflare: serve os arquivos estáticos e
// repassa o relatório de erro para a Cloud Function registrarErro,
// equivalente ao rewrite /tabernaculo/api/erro do Firebase Hosting.
export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    if (url.pathname === '/tabernaculo/api/erro') {
      if (request.method !== 'POST') {
        return Response.json({ ok: false }, { status: 405 });
      }
      const cabecalhos = new Headers();
      cabecalhos.set('content-type', request.headers.get('content-type') ?? 'application/json');
      const ip = request.headers.get('cf-connecting-ip');
      if (ip) cabecalhos.set('x-forwarded-for', ip);
      const resposta = await fetch(
        'https://us-central1-devocional-15815.cloudfunctions.net/registrarErro',
        { method: 'POST', headers: cabecalhos, body: request.body },
      );
      return new Response(resposta.body, {
        status: resposta.status,
        headers: { 'content-type': 'application/json', 'cache-control': 'no-store' },
      });
    }
    // Login Google/Apple: o authDomain é o domínio próprio
    // (www.felipeambrozini.com.br, para a sessão não virar
    // armazenamento de terceiros), então o popup e o iframe do Auth
    // pedem /__/auth/handler e /__/auth/iframe neste domínio. Quem
    // servia esse caminho era o Firebase Hosting; na Cloudflare ele
    // não existe e o login caía em 404. O worker repassa para o
    // endereço reservado do projeto, sem seguir redirecionamento: o
    // handler responde 302 para o provedor e quem tem que seguir é
    // o navegador, na janela do popup.
    if (url.pathname.startsWith('/__/auth/')) {
      const cabecalhos = new Headers(request.headers);
      cabecalhos.delete('host');
      const destino =
        'https://devocional-15815.firebaseapp.com' + url.pathname + url.search;
      const resposta = await fetch(destino, {
        method: request.method,
        headers: cabecalhos,
        body:
          request.method === 'GET' || request.method === 'HEAD'
            ? undefined
            : request.body,
        redirect: 'manual',
      });
      return new Response(resposta.body, {
        status: resposta.status,
        headers: resposta.headers,
      });
    }
    // Endereços antigos de despedida: qualquer caminho cai na página
    // de despedida, como o rewrite do Firebase. No _redirects isso
    // vira loop com o tratamento automático de index.html.
    if (url.pathname.startsWith('/devocional/') || url.pathname.startsWith('/tabernaculo-v2/')) {
      const despedida = new URL(request.url);
      despedida.pathname = url.pathname.startsWith('/devocional/')
        ? '/devocional/index.html'
        : '/tabernaculo-v2/index.html';
      return env.ASSETS.fetch(new Request(despedida, request));
    }
    // Rotas do app: arquivo com extensão é servido como está; rota sem
    // extensão cai no 200.html, como o rewrite do Firebase. No
    // _redirects a regra /tabernaculo/* capturava também os arquivos
    // de _app, dados e capas, devolvendo HTML no lugar deles.
    if (url.pathname.startsWith('/tabernaculo/')) {
      const ultimo = url.pathname.split('/').pop() ?? '';
      if (!ultimo.includes('.')) {
        const app = new URL(request.url);
        const paginas = ['sobre', 'faq', 'privacidade', 'termos'];
        app.pathname = paginas.includes(ultimo)
          ? `/tabernaculo/${ultimo}.html`
          : '/tabernaculo/200.html';
        return env.ASSETS.fetch(new Request(app, request));
      }
    }
    // Jogo em /jogo/: o índice da pasta não é servido sozinho
    // (html_handling none) e o protótipo carrega o Three.js do unpkg,
    // que a CSP do Tabernáculo em /* não permite. A CSP própria do
    // jogo vale só aqui; a do Tabernáculo continua intacta. O login com
    // Google e os saves na conta (conta.js) carregam o SDK do Firebase
    // do gstatic, falam com os googleapis (Auth e Firestore) e usam o
    // iframe do Auth na própria origem (authDomain é o domínio próprio,
    // servido pelo repasse de /__/auth/* acima).
    if (url.pathname.startsWith('/jogo/')) {
      const destino = new URL(request.url);
      if (url.pathname === '/jogo/') destino.pathname = '/jogo/index.html';
      const resposta = await env.ASSETS.fetch(new Request(destino, request));
      const cabecalhos = new Headers(resposta.headers);
      cabecalhos.set(
        'content-security-policy',
        "default-src 'self'; script-src 'self' 'unsafe-inline' https://unpkg.com https://www.gstatic.com https://www.google.com https://apis.google.com; style-src 'self' 'unsafe-inline'; img-src 'self' data: blob: https://www.google.com https://www.gstatic.com; media-src 'self' data: blob:; font-src 'self'; connect-src 'self' https://unpkg.com https://*.googleapis.com https://www.google.com https://apis.google.com; frame-src 'self' https://www.google.com; worker-src 'self' blob:; object-src 'none'; base-uri 'self'; frame-ancestors 'none'; upgrade-insecure-requests",
      );
      return new Response(resposta.body, {
        status: resposta.status,
        headers: cabecalhos,
      });
    }
    return env.ASSETS.fetch(request);
  },
};
