// A montagem dos planos do usuário num lugar só, espelhando
// lib/dados/planos.dart do Flutter: receita (livros + dias) distribuída
// em exatamente N dias, dias escritos à mão (diasProprios), o plano
// fixo "A Vida de Jesus em 30 dias", títulos/resumos com "e" final e os
// devocionais intercalados de quem pediu.

import { base } from '#lib/base.ts';
import { sinoDeConclusao } from '#lib/sons.ts';
import {
	esquecerConcluidosDoPlano,
	registrarDiaDoPlanoConcluido
} from '#lib/dia-do-plano-na-hoje.ts';
import {
	descricaoDoPlanoHistoria,
	diasDoPlanoHistoria,
	idDoPlanoHistoria,
	tituloDoPlanoHistoria
} from '#lib/plano-historia.ts';

export { descricaoDoPlanoHistoria, idDoPlanoHistoria, tituloDoPlanoHistoria };
import { buscarJson, canon, livroPorSlug, normalizar, obraPorSlug } from '#lib/dados.ts';
import type {
	CopiaPlanos,
	DiaProprio,
	FaixaGravada,
	PlanoDoUsuario
} from '#lib/estado.ts';

export type OrigemDoPlano = 'biblia' | 'biblioteca';

export type TrechoDoDia = {
	livro: string;
	capitulo: number;
	deVersiculo?: number;
	ateVersiculo?: number;
};

export type TipoDeDevocional =
	| 'manha'
	| 'noite'
	| 'promessas'
	| 'interpreteManha'
	| 'interpreteNoite';

export type ItemDevocional = {
	tipo: 'devocional';
	devocional: TipoDeDevocional;
	/** Chave 'DD-MM' do devocional. */
	chaveDoDia: string;
	/** Título da promessa, quando é Promessas de Deus. */
	titulo?: string;
};

export type ItemDoDia =
	| ({ tipo: 'capitulo' } & TrechoDoDia)
	| { tipo: 'biblioteca'; livro: string; capitulo: number }
	| ItemDevocional;

export type DiaMontado = {
	numero: number;
	titulo?: string;
	descricao?: string;
	itens: ItemDoDia[];
	rotulo: string;
};

export const idDoPlanoDeJesus = 'jesus';
export const tituloDoPlanoDaSemana = 'A Semana que Mudou o Mundo';
export const tituloDoPlanoCarisma = 'Carisma';
export const tituloDoPlanoCronologico = 'Bíblia Em Ordem Cronológica';
export const tituloDoPlanoGenesisApocalipse = 'Gênesis a Apocalipse em Um Ano';
export const diasPorSemana = 7;

export function origemDoPlano(plano: PlanoDoUsuario): OrigemDoPlano {
	return plano.origem === 'biblioteca' ? 'biblioteca' : 'biblia';
}

export function nomeDoSlugDoPlano(slug: string, origem: OrigemDoPlano = 'biblia'): string {
	return (origem === 'biblioteca' ? obraPorSlug(slug)?.titulo : livroPorSlug(slug)?.nome) ?? slug;
}

function nomeNaReferencia(slug: string): string {
	// "Salmo 23:1", no singular, como nomeNaReferencia do Flutter.
	return slug === 'salmos' ? 'Salmo' : nomeDoSlugDoPlano(slug);
}

export function intervaloDeNumeros(de: number, ate: number): string {
	if (ate === de) return `${de}`;
	if (ate === de + 1) return `${de} e ${ate}`;
	return `${de} a ${ate}`;
}

/** Rótulo de um trecho: "João 1:1 a 18", "Mateus 5", "Salmo 23". */
export function rotuloDoTrecho(trecho: TrechoDoDia, origem: OrigemDoPlano = 'biblia'): string {
	const nome =
		origem === 'biblioteca'
			? nomeDoSlugDoPlano(trecho.livro, origem)
			: nomeNaReferencia(trecho.livro);
	if (trecho.deVersiculo != null && trecho.ateVersiculo != null) {
		return `${nome} ${trecho.capitulo}:${intervaloDeNumeros(trecho.deVersiculo, trecho.ateVersiculo)}`;
	}
	return `${nome} ${trecho.capitulo}`;
}

/** Rótulo curto do dia: capítulos seguidos do mesmo livro juntos ("Gênesis 1 a 3"). */
export function rotuloDosItens(itens: ItemDoDia[], origem: OrigemDoPlano = 'biblia'): string {
	const daBiblioteca = itens.filter(
		(item): item is Extract<ItemDoDia, { tipo: 'biblioteca' }> => item.tipo === 'biblioteca'
	);
	if (daBiblioteca.length) {
		return daBiblioteca
			.map((item) => `${nomeDoSlugDoPlano(item.livro, 'biblioteca')} ${item.capitulo}`)
			.join(', ');
	}
	const trechos = itens.filter(
		(item): item is Extract<ItemDoDia, { tipo: 'capitulo' }> => item.tipo === 'capitulo'
	);
	const partes: string[] = [];
	for (let i = 0; i < trechos.length; i++) {
		const trecho = trechos[i];
		if (trecho.deVersiculo != null) {
			partes.push(rotuloDoTrecho(trecho, origem));
			continue;
		}
		let fim = i;
		while (
			fim + 1 < trechos.length &&
			trechos[fim + 1].livro === trecho.livro &&
			trechos[fim + 1].deVersiculo == null &&
			trechos[fim + 1].capitulo === trechos[fim].capitulo + 1
		) {
			fim++;
		}
		partes.push(
			fim > i
				? `${nomeDoSlugDoPlano(trecho.livro, origem)} ${intervaloDeNumeros(trecho.capitulo, trechos[fim].capitulo)}`
				: rotuloDoTrecho(trecho, origem)
		);
		i = fim;
	}
	return partes.join(', ');
}

/** "Gênesis", "Gênesis e Êxodo", "Gênesis, Êxodo e mais 3 livros". */
export function resumoDosLivros(livros: string[], origem: OrigemDoPlano = 'biblia'): string {
	const nomes = livros.map((slug) => nomeDoSlugDoPlano(slug, origem));
	if (nomes.length === 0) return '';
	if (nomes.length === 1) return nomes[0];
	if (nomes.length === 2) return `${nomes[0]} e ${nomes[1]}`;
	if (nomes.length === 3) return `${nomes[0]}, ${nomes[1]} e ${nomes[2]}`;
	return `${nomes[0]}, ${nomes[1]} e mais ${nomes.length - 2} livros`;
}

/** Todos os nomes, com "e" final; a Bíblia inteira vira "Gênesis a Apocalipse". */
export function listaDosLivros(livros: string[], origem: OrigemDoPlano = 'biblia'): string {
	if (
		origem === 'biblia' &&
		livros.length === canon.length &&
		livros.every((slug, indice) => canon[indice].slug === slug)
	) {
		return `${canon[0].nome} a ${canon[canon.length - 1].nome}`;
	}
	const nomes = livros.map((slug) => nomeDoSlugDoPlano(slug, origem));
	if (nomes.length === 0) return '';
	if (nomes.length === 1) return nomes[0];
	return `${nomes.slice(0, -1).join(', ')} e ${nomes[nomes.length - 1]}`;
}

/** Título padrão de quem não deu nome: "Gênesis e Êxodo em 30 dias". */
export function tituloPadraoDoPlano(
	livros: string[],
	dias: number,
	origem: OrigemDoPlano = 'biblia'
): string {
	const texto = resumoDosLivros(livros, origem);
	if (!texto) return `Plano de leitura em ${dias} ${dias === 1 ? 'dia' : 'dias'}`;
	return `${texto} em ${dias} ${dias === 1 ? 'dia' : 'dias'}`;
}

export function totalDeCapitulos(livros: string[], origem: OrigemDoPlano = 'biblia'): number {
	let total = 0;
	for (const slug of livros) {
		total +=
			origem === 'biblioteca'
				? (obraPorSlug(slug)?.capitulos ?? 0)
				: (livroPorSlug(slug)?.capitulos ?? 0);
	}
	return total;
}

function capitulosDaReceita(livros: string[], origem: OrigemDoPlano): TrechoDoDia[] {
	const todos: TrechoDoDia[] = [];
	for (const slug of livros) {
		const total =
			origem === 'biblioteca' ? obraPorSlug(slug)?.capitulos : livroPorSlug(slug)?.capitulos;
		if (!total) continue;
		for (let capitulo = 1; capitulo <= total; capitulo++) todos.push({ livro: slug, capitulo });
	}
	return todos;
}

/** Índice livro-capítulo -> devocionais que citam o capítulo. */
export type IndiceDeDevocionais = Map<string, ItemDevocional[]>;

let indiceCache: Promise<IndiceDeDevocionais> | null = null;

/**
 * Aquece o índice de devocionais dos índices leves (referências só),
 * como Conteudo.aquecerIndiceDeDevocionais do Flutter. Idempotente.
 */
export function carregarIndiceDeDevocionais(): Promise<IndiceDeDevocionais> {
	indiceCache ??= montarIndiceDeDevocionais().catch((erro) => {
		indiceCache = null;
		throw erro;
	});
	return indiceCache;
}

type DiaDoIndice = {
	data: string;
	titulo?: string;
	referencia?: string;
	manha?: { titulo?: string; referencia?: string };
	noite?: { titulo?: string; referencia?: string };
};

async function montarIndiceDeDevocionais(): Promise<IndiceDeDevocionais> {
	const indice: IndiceDeDevocionais = new Map<string, ItemDevocional[]>();
	const indexar = (
		referencia: string | undefined,
		tipo: TipoDeDevocional,
		chaveDoDia: string,
		titulo?: string
	) => {
		if (!referencia) return;
		for (const trecho of referencia.split(';')) {
			const resolvido = resolverTrechoDaReferencia(trecho.trim());
			if (!resolvido) continue;
			const chave = `${resolvido.livro}-${resolvido.capitulo}`;
			const lista: ItemDevocional[] = indice.get(chave) ?? [];
			lista.push({ tipo: 'devocional', devocional: tipo, chaveDoDia, titulo });
			indice.set(chave, lista);
		}
	};
	const [manhaNoite, promessas, interprete] = await Promise.all([
		buscarJson<{ dias: DiaDoIndice[] }>('/dados/devocionais/manha_noite/indice.json'),
		buscarJson<{ dias: DiaDoIndice[] }>('/dados/devocionais/promessas/indice.json'),
		buscarJson<{ dias: DiaDoIndice[] }>('/dados/devocionais/interprete/indice.json')
	]);
	for (const dia of manhaNoite.dias) {
		indexar(dia.manha?.referencia, 'manha', dia.data);
		indexar(dia.noite?.referencia, 'noite', dia.data);
	}
	for (const dia of promessas.dias) indexar(dia.referencia, 'promessas', dia.data, dia.titulo);
	for (const dia of interprete.dias) {
		indexar(dia.manha?.referencia, 'interpreteManha', dia.data);
		indexar(dia.noite?.referencia, 'interpreteNoite', dia.data);
	}
	return indice;
}

/** "Gênesis 1:1-5" -> livro e capítulo; o resto da referência não importa aqui. */
function resolverTrechoDaReferencia(trecho: string): { livro: string; capitulo: number } | null {
	const limpo = normalizar(trecho);
	// O nome mais longo primeiro: "1 joao" antes de "joao", "cantares de
	// salomao" antes de "salmos".
	const ordenados = [...canon].sort((a, b) => b.nome.length - a.nome.length);
	for (const livro of ordenados) {
		for (const nome of [livro.nome, livro.abrev, livro.slug]) {
			const prefixo = `${normalizar(nome)} `;
			if (!limpo.startsWith(prefixo)) continue;
			const capitulo = Number(limpo.slice(prefixo.length).split(/[:\s-]/)[0]);
			if (Number.isInteger(capitulo) && capitulo >= 1 && capitulo <= livro.capitulos) {
				return { livro: livro.slug, capitulo };
			}
			return null;
		}
	}
	// "Salmo 23:1" no singular, como as referências escrevem.
	if (limpo.startsWith('salmo ')) {
		const capitulo = Number(limpo.slice(6).split(/[:\s-]/)[0]);
		if (Number.isInteger(capitulo) && capitulo >= 1 && capitulo <= 150) {
			return { livro: 'salmos', capitulo };
		}
	}
	return null;
}

export function devocionaisDoCapitulo(
	indice: IndiceDeDevocionais | null | undefined,
	livro: string,
	capitulo: number
): ItemDevocional[] {
	return indice?.get(`${livro}-${capitulo}`) ?? [];
}

const nomesDosDevocionais: Record<TipoDeDevocional, string> = {
	manha: 'Manhã',
	noite: 'Noite',
	promessas: 'Promessa',
	interpreteManha: 'Intérprete da manhã',
	interpreteNoite: 'Intérprete da noite'
};

export function rotuloDoDevocional(item: ItemDevocional): string {
	if (item.devocional === 'promessas' && item.titulo) return item.titulo;
	return nomesDosDevocionais[item.devocional];
}

export function hrefDoDevocional(item: ItemDevocional): string {
	const [dia, mes] = item.chaveDoDia.split('-').map(Number);
	const leitura =
		item.devocional === 'promessas'
			? 'promessas'
			: item.devocional === 'noite' || item.devocional === 'interpreteNoite'
				? 'noite'
				: 'manha';
	const interprete =
		item.devocional === 'interpreteManha' || item.devocional === 'interpreteNoite'
			? '&livro=interprete'
			: '';
	return `${base}/devocional/${mes}-${dia}?leitura=${leitura}${interprete}`;
}

/**
 * Distribui os capítulos por exatamente [dias] dias (montarPlanoDeLeitura
 * do Flutter): fronteiras arredondadas, contagens o mais parecidas
 * possível. Dias além do total de capítulos cortam os vazios; a criação
 * já impede isso, esta é a defesa para plano gravado torto.
 */
export function montarDiasDaReceita(opcoes: {
	livros: string[];
	dias: number;
	origem?: OrigemDoPlano;
	incluirDevocionais?: boolean;
	devocionalAntes?: boolean;
	indiceDeDevocionais?: IndiceDeDevocionais | null;
}): DiaMontado[] {
	const origem = opcoes.origem ?? 'biblia';
	const capitulos = capitulosDaReceita(opcoes.livros, origem);
	if (!capitulos.length || opcoes.dias < 1) return [];
	const porDia = capitulos.length / opcoes.dias;
	const dias: DiaMontado[] = [];
	for (let dia = 0; dia < opcoes.dias; dia++) {
		const de = Math.round(dia * porDia);
		const ate = Math.round((dia + 1) * porDia);
		if (ate <= de) continue;
		const trechos = capitulos.slice(de, ate);
		let itens: ItemDoDia[];
		if (origem === 'biblioteca') {
			itens = trechos.map((trecho) => ({
				tipo: 'biblioteca' as const,
				livro: trecho.livro,
				capitulo: trecho.capitulo
			}));
		} else if (opcoes.incluirDevocionais) {
			itens = [];
			for (const trecho of trechos) {
				const devocionais = devocionaisDoCapitulo(
					opcoes.indiceDeDevocionais,
					trecho.livro,
					trecho.capitulo
				);
				// Um devocional que cita dois capítulos do dia entra uma vez só.
				const novos = devocionais.filter(
					(devocional) =>
						!itens.some(
							(item) =>
								item.tipo === 'devocional' &&
								item.devocional === devocional.devocional &&
								item.chaveDoDia === devocional.chaveDoDia
						)
				);
				if (opcoes.devocionalAntes !== false) itens.push(...novos);
				itens.push({ tipo: 'capitulo', ...trecho });
				if (opcoes.devocionalAntes === false) itens.push(...novos);
			}
		} else {
			itens = trechos.map((trecho) => ({ tipo: 'capitulo' as const, ...trecho }));
		}
		dias.push({ numero: dias.length + 1, itens, rotulo: rotuloDosItens(itens, origem) });
	}
	return dias;
}

function faixaValida(faixa: FaixaGravada): boolean {
	const livro = livroPorSlug(faixa.book);
	if (!livro) return false;
	if (!Number.isInteger(faixa.fromChapter) || !Number.isInteger(faixa.toChapter)) return false;
	if (faixa.fromChapter < 1 || faixa.toChapter > livro.capitulos) return false;
	if (faixa.toChapter < faixa.fromChapter) return false;
	const temDe = faixa.fromVerse != null;
	const temAte = faixa.toVerse != null;
	if (temDe !== temAte) return false;
	if (
		temDe &&
		(!Number.isInteger(faixa.fromVerse) ||
			!Number.isInteger(faixa.toVerse) ||
			(faixa.fromVerse ?? 0) < 1 ||
			(faixa.toVerse ?? 0) < (faixa.fromVerse ?? 0))
	) {
		return false;
	}
	return true;
}

/** Dias escritos à mão gravados -> dias montados, renumerados de 1 em diante. */
export function montarDiasProprios(diasProprios: DiaProprio[] | undefined): DiaMontado[] {
	if (!diasProprios?.length) return [];
	const dias: DiaMontado[] = [];
	for (const gravado of diasProprios) {
		const itens: ItemDoDia[] = [];
		for (const faixa of gravado.faixas ?? []) {
			if (!faixaValida(faixa)) continue;
			// Cada capítulo ganha o seu botão; faixa por versículo fica como está.
			if (faixa.fromVerse != null && faixa.toVerse != null) {
				itens.push({
					tipo: 'capitulo',
					livro: faixa.book,
					capitulo: faixa.fromChapter,
					deVersiculo: faixa.fromVerse,
					ateVersiculo: faixa.toVerse
				});
			} else {
				for (let capitulo = faixa.fromChapter; capitulo <= faixa.toChapter; capitulo++) {
					itens.push({ tipo: 'capitulo', livro: faixa.book, capitulo });
				}
			}
		}
		for (const capitulo of gravado.capitulosDaBiblioteca ?? []) {
			const obra = obraPorSlug(capitulo.slug);
			if (!obra || capitulo.capitulo < 1 || capitulo.capitulo > obra.capitulos) continue;
			itens.push({ tipo: 'biblioteca', livro: capitulo.slug, capitulo: capitulo.capitulo });
		}
		if (!itens.length) continue;
		dias.push({
			numero: dias.length + 1,
			titulo: gravado.titulo,
			descricao: gravado.descricao,
			itens,
			rotulo: rotuloDosItens(itens)
		});
	}
	return dias;
}

/** Dias de "A Vida de Jesus em 30 dias" (plano_de_jesus_dias.dart). */
const diasDoPlanoDeJesus: DiaProprio[] = [
	{"numero": 1, "titulo": "O Verbo se fez carne", "descricao": "João abre o Evangelho no Verbo que era Deus e se fez carne, e Lucas conta o anúncio do Precursor, o Magnificat e o nascimento de João Batista.", "faixas": [{"book": "joao", "fromChapter": 1, "toChapter": 1, "fromVerse": 1, "toVerse": 18}, {"book": "lucas", "fromChapter": 1, "toChapter": 1}]},
	{"numero": 2, "titulo": "O nascimento em Belém", "descricao": "A genealogia e o nascimento de Jesus, os pastores, os magos, a fuga para o Egito e o menino no templo aos doze anos.", "faixas": [{"book": "mateus", "fromChapter": 1, "toChapter": 1}, {"book": "lucas", "fromChapter": 2, "toChapter": 2, "fromVerse": 1, "toVerse": 38}, {"book": "mateus", "fromChapter": 2, "toChapter": 2}, {"book": "lucas", "fromChapter": 2, "toChapter": 2, "fromVerse": 39, "toVerse": 52}]},
	{"numero": 3, "titulo": "O batismo no Jordão", "descricao": "João prepara o caminho e batiza Jesus; o Pai o declara Filho amado, e João o aponta como o Cordeiro de Deus.", "faixas": [{"book": "mateus", "fromChapter": 3, "toChapter": 3}, {"book": "marcos", "fromChapter": 1, "toChapter": 1, "fromVerse": 1, "toVerse": 11}, {"book": "lucas", "fromChapter": 3, "toChapter": 3, "fromVerse": 1, "toVerse": 23}, {"book": "joao", "fromChapter": 1, "toChapter": 1, "fromVerse": 19, "toVerse": 34}]},
	{"numero": 4, "titulo": "A tentação no deserto", "descricao": "Depois de quarenta dias de tentação, Jesus vence o adversário com a Escritura e chama os primeiros discípulos.", "faixas": [{"book": "mateus", "fromChapter": 4, "toChapter": 4, "fromVerse": 1, "toVerse": 11}, {"book": "marcos", "fromChapter": 1, "toChapter": 1, "fromVerse": 12, "toVerse": 13}, {"book": "lucas", "fromChapter": 4, "toChapter": 4, "fromVerse": 1, "toVerse": 13}, {"book": "joao", "fromChapter": 1, "toChapter": 1, "fromVerse": 35, "toVerse": 51}]},
	{"numero": 5, "titulo": "As bodas de Caná", "descricao": "O primeiro sinal em Caná, a purificação do templo e o encontro com Nicodemos, que ouve do novo nascimento e do amor de Deus pelo mundo.", "faixas": [{"book": "joao", "fromChapter": 2, "toChapter": 2}, {"book": "joao", "fromChapter": 3, "toChapter": 3}]},
	{"numero": 6, "titulo": "A samaritana junto ao poço", "descricao": "Jesus fala com a mulher samaritana, cura o filho do oficial, é rejeitado em Nazaré e percorre a Galileia ensinando e curando.", "faixas": [{"book": "joao", "fromChapter": 4, "toChapter": 4}, {"book": "mateus", "fromChapter": 4, "toChapter": 4, "fromVerse": 12, "toVerse": 25}, {"book": "marcos", "fromChapter": 1, "toChapter": 1, "fromVerse": 14, "toVerse": 39}, {"book": "lucas", "fromChapter": 4, "toChapter": 4, "fromVerse": 14, "toVerse": 44}]},
	{"numero": 7, "titulo": "O leproso e o paralítico", "descricao": "Jesus cura o leproso e o paralítico, perdoa pecados, chama Levi e responde por que come com pecadores.", "faixas": [{"book": "mateus", "fromChapter": 8, "toChapter": 8, "fromVerse": 1, "toVerse": 4}, {"book": "marcos", "fromChapter": 1, "toChapter": 1, "fromVerse": 40, "toVerse": 45}, {"book": "lucas", "fromChapter": 5, "toChapter": 5, "fromVerse": 1, "toVerse": 16}, {"book": "mateus", "fromChapter": 9, "toChapter": 9, "fromVerse": 1, "toVerse": 17}, {"book": "marcos", "fromChapter": 2, "toChapter": 2, "fromVerse": 1, "toVerse": 22}, {"book": "lucas", "fromChapter": 5, "toChapter": 5, "fromVerse": 17, "toVerse": 39}]},
	{"numero": 8, "titulo": "O paralítico de Betesda", "descricao": "Jesus cura o homem que esperava junto ao tanque e defende o sábado como dia do bem, declarando-se Senhor dele.", "faixas": [{"book": "joao", "fromChapter": 5, "toChapter": 5}, {"book": "mateus", "fromChapter": 12, "toChapter": 12, "fromVerse": 1, "toVerse": 21}, {"book": "marcos", "fromChapter": 2, "toChapter": 2, "fromVerse": 23, "toVerse": 28}, {"book": "marcos", "fromChapter": 3, "toChapter": 3, "fromVerse": 1, "toVerse": 12}, {"book": "lucas", "fromChapter": 6, "toChapter": 6, "fromVerse": 1, "toVerse": 11}]},
	{"numero": 9, "titulo": "O Sermão do Monte", "descricao": "Jesus escolhe os doze e ensina as bem-aventuranças, o Pai Nosso e o caminho da casa sobre a rocha.", "faixas": [{"book": "mateus", "fromChapter": 10, "toChapter": 10, "fromVerse": 1, "toVerse": 4}, {"book": "marcos", "fromChapter": 3, "toChapter": 3, "fromVerse": 13, "toVerse": 19}, {"book": "lucas", "fromChapter": 6, "toChapter": 6, "fromVerse": 12, "toVerse": 16}, {"book": "mateus", "fromChapter": 5, "toChapter": 5}, {"book": "mateus", "fromChapter": 6, "toChapter": 6}, {"book": "mateus", "fromChapter": 7, "toChapter": 7}, {"book": "lucas", "fromChapter": 6, "toChapter": 6, "fromVerse": 17, "toVerse": 49}]},
	{"numero": 10, "titulo": "A fé do centurião", "descricao": "A fé do centurião, a viúva de Naim e a pergunta de João Batista, respondida com os sinais do Reino e o convite ao jugo suave.", "faixas": [{"book": "mateus", "fromChapter": 8, "toChapter": 8, "fromVerse": 5, "toVerse": 13}, {"book": "lucas", "fromChapter": 7, "toChapter": 7, "fromVerse": 1, "toVerse": 17}, {"book": "mateus", "fromChapter": 11, "toChapter": 11, "fromVerse": 2, "toVerse": 30}, {"book": "lucas", "fromChapter": 7, "toChapter": 7, "fromVerse": 18, "toVerse": 50}]},
	{"numero": 11, "titulo": "O Reino em parábolas", "descricao": "Diante da acusação de expulsar demônios por Belzebu, Jesus ensina o Reino com o semeador e as parábolas do campo.", "faixas": [{"book": "mateus", "fromChapter": 12, "toChapter": 12, "fromVerse": 22, "toVerse": 50}, {"book": "marcos", "fromChapter": 3, "toChapter": 3, "fromVerse": 20, "toVerse": 35}, {"book": "lucas", "fromChapter": 8, "toChapter": 8, "fromVerse": 1, "toVerse": 21}, {"book": "mateus", "fromChapter": 13, "toChapter": 13, "fromVerse": 1, "toVerse": 53}, {"book": "marcos", "fromChapter": 4, "toChapter": 4, "fromVerse": 1, "toVerse": 34}, {"book": "lucas", "fromChapter": 8, "toChapter": 8, "fromVerse": 4, "toVerse": 18}]},
	{"numero": 12, "titulo": "O mar acalmado", "descricao": "Jesus acalma a tempestade, liberta o gadareno, levanta a filha de Jairo e cura a mulher que o toca.", "faixas": [{"book": "mateus", "fromChapter": 8, "toChapter": 8, "fromVerse": 18, "toVerse": 34}, {"book": "marcos", "fromChapter": 4, "toChapter": 4, "fromVerse": 35, "toVerse": 41}, {"book": "marcos", "fromChapter": 5, "toChapter": 5, "fromVerse": 1, "toVerse": 20}, {"book": "lucas", "fromChapter": 8, "toChapter": 8, "fromVerse": 22, "toVerse": 39}, {"book": "mateus", "fromChapter": 9, "toChapter": 9, "fromVerse": 18, "toVerse": 34}, {"book": "marcos", "fromChapter": 5, "toChapter": 5, "fromVerse": 21, "toVerse": 43}, {"book": "lucas", "fromChapter": 8, "toChapter": 8, "fromVerse": 40, "toVerse": 56}]},
	{"numero": 13, "titulo": "A multiplicação dos pães", "descricao": "Em Nazaré não é recebido; envia os doze e alimenta cinco mil com cinco pães e dois peixes.", "faixas": [{"book": "mateus", "fromChapter": 13, "toChapter": 13, "fromVerse": 54, "toVerse": 58}, {"book": "marcos", "fromChapter": 6, "toChapter": 6, "fromVerse": 1, "toVerse": 6}, {"book": "mateus", "fromChapter": 9, "toChapter": 9, "fromVerse": 35, "toVerse": 38}, {"book": "mateus", "fromChapter": 10, "toChapter": 10}, {"book": "marcos", "fromChapter": 6, "toChapter": 6, "fromVerse": 7, "toVerse": 29}, {"book": "lucas", "fromChapter": 9, "toChapter": 9, "fromVerse": 1, "toVerse": 9}, {"book": "mateus", "fromChapter": 14, "toChapter": 14, "fromVerse": 1, "toVerse": 21}, {"book": "marcos", "fromChapter": 6, "toChapter": 6, "fromVerse": 30, "toVerse": 44}, {"book": "lucas", "fromChapter": 9, "toChapter": 9, "fromVerse": 10, "toVerse": 17}, {"book": "joao", "fromChapter": 6, "toChapter": 6, "fromVerse": 1, "toVerse": 15}]},
	{"numero": 14, "titulo": "O pão da vida", "descricao": "Jesus anda sobre o mar, se declara o pão da vida e denuncia a tradição dos anciãos que esvazia o mandamento de Deus.", "faixas": [{"book": "mateus", "fromChapter": 14, "toChapter": 14, "fromVerse": 22, "toVerse": 36}, {"book": "marcos", "fromChapter": 6, "toChapter": 6, "fromVerse": 45, "toVerse": 56}, {"book": "joao", "fromChapter": 6, "toChapter": 6, "fromVerse": 16, "toVerse": 71}, {"book": "mateus", "fromChapter": 15, "toChapter": 15, "fromVerse": 1, "toVerse": 20}, {"book": "marcos", "fromChapter": 7, "toChapter": 7, "fromVerse": 1, "toVerse": 23}]},
	{"numero": 15, "titulo": "A confissão de Pedro", "descricao": "A mulher cananeia, a segunda multiplicação e a confissão de Pedro: tu és o Cristo; Jesus anuncia a cruz e a ressurreição.", "faixas": [{"book": "mateus", "fromChapter": 15, "toChapter": 15, "fromVerse": 21, "toVerse": 39}, {"book": "marcos", "fromChapter": 7, "toChapter": 7, "fromVerse": 24, "toVerse": 37}, {"book": "marcos", "fromChapter": 8, "toChapter": 8, "fromVerse": 1, "toVerse": 10}, {"book": "mateus", "fromChapter": 16, "toChapter": 16}, {"book": "marcos", "fromChapter": 8, "toChapter": 8, "fromVerse": 11, "toVerse": 38}, {"book": "marcos", "fromChapter": 9, "toChapter": 9, "fromVerse": 1, "toVerse": 1}, {"book": "lucas", "fromChapter": 9, "toChapter": 9, "fromVerse": 18, "toVerse": 27}]},
	{"numero": 16, "titulo": "A transfiguração", "descricao": "No monte, o rosto de Jesus brilha e o Pai manda ouvi-lo; descendo, ele ensina quem é o maior no Reino.", "faixas": [{"book": "mateus", "fromChapter": 17, "toChapter": 17}, {"book": "marcos", "fromChapter": 9, "toChapter": 9, "fromVerse": 2, "toVerse": 32}, {"book": "lucas", "fromChapter": 9, "toChapter": 9, "fromVerse": 28, "toVerse": 45}, {"book": "mateus", "fromChapter": 18, "toChapter": 18}, {"book": "marcos", "fromChapter": 9, "toChapter": 9, "fromVerse": 33, "toVerse": 50}, {"book": "lucas", "fromChapter": 9, "toChapter": 9, "fromVerse": 46, "toVerse": 50}]},
	{"numero": 17, "titulo": "A luz do mundo", "descricao": "Na Festa dos Tabernáculos, Jesus se declara a luz, perdoa a mulher adúltera, abre os olhos do cego e se chama o bom pastor.", "faixas": [{"book": "joao", "fromChapter": 7, "toChapter": 7}, {"book": "joao", "fromChapter": 8, "toChapter": 8}, {"book": "joao", "fromChapter": 9, "toChapter": 9}, {"book": "joao", "fromChapter": 10, "toChapter": 10, "fromVerse": 1, "toVerse": 21}]},
	{"numero": 18, "titulo": "O caminho para Jerusalém", "descricao": "Jesus envia os setenta, conta o bom samaritano, ensina Marta e Maria, o Pai Nosso e o temor de Deus.", "faixas": [{"book": "lucas", "fromChapter": 9, "toChapter": 9, "fromVerse": 51, "toVerse": 62}, {"book": "lucas", "fromChapter": 10, "toChapter": 10}, {"book": "lucas", "fromChapter": 11, "toChapter": 11}, {"book": "lucas", "fromChapter": 12, "toChapter": 12}]},
	{"numero": 19, "titulo": "As parábolas da misericórdia", "descricao": "Jesus cura no sábado e conta a ovelha perdida, a dracma e o filho pródigo, com o banquete e o administrador fiel.", "faixas": [{"book": "lucas", "fromChapter": 13, "toChapter": 13}, {"book": "lucas", "fromChapter": 14, "toChapter": 14}, {"book": "lucas", "fromChapter": 15, "toChapter": 15}, {"book": "lucas", "fromChapter": 16, "toChapter": 16}]},
	{"numero": 20, "titulo": "A ressurreição de Lázaro", "descricao": "Jesus se declara o bom pastor, ressuscita Lázaro após quatro dias e cura dez leprosos, dos quais só um volta para agradecer.", "faixas": [{"book": "joao", "fromChapter": 10, "toChapter": 10, "fromVerse": 22, "toVerse": 42}, {"book": "joao", "fromChapter": 11, "toChapter": 11}, {"book": "lucas", "fromChapter": 17, "toChapter": 17, "fromVerse": 11, "toVerse": 37}]},
	{"numero": 21, "titulo": "Zaqueu e o jovem rico", "descricao": "Jesus ensina sobre o casamento, abençoa as crianças, chama o jovem rico, conta os trabalhadores da última hora e salva Zaqueu.", "faixas": [{"book": "mateus", "fromChapter": 19, "toChapter": 19}, {"book": "marcos", "fromChapter": 10, "toChapter": 10, "fromVerse": 1, "toVerse": 31}, {"book": "lucas", "fromChapter": 18, "toChapter": 18, "fromVerse": 1, "toVerse": 30}, {"book": "mateus", "fromChapter": 20, "toChapter": 20}, {"book": "marcos", "fromChapter": 10, "toChapter": 10, "fromVerse": 32, "toVerse": 52}, {"book": "lucas", "fromChapter": 18, "toChapter": 18, "fromVerse": 31, "toVerse": 43}, {"book": "lucas", "fromChapter": 19, "toChapter": 19, "fromVerse": 1, "toVerse": 27}]},
	{"numero": 22, "titulo": "A entrada em Jerusalém", "descricao": "Maria unge os pés de Jesus em Betânia; ele entra em Jerusalém como Rei humilde, purifica o templo e é aclamado pela multidão.", "faixas": [{"book": "mateus", "fromChapter": 26, "toChapter": 26, "fromVerse": 6, "toVerse": 13}, {"book": "marcos", "fromChapter": 14, "toChapter": 14, "fromVerse": 3, "toVerse": 9}, {"book": "joao", "fromChapter": 12, "toChapter": 12, "fromVerse": 1, "toVerse": 11}, {"book": "mateus", "fromChapter": 21, "toChapter": 21, "fromVerse": 1, "toVerse": 17}, {"book": "marcos", "fromChapter": 11, "toChapter": 11, "fromVerse": 1, "toVerse": 19}, {"book": "lucas", "fromChapter": 19, "toChapter": 19, "fromVerse": 29, "toVerse": 48}, {"book": "joao", "fromChapter": 12, "toChapter": 12, "fromVerse": 12, "toVerse": 19}]},
	{"numero": 23, "titulo": "As parábolas de juízo", "descricao": "A figueira seca, a autoridade questionada, os vinhateiros, as vestes nupciais, o tributo a César e a oferta da viúva pobre.", "faixas": [{"book": "mateus", "fromChapter": 21, "toChapter": 21, "fromVerse": 18, "toVerse": 46}, {"book": "mateus", "fromChapter": 22, "toChapter": 22}, {"book": "marcos", "fromChapter": 11, "toChapter": 11, "fromVerse": 20, "toVerse": 33}, {"book": "marcos", "fromChapter": 12, "toChapter": 12}, {"book": "lucas", "fromChapter": 20, "toChapter": 20}, {"book": "lucas", "fromChapter": 21, "toChapter": 21, "fromVerse": 1, "toVerse": 4}]},
	{"numero": 24, "titulo": "O Sermão Profético", "descricao": "Jesus anuncia a ruína do templo e o fim dos tempos; as parábolas das dez virgens e dos talentos ensinam a vigiar.", "faixas": [{"book": "mateus", "fromChapter": 23, "toChapter": 23}, {"book": "mateus", "fromChapter": 24, "toChapter": 24}, {"book": "mateus", "fromChapter": 25, "toChapter": 25}, {"book": "marcos", "fromChapter": 13, "toChapter": 13}, {"book": "lucas", "fromChapter": 21, "toChapter": 21, "fromVerse": 5, "toVerse": 38}]},
	{"numero": 25, "titulo": "A Última Ceia", "descricao": "Jesus institui a Ceia, lava os pés dos discípulos e dá o mandamento novo: amar uns aos outros como ele amou.", "faixas": [{"book": "mateus", "fromChapter": 26, "toChapter": 26, "fromVerse": 1, "toVerse": 30}, {"book": "marcos", "fromChapter": 14, "toChapter": 14, "fromVerse": 1, "toVerse": 26}, {"book": "lucas", "fromChapter": 22, "toChapter": 22, "fromVerse": 1, "toVerse": 30}, {"book": "joao", "fromChapter": 13, "toChapter": 13}]},
	{"numero": 26, "titulo": "A Oração Sacerdotal", "descricao": "Jesus consola os discípulos, se apresenta como a videira verdadeira, promete o Consolador e ora por eles e pelo mundo.", "faixas": [{"book": "joao", "fromChapter": 14, "toChapter": 14}, {"book": "joao", "fromChapter": 15, "toChapter": 15}, {"book": "joao", "fromChapter": 16, "toChapter": 16}, {"book": "joao", "fromChapter": 17, "toChapter": 17}]},
	{"numero": 27, "titulo": "O Getsêmani", "descricao": "No jardim Jesus agoniza em oração; Judas o entrega com um beijo, Pedro fere o servo e Jesus se entrega.", "faixas": [{"book": "mateus", "fromChapter": 26, "toChapter": 26, "fromVerse": 31, "toVerse": 56}, {"book": "marcos", "fromChapter": 14, "toChapter": 14, "fromVerse": 27, "toVerse": 52}, {"book": "lucas", "fromChapter": 22, "toChapter": 22, "fromVerse": 31, "toVerse": 53}, {"book": "joao", "fromChapter": 18, "toChapter": 18, "fromVerse": 1, "toVerse": 11}]},
	{"numero": 28, "titulo": "O julgamento", "descricao": "Pedro nega Jesus três vezes, o Sinédrio o condena e Pilatos, achando-o inocente, o entrega para ser crucificado.", "faixas": [{"book": "mateus", "fromChapter": 26, "toChapter": 26, "fromVerse": 57, "toVerse": 75}, {"book": "mateus", "fromChapter": 27, "toChapter": 27, "fromVerse": 1, "toVerse": 31}, {"book": "marcos", "fromChapter": 14, "toChapter": 14, "fromVerse": 53, "toVerse": 72}, {"book": "marcos", "fromChapter": 15, "toChapter": 15, "fromVerse": 1, "toVerse": 20}, {"book": "lucas", "fromChapter": 22, "toChapter": 22, "fromVerse": 54, "toVerse": 71}, {"book": "lucas", "fromChapter": 23, "toChapter": 23, "fromVerse": 1, "toVerse": 25}, {"book": "joao", "fromChapter": 18, "toChapter": 18, "fromVerse": 12, "toVerse": 40}, {"book": "joao", "fromChapter": 19, "toChapter": 19, "fromVerse": 1, "toVerse": 16}]},
	{"numero": 29, "titulo": "A cruz e o sepulcro", "descricao": "No Gólgota Jesus morre entre dois ladrões, o véu do templo se rasga e ele é sepultado no túmulo de José de Arimateia.", "faixas": [{"book": "mateus", "fromChapter": 27, "toChapter": 27, "fromVerse": 32, "toVerse": 66}, {"book": "marcos", "fromChapter": 15, "toChapter": 15, "fromVerse": 21, "toVerse": 47}, {"book": "lucas", "fromChapter": 23, "toChapter": 23, "fromVerse": 26, "toVerse": 56}, {"book": "joao", "fromChapter": 19, "toChapter": 19, "fromVerse": 17, "toVerse": 42}]},
	{"numero": 30, "titulo": "A ressurreição", "descricao": "O túmulo está vazio; Jesus aparece a Maria, aos discípulos e a Tomé, come com eles e envia a sua igreja.", "faixas": [{"book": "mateus", "fromChapter": 28, "toChapter": 28}, {"book": "marcos", "fromChapter": 16, "toChapter": 16}, {"book": "lucas", "fromChapter": 24, "toChapter": 24}, {"book": "joao", "fromChapter": 20, "toChapter": 20}, {"book": "joao", "fromChapter": 21, "toChapter": 21}]},
];

/** "A Vida de Jesus em 30 dias": fixo, sempre na lista de quem tem conta. */
export const planoDeJesus: PlanoDoUsuario = {
	id: idDoPlanoDeJesus,
	titulo: 'A Vida de Jesus em 30 dias',
	livros: ['mateus', 'marcos', 'lucas', 'joao'],
	dias: diasDoPlanoDeJesus.length,
	criadoEm: 0,
	atualizadoEm: 0,
	compartilhado: false,
	criadoPor: null,
	incluirDevocionais: false,
	devocionalAntes: true,
	outrosParticipantes: 0,
	origem: 'biblia'
};

export function ehPlanoFixo(plano: PlanoDoUsuario): boolean {
	return plano.id === idDoPlanoDeJesus || plano.id === idDoPlanoHistoria;
}

/** "A História da Bíblia em Um Ano": fixo só da conta do Felipe. */
export const planoHistoria: PlanoDoUsuario = {
	id: idDoPlanoHistoria,
	titulo: tituloDoPlanoHistoria,
	livros: [],
	dias: diasDoPlanoHistoria.length,
	criadoEm: 0,
	atualizadoEm: 0,
	compartilhado: false,
	criadoPor: null,
	incluirDevocionais: false,
	devocionalAntes: true,
	outrosParticipantes: 0,
	origem: 'biblia'
};

function temDiasProprios(plano: PlanoDoUsuario): boolean {
	return Boolean(plano.diasProprios?.length);
}

/** Planos de conteúdo fixo do dono: não editam nem excluem; participante sai. */
export function ehPlanoFixoDoDono(plano: PlanoDoUsuario): boolean {
	if (origemDoPlano(plano) !== 'biblia') return false;
	if (plano.titulo === tituloDoPlanoDaSemana) return true;
	if (!temDiasProprios(plano)) return false;
	return (
		plano.titulo === tituloDoPlanoCarisma ||
		plano.titulo === tituloDoPlanoCronologico ||
		plano.titulo === tituloDoPlanoGenesisApocalipse
	);
}

export function podeEditarPlano(plano: PlanoDoUsuario): boolean {
	return !ehPlanoFixo(plano) && !ehPlanoFixoDoDono(plano);
}

export function podeExcluirPlano(plano: PlanoDoUsuario): boolean {
	return !ehPlanoFixo(plano) && !ehPlanoFixoDoDono(plano);
}

/** O Carisma se lê em semanas de 7 dias, com cabeçalho de semana. */
export function planoPorSemanas(plano: PlanoDoUsuario): boolean {
	return (
		origemDoPlano(plano) === 'biblia' &&
		plano.titulo === tituloDoPlanoCarisma &&
		temDiasProprios(plano)
	);
}

export function semanaDoDia(numero: number): number {
	return Math.floor((numero - 1) / diasPorSemana) + 1;
}

export function semanasCompletas(lidos: Set<number>, totalDeDias: number): number {
	const semanas = Math.ceil(totalDeDias / diasPorSemana);
	let completas = 0;
	for (let semana = 1; semana <= semanas; semana++) {
		const primeiro = (semana - 1) * diasPorSemana + 1;
		const ultimo = Math.min(semana * diasPorSemana, totalDeDias);
		let completa = primeiro <= ultimo;
		for (let dia = primeiro; dia <= ultimo && completa; dia++) {
			if (!lidos.has(dia)) completa = false;
		}
		if (completa) completas++;
	}
	return completas;
}

/** Os dias do plano montados: próprios vencem a receita; o fixo tem os seus. */
export function diasMontadosDoPlano(
	plano: PlanoDoUsuario,
	indiceDeDevocionais?: IndiceDeDevocionais | null
): DiaMontado[] {
	if (plano.id === idDoPlanoHistoria) return montarDiasProprios(diasDoPlanoHistoria);
	if (ehPlanoFixo(plano)) return montarDiasProprios(diasDoPlanoDeJesus);
	const proprios = montarDiasProprios(plano.diasProprios);
	if (proprios.length) return proprios;
	const origem = origemDoPlano(plano);
	return montarDiasDaReceita({
		livros: plano.livros,
		dias: plano.dias,
		origem,
		incluirDevocionais: origem === 'biblia' && plano.incluirDevocionais,
		devocionalAntes: plano.devocionalAntes,
		indiceDeDevocionais
	});
}

/** Só os trechos de capítulo de cada dia (compatível com quem já consumia). */
export function diasDoPlano(plano: PlanoDoUsuario): TrechoDoDia[][] {
	return diasMontadosDoPlano(plano).map((dia) =>
		dia.itens.flatMap((item) =>
			item.tipo === 'capitulo'
				? [
						{
							livro: item.livro,
							capitulo: item.capitulo,
							...(item.deVersiculo != null
								? { deVersiculo: item.deVersiculo, ateVersiculo: item.ateVersiculo }
								: {})
						}
					]
				: item.tipo === 'biblioteca'
					? [{ livro: item.livro, capitulo: item.capitulo }]
					: []
		)
	);
}

export function capitulosDoPlano(plano: PlanoDoUsuario): TrechoDoDia[] {
	if (ehPlanoFixo(plano) || temDiasProprios(plano)) {
		const vistos = new Set<string>();
		const capitulos: TrechoDoDia[] = [];
		for (const dia of diasMontadosDoPlano(plano)) {
			for (const item of dia.itens) {
				if (item.tipo === 'devocional') continue;
				const chave = `${item.livro}.${item.capitulo}`;
				if (vistos.has(chave)) continue;
				vistos.add(chave);
				capitulos.push({ livro: item.livro, capitulo: item.capitulo });
			}
		}
		return capitulos;
	}
	return capitulosDaReceita(plano.livros, origemDoPlano(plano));
}

export function totalDeCapitulosDoPlano(plano: PlanoDoUsuario): number {
	return capitulosDoPlano(plano).length;
}

export function planoEstaConcluido(
	plano: PlanoDoUsuario,
	lidos: number[] | undefined
): boolean {
	const dias = diasMontadosDoPlano(plano);
	if (!dias.length) return false;
	const marcados = new Set(lidos ?? []);
	return dias.every((dia) => marcados.has(dia.numero));
}

/**
 * Mantém planos_concluidos em dia com os dias lidos (o _ajustarConclusoes
 * do Flutter): concluído sem data ganha a de agora; quem desmarcou perde
 * a data. Muta a cópia e diz se mudou.
 */
export function sincronizarConclusao(
	copia: CopiaPlanos,
	plano: PlanoDoUsuario,
	agora = Date.now()
): boolean {
	const dias = diasMontadosDoPlano(plano);
	if (!dias.length) return false;
	const marcados = new Set(copia.planos_lidos[plano.id] ?? []);
	const concluido = dias.every((dia) => marcados.has(dia.numero));
	if (concluido && !(plano.id in copia.planos_concluidos)) {
		copia.planos_concluidos = { ...copia.planos_concluidos, [plano.id]: agora };
		return true;
	}
	if (!concluido && plano.id in copia.planos_concluidos) {
		const { [plano.id]: _removido, ...resto } = copia.planos_concluidos;
		copia.planos_concluidos = resto;
		return true;
	}
	return false;
}

/** Marca/desmarca um dia do plano e sincroniza a conclusão. Muta a cópia. */
export function alternarDiaDoPlanoNaCopia(
	copia: CopiaPlanos,
	plano: PlanoDoUsuario,
	dia: number
): boolean {
	const marcados = new Set(copia.planos_lidos[plano.id] ?? []);
	const lido = !marcados.has(dia);
	if (lido) marcados.add(dia);
	else marcados.delete(dia);
	copia.planos_lidos = {
		...copia.planos_lidos,
		[plano.id]: [...marcados].sort((a, b) => a - b)
	};
	sincronizarConclusao(copia, plano);
	// A data da conclusão neste aparelho é o que faz o cartão da Hoje
	// ficar no Dia lido hoje e virar à meia-noite.
	registrarDiaDoPlanoConcluido(plano.id, dia, lido);
	if (lido) sinoDeConclusao();
	return lido;
}

/** "Fazer de novo": zera lidos e conclusão, marca o recomeço. Muta a cópia. */
export function recomecarPlanoNaCopia(copia: CopiaPlanos, planoId: string): void {
	const { [planoId]: _lidos, ...lidos } = copia.planos_lidos;
	const { [planoId]: _concluido, ...concluidos } = copia.planos_concluidos;
	copia.planos_lidos = lidos;
	copia.planos_concluidos = concluidos;
	copia.planos_recomecados = { ...copia.planos_recomecados, [planoId]: Date.now() };
	esquecerConcluidosDoPlano(planoId);
}

/** Excluir/sair: sai da lista com lápide, sem progresso órfão. Muta a cópia. */
export function removerPlanoDaCopia(copia: CopiaPlanos, planoId: string): void {
	copia.planos = copia.planos.filter((plano) => plano.id !== planoId);
	const { [planoId]: _lidos, ...lidos } = copia.planos_lidos;
	const { [planoId]: _concluido, ...concluidos } = copia.planos_concluidos;
	const { [planoId]: _recomecado, ...recomecados } = copia.planos_recomecados;
	copia.planos_lidos = lidos;
	copia.planos_concluidos = concluidos;
	copia.planos_recomecados = recomecados;
	copia.planos_apagados = { ...copia.planos_apagados, [planoId]: Date.now() };
	esquecerConcluidosDoPlano(planoId);
}

export type BlocoDeDias = { titulo: string; inicio: number; fim: number };

/**
 * Plano longo (>62 dias) em blocos recolhidos do tamanho de um mês; por
 * semanas, blocos de 4 semanas. Índices [inicio, fim) sobre os dias.
 */
export function blocosDoPlanoLongo(dias: DiaMontado[], porSemanas: boolean): BlocoDeDias[] {
	if (dias.length <= 62) return [];
	const blocos: BlocoDeDias[] = [];
	if (porSemanas) {
		for (let inicio = 0; inicio < dias.length; inicio += 28) {
			const fim = Math.min(inicio + 28, dias.length);
			blocos.push({
				titulo: `Semanas ${semanaDoDia(dias[inicio].numero)} a ${semanaDoDia(dias[fim - 1].numero)}`,
				inicio,
				fim
			});
		}
		return blocos;
	}
	const diasPorMes = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31];
	let inicio = 0;
	for (const tamanho of diasPorMes) {
		if (inicio >= dias.length) break;
		const fim = Math.min(inicio + tamanho, dias.length);
		blocos.push({
			titulo: `Dias ${dias[inicio].numero} a ${dias[fim - 1].numero}`,
			inicio,
			fim
		});
		inicio = fim;
	}
	if (inicio < dias.length && blocos.length) {
		const ultimo = blocos.pop() as BlocoDeDias;
		blocos.push({
			titulo: `Dias ${dias[ultimo.inicio].numero} a ${dias[dias.length - 1].numero}`,
			inicio: ultimo.inicio,
			fim: dias.length
		});
	}
	return blocos;
}

/**
 * Capítulos do dia para o auto-marcar (DiaDaLeitura.capitulosDosItens):
 * null quando o dia tem devocional ou capítulo da Biblioteca, porque a
 * leitura deles não passa pela Bíblia.
 */
export function capitulosParaAutoMarcar(itens: ItemDoDia[]): string[] | null {
	const capitulos: string[] = [];
	for (const item of itens) {
		if (item.tipo !== 'capitulo') return null;
		const chave = `${item.livro}.${item.capitulo}`;
		if (!capitulos.includes(chave)) capitulos.push(chave);
	}
	return capitulos.length ? capitulos : null;
}

/** Parâmetros do contexto do dia na URL da Bíblia (DiaDaLeitura.parametros). */
export function parametrosDoDiaDoCronograma(chave: string, itens: ItemDoDia[]): string {
	const capitulos = capitulosParaAutoMarcar(itens);
	if (!capitulos) return '';
	return `diaDoCronograma=${encodeURIComponent(chave)}&capitulos=${capitulos.join(',')}`;
}

export function parametrosDoDiaDoPlano(
	planoId: string,
	numero: number,
	itens: ItemDoDia[]
): string {
	const capitulos = capitulosParaAutoMarcar(itens);
	if (!capitulos) return '';
	return `plano=${encodeURIComponent(planoId)}&diaDoPlano=${numero}&capitulos=${capitulos.join(',')}`;
}

/** Href da faixa na Bíblia, com o recorte inteiro e o contexto do dia. */
export function hrefDaFaixa(trecho: TrechoDoDia, parametrosDoDia = ''): string {
	const partes: string[] = [];
	if (trecho.deVersiculo != null && trecho.ateVersiculo != null) {
		partes.push(
			trecho.ateVersiculo > trecho.deVersiculo
				? `v=${trecho.deVersiculo}-${trecho.ateVersiculo}`
				: `v=${trecho.deVersiculo}`
		);
	}
	if (parametrosDoDia) partes.push(parametrosDoDia);
	const consulta = partes.length ? `?${partes.join('&')}` : '';
	return `${base}/biblia/${trecho.livro}/${trecho.capitulo}${consulta}`;
}
