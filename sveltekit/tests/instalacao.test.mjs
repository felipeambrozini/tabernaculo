import assert from 'node:assert/strict';
import { access, readFile } from 'node:fs/promises';
import test from 'node:test';

const ler = (caminho) => readFile(new URL(caminho, import.meta.url), 'utf8');

test('manifestos claro e escuro iguais aos do Flutter, mesmo id e escopo', async () => {
	const claro = JSON.parse(await ler('../static/manifest-claro.webmanifest'));
	const escuro = JSON.parse(await ler('../static/manifest-escuro.webmanifest'));
	const padrao = JSON.parse(await ler('../static/manifest.webmanifest'));
	assert.deepEqual(padrao, escuro);
	for (const manifesto of [claro, escuro]) {
		assert.equal(manifesto.id, './');
		assert.equal(manifesto.scope, './');
		assert.equal(manifesto.start_url, '.');
		assert.equal(manifesto.display, 'standalone');
		assert.equal(manifesto.short_name, 'Tabernáculo');
		for (const icone of manifesto.icons) {
			// Os ícones do manifesto existem em icones/ e são copiados
			// para static/icons no preparar: ícone faltando mata o
			// convite de instalação do Chrome. A consulta na URL do
			// ícone vazio (?splash=vazia) força o Chrome a regenerar o
			// WebAPK de quem instalou antes da splash vazia, quando a
			// tela do sistema ainda nascia com o logo.
			await access(
				new URL(`../icones/${icone.src.replace('icons/', '').split('?')[0]}`, import.meta.url)
			);
		}
	}
	assert.equal(claro.background_color, '#F7F1E3');
	assert.equal(claro.theme_color, '#7A5C12');
	assert.equal(escuro.background_color, '#2E1B10');
	assert.equal(escuro.theme_color, '#C9A227');
	assert.notDeepEqual(claro.icons, escuro.icons);
});

test('app.html guarda o convite e escolhe o manifesto antes de o Svelte carregar', async () => {
	const html = await ler('../src/app.html');
	assert.match(html, /beforeinstallprompt/);
	assert.match(html, /convitePraInstalar/);
	assert.match(html, /appinstalled/);
	assert.match(html, /manifest-' \+ icone \+ '\.webmanifest/);
	assert.match(html, /icone_do_app/);
	assert.match(html, /querInstalar/);
});

test('precache do service worker só com caminhos relativos ao escopo', async () => {
	const sw = await ler('../src/service-worker/index.ts');
	// Caminho absoluto resolve para a raiz do domínio, dá 404 em
	// /tabernaculo/, o addAll rejeita e o service worker nunca
	// instala: sem ele não há convite de instalação nem cadastro de
	// lembretes.
	assert.doesNotMatch(sw, /'\/manifest/);
	assert.doesNotMatch(sw, /'\/icons\//);
	assert.doesNotMatch(sw, /'\/fontes\//);
	assert.doesNotMatch(sw, /cache\.match\('\/200\.html'\)/);
	assert.match(sw, /'manifest-claro\.webmanifest'/);
	assert.match(sw, /'manifest-escuro\.webmanifest'/);
	assert.match(sw, /new Set\(\['hoje', 'biblia', 'devocional', 'biblioteca', 'plano'\]\)/);
});

test('cartão de instalar da Hoje não depende do convite do navegador', async () => {
	const hoje = await ler('../src/routes/hoje/+page.svelte');
	assert.match(hoje, /ajudaDispensada && podeInstalar && !instalarDispensado/);
	assert.match(hoje, /instalarComoApp/);
	assert.doesNotMatch(hoje, /beforeinstallprompt/);
});

test('cards das Conversas abrem a conversa nova, histórico no botão', async () => {
	const conversas = await ler('../src/routes/conversas/+page.svelte');
	// A carta é link para a conversa nova da persona (/:persona/conversa);
	// o histórico fica no botão do chat, no lugar do botão de iniciar.
	assert.match(conversas, /href="\{base\}\/\{slugDe\(opcao\)\}\/conversa"/);
	assert.match(conversas, /Histórico de conversas/);
	assert.match(conversas, /clockRotateLeft/);
	assert.doesNotMatch(conversas, /title="Nova conversa"/);
	// O histórico que veio da conta aparece sem sair e voltar: a tela
	// ouve o fim da sincronia.
	assert.match(conversas, /tabernaculo:sincronia-terminou/);
});

test('lembretes ligam e mostram os horários antes do cadastro no servidor', async () => {
	const lembretes = await ler('../src/lib/Lembretes.svelte');
	const ligar = lembretes.slice(lembretes.indexOf('async function ligar()'));
	assert.ok(
		ligar.indexOf('pedirPermissaoDeLembretes') < ligar.indexOf('ativo = true'),
		'permissão antes de ligar'
	);
	assert.ok(
		ligar.indexOf('ativo = true') < ligar.indexOf('ativarLembretes(horarios)'),
		'lista aparece antes do cadastro'
	);
	const conta = await ler('../src/lib/conta.ts');
	assert.doesNotMatch(conta, /getMessaging, getToken|getToken\(getMessaging/);
	assert.match(conta, /onRegistered/);
	assert.match(conta, /planoAnual: planoAnualDoAno/);
});

test('arrastar para recarregar com a candeia, em todo o app', async () => {
	const componente = await ler('../src/lib/ArrastarParaRecarregar.svelte');
	assert.match(componente, /Candeia/);
	assert.match(componente, /window\.location\.reload\(\)/);
	assert.match(componente, /window\.scrollY > 0/);
	const layout = await ler('../src/routes/+layout.svelte');
	assert.match(layout, /<ArrastarParaRecarregar \/>/);
	const css = await ler('../src/app.css');
	assert.match(css, /overscroll-behavior-y: none/);
});

test('recursos extras: Revistas e púlpitos na estante, fora da pública', async () => {
	const biblioteca = await ler('../src/routes/biblioteca/+page.svelte');
	assert.match(biblioteca, /catalogoExtras/);
	assert.match(biblioteca, /recursosExtrasAtivo/);
	assert.match(biblioteca, />Revistas</);
	const preparar = await ler('../scripts/preparar-dados.mjs');
	assert.match(preparar, /a_espada_e_a_colher_de_pedreiro/);
	assert.match(preparar, /o_pulpito_de_new_park_street/);
	assert.match(preparar, /o_pulpito_do_tabernaculo_metropolitano/);
	assert.match(preparar, /catalogo-extras\.json/);
	const dados = await ler('../src/lib/dados.ts');
	assert.match(dados, /obraParaAbrir/);
});

test('splash vazia na cor do tema escolhido, como no Flutter', async () => {
	// A tela do sistema nasce vazia, só na cor do tema: name é um espaço
	// e o único ícone grande é o vazio sólido. O logo só aparece depois,
	// sendo montado na abertura do app.
	for (const [arquivo, fundo, vazio] of [
		['manifest-claro.webmanifest', '#F7F1E3', 'icons/Icon-vazio-claro-512.png?splash=vazia'],
		['manifest-escuro.webmanifest', '#2E1B10', 'icons/Icon-vazio-512.png?splash=vazia'],
		['manifest.webmanifest', '#2E1B10', 'icons/Icon-vazio-512.png?splash=vazia']
	]) {
		const manifesto = JSON.parse(await ler(`../static/${arquivo}`));
		assert.equal(manifesto.name, ' ');
		assert.equal(manifesto.short_name, 'Tabernáculo');
		assert.equal(manifesto.background_color, fundo);
		assert.deepEqual(
			manifesto.icons.map((icone) => [icone.src, icone.sizes, icone.purpose]),
			[
				[manifesto.icons[0].src, '192x192', 'any'],
				[vazio, '512x512', 'any']
			]
		);
	}
});

test('folha aberta não arrasta a tela de trás', async () => {
	const css = await ler('../src/app.css');
	assert.match(css, /html:has\(dialog\[open\]\),\s*html:has\(\.veu\) \{\s*overflow: hidden;/);
	assert.match(css, /dialog,\s*\.veu \.folha,\s*\.folha-rolagem \{\s*overscroll-behavior: contain;/);
});

test('amostra do áudio mostra carregando antes de dizer que está lendo', async () => {
	const player = await ler('../src/lib/Player.svelte');
	// Rótulo do Flutter (botao_de_voz.dart): "Preparando a voz…".
	assert.match(player, /Preparando a voz…/);
	const voz = await ler('../src/lib/voz.ts');
	assert.match(voz, /addEventListener\('playing'/);
	assert.doesNotMatch(player, /onplay=/);
});

test('barra do Devocional igual à da Bíblia, sem ícone em cima do título', async () => {
	const barra = await ler('../src/lib/Barra.svelte');
	// minmax(0, ...) deixa título e lados encolherem: sem isso a barra
	// estourava a largura e a tela andava para o lado.
	assert.match(barra, /grid-template-columns: auto minmax\(0, 1fr\) auto;/);
	assert.doesNotMatch(barra, /h1 \{\s*position: absolute;/);
});

test('cartão de plano com compartilhar igual ao Flutter', async () => {
	const pagina = await ler('../src/routes/meus-planos/+page.svelte');
	const cartao = await ler('../src/routes/plano/CartaoDePlano.svelte');
	assert.match(cartao, /title="Compartilhar plano"/);
	assert.match(cartao, /ehPlanoFixo\(plano\)/);
	assert.match(pagina, /Venha ler comigo o plano/);
});
