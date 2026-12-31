// Achados do critique de 31/12/2026: cada teste guarda um defeito que
// já foi para produção ou que tirava a leitura de alguém.
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import test from 'node:test';
import { cliqueSemPonteiro } from '../src/lib/aviso.ts';
import { faixaDoEndereco } from '../src/lib/faixa.ts';

const ler = (caminho) => readFileSync(new URL(`../src/${caminho}`, import.meta.url), 'utf8');
const biblia = ler('routes/biblia/[livro]/[capitulo]/+page.svelte');

test('faixa do endereço: um versículo, recorte, link do site e valor torto', () => {
	const faixa = (busca) => faixaDoEndereco(new URLSearchParams(busca));
	assert.deepEqual(faixa('v=16'), { de: 16, ate: 16 });
	assert.deepEqual(faixa('v=16-18'), { de: 16, ate: 18 });
	assert.deepEqual(faixa('versiculos=3'), { de: 3, ate: 3 });
	assert.deepEqual(faixa('v=18-16'), { de: 18, ate: 18 });
	assert.deepEqual(faixa(''), { de: 0, ate: 0 });
	assert.deepEqual(faixa('v=abc'), { de: 0, ate: 0 });
});

test('abrir ?v=16 não prende o leitor: o efeito grava o destaque e não o lê', () => {
	const inicio = biblia.indexOf('const faixa = faixaDoEndereco(parametros);');
	assert.ok(inicio > 0);
	const comeco = biblia.lastIndexOf('$effect(', inicio);
	const fim = biblia.indexOf('\n\t});', inicio);
	const efeito = biblia.slice(comeco, fim);
	const usos = efeito.match(/versiculo(?:Final)?Destaque\b(?! = )/g);
	assert.equal(usos, null);
});

test('leitor de tela recebe o texto, e as ações ficam num botão', () => {
	const telas = [
		biblia,
		ler('lib/Devocional.svelte'),
		ler('routes/biblioteca/[obra]/[capitulo]/+page.svelte')
	];
	for (const tela of telas) assert.doesNotMatch(tela, /role="button"/);
	assert.match(biblia, /class="numero"[\s\S]{0,200}'Ações de'/);
	assert.match(telas[1], /aria-label="Ações de \{tituloCartao\}"/);
	assert.match(telas[2], /Ações do parágrafo/);
});

test('folha de ações é modal e não perde a nota com toque fora', () => {
	const folha = ler('lib/AcoesDeLeitura.svelte');
	assert.match(folha, /<dialog\s+class="folha-acoes"/);
	assert.match(folha, /showModal\(\)/);
	assert.match(folha, /evento\.target === folha && !anotando/);
});

test('seis abas cabem na barra de um celular estreito', () => {
	const layout = ler('routes/+layout.svelte');
	assert.match(layout, /repeat\(var\(--abas, 6\), minmax\(0, 1fr\)\)/);
	assert.match(layout, /width: min\(64px, 100%\)/);
});

test('clique de teclado e de leitor de tela não tem ponteiro', () => {
	assert.equal(cliqueSemPonteiro({ detail: 0, buttons: 0, pointerType: '' }), true);
	assert.equal(cliqueSemPonteiro({ detail: 1, buttons: 1, pointerType: 'touch' }), true);
	assert.equal(cliqueSemPonteiro({ detail: 1, buttons: 0, pointerType: 'touch' }), false);
	assert.equal(cliqueSemPonteiro({ detail: 1, buttons: 0, pointerType: 'mouse' }), false);
});

test('calendário do Devocional usa o dia do aparelho, não o de Londres', () => {
	for (const tela of ['routes/devocional/+page.svelte', 'routes/devocional/[data]/+page.svelte'])
		assert.doesNotMatch(ler(tela), /toISOString/);
});

const notas = ler('routes/notas/+page.svelte');
const conversas = ler('routes/conversas/+page.svelte');

test('todo diálogo abre como modal, nunca com o atributo open', () => {
	for (const tela of [notas, ler('lib/PortoesDaConta.svelte')])
		assert.doesNotMatch(tela, /<dialog[^>]*\sopen[\s>]/);
	assert.equal(ler('lib/PortoesDaConta.svelte').match(/\{@attach modalSemSaida\}/g).length, 4);
});

test('Notas carrega o texto num efeito, fora do template', () => {
	assert.match(notas, /\$effect\(\(\) => \{\s*if \(!logado\) return;\s*for \(const m of marcacoesFiltradas\) carregarMarcacao/);
	assert.doesNotMatch(notas.slice(notas.indexOf('</script>')), /carregar(Texto|Marcacao|Destaque)\(/);
});

test('remover favorito tem Desfazer e não diz que é definitivo', () => {
	assert.doesNotMatch(notas, /não pode ser desfeita/);
});

test('erro do chat fica até a pessoa agir', () => {
	assert.doesNotMatch(conversas, /relogioDoErro|setTimeout\(\(\) => \(erroResposta/);
	assert.match(conversas, /\.balcao \{[^}]*--escala-leitura/);
	assert.match(conversas, /\.citacao-caixa \{[^}]*--escala-leitura/);
});

test('mudar livros ou dias do plano confirma antes de zerar o progresso', () => {
	const editar = ler('routes/plano/[id]/editar/+page.svelte');
	assert.match(editar, /mudouODiaADia && temProgresso && !confirmado/);
	assert.match(editar, /o progresso de todos volta a zero/);
});

test('avisos dos planos usam o aviso comum, sempre à vista', () => {
	for (const tela of ['routes/plano/[id]/+page.svelte', 'routes/meus-planos/+page.svelte'])
		assert.doesNotMatch(ler(tela), /class="aviso"/);
});

test('menus fecham com toque fora e Esc', () => {
	for (const tela of [notas, ler('routes/plano/[id]/+page.svelte')])
		assert.match(tela, /\{@attach menuAberto && fecharAoSair\(/);
});
