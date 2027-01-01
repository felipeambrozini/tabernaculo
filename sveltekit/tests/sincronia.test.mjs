import assert from 'node:assert/strict';
import test from 'node:test';

// Armazém em memória no lugar do localStorage, antes de importar os
// módulos que leem dele.
class Armazem {
	constructor() {
		this.mapa = new Map();
	}
	get length() {
		return this.mapa.size;
	}
	key(i) {
		return [...this.mapa.keys()][i] ?? null;
	}
	getItem(chave) {
		return this.mapa.has(chave) ? this.mapa.get(chave) : null;
	}
	setItem(chave, valor) {
		this.mapa.set(chave, String(valor));
	}
	removeItem(chave) {
		this.mapa.delete(chave);
	}
	clear() {
		this.mapa.clear();
	}
}
globalThis.localStorage = new Armazem();

const livros = await import('../src/lib/livros.ts');
const estado = await import('../src/lib/estado.ts');
const migracao = await import('../src/lib/migracao.ts');
const conversas = await import('../src/lib/conversas.ts');

test('livro terminado na conta não ressuscita a posição local', () => {
	localStorage.clear();
	localStorage.setItem('tabernaculo:livro:obra', '5');
	localStorage.setItem('tabernaculo:livro-lidos:obra', '[1,2,3]');
	const fundidos = livros.fundirLivrosDaConta({
		livros: { obra: { concluidas: 1, lidos: [] } }
	});
	assert.equal(livros.posicaoDe('obra'), 0);
	assert.equal(livros.concluidasDe('obra'), 1);
	assert.deepEqual([...livros.lidosDe('obra')], []);
	assert.deepEqual(fundidos.obra, { concluidas: 1, lidos: [] });
});

test('mesma volta: lidos somam e a posição mais nova vence, bases convertidas', () => {
	localStorage.clear();
	// Local (a partir de 1): capítulo 3, lidos 1 e 3, carimbo antigo.
	localStorage.setItem('tabernaculo:livro:obra', '3');
	localStorage.setItem('tabernaculo:livro-lidos:obra', '[1,3]');
	localStorage.setItem('tabernaculo:livro-em:obra', '1000');
	// Conta (a partir de 0): capítulo 5, lidos 2 e 4, carimbo novo.
	const fundidos = livros.fundirLivrosDaConta({
		livros: {
			obra: {
				concluidas: 0,
				posicao: { capitulo: 4, fracao: 0.5, em: 2000 },
				lidos: [1, 3]
			}
		}
	});
	assert.equal(livros.posicaoDe('obra'), 5);
	assert.equal(livros.fracaoDe('obra', 5), 0.5);
	assert.equal(livros.lidoEmDe('obra'), 2000);
	assert.deepEqual([...livros.lidosDe('obra')].sort(), [1, 2, 3, 4]);
	assert.deepEqual(fundidos.obra.lidos, [0, 1, 2, 3]);
	assert.equal(fundidos.obra.posicao.capitulo, 4);
});

test('volta local maior vence e sobe sem a posição velha da conta', () => {
	localStorage.clear();
	localStorage.setItem('tabernaculo:livro-concluidas:obra', '2');
	const fundidos = livros.fundirLivrosDaConta({
		livros: {
			obra: { concluidas: 1, posicao: { capitulo: 9, fracao: 0, em: 5000 }, lidos: [0] }
		}
	});
	assert.equal(fundidos.obra.concluidas, 2);
	assert.equal(fundidos.obra.posicao, undefined);
	assert.deepEqual(fundidos.obra.lidos, []);
});

test('registrar posição carimba a recência e concluir apaga', () => {
	localStorage.clear();
	livros.registrarPosicao('obra', 2, 0.25);
	assert.ok(livros.lidoEmDe('obra') > 0);
	livros.concluirLeitura('obra');
	assert.equal(livros.lidoEmDe('obra'), 0);
	assert.equal(livros.concluidasDe('obra'), 1);
});

test('foraDoMenu: a escolha mais nova vence e o resultado fica gravado', () => {
	localStorage.clear();
	estado.definirConversasForaDoMenu(true);
	const emLocal = JSON.parse(localStorage.getItem('tabernaculo:uso-das-conversas')).foraDoMenuEm;
	// Conta mais velha não desfaz.
	let uso = estado.fundirUsoDasConversas({
		usadas: ['spurgeon'],
		foraDoMenu: false,
		foraDoMenuEm: emLocal - 1000
	});
	assert.equal(uso.foraDoMenu, true);
	assert.deepEqual(uso.usadas, ['spurgeon']);
	// Conta mais nova vence.
	uso = estado.fundirUsoDasConversas({ usadas: [], foraDoMenu: false, foraDoMenuEm: emLocal + 1000 });
	assert.equal(uso.foraDoMenu, false);
	assert.equal(estado.conversasForaDoMenu(), false);
});

test('lembretes: alteradoEm decide, horário inválido fica o daqui', () => {
	localStorage.clear();
	localStorage.setItem(
		'tabernaculo:lembretes',
		JSON.stringify({ ativo: true, manha: 420, noite: 1200, alteradoEm: 2000 })
	);
	// Cópia velha não vence.
	assert.equal(estado.fundirLembretes({ ativo: false, manha: 360, alteradoEm: 1000 }), false);
	assert.equal(JSON.parse(localStorage.getItem('tabernaculo:lembretes')).ativo, true);
	// Cópia nova vence; manha fora da faixa é ignorado.
	assert.equal(
		estado.fundirLembretes({ ativo: false, manha: 9999, noite: 1140, alteradoEm: 3000 }),
		true
	);
	const gravado = JSON.parse(localStorage.getItem('tabernaculo:lembretes'));
	assert.equal(gravado.ativo, false);
	assert.equal(gravado.manha, 420);
	assert.equal(gravado.noite, 1140);
	assert.equal(gravado.alteradoEm, 3000);
});

test('fazer de novo local vence a união dos dias da conta', () => {
	localStorage.clear();
	estado.salvarPlanos(
		{
			planos: [
				{
					id: 'p1',
					titulo: 'Plano',
					livros: ['genesis'],
					dias: 30,
					criadoEm: 1,
					atualizadoEm: 1,
					compartilhado: false,
					criadoPor: null,
					incluirDevocionais: false,
					devocionalAntes: true,
					outrosParticipantes: 0,
					origem: 'biblia'
				}
			],
			planos_lidos: { p1: [1] },
			planos_concluidos: {},
			planos_recomecados: { p1: 5000 }
		},
		false
	);
	estado.fundirPlanos({
		planos: [],
		planos_lidos: { p1: [1, 2, 3] },
		planos_concluidos: { p1: 4000 },
		planos_recomecados: {}
	});
	const copia = estado.copiaPlanosLocal();
	assert.deepEqual(copia.planos_lidos.p1, [1]);
	assert.equal(copia.planos_concluidos.p1, undefined);
});

test('migração do Flutter: formatos reais, uma vez só, origem intacta', () => {
	const armazem = new Armazem();
	// shared_preferences web: string entre aspas JSON, bool puro,
	// lista de strings como JSON.
	armazem.setItem(
		'flutter.marcacoes',
		JSON.stringify(JSON.stringify([{ livro: 'genesis', capitulo: 1, versiculo: 1, nota: 'oi', em: 7 }]))
	);
	armazem.setItem('flutter.dias_lidos', JSON.stringify(['2027-01-02', 'cronologico:2027-01-03']));
	armazem.setItem(
		'flutter.livros_posicoes',
		JSON.stringify(JSON.stringify({ obra: { capitulo: 4, fracao: 0.5, em: 12345 } }))
	);
	armazem.setItem(
		'flutter.livros_lidos',
		JSON.stringify(JSON.stringify({ obra: [0, 1, 4] }))
	);
	armazem.setItem('flutter.livros_concluidas', JSON.stringify(JSON.stringify({ outra: 2 })));
	armazem.setItem(
		'flutter.planos_do_usuario',
		JSON.stringify(
			JSON.stringify([
				{ id: 'p1', titulo: 'Plano', livros: ['genesis'], dias: 30, criadoEm: 1 }
			])
		)
	);
	armazem.setItem('flutter.planos_lidos', JSON.stringify(JSON.stringify({ p1: [1, 2] })));
	armazem.setItem('flutter.consentimento_da_nuvem', 'true');
	armazem.setItem('flutter.modo_do_tema', JSON.stringify('claro'));
	armazem.setItem('flutter.escala_de_leitura', '1.3');
	armazem.setItem('flutter.letra_vermelha', 'false');
	armazem.setItem('flutter.lembretes_ativos', 'true');
	armazem.setItem('flutter.minutos_lembrete_manha', '420');
	armazem.setItem('flutter.lembretes_alterados_em', '999');

	assert.equal(migracao.migrarDadosDoFlutter(armazem), true);
	assert.deepEqual(JSON.parse(armazem.getItem('tabernaculo:marcacoes'))[0].nota, 'oi');
	assert.equal(armazem.getItem('tabernaculo:dia-lido:2027-01-02'), '1');
	assert.equal(armazem.getItem('tabernaculo:dia-lido:cronologico:2027-01-03'), '1');
	// Capítulo a partir de 0 lá, a partir de 1 aqui; recência junto.
	assert.equal(armazem.getItem('tabernaculo:livro:obra'), '5');
	assert.equal(armazem.getItem('tabernaculo:livro-em:obra'), '12345');
	assert.deepEqual(JSON.parse(armazem.getItem('tabernaculo:livro-lidos:obra')), [1, 2, 5]);
	assert.equal(armazem.getItem('tabernaculo:livro-concluidas:outra'), '2');
	assert.deepEqual(JSON.parse(armazem.getItem('tabernaculo:planos')).planos_lidos, { p1: [1, 2] });
	assert.equal(armazem.getItem('tabernaculo:consentimento-nuvem'), '1');
	assert.equal(armazem.getItem('tabernaculo-tema'), 'claro');
	assert.equal(armazem.getItem('tabernaculo:escala-de-leitura'), '1.3');
	assert.equal(armazem.getItem('tabernaculo:letra-vermelha'), '0');
	const lembretes = JSON.parse(armazem.getItem('tabernaculo:lembretes'));
	assert.equal(lembretes.ativo, true);
	assert.equal(lembretes.manha, 420);
	assert.equal(lembretes.interpreteManha, 420);
	assert.equal(lembretes.alteradoEm, 999);
	// Origem intacta e segunda abertura não roda de novo.
	assert.ok(armazem.getItem('flutter.marcacoes'));
	armazem.setItem('tabernaculo:marcacoes', '[]');
	assert.equal(migracao.migrarDadosDoFlutter(armazem), false);
	assert.equal(armazem.getItem('tabernaculo:marcacoes'), '[]');
});

test('migração não sobrescreve chave da v2 já usada', () => {
	const armazem = new Armazem();
	armazem.setItem(
		'flutter.marcacoes',
		JSON.stringify(JSON.stringify([{ livro: 'genesis', capitulo: 1, versiculo: 1, nota: 'velha' }]))
	);
	armazem.setItem(
		'tabernaculo:marcacoes',
		JSON.stringify([{ livro: 'exodo', capitulo: 2, versiculo: 3, nota: 'nova' }])
	);
	assert.equal(migracao.migrarDadosDoFlutter(armazem), true);
	assert.equal(JSON.parse(armazem.getItem('tabernaculo:marcacoes'))[0].nota, 'nova');
});

// Conversas da conta: o Flutter grava usuarios/{uid}.conversas como mapa
// (persona → id → conversa), não como string. A v2 lia só string, então o
// histórico antigo nunca descia e a string com só o local era recusada
// pelo firestore.rules (`conversas is map`), derrubando a sincronia toda.
function conversaGuardada(id, momento, texto) {
	return {
		id,
		titulo: texto,
		momento,
		cortada: false,
		mensagens: [{ id: `m-${id}`, papel: 'user', texto, momento }]
	};
}

test('conversas: mapa antigo da conta e conversa nova local coexistem', () => {
	localStorage.clear();
	// Só a mensagem de teste de hoje neste aparelho.
	localStorage.setItem(
		'tabernaculo:conversas',
		JSON.stringify({
			spurgeon: { 'c-hoje': conversaGuardada('c-hoje', 3000, 'teste de hoje') }
		})
	);
	// O histórico antigo da conta, no formato mapa do Flutter, com uma
	// conversa compartilhada que ganhou mensagem no outro aparelho.
	const daConta = {
		spurgeon: {
			'c-antiga': conversaGuardada('c-antiga', 1000, 'pergunta antiga'),
			'c-hoje': {
				...conversaGuardada('c-hoje', 2000, 'teste de hoje'),
				mensagens: [
					{ id: 'm-c-hoje', papel: 'user', texto: 'teste de hoje', momento: 3000 },
					{ id: 'm-resposta', papel: 'assistant', texto: 'resposta', momento: 2000 }
				]
			}
		},
		felipe: { 'c-felipe': conversaGuardada('c-felipe', 1500, 'com o Felipe') }
	};
	const fundido = conversas.fundirConversas(daConta);
	// Sobe mapa, nunca string: é o que o firestore.rules aceita.
	assert.equal(typeof fundido, 'object');
	assert.deepEqual(Object.keys(fundido.spurgeon).sort(), ['c-antiga', 'c-hoje']);
	assert.deepEqual(Object.keys(fundido.felipe), ['c-felipe']);
	// Mensagens da mesma conversa unem por id, sem duplicar.
	assert.deepEqual(
		fundido.spurgeon['c-hoje'].mensagens.map((m) => m.id),
		['m-resposta', 'm-c-hoje']
	);
	// E o aparelho passa a mostrar o histórico inteiro, do novo ao antigo.
	assert.deepEqual(
		conversas.conversasDe('spurgeon').map((c) => c.id),
		['c-hoje', 'c-antiga']
	);
	assert.deepEqual(
		conversas.conversasDe('felipe').map((c) => c.id),
		['c-felipe']
	);
});

test('conversas: lápide vence conversa velha e conversa continuada vence lápide', () => {
	localStorage.clear();
	localStorage.setItem(
		'tabernaculo:conversas',
		JSON.stringify({
			spurgeon: {
				// Apagada na conta depois da última fala daqui.
				'c-apagada-na-conta': conversaGuardada('c-apagada-na-conta', 1000, 'some'),
				// Continuou aqui depois da exclusão feita na conta.
				'c-voltou': conversaGuardada('c-voltou', 5000, 'continuou')
			},
			// Apaguei aqui; a cópia da conta é mais velha que a lápide.
			apagadas: { 'c-apagada-aqui': 4000 }
		})
	);
	const fundido = conversas.fundirConversas({
		spurgeon: {
			'c-apagada-aqui': conversaGuardada('c-apagada-aqui', 1000, 'não ressuscita'),
			'c-ficou': conversaGuardada('c-ficou', 2000, 'fica')
		},
		apagadas: {
			'c-apagada-na-conta': 4000,
			'c-voltou': 4000,
			// Lápide sem conversa por trás viaja junto, para alcançar os
			// outros aparelhos.
			'c-so-lapide': 4000
		}
	});
	assert.deepEqual(Object.keys(fundido.spurgeon).sort(), ['c-ficou', 'c-voltou']);
	assert.deepEqual(fundido.apagadas, {
		'c-apagada-aqui': 4000,
		'c-apagada-na-conta': 4000,
		'c-so-lapide': 4000
	});
});

test('conversas: string da v2 antiga ainda funde; ilegível não sobrescreve', () => {
	localStorage.clear();
	localStorage.setItem(
		'tabernaculo:conversas',
		JSON.stringify({
			spurgeon: { 'c-local': conversaGuardada('c-local', 3000, 'daqui') }
		})
	);
	const daString = conversas.fundirConversas(
		JSON.stringify({
			spurgeon: { 'c-remota': conversaGuardada('c-remota', 1000, 'da conta') }
		})
	);
	assert.deepEqual(Object.keys(daString.spurgeon).sort(), ['c-local', 'c-remota']);
	// Presente mas ilegível: null para a conta omitir o campo, e o local
	// fica exatamente como estava, sem empurrar nada por cima.
	const antes = localStorage.getItem('tabernaculo:conversas');
	assert.equal(conversas.fundirConversas('{quebrado'), null);
	assert.equal(conversas.fundirConversas(42), null);
	assert.equal(localStorage.getItem('tabernaculo:conversas'), antes);
	// Ausência na conta não é erro: o local sobe como mapa.
	assert.deepEqual(Object.keys(conversas.fundirConversas(undefined).spurgeon).sort(), [
		'c-local',
		'c-remota'
	]);
});

test('última leitura mais nova da conta vence a local, e a velha não volta', () => {
	localStorage.clear();
	localStorage.setItem(
		'tabernaculo:ultima-leitura',
		JSON.stringify({ livro: 'genesis', capitulo: 1, em: 1000 })
	);
	estado.fundirCopia({ ultima_leitura: { livro: 'exodo', capitulo: 3, em: 2000 } });
	assert.deepEqual(JSON.parse(localStorage.getItem('tabernaculo:ultima-leitura')), {
		livro: 'exodo',
		capitulo: 3,
		em: 2000
	});
	estado.fundirCopia({ ultima_leitura: { livro: 'genesis', capitulo: 1, em: 1000 } });
	assert.equal(JSON.parse(localStorage.getItem('tabernaculo:ultima-leitura')).livro, 'exodo');
});

test('cópia não leva lembretes dentro: regras fecham as chaves da cópia', () => {
	localStorage.clear();
	localStorage.setItem(
		'tabernaculo:lembretes',
		JSON.stringify({ ativo: true, manha: 420, alteradoEm: 1 })
	);
	const copia = estado.copiaLocal();
	assert.equal('lembretes' in copia, false);
	assert.deepEqual(
		Object.keys(copia).filter(
			(chave) =>
				!['versao', 'marcacoes', 'dias_lidos', 'ultima_leitura', 'plano_anual'].includes(chave)
		),
		[]
	);
});
