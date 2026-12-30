// Service worker de despedida do Flutter em /tabernaculo/.
//
// Na transição o SvelteKit assumiu /tabernaculo/ e o Flutter foi para
// /tabernaculo-flutter/. Quem tinha o PWA do Flutter instalado tem este
// arquivo registrado com escopo /tabernaculo/: ele guardava o app offline e
// recebia os lembretes. O navegador procura atualização ao abrir uma página
// do escopo e ao receber um push; quando acha esta versão, ela entra no
// lugar da antiga, apaga o cache offline do Flutter, se desregistra e
// recarrega as janelas abertas, que já caem no SvelteKit e registram o
// worker dele no mesmo escopo. O PWA instalado atualiza sem reinstalar:
// mesmo escopo, mesmo id e mesmo start_url no manifesto.
//
// O áudio baixado (`devocional-audio`) fica: o Flutter em
// /tabernaculo-flutter/ usa o mesmo cache, que é do domínio inteiro.

self.addEventListener('install', () => {
  self.skipWaiting();
});

self.addEventListener('activate', (evento) => {
  evento.waitUntil(
    (async () => {
      try {
        await caches.delete('devocional-offline');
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
          if (!url.pathname.startsWith('/tabernaculo/')) return null;
          return janela.navigate(janela.url).catch(() => null);
        })
      );
    })()
  );
});
