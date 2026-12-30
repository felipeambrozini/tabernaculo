declare const self: ServiceWorkerGlobalScope;
/// <reference types="@sveltejs/kit" />
/// <reference no-default-lib="true"/>
/// <reference lib="esnext" />
/// <reference lib="webworker" />

import { immutable, prerendered } from '$app/manifest';
import { version } from '$app/env';

const sw = self as unknown as ServiceWorkerGlobalScope;
const CACHE = `tabernaculo-${version}`;
// O shell entra no precache. Textos e capas (dezenas de MB) só entram no
// cache depois de abertos, que é o offline que o app atual promete.
// Todo caminho é relativo ao escopo do service worker, como os do
// $app/manifest: caminho absoluto (/manifest.webmanifest) resolve para a
// raiz do domínio, dá 404 fora dela (/tabernaculo-v2/), o addAll rejeita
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

sw.addEventListener('install', (evento) => {
	evento.waitUntil(
		caches
			.open(CACHE)
			.then((cache) => cache.addAll(PRECACHE))
			.then(() => sw.skipWaiting())
	);
});

sw.addEventListener('activate', (evento) => {
	evento.waitUntil(
		caches
			.keys()
			.then((chaves) =>
				Promise.all(
					// Cache Storage é da origem: só apaga os próprios antigos,
					// nunca os do app Flutter nem os áudios baixados.
					chaves
						.filter((chave) => chave.startsWith('tabernaculo-') && chave !== CACHE && chave !== 'tabernaculo-audios')
						.map((chave) => caches.delete(chave))
				)
			)
			.then(() => sw.clients.claim())
	);
});

sw.addEventListener('fetch', (evento) => {
	const url = new URL(evento.request.url);
	if (evento.request.method !== 'GET' || url.origin !== sw.location.origin) return;

	evento.respondWith(
		(async () => {
			const cache = await caches.open(CACHE);
			// Navegação é rede primeiro: o HTML guardado aponta para os
			// arquivos do build anterior, que o deploy apaga; servi-lo do
			// cache depois de um deploy faz a página pedir arquivos que
			// não existem mais, a hidratação nunca acontece e a abertura
			// fica travada na tela. Sem rede, vale a cópia guardada.
			if (evento.request.mode === 'navigate') {
				try {
					const resposta = await fetch(evento.request);
					if (resposta.ok) await cache.put(evento.request, resposta.clone());
					return resposta;
				} catch {
					const guardado = await cache.match(evento.request);
					if (guardado) return guardado;
					const reserva = await cache.match('200.html');
					if (reserva) return reserva;
					throw new Error('Sem conexão e sem cópia guardada desta página.');
				}
			}
			const guardado = await cache.match(evento.request);
			if (guardado) return guardado;
			const resposta = await fetch(evento.request);
			if (resposta.ok) cache.put(evento.request, resposta.clone());
			return resposta;
		})()
	);
});

self.addEventListener('push', (evento: PushEvent) => {
	const dados = (() => { try { return evento.data?.json() ?? {}; } catch { return {}; } })();
	const titulo = dados.notification?.title ?? dados.data?.title ?? 'Tabernáculo';
	const corpo = dados.notification?.body ?? dados.data?.body ?? 'Hora da sua leitura.';
	evento.waitUntil(self.registration.showNotification(titulo, { body: corpo, icon: 'icons/Icon-192.png', data: dados.data ?? {} }));
});
self.addEventListener('notificationclick', (evento: NotificationEvent) => {
	evento.notification.close();
	const destino = new URL(evento.notification.data?.url ?? './hoje', self.location.href);
	evento.waitUntil(
		self.clients.openWindow(destino.origin === self.location.origin ? destino.href : './hoje')
	);
});
