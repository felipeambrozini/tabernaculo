import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import test from 'node:test';

const ler = (caminho) => readFile(new URL(caminho, import.meta.url), 'utf8');

// Item 4 da auditoria: apagar a conta limpa também a reserva das
// Conversas e o lembrete deste aparelho, quando der; as denúncias
// ficam até a revisão, e a política diz isso claramente.
test('apagar conta apaga a reserva e o lembrete do aparelho, sem travar', async () => {
	const conta = await ler('../src/lib/conta.ts');
	const apagar = conta.slice(conta.indexOf('export async function apagarConta'));
	// Reautenticação continua antes de apagar qualquer coisa.
	assert.ok(apagar.indexOf('reauthenticateWithPopup') < apagar.indexOf('reservasDasConversas'));
	// Reserva e lembrete saem ainda com a conta viva, antes do
	// documento e da conta em si, e falha neles não segura a retirada.
	assert.match(apagar, /deleteDoc\(doc\(db, 'reservasDasConversas', usuario\.uid\)\)\.catch/);
	assert.match(apagar, /await desativarLembretes\(\)/);
	assert.ok(apagar.indexOf('reservasDasConversas') < apagar.indexOf("doc(db, 'usuarios'"));
	assert.ok(apagar.indexOf('desativarLembretes') < apagar.indexOf('await usuario.delete()'));
	// O cadastro local do lembrete sai no Apagar conta (o Sair o preserva).
	assert.match(apagar, /localStorage\.removeItem\('tabernaculo:lembretes'\)/);
});

test('regra da reserva só permite apagar o próprio documento', async () => {
	const regras = await ler('../../firestore.rules');
	const bloco = regras.slice(
		regras.indexOf('match /reservasDasConversas/{uid}'),
		regras.indexOf('match /erros/{id}')
	);
	assert.match(bloco, /allow delete: if provedorConfiavel\(\) && request\.auth\.uid == uid;/);
	assert.match(bloco, /allow read, create, update: if false;/);
});

test('política diz que a denúncia fica depois de apagar a conta', async () => {
	const politica = await ler('../src/routes/privacidade/+page.svelte');
	assert.match(politica, /Apagar a conta não\s+apaga uma denúncia já\s+enviada/);
	assert.match(politica, /apagar a conta não a apaga antes disso/);
	assert.match(politica, /denúncias de\s+resposta já enviadas são a exceção/);
	assert.match(politica, /registro de lembrete deste aparelho/);
});
