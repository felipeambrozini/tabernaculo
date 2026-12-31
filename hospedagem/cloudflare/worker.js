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
    return env.ASSETS.fetch(request);
  },
};
