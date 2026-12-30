// Service worker de despedida do endereço de teste (/tabernaculo-v2/).
//
// Quem instalou a v2 tem um worker registrado com escopo /tabernaculo-v2/:
// ele guarda o app de teste para abrir offline e recebe os lembretes. Na
// transição o SvelteKit assumiu /tabernaculo/ e o endereço de teste acabou.
// O navegador procura atualização deste arquivo ao abrir uma página do
// escopo e ao receber um push; quando acha esta versão, ela entra no lugar
// da antiga, se desregistra e manda as janelas abertas para o mesmo caminho
// em /tabernaculo/, onde o app registra o próprio worker e a própria
// inscrição de lembretes. A inscrição antiga morre junto, e a Function
// apaga o cadastro quando o FCM disser que ele não existe mais.
//
// Os caches são do domínio inteiro, não do escopo: o app em /tabernaculo/
// usa os mesmos nomes (`tabernaculo-<versão>`, `tabernaculo-textos`,
// `tabernaculo-audios`). Daqui só saem as entradas com caminho em
// /tabernaculo-v2/; texto e áudio baixados ficam.

self.addEventListener('install', () => {
  self.skipWaiting();
});

self.addEventListener('activate', (evento) => {
  evento.waitUntil(
    (async () => {
      try {
        for (const nome of await caches.keys()) {
          const cache = await caches.open(nome);
          const chaves = await cache.keys();
          await Promise.all(
            chaves
              .filter((requisicao) =>
                new URL(requisicao.url).pathname.startsWith('/tabernaculo-v2/')
              )
              .map((requisicao) => cache.delete(requisicao))
          );
        }
      } catch (_) {
        // Sem acesso ao cache: sobra espaço ocupado, nada quebra.
      }
      await self.registration.unregister();
      const janelas = await self.clients.matchAll({
        type: 'window',
        includeUncontrolled: true,
      });
      await Promise.all(
        janelas.map((janela) => {
          const url = new URL(janela.url);
          if (!url.pathname.startsWith('/tabernaculo-v2')) return null;
          const caminho = url.pathname.replace(
            /^\/tabernaculo-v2(?=\/|$)/,
            '/tabernaculo'
          );
          return janela
            .navigate(
              (caminho === '/tabernaculo' ? '/tabernaculo/' : caminho) +
                url.search +
                url.hash
            )
            .catch(() => null);
        })
      );
    })()
  );
});
