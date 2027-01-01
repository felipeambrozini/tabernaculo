import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import test from 'node:test';

const ler = (caminho) => readFile(new URL(caminho, import.meta.url), 'utf8');
const capitulo = await ler('../src/routes/biblia/[livro]/[capitulo]/+page.svelte');

test('tocar no texto do versículo abre a folha de ações, como no Flutter', () => {
	// A linha inteira é o alvo (InkWell no Flutter): antes só o número
	// respondia e tocar no texto não fazia nada.
	assert.match(capitulo, /role="presentation"[\s\S]*?onclick=\{\(\) => selecionar\(numero\)\}/);
	assert.match(capitulo, /folhaAberta = true;/);
	assert.match(capitulo, /<AcoesDeLeitura\s+bind:aberto=\{folhaAberta\}/);
});

test('toque longo abre a multi-seleção e o clique ao soltar não desfaz', () => {
	assert.match(capitulo, /onpointerdown=\{\(evento\) => comecarLongo\(numero, evento\)\}/);
	assert.match(capitulo, /onpointermove=\{moverLongo\}/);
	assert.match(capitulo, /selecionados = new Set\(\[Number\(numero\)\]\)/);
	// Sem ignorar o clique que vem ao soltar, a seleção abria e o
	// próprio clique desmarcava o versículo: multi-seleção não existia.
	assert.match(capitulo, /ignorarCliqueAte = Date\.now\(\) \+ 700;/);
	assert.match(capitulo, /if \(Date\.now\(\) < ignorarCliqueAte\) return;/);
	// Dentro da seleção, toque simples marca e desmarca.
	assert.match(capitulo, /if \(selecionados\.size\) \{[\s\S]*?proximos\.delete\(versiculo\)/);
});

test('barra da seleção igual à do Flutter, com referência em faixa', async () => {
	assert.match(capitulo, /aria-label="Cancelar seleção"/);
	assert.match(capitulo, /'1 versículo' : `\$\{selecionados\.size\} versículos`/);
	assert.match(capitulo, /aria-label="Copiar"/);
	assert.match(capitulo, /aria-label="Compartilhar"/);
	// Vizinhos viram faixa e o texto sai citado, com o link do primeiro.
	assert.match(capitulo, /function referenciaSelecionada/);
	assert.match(capitulo, /function textoCitadoDaSelecao/);
	const css = capitulo.slice(capitulo.indexOf('.barra-selecao {'));
	assert.match(css, /left: 0; right: 0;/);
	assert.match(css, /bottom: calc\(64px \+ env\(safe-area-inset-bottom\)\)/);
});

test('aba Bíblia não anda para o lado nem os ícones invadem o título', async () => {
	// Título longo com três ações estourava a grade e a página inteira
	// arrastava na horizontal, só nesta aba. Lados em 1fr encolhiam a
	// coluna das ações abaixo dos ícones, que ficavam sobre o título:
	// lados na largura do conteúdo, título no meio encolhendo.
	assert.match(capitulo, /grid-template-columns: auto minmax\(0, 1fr\) auto;/);
	assert.match(capitulo, /\.titulo-seletor \{[^}]*min-width: 0;/);
	assert.match(capitulo, /\.titulo-texto \{\s*min-width: 0;/);
	const css = await ler('../src/app.css');
	assert.match(css, /overflow-x: clip;/);
	assert.match(css, /overscroll-behavior-x: none;/);
});

test('planos da Bíblia e da Biblioteca nunca cruzam de área', async () => {
	const biblioteca = await ler('../src/routes/biblioteca/+page.svelte');
	const meusPlanos = await ler('../src/routes/meus-planos/+page.svelte');
	const novo = await ler('../src/routes/plano/novo/+page.svelte');
	const conta = await ler('../src/lib/conta.ts');
	assert.match(biblioteca, /planos\.filter\(\(plano\) => plano\.origem === 'biblioteca'\)/);
	assert.match(meusPlanos, /plano\.origem !== 'biblioteca'/);
	assert.match(biblioteca, /\/plano\/novo\?origem=biblioteca/);
	assert.match(novo, /get\('origem'\) === 'biblioteca' \? 'biblioteca' : 'biblia'/);
	// Compartilhar guarda a origem real: quem recebe não vê o plano
	// cair na área errada.
	assert.doesNotMatch(conta, /origem: 'personalizado'/);
	assert.match(conta, /origem: plano\.origem === 'biblioteca' \? 'biblioteca' : 'biblia'/);
	assert.match(conta, /origem: d\.origem === 'biblioteca' \? 'biblioteca' : 'biblia'/);
});

test('alça de deslize sutil igual à do Flutter, sem vazar sobre o player', () => {
	const css = capitulo.slice(capitulo.indexOf('.alca-de-deslize {'));
	assert.match(css, /top: 0;\s*bottom: 0;/);
	assert.match(css, /rgb\(from var\(--metal\) r g b \/ 0\.06\)/);
	assert.match(css, /rgb\(from var\(--metal\) r g b \/ 0\.22\)/);
	assert.doesNotMatch(css, /height: (96|128)px/);
	assert.doesNotMatch(css, /opacity: 0\.(45|9)/);
});

test('deslizar para fora da borda fecha a Bíblia e volta à Hoje, como na Biblioteca', () => {
	assert.match(capitulo, /import \{ livroFechando \} from '#lib\/sons\.ts';/);
	assert.match(
		capitulo,
		/if \(!destino\) \{\s*livroFechando\(\);\s*void goto\(`\$\{base\}\/hoje`\);/
	);
});

test('deslize troca o capítulo sem mexer na página, como na Biblioteca', () => {
	// Só deslizar: a página fica parada sob o dedo, sem translateX
	// acompanhando o arrasto, e o capítulo troca ao soltar.
	assert.doesNotMatch(capitulo, /translateX/);
	assert.doesNotMatch(capitulo, /deslocamento/);
	assert.doesNotMatch(capitulo, /moverDeslize/);
	assert.match(capitulo, /onpointerdown=\{comecarDeslize\}/);
	assert.match(capitulo, /onpointerup=\{terminarDeslize\}/);
});

test('título da barra centra na barra inteira, como o centerTitle do Flutter', async () => {
	// Centrado só na coluna do meio, título curto ficava deslocado
	// contra as ações da direita. O centrarTituloNaBarra centra na
	// barra inteira e encosta no lado quando não cabe, sem invadir
	// os ícones. Vale para a Barra de todas as telas e para a barra
	// do capítulo da Bíblia.
	const barra = await ler('../src/lib/Barra.svelte');
	const encolher = await ler('../src/lib/encolher-texto.ts');
	assert.match(barra, /\{@attach centrarTituloNaBarra\}/);
	assert.match(barra, /data-titulo-barra/);
	assert.match(capitulo, /\{@attach centrarTituloNaBarra\}/);
	assert.match(capitulo, /data-titulo-barra/);
	assert.match(capitulo, /data-titulo-texto/);
	assert.match(encolher, /export function centrarTituloNaBarra/);
	assert.match(encolher, /const centrado = \(largura - larguraTitulo\) \/ 2;/);
});

test('contexto do dia atravessa a troca de capítulo para o auto-marcar fechar', async () => {
	// Clicar em Marcos 1 e ler até Marcos 3 pelo Próximo perdia o
	// contexto no capítulo 2 e o dia nunca marcava sozinho.
	assert.match(capitulo, /let contextoDoDia = \$state\(''\);/);
	assert.match(capitulo, /for \(const chave of \['diaDoCronograma', 'plano', 'diaDoPlano', 'capitulos'\]\)/);
	assert.match(capitulo, /function hrefDoCapitulo\(livro: string, capitulo: number\)/);
	assert.match(capitulo, /href=\{hrefDoCapitulo\(data\.proximo\.livro, data\.proximo\.capitulo\)\}/);
	assert.match(capitulo, /href=\{hrefDoCapitulo\(data\.anterior\.livro, data\.anterior\.capitulo\)\}/);
	assert.match(capitulo, /goto\(hrefDoCapitulo\(destino\.livro, destino\.capitulo\)\)/);
	// Plano fixo da História também marca, não só o de Jesus e os da cópia.
	assert.match(capitulo, /planoId === planoHistoria\.id/);
	// Áudio contínuo avança sem quebrar a consulta do contexto.
	const voz = await ler('../src/lib/voz.ts');
	assert.match(voz, /capituloComConsulta\?\.split\('\?'\)\[0\]/);
	assert.match(voz, /proximo\.includes\('\?'\) \? '&' : '\?'/);
});
