// Preferências da folha de ajustes (folha_de_ajustes.dart +
// dados/estado.dart do Flutter), gravadas neste aparelho. Cada escolha
// também pousa no <html> (data-* e --escala-leitura) para a leitura
// atrás da folha mudar junto, como no Flutter, e avisa por evento quem
// preferir ouvir em vez de ler o atributo.

export const escalasDeLeitura = [0.7, 0.85, 1.0, 1.3, 2.0] as const;
export const rotulosDeEscala = ['Mínimo', 'Pequeno', 'Padrão', 'Grande', 'Máximo'] as const;

export type Preferencias = {
	escalaDeLeitura: number;
	letraVermelha: boolean;
	comentarioNoTexto: boolean;
	reproducaoContinua: boolean;
	setasDoRodape: boolean;
};

const chaves = {
	escalaDeLeitura: 'tabernaculo:escala-de-leitura',
	letraVermelha: 'tabernaculo:letra-vermelha',
	comentarioNoTexto: 'tabernaculo:comentario-no-texto',
	reproducaoContinua: 'tabernaculo:reproducao-continua',
	setasDoRodape: 'tabernaculo:setas-do-rodape'
} as const;

function lerBool(chave: string, padrao: boolean): boolean {
	try {
		const cru = localStorage.getItem(chave);
		return cru === null ? padrao : cru === '1';
	} catch {
		return padrao;
	}
}

// Passo de escala mais próximo (passoDeEscalaMaisProximo do Flutter):
// acima do padrão sobe, para o texto nunca encolher numa atualização.
function passoMaisProximo(escala: number): number {
	if (!Number.isFinite(escala) || escala < escalasDeLeitura[0] || escala > escalasDeLeitura[4]) {
		return 1.0;
	}
	if (escala > 1.0) return escalasDeLeitura.find((passo) => (passo - escala) * 1000 >= -0.5) ?? 2.0;
	let melhor: number = escalasDeLeitura[0];
	for (const passo of escalasDeLeitura) {
		const distancia = Math.round(Math.abs(escala - passo) * 1000);
		const distanciaMelhor = Math.round(Math.abs(escala - melhor) * 1000);
		if (distancia <= distanciaMelhor) melhor = passo;
	}
	return melhor;
}

export function lerPreferencias(): Preferencias {
	// Padrões do Estado do Flutter: letra vermelha ligada, comentário
	// junto do texto e reprodução contínua desligados, setas ligadas no
	// computador e desligadas no aparelho de toque (deslizar vira a
	// página, como no app).
	const toque =
		typeof window !== 'undefined' && window.matchMedia('(pointer: coarse)').matches;
	let escala = 1.0;
	try {
		escala = passoMaisProximo(Number(localStorage.getItem(chaves.escalaDeLeitura) ?? 1.0));
	} catch {
		escala = 1.0;
	}
	return {
		escalaDeLeitura: escala,
		letraVermelha: lerBool(chaves.letraVermelha, true),
		comentarioNoTexto: lerBool(chaves.comentarioNoTexto, false),
		reproducaoContinua: lerBool(chaves.reproducaoContinua, false),
		setasDoRodape: lerBool(chaves.setasDoRodape, !toque)
	};
}

export function aplicarPreferencias(prefs: Preferencias): void {
	if (typeof document === 'undefined') return;
	const raiz = document.documentElement;
	raiz.style.setProperty('--escala-leitura', String(prefs.escalaDeLeitura));
	raiz.dataset.letraVermelha = String(prefs.letraVermelha);
	raiz.dataset.comentarioNoTexto = String(prefs.comentarioNoTexto);
	raiz.dataset.reproducaoContinua = String(prefs.reproducaoContinua);
	raiz.dataset.setasDoRodape = String(prefs.setasDoRodape);
	window.dispatchEvent(new CustomEvent<Preferencias>('tabernaculo:preferencias', { detail: prefs }));
}

export function gravarPreferencias(prefs: Preferencias): void {
	try {
		localStorage.setItem(chaves.escalaDeLeitura, String(prefs.escalaDeLeitura));
		localStorage.setItem(chaves.letraVermelha, prefs.letraVermelha ? '1' : '0');
		localStorage.setItem(chaves.comentarioNoTexto, prefs.comentarioNoTexto ? '1' : '0');
		localStorage.setItem(chaves.reproducaoContinua, prefs.reproducaoContinua ? '1' : '0');
		localStorage.setItem(chaves.setasDoRodape, prefs.setasDoRodape ? '1' : '0');
	} catch {
		// Sem armazenamento a escolha vale nesta sessão, pelo atributo.
	}
	aplicarPreferencias(prefs);
}
