// Copia os dados reais do Tabernáculo (assets/ do repositório) para a saída
// estática do SvelteKit e gera os índices que o app importa. Nada aqui é
// versionado: os textos continuam morando só em assets/.
import { cp, mkdir, readdir, readFile, rm, stat, writeFile } from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const aqui = path.dirname(fileURLToPath(import.meta.url));
const app = path.resolve(aqui, '..');
const repo = path.resolve(app, '..');
const assets = path.join(repo, 'assets');
const dados = path.join(app, 'static', 'dados');
const gerado = path.join(app, 'src', 'lib', 'gerado');

const ORDEM_CANON = [
	'genesis', 'exodo', 'levitico', 'numeros', 'deuteronomio', 'josue', 'juizes', 'rute',
	'1samuel', '2samuel', '1reis', '2reis', '1cronicas', '2cronicas', 'esdras', 'neemias',
	'ester', 'jo', 'salmos', 'proverbios', 'eclesiastes', 'cantares', 'isaias', 'jeremias',
	'lamentacoes', 'ezequiel', 'daniel', 'oseias', 'joel', 'amos', 'obadias', 'jonas',
	'miqueias', 'naum', 'habacuque', 'sofonias', 'ageu', 'zacarias', 'malaquias', 'mateus',
	'marcos', 'lucas', 'joao', 'atos', 'romanos', '1corintios', '2corintios', 'galatas',
	'efesios', 'filipenses', 'colossenses', '1tessalonicenses', '2tessalonicenses',
	'1timoteo', '2timoteo', 'tito', 'filemom', 'hebreus', 'tiago', '1pedro', '2pedro',
	'1joao', '2joao', '3joao', 'judas', 'apocalipse'
];

// Os dois púlpitos e a revista ficam nos recursos extras, fora da
// Biblioteca pública, como no Flutter: só aparecem para o dono (ou com o
// interruptor recursosExtrasAtivo ligado). A cópia genérica os pula
// porque eles entram normalizados mais abaixo, do indice_en.json para o
// mesmo formato das outras obras.
const FORA_DA_ESTANTE = new Set([
	'o_pulpito_de_new_park_street',
	'o_pulpito_do_tabernaculo_metropolitano',
	'a_espada_e_a_colher_de_pedreiro'
]);

// Metadados iguais aos de lib/dados/biblioteca.dart do Flutter
// (obraDaRevista e obrasDosPulpitos). A pasta é a de assets/; a seção é
// a da estante (a revista mora em revista/ e aparece em Revistas).
const OBRAS_EXTRAS = [
	{
		slug: 'a_espada_e_a_colher_de_pedreiro',
		titulo: 'A Espada e a Colher de Pedreiro',
		subtitulo: 'A revista mensal de Spurgeon, desde 1865 · em inglês',
		secao: 'revistas',
		pasta: 'revista',
		capa: '/capas/capa_a_espada_e_a_colher_de_pedreiro.webp',
		tema: null,
		ingles: true
	},
	{
		slug: 'o_pulpito_de_new_park_street',
		titulo: 'O Púlpito de New Park Street',
		subtitulo: 'Sermões 1 a 347 · em inglês',
		secao: 'sermoes',
		pasta: 'sermoes',
		capa: '/capas/capa_o_pulpito_de_new_park_street.webp',
		tema: null,
		ingles: true
	},
	{
		slug: 'o_pulpito_do_tabernaculo_metropolitano',
		titulo: 'O Púlpito do Tabernáculo Metropolitano',
		subtitulo: 'Sermões 348 a 3563 · em inglês',
		secao: 'sermoes',
		pasta: 'sermoes',
		capa: '/capas/capa_o_pulpito_do_tabernaculo_metropolitano.webp',
		tema: null,
		ingles: true
	}
];

async function copiar(de, para) {
	await mkdir(path.dirname(para), { recursive: true });
	await cp(de, para, { recursive: true });
}

async function tamanho(pasta) {
	let total = 0;
	for (const nome of await readdir(pasta, { withFileTypes: true })) {
		const caminho = path.join(pasta, nome.name);
		total += nome.isDirectory() ? await tamanho(caminho) : (await stat(caminho)).size;
	}
	return total;
}

for (const pasta of [dados, gerado, path.join(app, 'static', 'capas'), path.join(app, 'static', 'fontes'), path.join(app, 'static', 'icons')]) {
	await rm(pasta, { recursive: true, force: true });
	await mkdir(pasta, { recursive: true });
}

// Bíblia: um JSON por capítulo, mais as introduções dos 66 livros.
const canon = [];
for (const [posicao, slug] of ORDEM_CANON.entries()) {
	await copiar(path.join(assets, 'biblia', slug), path.join(dados, 'biblia', slug));
	const indice = JSON.parse(await readFile(path.join(assets, 'biblia', slug, 'indice.json'), 'utf8'));
	canon.push({
		slug,
		nome: indice.nome,
		abrev: indice.abbrev,
		capitulos: indice.capitulos.length,
		testamento: posicao < 39 ? 'antigo' : 'novo'
	});
}
await copiar(path.join(assets, 'biblia', 'introducoes'), path.join(dados, 'biblia', 'introducoes'));
// Títulos exatos dos sermões citados nas introduções, do quoteSource de
// cada uma: a citação no texto sublinha o título inteiro, mesmo com
// vírgula dentro dele ("Cristo, o vencedor de Satanás").
const titulosSermoesCitados = {};
for (const slug of ORDEM_CANON) {
	const introducao = JSON.parse(
		await readFile(path.join(assets, 'biblia', 'introducoes', `${slug}.json`), 'utf8')
	);
	const fonte = introducao.quoteSource?.match(/^Sermão (\d+(?:-\d+)?): (.+)$/);
	if (fonte) titulosSermoesCitados[fonte[1]] = fonte[2];
}
await copiar(path.join(assets, 'biblia', 'comentarios'), path.join(dados, 'biblia', 'comentarios'));
await copiar(path.join(assets, 'biblia', 'falas_divinas'), path.join(dados, 'biblia', 'falas_divinas'));
// Tempos de cada versículo no áudio do capítulo, para o mini player.
await copiar(path.join(app, 'dados-fonte', 'tempos'), path.join(dados, 'tempos'));

// Devocionais e plano de leitura.
for (const nome of ['manha_noite', 'promessas', 'interprete']) {
	await copiar(path.join(assets, 'devocionais', nome), path.join(dados, 'devocionais', nome));
}
for (const nome of [
	'cronograma.json',
	'cronograma_bissexto.json',
	'cronologico.json',
	'cronologico_bissexto.json',
	'genesis_apocalipse.json',
	'genesis_apocalipse_bissexto.json'
]) {
	await copiar(path.join(assets, 'planos', nome), path.join(gerado, nome));
}

// Biblioteca pública: Livros e Sermões, sem os púlpitos em inglês.
const secoes = {};
for (const secao of ['livros', 'sermoes']) {
	const nomes = await readdir(path.join(assets, 'biblioteca', secao));
	secoes[secao] = new Set(nomes.filter((nome) => !FORA_DA_ESTANTE.has(nome)));
	for (const slug of secoes[secao]) {
		await copiar(
			path.join(assets, 'biblioteca', secao, slug),
			path.join(dados, 'biblioteca', secao, slug)
		);
	}
}

// Recursos extras normalizados: indice_en.json vira indice.json e cada
// capítulo (1865/1_en.json, 1_en.json) vira N.json na ordem do índice,
// para a página da obra e a do capítulo lerem igual às outras obras.
// Fora da busca e dos planos, como no Flutter.
const catalogoExtras = [];
for (const obra of OBRAS_EXTRAS) {
	const origem = path.join(assets, 'biblioteca', obra.pasta, obra.slug);
	const destino = path.join(dados, 'biblioteca', obra.pasta, obra.slug);
	const indice = JSON.parse(await readFile(path.join(origem, 'indice_en.json'), 'utf8'));
	await mkdir(destino, { recursive: true });
	for (const [i, capitulo] of indice.capitulos.entries()) {
		await cp(path.join(origem, capitulo.arquivo), path.join(destino, `${i + 1}.json`));
	}
	await writeFile(
		path.join(destino, 'indice.json'),
		JSON.stringify({
			slug: obra.slug,
			capitulos: indice.capitulos.map((capitulo, i) => ({
				titulo: capitulo.titulo,
				arquivo: `${i + 1}.json`,
				inicio: capitulo.inicio ?? [],
				// Metadados do sumário (busca e filtros da revista e dos
				// púlpitos, como no Flutter): sem eles a folha de tema/ano
				// e a busca por número nascem vazias.
				...(capitulo.numero != null ? { numero: capitulo.numero } : {}),
				...(capitulo.ano != null ? { ano: capitulo.ano } : {}),
				...(capitulo.tema ? { tema: capitulo.tema } : {})
			}))
		})
	);
	catalogoExtras.push({ ...obra, capitulos: indice.capitulos.length });
}

// Catálogo na ordem da estante, fonte em dados-fonte/catalogo.json nesta
// branch. Os capítulos vêm do indice.json de cada obra em assets/.
const catalogoFonte = JSON.parse(
	await readFile(path.join(app, 'dados-fonte', 'catalogo.json'), 'utf8')
);
const catalogo = [];
for (const obra of catalogoFonte) {
	const indice = JSON.parse(
		await readFile(path.join(assets, 'biblioteca', obra.secao, obra.slug, 'indice.json'), 'utf8')
	);
	catalogo.push({ ...obra, capitulos: indice.capitulos.length });
}

// Capas, fontes e ícones reais do app. Junto das capas vão os retratos
// das personas (Conversas, Sobre e o player) e os logos dos canais
// (Onde me encontrar, no Sobre), todos de assets/imagens/.
const IMAGENS_AVULSAS = new Set([
	'assinatura_spurgeon.webp',
	'spurgeon.webp',
	'felipe.webp',
	'youtube.webp',
	'instagram.webp'
]);
for (const nome of await readdir(path.join(assets, 'imagens'))) {
	if (nome.startsWith('capa_') || IMAGENS_AVULSAS.has(nome)) {
		await copiar(path.join(assets, 'imagens', nome), path.join(app, 'static', 'capas', nome));
	}
}
await copiar(path.join(assets, 'fontes'), path.join(app, 'static', 'fontes'));
// Texto da OFL das fontes, para a página de licenças (Sobre).
await copiar(path.join(assets, 'licencas', 'OFL.txt'), path.join(app, 'static', 'licencas', 'OFL.txt'));
for (const nome of await readdir(path.join(app, 'icones'))) {
	if (nome.startsWith('Icon')) {
		await copiar(path.join(app, 'icones', nome), path.join(app, 'static', 'icons', nome));
	}
}

const versiculosParaBusca = [];
for (const livro of canon) {
	for (let capitulo = 1; capitulo <= livro.capitulos; capitulo++) {
		const dadosCapitulo = JSON.parse(
			await readFile(path.join(assets, 'biblia', livro.slug, `${capitulo}.json`), 'utf8')
		);
		for (const [versiculo, texto] of Object.entries(dadosCapitulo.versiculos)) {
			versiculosParaBusca.push([livro.slug, capitulo, Number(versiculo), texto]);
		}
	}
}
await writeFile(path.join(dados, 'busca-biblia.json'), JSON.stringify(versiculosParaBusca));

// Busca nos devocionais e na Biblioteca no texto inteiro, com a leitura,
// o título e o parágrafo de cada achado, como os modelos do Flutter.
function textosDe(valor, saida = []) {
	if (typeof valor === 'string') saida.push(valor);
	else if (Array.isArray(valor)) for (const item of valor) textosDe(item, saida);
	else if (valor && typeof valor === 'object') {
		for (const [chave, item] of Object.entries(valor)) {
			if (!['referencia', 'versiculo', 'v', 'temas'].includes(chave)) textosDe(item, saida);
		}
	}
	return saida;
}
const buscaDevocionais = [];
for (const pasta of ['manha_noite', 'promessas', 'interprete']) {
	const nomes = (await readdir(path.join(assets, 'devocionais', pasta)))
		.filter((nome) => nome.endsWith('.json'))
		.sort((a, b) => {
			const [da, ma] = a.replace('.json', '').split('-').map(Number);
			const [db, mb] = b.replace('.json', '').split('-').map(Number);
			return ma - mb || da - db;
		});
	for (const nome of nomes) {
		const chave = nome.replace('.json', '');
		const conteudo = JSON.parse(await readFile(path.join(assets, 'devocionais', pasta, nome), 'utf8'));
		if (pasta === 'promessas') {
			const item = conteudo.promessa ?? conteudo;
			buscaDevocionais.push([
				'promessas', 0, chave, item.titulo ?? 'Promessas de Deus',
				textosDe(item).join('\n'), item.temas ?? []
			]);
		} else {
			for (const leitura of ['manha', 'noite']) {
				const item = conteudo[leitura];
				if (!item) continue;
				buscaDevocionais.push([
					leitura,
					pasta === 'interprete' ? 1 : 0,
					chave,
					item.titulo ?? (pasta === 'interprete' ? 'O Intérprete' : leitura === 'manha' ? 'Manhã' : 'Noite'),
					textosDe(item).join('\n'), item.temas ?? []
				]);
			}
		}
	}
}
await writeFile(path.join(dados, 'busca-devocionais.json'), JSON.stringify(buscaDevocionais));
// Busca da Biblioteca sem baixar o texto inteiro: documentos leves e
// índice invertido partido em 16 pedaços. A tela baixa só os pedaços
// das palavras buscadas e depois os capítulos dos achados para o trecho.
const documentosBiblioteca = [];
const termosBiblioteca = Array.from({ length: 16 }, () => ({}));
const normalizarBusca = (texto) =>
	texto.normalize('NFD').replace(/[\u0300-\u036f]/g, '').toLowerCase();
const pedacoDoTermo = (termo) => {
	let hash = 0;
	for (const letra of termo) hash = (hash * 31 + letra.codePointAt(0)) >>> 0;
	return hash % 16;
};
for (const [obraIndice, obra] of catalogo.entries()) {
	const indice = JSON.parse(await readFile(path.join(assets, 'biblioteca', obra.secao, obra.slug, 'indice.json'), 'utf8'));
	for (const [i, capituloIndice] of indice.capitulos.entries()) {
		const capitulo = JSON.parse(
			await readFile(path.join(assets, 'biblioteca', obra.secao, obra.slug, `${i + 1}.json`), 'utf8')
		);
		const paragrafos = capitulo.paragrafos ?? textosDe(capitulo);
		paragrafos.forEach((paragrafo, j) => {
			const documento = documentosBiblioteca.length;
			documentosBiblioteca.push([obraIndice, i + 1, j + 1]);
			const termos = new Set(
				normalizarBusca(`${obra.titulo} ${capitulo.titulo ?? ''} ${paragrafo}`)
					.split(/[^\p{L}\p{N}_]+/u)
					.filter((termo) => termo.length >= 3)
			);
			for (const termo of termos) {
				const pedaco = termosBiblioteca[pedacoDoTermo(termo)];
				(pedaco[termo] ??= []).push(documento);
			}
		});
	}
}
await writeFile(path.join(dados, 'busca-biblioteca-documentos.json'), JSON.stringify({ obras: catalogo.map((o) => [o.slug, o.titulo, o.secao]), documentos: documentosBiblioteca }));
for (const [i, pedaco] of termosBiblioteca.entries()) {
	await writeFile(path.join(dados, `busca-biblioteca-termos-${i}.json`), JSON.stringify(pedaco));
}
// Linha do tempo de Spurgeon, fonte em dados-fonte/ nesta branch.
await copiar(
	path.join(app, 'dados-fonte', 'linha-do-tempo.json'),
	path.join(dados, 'linha-do-tempo.json')
);

// Personas das Conversas: instruções em dados-fonte/ nesta branch.
async function instrucoes(arquivo) {
	return readFile(path.join(app, 'dados-fonte', arquivo), 'utf8');
}
const personas = [
	{
		id: 'spurgeon',
		nome: 'Charles Spurgeon',
		titulo: 'Príncipe dos Pregadores',
		boasVindas:
			'Meu filho, que alegria receber-te. Fala-me do que pesa no teu coração, e buscaremos juntos a face do Senhor.',
		escopo:
			'fé cristã, Bíblia, teologia, oração e vida espiritual; consolo, exortação e aconselhamento pastoral; pregação e ministério; e a sua própria vida, ministério e obras',
		maxTokens: 2048,
		maxCaracteres: 2000,
		sistema: await instrucoes('instrucoes-do-spurgeon.txt')
	},
	{
		id: 'felipe',
		nome: 'Felipe Ambrozini',
		titulo: 'Criação, devocionais e apps',
		boasVindas: 'Oi! No que posso te ajudar hoje?',
		escopo:
			'fé cristã, Bíblia, teologia e vida espiritual; aconselhamento espiritual; criação de conteúdo cristão; Charles Spurgeon e Jonathan Edwards; e desenvolvimento de aplicativos em Flutter',
		maxTokens: 16384,
		maxCaracteres: 20000,
		sistema: await instrucoes('instrucoes-do-felipe.txt')
	}
];
await writeFile(path.join(dados, 'personas.json'), JSON.stringify(personas));

// Versão do app, do pubspec, para o rodapé do Perfil.
const pubspec = await readFile(path.join(repo, 'pubspec.yaml'), 'utf8').catch(() => '');
const pacote = JSON.parse(await readFile(path.join(aqui, '..', 'package.json'), 'utf8').catch(() => '{}'));
const versao = pubspec.match(/^version:\s*(\S+)/m)?.[1] ?? pacote.version ?? '';
await writeFile(path.join(gerado, 'versao.json'), JSON.stringify({ versao }));

await writeFile(path.join(gerado, 'canon.json'), JSON.stringify(canon));
await writeFile(path.join(gerado, 'catalogo.json'), JSON.stringify(catalogo));
await writeFile(path.join(gerado, 'catalogo-extras.json'), JSON.stringify(catalogoExtras));
await writeFile(
	path.join(gerado, 'titulos-sermoes-citados.json'),
	JSON.stringify(titulosSermoesCitados)
);

const mb = ((await tamanho(dados)) / 1024 / 1024).toFixed(1);
console.log(
	`dados prontos: ${canon.length} livros da Bíblia, ${catalogo.length} obras na estante, ${catalogoExtras.length} nos recursos extras, ${mb} MB de textos em static/dados`
);
