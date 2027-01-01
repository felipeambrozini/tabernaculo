import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import test from 'node:test';

const ler = (caminho) => readFile(new URL(caminho, import.meta.url), 'utf8');

test('Enter manda a mensagem e Shift+Enter quebra a linha', async () => {
	const pagina = await ler('../src/routes/conversas/+page.svelte');
	assert.match(pagina, /evento\.key === 'Enter' && !evento\.shiftKey/);
	assert.match(pagina, /evento\.preventDefault\(\);\s+void enviar\(\);/);
});

test('persona Felipe responde direto, sem pedir dados de entrada', async () => {
	// A fonte única das personas é o asset do servidor; o cliente não
	// recebe mais a instrução de sistema.
	const doServidor = JSON.parse(
		await ler('../../functions/src/assets/personas.json')
	);
	const instrucoes = doServidor.personas.find((p) => p.id === 'felipe').sistema;
	assert.match(instrucoes, /Responder direto, sem pedir entrada/);
	assert.match(instrucoes, /"devocional para hoje"/);
	assert.doesNotMatch(instrucoes, /peça que o texto seja colado/);
	assert.doesNotMatch(instrucoes, /peça que cole na conversa/);
	assert.doesNotMatch(instrucoes, /confirme quais são Versículos Base/);
});

test('portão de idade, denúncia, grátis e citações como no Flutter', async () => {
	const pagina = await ler('../src/routes/conversas/+page.svelte');
	assert.match(pagina, /Tenho 18 anos ou mais/);
	assert.match(pagina, /tabernaculo:maior-de-idade/);
	assert.match(pagina, /Denunciar resposta/);
	assert.match(pagina, /maxlength="500"/);
	assert.match(pagina, /Sua mensagem grátis foi usada/);
	assert.match(pagina, /Falar no WhatsApp/);
	assert.match(pagina, /\/consultar\//);
	assert.match(pagina, /Resposta interrompida/);
	assert.match(pagina, /Verificando sua conta/);
	assert.match(pagina, /As falas mais antigas saíram quando esta conversa passou de/);
});

test('rotas de persona não redirecionam para /conversas', async () => {
	for (const slug of ['charles-spurgeon', 'felipe-ambrozini']) {
		const historico = await ler(`../src/routes/${slug}/+page.svelte`);
		assert.match(historico, new RegExp(`personaSlug="${slug}" historicoInicial`));
		const nova = await ler(`../src/routes/${slug}/conversa/+page.svelte`);
		assert.match(nova, new RegExp(`personaSlug="${slug}"`));
		const aberta = await ler(`../src/routes/${slug}/conversa/[id]/+page.svelte`);
		assert.match(aberta, /conversaIdInicial=\{data\.id\}/);
	}
});

test('termos têm índice e as nove seções', async () => {
	const termos = await ler('../src/routes/termos/+page.svelte');
	for (const secao of [
		'O serviço',
		'Conta e conteúdo do usuário',
		'Idade mínima',
		'Uso aceitável',
		'Isenção de responsabilidade',
		'Encerramento',
		'Alterações',
		'Lei e foro',
		'Contato'
	]) {
		assert.match(termos, new RegExp(secao));
	}
	assert.match(termos, /foro da comarca de Campinas/);
	assert.match(termos, /Nesta página/);
});

test('perfil sem interruptor de consentimento, com apagar conta', async () => {
	const perfil = await ler('../src/routes/perfil/+page.svelte');
	assert.doesNotMatch(perfil, /role="switch"/);
	assert.match(perfil, /Apagar conta e dados/);
	assert.match(perfil, /Fazer de novo/);
	assert.match(perfil, /perfil\/cronograma\//);
	assert.match(perfil, /Favoritos e notas/);
});

test('consentimento antes do primeiro login na folha de entrar', async () => {
	const folha = await ler('../src/lib/FolhaDeEntrar.svelte');
	assert.match(folha, /Concordar e entrar/);
	assert.match(folha, /loginAppleAtivo/);
	assert.match(folha, /Entrar com Apple/);
});

// Item 1 da auditoria: a persona é montada no servidor. O cliente manda
// só persona, pergunta e histórico, e o personas.json público não carrega
// sistema, escopo nem teto de tokens.
test('cliente não manda systemInstruction nem recebe o sistema da persona', async () => {
	const pagina = await ler('../src/routes/conversas/+page.svelte');
	const lib = await ler('../src/lib/conversas.ts');
	assert.doesNotMatch(pagina, /systemInstruction\s*:/);
	assert.doesNotMatch(lib, /systemInstruction\s*:/);
	assert.match(pagina, /montarPedidoDeConversa\(/);
	assert.match(lib, /export function montarPedidoDeConversa/);
	// Gerado pelo preparar-dados antes do teste (npm test roda o preparar).
	const publicas = JSON.parse(await ler('../static/dados/personas.json'));
	assert.equal(publicas.length, 2);
	for (const persona of publicas) {
		assert.deepEqual(Object.keys(persona).sort(), [
			'boasVindas',
			'id',
			'maxCaracteres',
			'nome',
			'titulo'
		]);
	}
});

test('livros da instrução no servidor acompanham o catálogo', async () => {
	// A lista de livros de functions/src/assets/personas.json é cópia do
	// catálogo (o deploy das Functions só leva functions/): se a estante
	// mudar, esta comparação acusa a cópia desatualizada.
	const doServidor = JSON.parse(
		await ler('../../functions/src/assets/personas.json')
	);
	const catalogo = JSON.parse(await ler('../dados-fonte/catalogo.json'));
	assert.deepEqual(
		doServidor.livros,
		catalogo.map(({ titulo, subtitulo }) => ({ titulo, subtitulo }))
	);
});
