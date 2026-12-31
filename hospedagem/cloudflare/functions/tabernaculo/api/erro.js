// Repasse do relatório de erro para a Cloud Function registrarErro,
// equivalente ao rewrite /tabernaculo/api/erro do Firebase Hosting.
// O IP real do cliente vai em x-forwarded-for como último item da cadeia,
// que é o que a Function lê sem aceitar endereço forjado pelo cliente.
export async function onRequest(context) {
  const { request } = context;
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
