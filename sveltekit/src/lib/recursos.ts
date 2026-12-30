import { observarRecursos } from '#lib/conta.ts';

export type Recursos = Record<string, boolean>;

const padroes: Recursos = {
	conversasAtivas: true,
	planoPersonalizadoAtivo: true,
	cronogramaAtivo: true,
	manhaAtivo: true,
	noiteAtivo: true,
	promessasAtivo: true,
	ouvirTextosAtivo: true,
	bibliotecaAtiva: true,
	comentarioNoCapituloAtivo: true,
	loginAppleAtivo: false,
	interpreteAtivo: true,
	bibliotecaDivididaAtivo: true,
	recursosExtrasAtivo: false
};

let atuais: Recursos = { ...padroes };
let ouvindo = false;
const ouvintes = new Set<(recursos: Recursos) => void>();

// Se o documento config/recursos já chegou (ConfigAdmin.carregado e
// .falhou do Flutter): antes disso, tela que depende de interruptor não
// promete nada; se a leitura falhar, ela diz que não deu para conferir.
export type EstadoDosRecursos = 'carregando' | 'carregado' | 'falhou';
let estado: EstadoDosRecursos = 'carregando';
const ouvintesDoEstado = new Set<(estado: EstadoDosRecursos) => void>();

function definirEstado(novo: EstadoDosRecursos) {
	if (estado === novo) return;
	estado = novo;
	for (const ouvir of ouvintesDoEstado) ouvir(estado);
}

function garantirEscuta() {
	if (ouvindo || typeof window === 'undefined') return;
	ouvindo = true;
	observarRecursos(
		(cru) => {
			definirEstado('carregado');
			const proximos = { ...padroes };
			for (const chave of Object.keys(padroes)) {
				if (typeof cru[chave] === 'boolean') proximos[chave] = cru[chave] as boolean;
			}
			atuais = proximos;
			for (const ouvir of ouvintes) ouvir(atuais);
		},
		() => definirEstado('falhou')
	).catch(() => {
		ouvindo = false;
		definirEstado('falhou');
	});
}

export function recursosAtuais(): Recursos {
	garantirEscuta();
	return atuais;
}

export function recursoAtivo(chave: string): boolean {
	return recursosAtuais()[chave] ?? true;
}

export function observarRecursosDoApp(aoMudar: (recursos: Recursos) => void): () => void {
	garantirEscuta();
	ouvintes.add(aoMudar);
	aoMudar(atuais);
	return () => ouvintes.delete(aoMudar);
}

export function observarEstadoDosRecursos(
	aoMudar: (estado: EstadoDosRecursos) => void
): () => void {
	garantirEscuta();
	ouvintesDoEstado.add(aoMudar);
	aoMudar(estado);
	return () => ouvintesDoEstado.delete(aoMudar);
}
