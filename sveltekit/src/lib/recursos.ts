import { observarRecursos, observarUsuario } from '#lib/conta.ts';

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
// Como no Flutter (Recursos.recursosExtras): o dono sempre tem os
// recursos extras, mesmo com o interruptor global desligado; o
// interruptor libera para todos quando os sermões forem traduzidos.
let ehAdmin = false;
function publicar() {
	const publicados = ehAdmin
		? { ...atuais, recursosExtrasAtivo: true, bibliotecaDivididaAtivo: true }
		: atuais;
	for (const ouvir of ouvintes) ouvir(publicados);
	return publicados;
}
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
	void observarUsuario((usuario) => {
		const admin = usuario?.email?.trim().toLowerCase() === 'felipe.anegrini@gmail.com';
		if (admin !== ehAdmin) {
			ehAdmin = admin;
			publicar();
		}
	});
	observarRecursos(
		(cru) => {
			definirEstado('carregado');
			const proximos = { ...padroes };
			for (const chave of Object.keys(padroes)) {
				if (typeof cru[chave] === 'boolean') proximos[chave] = cru[chave] as boolean;
			}
			atuais = proximos;
			publicar();
		},
		() => definirEstado('falhou')
	).catch(() => {
		ouvindo = false;
		definirEstado('falhou');
	});
}

export function recursosAtuais(): Recursos {
	garantirEscuta();
	return ehAdmin
		? { ...atuais, recursosExtrasAtivo: true, bibliotecaDivididaAtivo: true }
		: atuais;
}

export function recursoAtivo(chave: string): boolean {
	return recursosAtuais()[chave] ?? true;
}

export function observarRecursosDoApp(aoMudar: (recursos: Recursos) => void): () => void {
	garantirEscuta();
	ouvintes.add(aoMudar);
	aoMudar(recursosAtuais());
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

/** Só a conta do Felipe, para o que nem os recursos extras liberam. */
export function ehDono(): boolean {
	garantirEscuta();
	return ehAdmin;
}
