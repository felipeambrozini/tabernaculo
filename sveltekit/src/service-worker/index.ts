import { self } from '$app/service-worker';
import { immutable, prerendered } from '$app/manifest';
import { version } from '$app/env';

const CACHE = `tabernaculo-${version}`;
// O shell entra no precache. Textos e capas (dezenas de MB) só entram no
// cache depois de abertos, que é o offline que o app atual promete.
// Todo caminho é relativo ao escopo do service worker, como os do
// $app/manifest: caminho absoluto (/manifest.webmanifest) resolve para a
// raiz do domínio, dá 404 fora dela (/tabernaculo/), o addAll rejeita
// inteiro e o service worker nunca instala, o que também mata o convite
// de instalação do Chrome e trava o cadastro dos lembretes.
const ROTAS_PRINCIPAIS = new Set(['hoje', 'biblia', 'devocional', 'biblioteca', 'plano']);
const PRECACHE = [
	...immutable.map((item) => item.path),
	'200.html',
	'manifest.webmanifest',
	'manifest-claro.webmanifest',
	'manifest-escuro.webmanifest',
	'icons/Icon-192.png',
	'icons/Icon-claro-192.png',
	'icons/Icon-vazio-512.png',
	'icons/Icon-vazio-claro-512.png',
	'fontes/Cinzel-Variable.ttf',
	'fontes/Montserrat-Variable.ttf',
	...prerendered.map((item) => item.path).filter((caminho) => ROTAS_PRINCIPAIS.has(caminho))
].filter((caminho) => !caminho.startsWith('dados/') && !caminho.startsWith('capas/'));

self.addEventListener('install', (evento) => {
	evento.waitUntil(
		caches
			.open(CACHE)
			// cache: 'reload' fura o cache HTTP do navegador: sem isso, o
			// precache da versão nova pode guardar o HTML da anterior
			// (a rota /hoje não é .html e o Hosting a serve com o
			// max-age padrão de uma hora), e esse HTML aponta para
			// arquivos que o deploy apagou. Era o que travava a abertura
			// depois de um deploy, até limpar os dados do site.
			.then((cache) =>
				cache.addAll(PRECACHE.map((caminho) => new Request(caminho, { cache: 'reload' })))
			)
			.then(() => self.skipWaiting())
	);
});

self.addEventListener('activate', (evento) => {
	evento.waitUntil(
		caches
			.keys()
			.then((chaves) => {
				// Cache Storage é da origem: só apaga os próprios antigos,
				// nunca os do app Flutter nem os áudios baixados. A
				// geração anterior do shell fica mais um ciclo: uma aba
				// ainda aberta na versão velha pede os arquivos dela ao
				// service worker novo, e sem essa reserva o pedido cai
				// na rede, onde o deploy já apagou esses arquivos.
				const geracoes = chaves
					.filter(
						(chave) =>
							chave.startsWith('tabernaculo-') &&
							chave !== 'tabernaculo-audios' &&
							chave !== 'tabernaculo-textos'
					)
					.sort();
				const manter = new Set([CACHE, geracoes.at(-2)].filter(Boolean));
				return Promise.all(
					geracoes.filter((chave) => !manter.has(chave)).map((chave) => caches.delete(chave))
				);
			})
			.then(() => self.clients.claim())
	);
});

self.addEventListener('fetch', (evento) => {
	const url = new URL(evento.request.url);
	if (evento.request.method !== 'GET' || url.origin !== self.location.origin) return;

	evento.respondWith(
		(async () => {
			// Textos e capas moram num cache próprio, que sobrevive às
			// gerações do shell: são o offline já lido, não o build.
			const ehTexto = /\/(dados|capas)\//.test(url.pathname);
			const cache = await caches.open(ehTexto ? 'tabernaculo-textos' : CACHE);
			// Navegação é rede primeiro, sem cache HTTP: o HTML guardado
			// aponta para os arquivos do build anterior, que o deploy
			// apaga; servi-lo depois de um deploy faz a página pedir
			// arquivos que não existem mais, a hidratação nunca acontece
			// e a abertura fica travada na tela. O fetch comum ainda
			// passava pelo cache HTTP do navegador (a rota não é .html e
			// vinha com max-age de uma hora), então o HTML velho voltava
			// mesmo com a rede primeiro. Sem rede, vale a cópia guardada.
			if (evento.request.mode === 'navigate') {
				try {
					const resposta = await fetch(evento.request.url, {
						cache: 'no-store',
						credentials: 'same-origin',
						headers: evento.request.headers
					});
					if (resposta.ok) await cache.put(evento.request, resposta.clone());
					return resposta;
				} catch {
					const guardado = await caches.match(evento.request);
					if (guardado) return guardado;
					const reserva = await cache.match('200.html');
					if (reserva) return reserva;
					throw new Error('Sem conexão e sem cópia guardada desta página.');
				}
			}
			// version.json e manifestos dizem qual é a versão atual: do
			// cache, eles esconderiam o deploy novo da própria checagem
			// de atualização. Rede primeiro, cache só sem conexão.
			const ehVersao =
				url.pathname.endsWith('/version.json') || /\/manifest[^/]*\.webmanifest$/.test(url.pathname);
			if (ehVersao) {
				try {
					const resposta = await fetch(evento.request, { cache: 'no-store' });
					if (resposta.ok) await cache.put(evento.request, resposta.clone());
					return resposta;
				} catch {
					const guardado = await caches.match(evento.request);
					if (guardado) return guardado;
					throw new Error('Sem conexão e sem cópia guardada deste arquivo.');
				}
			}
			// caches.match procura em todas as gerações: arquivo do build
			// anterior, pedido por uma aba ainda aberta nele, sai da
			// reserva em vez de bater na rede onde ele não existe mais.
			const guardado = (await cache.match(evento.request)) ?? (await caches.match(evento.request));
			if (guardado) {
				// Textos e capas: serve o guardado e atualiza por trás.
				// Cache-first puro prendia a capa antiga para sempre,
				// mesmo depois do deploy com a capa nova.
				if (ehTexto) {
					evento.waitUntil(
						fetch(evento.request, { cache: 'no-store' })
							.then(async (resposta) => {
								if (resposta.ok) await cache.put(evento.request, resposta);
							})
							.catch(() => {})
					);
				}
				return guardado;
			}
			const resposta = await fetch(evento.request);
			if (resposta.ok) cache.put(evento.request, resposta.clone());
			return resposta;
		})()
	);
});

// Push do lembrete: exibe sempre, também com o app em primeiro plano
// (o onMessage da web não exibe nada e o lembrete sumia). A mensagem é
// data-only: título, corpo, chave do slot e minutos vêm em data.
self.addEventListener('push', (evento: PushEvent) => {
	const dados = (() => {
		try {
			return evento.data?.json() ?? {};
		} catch {
			return {};
		}
	})();
	const conteudo = dados.data ?? dados.notification ?? dados;
	const titulo = conteudo.titulo ?? conteudo.title ?? 'Tabernáculo';
	const corpo = conteudo.corpo ?? conteudo.body ?? 'Hora da sua leitura.';
	evento.waitUntil(
		self.registration.showNotification(titulo, {
			body: corpo,
			icon: 'icons/Icon-192.png',
			// Ícone pequeno da barra de status: sem ele o Android usa
			// o sino genérico do Chrome. Silhueta monocromática do
			// Tabernáculo, só alfa, que o sistema tinge conforme o
			// tema — nunca a logo sólida. A fonte é o vetor
			// icones/Icon-badge.svg; o badge vai em PNG renderizado
			// dele porque o Chrome no Android decodifica bitmap.
			badge: 'icons/Icon-badge-96.png',
			// Tag por slot: reentrega do mesmo lembrete substitui, os
			// slots do dia continuam independentes.
			tag: conteudo.chave ?? 'lembrete-devocional',
			data: { chave: conteudo.chave, url: conteudo.url }
		})
	);
});

// Toque reaproveita a aba aberta e leva ?lembrete=<chave>, que o layout
// traduz na rota da leitura respeitando os interruptores e remove da
// URL. Sem chave, Hoje.
self.addEventListener('notificationclick', (evento: NotificationEvent) => {
	evento.notification.close();
	const chave = evento.notification.data?.chave as string | undefined;
	const destino = new URL(
		chave ? `./hoje?lembrete=${encodeURIComponent(chave)}` : './hoje',
		self.location.href
	);
	evento.waitUntil(
		self.clients
			.matchAll({ type: 'window', includeUncontrolled: true })
			.then(async (janelas) => {
				const aberta = janelas[0] as WindowClient | undefined;
				if (aberta && 'navigate' in aberta) {
					const navegada = await aberta.navigate(destino.href).catch(() => null);
					if (navegada) return navegada.focus();
				}
				return self.clients.openWindow(destino.href);
			})
	);
});
