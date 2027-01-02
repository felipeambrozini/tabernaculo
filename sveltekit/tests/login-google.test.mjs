import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import test from 'node:test';

// Login Google caindo em 404 (02/01/2027): o authDomain é o domínio
// próprio, então o popup e o iframe do Auth pedem /__/auth/* neste
// domínio. Quem servia era o Firebase Hosting; na Cloudflare o worker
// repassa para o endereço reservado do projeto.

test('worker repassa /__/auth/* para o projeto, sem seguir o 302', async () => {
	const worker = (await import('../../hospedagem/cloudflare/worker.js')).default;
	const pedidos = [];
	const fetchOriginal = globalThis.fetch;
	globalThis.fetch = async (destino, opcoes) => {
		pedidos.push({ destino, opcoes });
		return new Response(null, {
			status: 302,
			headers: { location: 'https://accounts.google.com/' }
		});
	};
	try {
		const env = {
			ASSETS: { fetch: async () => new Response('404', { status: 404 }) }
		};
		const resposta = await worker.fetch(
			new Request(
				'https://www.felipeambrozini.com.br/__/auth/handler?apiKey=x&authType=signInViaPopup'
			),
			env
		);
		assert.equal(resposta.status, 302);
		assert.equal(resposta.headers.get('location'), 'https://accounts.google.com/');
		assert.equal(pedidos.length, 1);
		assert.equal(
			pedidos[0].destino,
			'https://devocional-15815.firebaseapp.com/__/auth/handler?apiKey=x&authType=signInViaPopup'
		);
		assert.equal(pedidos[0].opcoes.redirect, 'manual');
		assert.equal(pedidos[0].opcoes.headers.get('host'), null);
	} finally {
		globalThis.fetch = fetchOriginal;
	}
});

test('rota do login passa pelo worker e o iframe cabe na CSP', async () => {
	const wrangler = await readFile(
		new URL('../../hospedagem/cloudflare/wrangler.toml', import.meta.url),
		'utf8'
	);
	assert.ok(wrangler.includes('"/__/auth/*"'));
	const cabecalhos = await readFile(
		new URL('../../hospedagem/cloudflare/_headers', import.meta.url),
		'utf8'
	);
	// O iframe do Auth mora no próprio domínio (authDomain próprio).
	assert.match(cabecalhos, /frame-src 'self' /);
});
