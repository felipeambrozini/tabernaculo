import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import test from 'node:test';

// Boas-vindas na conta antiga do Felipe (02/01/2027): o gatilho era a
// ausência da marca local neste aparelho, então conta antiga em aparelho
// novo ou com a marca apagada via as boas-vindas de novo. Elas só podem
// aparecer na criação da conta, no primeiro login.

const ler = (caminho) => readFile(new URL(caminho, import.meta.url), 'utf8');

test('quem arma as boas-vindas é a criação da conta, não a marca local', async () => {
	const conta = await ler('../src/lib/conta.ts');
	// Popup: só conta criada neste login arma a pendência.
	assert.match(conta, /getAdditionalUserInfo\(resultado\)\?\.isNewUser/);
	assert.match(conta, /marcarBoasVindasPendentes\(resultado\.user\.uid\)/);
	// Sessão restaurada: criação e último login no mesmo instante.
	assert.match(conta, /usuario\.metadata\.creationTime/);
	assert.match(conta, /usuario\.metadata\.lastSignInTime/);
	assert.match(conta, /Math\.abs\(ultimoLogin - criada\) <= 60_000/);
	// Pendência e vistas são por conta.
	assert.match(conta, /tabernaculo:boas-vindas-pendentes:\$\{uid\}/);
	assert.match(conta, /tabernaculo:boas-vindas-vistas:\$\{uid\}/);
});

test('portão mostra boas-vindas só com pendência da conta', async () => {
	const portoes = await ler('../src/lib/PortoesDaConta.svelte');
	assert.match(portoes, /boasVindasPendentes\(usuario\.uid\)/);
	assert.match(portoes, /marcarBoasVindasVistas\(usuario\.uid\)/);
	// O gatilho antigo, ausência da marca local, não volta.
	assert.doesNotMatch(
		portoes,
		/localStorage\.getItem\('tabernaculo:boas-vindas-vistas'\) !== '1'/
	);
});
