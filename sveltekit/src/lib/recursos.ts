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

function garantirEscuta() {
	if (ouvindo || typeof window === 'undefined') return;
	ouvindo = true;
	observarRecursos(
		(cru) => {
			const proximos = { ...padroes };
			for (const chave of Object.keys(padroes)) {
				if (typeof cru[chave] === 'boolean') proximos[chave] = cru[chave] as boolean;
			}
			atuais = proximos;
			for (const ouvir of ouvintes) ouvir(atuais);
		},
		() => {}
	).catch(() => {
		ouvindo = false;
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
