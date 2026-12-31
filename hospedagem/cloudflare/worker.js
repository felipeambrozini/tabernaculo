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
    return env.ASSETS.fetch(request);
  },
};
