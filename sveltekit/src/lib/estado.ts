// Estado pessoal local, no mesmo formato que o app Flutter sincroniza no
// documento usuarios/{uid}: campo copia com marcacoes, dias_lidos e
// plano_anual, campo planos com planos e planos_lidos. Assim a conta é a
// mesma nas duas versões e nada se perde na troca.
import type { ChavePlanoAnual } from '#lib/dados.ts';
import { sinoDeConclusao } from '#lib/sons.ts';

export type Marcacao = {
	livro: string;
	capitulo: number;
	versiculo: number;
	nota: string;
	em?: number;
};

/** Faixa gravada de um dia escrito à mão, no formato do Flutter. */
export type FaixaGravada = {
	book: string;
	fromChapter: number;
	toChapter: number;
	fromVerse?: number;
	toVerse?: number;
};

/** Um dia escrito à mão (diasProprios): título, descrição e trechos. */
export type DiaProprio = {
	numero?: number;
	titulo?: string;
	descricao?: string;
	faixas?: FaixaGravada[];
	capitulosDaBiblioteca?: { slug: string; capitulo: number }[];
};

/** Participante de plano compartilhado, com o progresso dele. */
export type ParticipanteDoPlano = {
	uid: string;
	nome?: string;
	lidos: number[];
	/** Revisão do plano que esta entrada segue (ver planos_nuvem.dart). */
	revisao?: number;
};

export type PlanoDoUsuario = {
	id: string;
	titulo: string;
	livros: string[];
	dias: number;
	criadoEm: number;
	atualizadoEm: number;
	compartilhado: boolean;
	criadoPor: string | null;
	incluirDevocionais: boolean;
	devocionalAntes: boolean;
	outrosParticipantes: number;
	origem: string;
	/** Dias escritos à mão; quando presentes, vencem a receita livros+dias. */
	diasProprios?: DiaProprio[];
	/** Progresso dos participantes, quando a cópia local o conhece. */
	participantes?: ParticipanteDoPlano[];
};

export type Destaque = {
	slug: string;
	capitulo: number;
	paragrafo: number;
	nota: string;
	em: number;
};

export type EscolhaPlanoAnual = { plano: ChavePlanoAnual; em: number };

export type Copia = {
	versao: 1;
	marcacoes: Marcacao[];
	dias_lidos: string[];
	plano_anual?: Record<string, EscolhaPlanoAnual>;
	ultima_leitura?: { livro: string; capitulo: number; em: number };
	[chave: string]: unknown;
};

export type CopiaPlanos = {
	planos: PlanoDoUsuario[];
	planos_lidos: Record<string, number[]>;
	planos_concluidos: Record<string, number>;
	planos_recomecados: Record<string, number>;
	planos_apagados?: Record<string, number>;
};

const chaveMarcacoes = 'tabernaculo:marcacoes';
const chavePlanos = 'tabernaculo:planos';
const chaveUltima = 'tabernaculo:ultima-leitura';
const chavePlanoAnual = 'tabernaculo:plano-anual-por-ano';
const prefixoDiaLido = 'tabernaculo:dia-lido:';
const chaveDestaques = 'tabernaculo:destaques';

export function avisarMudancaPessoal(): void {
	if (typeof window !== 'undefined') {
		window.dispatchEvent(new CustomEvent('tabernaculo:estado-pessoal'));
	}
}

function lerJson<T>(chave: string, padrao: T): T {
	if (typeof localStorage === 'undefined') return padrao;
	try {
		const cru = localStorage.getItem(chave);
		return cru ? (JSON.parse(cru) as T) : padrao;
	} catch {
		return padrao;
	}
}

export function marcacoes(): Marcacao[] {
	return lerJson<Marcacao[]>(chaveMarcacoes, []);
}

export function salvarMarcacoes(lista: Marcacao[], avisar = true): void {
	localStorage.setItem(chaveMarcacoes, JSON.stringify(lista));
	if (avisar) avisarMudancaPessoal();
}

export function alternarMarcacao(marcacao: Marcacao): boolean {
	const lista = marcacoes();
	const indice = lista.findIndex(
		(m) =>
			m.livro === marcacao.livro &&
			m.capitulo === marcacao.capitulo &&
			m.versiculo === marcacao.versiculo
	);
	if (indice >= 0 && !lista[indice].nota) {
		lista.splice(indice, 1);
		salvarMarcacoes(lista);
		return false;
	}
	if (indice >= 0) lista[indice] = { ...lista[indice], ...marcacao };
	else lista.push(marcacao);
	salvarMarcacoes(lista);
	return true;
}

const chaveAntiga = /^(\d{2})-(\d{2})$/;
const chaveCanonica = /^(?:(cronologico|genesis_apocalipse):)?(\d{4})-(\d{2})-(\d{2})$/;

export function migrarChaveDeLeitura(chave: string): string {
	const antiga = chaveAntiga.exec(chave);
	if (!antiga) return chave;
	const dia = Number(antiga[1]);
	const mes = Number(antiga[2]);
	const jaNasceu = mes > 7 || (mes === 7 && dia >= 28);
	const ano = jaNasceu ? 2026 : 2027;
	return `${ano}-${antiga[2]}-${antiga[1]}`;
}

export function chaveDeLeitura(
	ano: number,
	data: string,
	plano: ChavePlanoAnual = 'tabernaculo'
): string {
	const [dia, mes] = data.split('-');
	const canonica = `${ano}-${mes}-${dia}`;
	return plano === 'tabernaculo' ? canonica : `${plano}:${canonica}`;
}

function gravarDiaLido(chave: string): void {
	localStorage.setItem(`${prefixoDiaLido}${chave}`, '1');
	// Espelho legado só para não perder a marca se uma versão antiga abrir
	// o mesmo aparelho; a fonte da verdade é a chave canônica acima.
	localStorage.setItem(`plano:${chave}`, '1');
}

function apagarDiaLido(chave: string): void {
	localStorage.removeItem(`${prefixoDiaLido}${chave}`);
	localStorage.removeItem(`plano:${chave}`);
}

export function diaFoiLido(chave: string): boolean {
	const canonica = migrarChaveDeLeitura(chave);
	return (
		localStorage.getItem(`${prefixoDiaLido}${canonica}`) === '1' ||
		localStorage.getItem(`plano:${canonica}`) === '1' ||
		localStorage.getItem(`plano:${chave}`) === '1'
	);
}

export function alternarDiaLido(chave: string): boolean {
	const canonica = migrarChaveDeLeitura(chave);
	const lido = !diaFoiLido(canonica);
	if (lido) gravarDiaLido(canonica);
	else apagarDiaLido(canonica);
	avisarMudancaPessoal();
	if (lido) sinoDeConclusao();
	return lido;
}

/** Define a marca do dia sem alternar (auto-marcar só marca, nunca desmarca). */
export function definirDiaLido(chave: string, lido: boolean): void {
	const canonica = migrarChaveDeLeitura(chave);
	if (diaFoiLido(canonica) === lido) return;
	if (lido) gravarDiaLido(canonica);
	else apagarDiaLido(canonica);
	avisarMudancaPessoal();
	if (lido) sinoDeConclusao();
}

const chaveProgressoDosDias = 'tabernaculo:progresso-dos-dias';

/**
 * Capítulos já lidos até o fim de cada dia em andamento, para o
 * auto-marcar (ProgressoDosDias do Flutter): fica no aparelho, some
 * quando o dia é marcado, e guarda no máximo 60 dias.
 */
export function registrarCapituloDoDia(
	chaveDoProgresso: string,
	capitulo: string,
	todosOsCapitulos: string[]
): boolean {
	const progresso = lerJson<Record<string, string[]>>(chaveProgressoDosDias, {});
	const lidos = new Set(progresso[chaveDoProgresso] ?? []);
	lidos.add(capitulo);
	delete progresso[chaveDoProgresso];
	progresso[chaveDoProgresso] = [...lidos];
	const chaves = Object.keys(progresso);
	for (const antiga of chaves.slice(0, Math.max(0, chaves.length - 60))) {
		delete progresso[antiga];
	}
	const completo = todosOsCapitulos.every((item) => lidos.has(item));
	if (completo) delete progresso[chaveDoProgresso];
	localStorage.setItem(chaveProgressoDosDias, JSON.stringify(progresso));
	return completo;
}

export function diasLidos(): string[] {
	const dias = new Set<string>();
	for (let i = 0; i < localStorage.length; i++) {
		const chave = localStorage.key(i);
		if (!chave || localStorage.getItem(chave) !== '1') continue;
		let crua: string | null = null;
		if (chave.startsWith(prefixoDiaLido)) crua = chave.slice(prefixoDiaLido.length);
		else if (chave.startsWith('plano:')) crua = chave.slice('plano:'.length);
		if (!crua) continue;
		const canonica = migrarChaveDeLeitura(crua);
		if (chaveCanonica.test(canonica)) dias.add(canonica);
	}
	return [...dias].sort();
}

export function diasLidosNoAno(
	ano: number,
	plano: ChavePlanoAnual = 'tabernaculo'
): number {
	const prefixo = plano === 'tabernaculo' ? `${ano}-` : `${plano}:${ano}-`;
	return diasLidos().filter((chave) => chave.startsWith(prefixo)).length;
}

function escolhasPlanoAnual(): Record<string, EscolhaPlanoAnual> {
	const cru = lerJson<Record<string, Partial<EscolhaPlanoAnual>>>(chavePlanoAnual, {});
	const escolhas: Record<string, EscolhaPlanoAnual> = {};
	for (const [ano, escolha] of Object.entries(cru)) {
		if (!/^\d{4}$/.test(ano)) continue;
		if (
			escolha.plano !== 'tabernaculo' &&
			escolha.plano !== 'cronologico' &&
			escolha.plano !== 'genesis_apocalipse'
		) {
			continue;
		}
		escolhas[ano] = { plano: escolha.plano, em: Number(escolha.em ?? 0) || 0 };
	}
	return escolhas;
}

export function planoAnualDoAno(ano: number): ChavePlanoAnual {
	return escolhasPlanoAnual()[String(ano)]?.plano ?? 'tabernaculo';
}

export function temEscolhaDoPlanoAnual(ano: number): boolean {
	return String(ano) in escolhasPlanoAnual();
}

export function definirPlanoAnual(ano: number, plano: ChavePlanoAnual): void {
	const escolhas = escolhasPlanoAnual();
	escolhas[String(ano)] = { plano, em: Date.now() };
	localStorage.setItem(chavePlanoAnual, JSON.stringify(escolhas));
	avisarMudancaPessoal();
}

export function registrarUltimaLeitura(livro: string, capitulo: number): void {
	// Reabrir o capítulo guardado não renova o carimbo: senão o PWA
	// aberto no capítulo antigo vence a leitura mais nova do site.
	const atual = lerJson<Copia['ultima_leitura'] | null>(chaveUltima, null);
	if (atual?.livro === livro && atual.capitulo === capitulo) return;
	localStorage.setItem(
		chaveUltima,
		JSON.stringify({ livro, capitulo, em: Date.now() })
	);
	avisarMudancaPessoal();
}

export function copiaLocal(): Copia {
	const ultima = lerJson<Copia['ultima_leitura'] | null>(chaveUltima, null);
	const planoAnual = escolhasPlanoAnual();
	// Os horários dos lembretes moram no campo próprio `lembretes` do
	// documento da conta, como no Flutter (serializarLembretes); a cópia
	// continua levando uma segunda via só para uma v2 antiga, que só
	// conhece este canal, não perder a sincronia. Sem cadastro neste
	// aparelho, nada vai.
	const lembretes = lerJson<Record<string, unknown> | null>('tabernaculo:lembretes', null);
	return {
		versao: 1,
		marcacoes: marcacoes(),
		dias_lidos: diasLidos(),
		...(Object.keys(planoAnual).length ? { plano_anual: planoAnual } : {}),
		...(ultima ? { ultima_leitura: ultima } : {}),
		...(lembretes ? { lembretes } : {})
	};
}

export function fundirCopia(remota: Partial<Copia>): void {
	const porChave = new Map(
		marcacoes().map((m) => [`${m.livro}/${m.capitulo}/${m.versiculo}`, m])
	);
	for (const chegando of remota.marcacoes ?? []) {
		const chave = `${chegando.livro}/${chegando.capitulo}/${chegando.versiculo}`;
		const local = porChave.get(chave);
		if (!local) porChave.set(chave, chegando);
		else if (chegando.nota && (!local.nota || (chegando.em ?? 0) > (local.em ?? 0))) {
			porChave.set(chave, chegando);
		}
	}
	salvarMarcacoes([...porChave.values()], false);
	for (const dia of remota.dias_lidos ?? []) {
		const canonica = migrarChaveDeLeitura(dia);
		if (chaveCanonica.test(canonica)) gravarDiaLido(canonica);
	}
	const escolhas = escolhasPlanoAnual();
	let mudouPlanoAnual = false;
	for (const [ano, chegando] of Object.entries(remota.plano_anual ?? {})) {
		if (!/^\d{4}$/.test(ano) || !chegando) continue;
		if (
			chegando.plano !== 'tabernaculo' &&
			chegando.plano !== 'cronologico' &&
			chegando.plano !== 'genesis_apocalipse'
		) {
			continue;
		}
		const local = escolhas[ano];
		const em = Number(chegando.em ?? 0) || 0;
		const vence =
			!local ||
			em > local.em ||
			(em === local.em && chegando.plano.localeCompare(local.plano) > 0);
		if (!vence) continue;
		escolhas[ano] = { plano: chegando.plano, em };
		mudouPlanoAnual = true;
	}
	if (mudouPlanoAnual) {
		localStorage.setItem(chavePlanoAnual, JSON.stringify(escolhas));
	}
	if (remota.ultima_leitura) {
		const local = lerJson<Copia['ultima_leitura'] | null>(chaveUltima, null);
		if (!local || remota.ultima_leitura.em > local.em) {
			localStorage.setItem(chaveUltima, JSON.stringify(remota.ultima_leitura));
		}
	}
	// Segunda via dos lembretes dentro da cópia (v2 antiga): a fusão é a
	// mesma do campo próprio, pelo carimbo alteradoEm.
	fundirLembretes(remota.lembretes as Record<string, unknown> | undefined);
}

/**
 * Funde os lembretes da conta (campo `lembretes`, ou a segunda via na
 * cópia) com os deste aparelho, como fundirLembretes do Flutter: cópia
 * mais velha que a mudança local não vence, e cópia sem carimbo perde
 * para qualquer mudança local carimbada. Horário fora de 0..1439 ou
 * ausente (cópia antiga sem O Intérprete) fica o daqui. Devolve se algo
 * mudou, para quem chama rearmar ou cancelar o cadastro deste aparelho.
 */
export function fundirLembretes(
	remotos: Record<string, unknown> | undefined | null
): boolean {
	if (!remotos || typeof remotos !== 'object') return false;
	const locais = lerJson<Record<string, unknown>>('tabernaculo:lembretes', {});
	const alteradoRemoto = Number(remotos.alteradoEm ?? 0) || 0;
	const alteradoLocal = Number(locais.alteradoEm ?? 0) || 0;
	if (alteradoRemoto < alteradoLocal) return false;
	const fundidos: Record<string, unknown> = { ...locais };
	if (typeof remotos.ativo === 'boolean') fundidos.ativo = remotos.ativo;
	for (const campo of ['leitura', 'manha', 'noite', 'promessas', 'interpreteManha', 'interpreteNoite']) {
		const valor = remotos[campo];
		if (typeof valor === 'number' && valor >= 0 && valor <= 1439) fundidos[campo] = valor;
	}
	fundidos.alteradoEm = alteradoRemoto;
	const mudou = JSON.stringify(fundidos) !== JSON.stringify(locais);
	if (mudou) {
		localStorage.setItem('tabernaculo:lembretes', JSON.stringify(fundidos));
		// A seção de lembretes aberta relê o cadastro importado da conta.
		if (typeof window !== 'undefined') {
			window.dispatchEvent(new CustomEvent('tabernaculo:lembretes-importados'));
		}
	}
	return mudou;
}

/** Os lembretes deste aparelho, para o campo próprio da conta. */
export function lembretesLocais(): Record<string, unknown> | null {
	return lerJson<Record<string, unknown> | null>('tabernaculo:lembretes', null);
}

export function copiaPlanosLocal(): CopiaPlanos {
	return lerJson<CopiaPlanos>(chavePlanos, {
		planos: [],
		planos_lidos: {},
		planos_concluidos: {},
		planos_recomecados: {}
	});
}

export function salvarPlanos(copia: CopiaPlanos, avisar = true): void {
	localStorage.setItem(chavePlanos, JSON.stringify(copia));
	if (avisar) avisarMudancaPessoal();
}

export function fundirPlanos(remota: Partial<CopiaPlanos>): void {
	const local = copiaPlanosLocal();
	// Lápides: vale a mais nova de cada plano, de qualquer lado.
	const apagados: Record<string, number> = { ...local.planos_apagados };
	for (const [id, em] of Object.entries(remota.planos_apagados ?? {})) {
		if (typeof em === 'number' && em > (apagados[id] ?? 0)) apagados[id] = em;
	}
	const porId = new Map(local.planos.map((p) => [p.id, p]));
	// Planos remontados aqui (livros ou dias) depois da cópia remota: os
	// dias de lá foram marcados sobre a montagem antiga e não voltam.
	const remontadosAqui = new Set<string>();
	const remontadosLa = new Set<string>();
	for (const plano of remota.planos ?? []) {
		if (!plano?.id || apagados[plano.id]) continue;
		const existente = porId.get(plano.id);
		if (!existente) {
			porId.set(plano.id, plano);
			continue;
		}
		// Mesmo id dos dois lados: o atualizadoEm mais novo decide o
		// conteúdo; compartilhado e criadoPor só andam para frente, e a
		// contagem de participantes daqui veio do documento do plano.
		const remotoMaisNovo = plano.atualizadoEm > existente.atualizadoEm;
		const conteudoMudou =
			plano.titulo !== existente.titulo ||
			plano.dias !== existente.dias ||
			plano.livros.length !== existente.livros.length ||
			plano.livros.some((slug, i) => slug !== existente.livros[i]);
		if (conteudoMudou && plano.dias !== existente.dias) {
			// Dias diferentes: a montagem mudou de um lado.
			if (remotoMaisNovo) remontadosLa.add(plano.id);
			else remontadosAqui.add(plano.id);
		} else if (
			conteudoMudou &&
			(plano.livros.length !== existente.livros.length ||
				plano.livros.some((slug, i) => slug !== existente.livros[i]))
		) {
			if (remotoMaisNovo) remontadosLa.add(plano.id);
			else remontadosAqui.add(plano.id);
		}
		const base = remotoMaisNovo ? plano : existente;
		porId.set(plano.id, {
			...base,
			criadoEm: existente.criadoEm,
			compartilhado: existente.compartilhado || plano.compartilhado,
			criadoPor: existente.criadoPor ?? plano.criadoPor,
			outrosParticipantes: existente.outrosParticipantes,
			participantes: existente.participantes ?? plano.participantes
		});
	}

	// O recomeço ("Fazer de novo") vence a união dos dias: o lado com a
	// marca mais nova fica com os seus dias e a sua data de conclusão, e
	// o que o outro lado marcou antes do recomeço não volta
	// (fundirPlanos do Flutter).
	const recomecados: Record<string, number> = { ...local.planos_recomecados };
	const recomecadosLa = new Set<string>();
	const recomecadosAqui = new Set<string>();
	for (const id of new Set([
		...Object.keys(local.planos_recomecados),
		...Object.keys(remota.planos_recomecados ?? {})
	])) {
		const daqui = local.planos_recomecados[id];
		const deLa = remota.planos_recomecados?.[id];
		if (deLa != null && (daqui == null || deLa > daqui)) {
			recomecadosLa.add(id);
			recomecados[id] = deLa;
		} else if (daqui != null && (deLa == null || daqui > deLa)) {
			recomecadosAqui.add(id);
		}
	}

	const lidos: Record<string, number[]> = { ...local.planos_lidos };
	const concluidos: Record<string, number> = { ...local.planos_concluidos };
	for (const id of recomecadosLa) {
		const dias = remontadosAqui.has(id) ? [] : (remota.planos_lidos?.[id] ?? []);
		if (dias.length) lidos[id] = [...new Set(dias)].sort((a, b) => a - b);
		else delete lidos[id];
		const data = remota.planos_concluidos?.[id];
		if (data == null) delete concluidos[id];
		else concluidos[id] = data;
	}
	for (const [id, dias] of Object.entries(remota.planos_lidos ?? {})) {
		if (apagados[id] || remontadosAqui.has(id) || recomecadosLa.has(id) || recomecadosAqui.has(id)) {
			continue;
		}
		if (remontadosLa.has(id)) {
			// A montagem nova veio de lá: os dias daqui eram da antiga.
			lidos[id] = [...new Set(dias)].sort((a, b) => a - b);
			continue;
		}
		lidos[id] = [...new Set([...(lidos[id] ?? []), ...dias])].sort((a, b) => a - b);
	}
	for (const id of remontadosLa) {
		if (!(id in (remota.planos_lidos ?? {}))) delete lidos[id];
	}
	// Data de conclusão: a mais antiga dos dois lados, fora os planos em
	// que um recomeço decidiu acima.
	for (const [id, data] of Object.entries(remota.planos_concluidos ?? {})) {
		if (apagados[id] || recomecadosLa.has(id) || recomecadosAqui.has(id)) continue;
		if (concluidos[id] == null || data < concluidos[id]) concluidos[id] = data;
	}
	for (const id of Object.keys(apagados)) {
		delete lidos[id];
		delete concluidos[id];
	}
	salvarPlanos({
		planos: [...porId.values()]
			.filter((p) => !apagados[p.id])
			.sort((a, b) => b.criadoEm - a.criadoEm),
		planos_lidos: lidos,
		planos_concluidos: concluidos,
		planos_recomecados: recomecados,
		planos_apagados: apagados
	}, false);
}


export function destaques(): Destaque[] {
	return lerJson<Destaque[]>(chaveDestaques, []).filter(
		(d) => d && typeof d.slug === 'string' && Number.isInteger(d.capitulo) && Number.isInteger(d.paragrafo)
	);
}
export function salvarDestaques(lista: Destaque[], avisar = true): void {
	localStorage.setItem(chaveDestaques, JSON.stringify(lista));
	if (avisar) avisarMudancaPessoal();
}
export function destaqueDe(slug: string, capitulo: number, paragrafo: number): Destaque | undefined {
	return destaques().find((d) => d.slug === slug && d.capitulo === capitulo && d.paragrafo === paragrafo);
}
export function alternarDestaque(slug: string, capitulo: number, paragrafo: number): boolean {
	const lista = destaques();
	const indice = lista.findIndex((d) => d.slug === slug && d.capitulo === capitulo && d.paragrafo === paragrafo);
	if (indice >= 0) {
		if (lista[indice].nota.trim()) return true;
		lista.splice(indice, 1);
		salvarDestaques(lista);
		return false;
	}
	lista.push({ slug, capitulo, paragrafo, nota: '', em: Date.now() });
	salvarDestaques(lista);
	return true;
}
export function definirNotaDestaque(slug: string, capitulo: number, paragrafo: number, nota: string): void {
	const lista = destaques();
	const indice = lista.findIndex((d) => d.slug === slug && d.capitulo === capitulo && d.paragrafo === paragrafo);
	if (indice < 0 && !nota.trim()) return;
	const item = { slug, capitulo, paragrafo, nota: nota.trim(), em: Date.now() };
	if (indice >= 0) lista[indice] = item;
	else lista.push(item);
	salvarDestaques(lista);
}
export function fundirDestaques(remotos: Destaque[]): Destaque[] {
	const porChave = new Map<string, Destaque>();
	for (const d of [...destaques(), ...remotos]) {
		if (!d || typeof d.slug !== 'string') continue;
		const chave = `${d.slug}/${d.capitulo}/${d.paragrafo}`;
		const atual = porChave.get(chave);
		if (!atual || (d.em ?? 0) >= (atual.em ?? 0)) porChave.set(chave, { ...d, nota: d.nota ?? '', em: d.em ?? 0 });
	}
	const lista = [...porChave.values()].sort((a, b) => a.slug.localeCompare(b.slug) || a.capitulo - b.capitulo || a.paragrafo - b.paragrafo);
	salvarDestaques(lista, false);
	return lista;
}

// --- Conversas fora do menu (UsoDasConversas.foraDoMenu do Flutter) --- //
const chaveUsoConversas = 'tabernaculo:uso-das-conversas';

export function conversasForaDoMenu(): boolean {
	return lerJson<{ foraDoMenu?: boolean }>(chaveUsoConversas, {}).foraDoMenu === true;
}

export type UsoDasConversas = {
	usadas: string[];
	foraDoMenu: boolean;
	foraDoMenuEm: number;
};

/**
 * Funde o uso das conversas da conta com o deste aparelho
 * (UsoDasConversas.fundir do Flutter): as mensagens grátis usadas se
 * somam e nunca voltam; foraDoMenu é a escolha mais nova que vence,
 * pelo carimbo foraDoMenuEm. Grava o resultado aqui, avisa quem mostra
 * o menu se a escolha mudou (sem o aviso, a aba só sumia ao recarregar)
 * e devolve o fundido, pronto para subir.
 */
export function fundirUsoDasConversas(
	remoto: Partial<UsoDasConversas> | undefined | null
): UsoDasConversas {
	const usoLocal = lerJson<Record<string, unknown>>(chaveUsoConversas, {});
	const usadasLocais = lerJson<string[]>('tabernaculo:conversas-usadas', []);
	const usadas = [
		...new Set([
			...(Array.isArray(remoto?.usadas) ? remoto.usadas.filter((u) => typeof u === 'string') : []),
			...usadasLocais.filter((u) => typeof u === 'string')
		])
	].sort();
	const emLocal = Number(usoLocal.foraDoMenuEm ?? 0) || 0;
	const emRemoto = Number(remoto?.foraDoMenuEm ?? 0) || 0;
	const foraDoMenu =
		emRemoto > emLocal ? remoto?.foraDoMenu === true : usoLocal.foraDoMenu === true;
	const foraDoMenuEm = Math.max(emLocal, emRemoto);
	const mudou =
		foraDoMenu !== (usoLocal.foraDoMenu === true) || foraDoMenuEm !== emLocal;
	localStorage.setItem('tabernaculo:conversas-usadas', JSON.stringify(usadas));
	localStorage.setItem(
		chaveUsoConversas,
		JSON.stringify({ ...usoLocal, foraDoMenu, foraDoMenuEm })
	);
	if (mudou && typeof window !== 'undefined') {
		window.dispatchEvent(new CustomEvent('tabernaculo:uso-das-conversas'));
	}
	return { usadas, foraDoMenu, foraDoMenuEm };
}

export function definirConversasForaDoMenu(fora: boolean): void {
	const uso = lerJson<Record<string, unknown>>(chaveUsoConversas, {});
	uso.foraDoMenu = fora;
	uso.foraDoMenuEm = Date.now();
	try {
		localStorage.setItem(chaveUsoConversas, JSON.stringify(uso));
	} catch {}
	if (typeof window !== 'undefined') {
		window.dispatchEvent(new CustomEvent('tabernaculo:uso-das-conversas'));
	}
	avisarMudancaPessoal();
}

// --- Notas: editar, remover e cópia de segurança --- //

export function definirNotaMarcacao(
	livro: string,
	capitulo: number,
	versiculo: number,
	nota: string
): void {
	const lista = marcacoes();
	const indice = lista.findIndex(
		(m) => m.livro === livro && m.capitulo === capitulo && m.versiculo === versiculo
	);
	if (indice < 0 && !nota.trim()) return;
	const item: Marcacao = { livro, capitulo, versiculo, nota: nota.trim(), em: Date.now() };
	if (indice >= 0) lista[indice] = item;
	else lista.push(item);
	salvarMarcacoes(lista);
}

export function removerMarcacao(marcacao: Marcacao): void {
	salvarMarcacoes(
		marcacoes().filter(
			(m) =>
				!(
					m.livro === marcacao.livro &&
					m.capitulo === marcacao.capitulo &&
					m.versiculo === marcacao.versiculo
				)
		)
	);
}

export function removerDestaque(destaque: Destaque): void {
	salvarDestaques(
		destaques().filter(
			(d) =>
				!(
					d.slug === destaque.slug &&
					d.capitulo === destaque.capitulo &&
					d.paragrafo === destaque.paragrafo
				)
		)
	);
}

/** A cópia de segurança (Estado.exportar do Flutter), JSON legível. */
export function exportarCopia(): string {
	return JSON.stringify(copiaLocal(), null, 2);
}

/**
 * Funde uma cópia colada com o que já existe (Estado.importar): nunca
 * apaga nota que só existe aqui; em conflito vence quem tem nota, e
 * entre duas notas a de carimbo maior. Devolve quantas marcações e
 * dias entraram; lança se o texto não for uma cópia.
 */
export function importarCopia(texto: string): { marcacoes: number; dias: number } {
	let cru: unknown;
	try {
		cru = JSON.parse(texto);
	} catch {
		throw new Error('O texto não é um JSON válido.');
	}
	if (!cru || typeof cru !== 'object' || Array.isArray(cru)) {
		throw new Error('A cópia deveria começar com um objeto JSON.');
	}
	const copia = cru as Partial<Copia>;
	if (copia.versao !== 1) {
		throw new Error(`Cópia na versão ${copia.versao}; este app lê a versão 1.`);
	}
	const antesMarcacoes = marcacoes().length;
	const antesDias = diasLidos().length;
	const notasAntes = new Map(
		marcacoes().map((m) => [`${m.livro}/${m.capitulo}/${m.versiculo}`, m.nota])
	);
	fundirCopia(copia);
	const novas = marcacoes().filter((m) => {
		const chave = `${m.livro}/${m.capitulo}/${m.versiculo}`;
		return !notasAntes.has(chave) || notasAntes.get(chave) !== m.nota;
	}).length;
	avisarMudancaPessoal();
	return {
		marcacoes: Math.max(novas, marcacoes().length - antesMarcacoes),
		dias: diasLidos().length - antesDias
	};
}
