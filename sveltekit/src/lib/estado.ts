// Estado pessoal local, no mesmo formato que o app Flutter sincroniza no
// documento usuarios/{uid}: campo copia com marcacoes, dias_lidos e
// plano_anual, campo planos com planos e planos_lidos. Assim a conta é a
// mesma nas duas versões e nada se perde na troca.
import type { ChavePlanoAnual } from '#lib/dados.ts';

export type Marcacao = {
	livro: string;
	capitulo: number;
	versiculo: number;
	nota: string;
	em?: number;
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
	return lido;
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
	localStorage.setItem(
		chaveUltima,
		JSON.stringify({ livro, capitulo, em: Date.now() })
	);
	avisarMudancaPessoal();
}

export function copiaLocal(): Copia {
	const ultima = lerJson<Copia['ultima_leitura'] | null>(chaveUltima, null);
	const planoAnual = escolhasPlanoAnual();
	return {
		versao: 1,
		marcacoes: marcacoes(),
		dias_lidos: diasLidos(),
		...(Object.keys(planoAnual).length ? { plano_anual: planoAnual } : {}),
		...(ultima ? { ultima_leitura: ultima } : {})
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
	const apagados = { ...local.planos_apagados, ...remota.planos_apagados };
	const porId = new Map(local.planos.map((p) => [p.id, p]));
	for (const plano of remota.planos ?? []) {
		if (apagados[plano.id]) continue;
		const existente = porId.get(plano.id);
		if (!existente || plano.atualizadoEm > existente.atualizadoEm) {
			porId.set(plano.id, plano);
		}
	}
	const lidos: Record<string, number[]> = { ...local.planos_lidos };
	for (const [id, dias] of Object.entries(remota.planos_lidos ?? {})) {
		lidos[id] = [...new Set([...(lidos[id] ?? []), ...dias])].sort((a, b) => a - b);
	}
	salvarPlanos({
		planos: [...porId.values()]
			.filter((p) => !apagados[p.id])
			.sort((a, b) => b.criadoEm - a.criadoEm),
		planos_lidos: lidos,
		planos_concluidos: { ...remota.planos_concluidos, ...local.planos_concluidos },
		planos_recomecados: { ...local.planos_recomecados, ...remota.planos_recomecados },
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
