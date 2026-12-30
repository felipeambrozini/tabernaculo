// Conta e sincronização com o mesmo Firebase do app Flutter. As chaves
// públicas vêm do ambiente do deploy (VITE_FIREBASE_*), nunca do Git. Sem
// chaves, o app continua inteiro sem conta, como hoje para quem só lê.
import { fundirConversas } from './conversas.ts';
import {
	copiaLocal,
	copiaPlanosLocal,
	fundirCopia,
	fundirPlanos,
	type Copia,
	type CopiaPlanos, fundirDestaques, planoAnualDoAno, type Destaque } from '#lib/estado.ts';

export type Usuario = {
	uid: string;
	nome: string | null;
	email: string | null;
	foto: string | null;
};

const config = {
	apiKey: import.meta.env.VITE_FIREBASE_API_KEY,
	authDomain: import.meta.env.VITE_FIREBASE_AUTH_DOMAIN,
	projectId: import.meta.env.VITE_FIREBASE_PROJECT_ID,
	storageBucket: import.meta.env.VITE_FIREBASE_STORAGE_BUCKET,
	messagingSenderId: import.meta.env.VITE_FIREBASE_MESSAGING_SENDER_ID,
	appId: import.meta.env.VITE_FIREBASE_APP_ID
};

export const contaConfigurada = Boolean(config.apiKey && config.projectId && config.appId);

const chaveConsentimento = 'tabernaculo:consentimento-nuvem';
const chaveDonoDosDados = 'tabernaculo:dono-dos-dados';

export function consentimentoDaNuvem(): boolean {
	return typeof localStorage !== 'undefined' && localStorage.getItem(chaveConsentimento) === '1';
}

export function registrarConsentimentoDaNuvem(): void {
	localStorage.setItem(chaveConsentimento, '1');
}

type Modulos = {
	auth: import('firebase/auth').Auth;
	db: import('firebase/firestore').Firestore;
	appCheck: import('firebase/app-check').AppCheck | null;
};

let modulos: Promise<Modulos> | null = null;

async function carregar(): Promise<Modulos> {
	modulos ??= (async () => {
		const [{ initializeApp }, { getAuth }, { getFirestore }] = await Promise.all([
			import('firebase/app'),
			import('firebase/auth'),
			import('firebase/firestore')
		]);
		const app = initializeApp(config);
		// App Check com a mesma chave reCAPTCHA v3 do app Flutter: o proxy das
		// Conversas exige o token, e o Firestore também o confere quando o
		// enforcement está ligado. Sem a chave no ambiente, segue sem ele e o
		// proxy recusa a conversa, sem derrubar o resto da v2.
		let appCheck: Modulos['appCheck'] = null;
		const chaveRecaptcha = import.meta.env.VITE_RECAPTCHA_V3_SITE_KEY as
			| string
			| undefined;
		if (chaveRecaptcha) {
			const { initializeAppCheck, ReCaptchaV3Provider } = await import(
				'firebase/app-check'
			);
			appCheck = initializeAppCheck(app, {
				provider: new ReCaptchaV3Provider(chaveRecaptcha),
				isTokenAutoRefreshEnabled: true
			});
		}
		return { auth: getAuth(app), db: getFirestore(app), appCheck };
	})();
	return modulos;
}

export async function observarUsuario(
	aoMudar: (usuario: Usuario | null) => void
): Promise<() => void> {
	if (!contaConfigurada) {
		aoMudar(null);
		return () => {};
	}
	const { auth } = await carregar();
	const { onAuthStateChanged } = await import('firebase/auth');
	return onAuthStateChanged(auth, (usuario) => {
		const atual = usuario
			? {
					uid: usuario.uid,
					nome: usuario.displayName,
					email: usuario.email,
					foto: usuario.photoURL
				}
			: null;
		aoMudar(atual);
		if (atual && consentimentoDaNuvem()) {
			void sincronizar(atual.uid, true).catch(() => {});
		}
	});
}

// Login só com Google: Apple na web exige conta de desenvolvedor paga.
export async function entrar(): Promise<void> {
	const { auth } = await carregar();
	const { GoogleAuthProvider, signInWithPopup } = await import('firebase/auth');
	await signInWithPopup(auth, new GoogleAuthProvider());
}

function limparDadosPessoaisDoAparelho(): void {
	for (let i = localStorage.length - 1; i >= 0; i--) {
		const chave = localStorage.key(i) ?? '';
		if (
			chave.startsWith('plano:') ||
			(chave.startsWith('tabernaculo:') &&
				chave !== chaveConsentimento &&
				![
					'tabernaculo:escala-de-leitura',
					'tabernaculo:letra-vermelha',
					'tabernaculo:comentario-no-texto',
					'tabernaculo:reproducao-continua',
					'tabernaculo:setas-do-rodape',
					'tabernaculo:velocidade-voz',
					'tabernaculo:lembretes',
					'tabernaculo:lembrete-token'
				].includes(chave))
		) {
			localStorage.removeItem(chave);
		}
	}
	localStorage.removeItem(chaveDonoDosDados);
}

export async function sair(): Promise<void> {
	const { auth } = await carregar();
	const { signOut } = await import('firebase/auth');
	// Como no Flutter: com consentimento, só sai depois de garantir que a
	// conta recebeu o aparelho; se a sincronia falhar, a sessão continua.
	if (auth.currentUser && consentimentoDaNuvem()) {
		await sincronizar(auth.currentUser.uid, true);
	}
	await signOut(auth);
	limparDadosPessoaisDoAparelho();
}

let relogioDaSincronia: ReturnType<typeof setTimeout> | undefined;
let sincroniaEmAndamento: Promise<void> | null = null;
let sincroniaPendente: { uid: string; consentiu: boolean } | null = null;

export function agendarSincronizacao(): void {
	if (!contaConfigurada || !consentimentoDaNuvem()) return;
	clearTimeout(relogioDaSincronia);
	relogioDaSincronia = setTimeout(() => {
		void (async () => {
			const { auth } = await carregar();
			if (auth.currentUser) await sincronizar(auth.currentUser.uid, true);
		})().catch(() => {});
	}, 1200);
}

// Puxa o documento da conta, funde com o aparelho e empurra o resultado,
// campo a campo com mergeFields, como o app Flutter: copia e planos são
// substituídos por inteiro e os demais domínios do documento ficam.
export async function sincronizar(uid: string, consentiu: boolean): Promise<void> {
	if (sincroniaEmAndamento) {
		sincroniaPendente = { uid, consentiu };
		return sincroniaEmAndamento.then(async () => {
			const pendente = sincroniaPendente;
			sincroniaPendente = null;
			if (pendente) await sincronizar(pendente.uid, pendente.consentiu);
		});
	}
	sincroniaEmAndamento = sincronizarAgora(uid, consentiu).finally(() => {
		sincroniaEmAndamento = null;
	});
	return sincroniaEmAndamento;
}

async function sincronizarAgora(uid: string, consentiu: boolean): Promise<void> {
	if (consentiu) registrarConsentimentoDaNuvem();
	const dono = localStorage.getItem(chaveDonoDosDados);
	if (dono && dono !== uid) limparDadosPessoaisDoAparelho();
	localStorage.setItem(chaveDonoDosDados, uid);
	const { db } = await carregar();
	const { doc, getDoc, setDoc, serverTimestamp } = await import('firebase/firestore');
	const referencia = doc(db, 'usuarios', uid);
	const documento = await getDoc(referencia);
	const dados = documento.data() ?? {};
	if (dados.copia) fundirCopia(dados.copia as Partial<Copia>);
	if (dados.planos) fundirPlanos(dados.planos as Partial<CopiaPlanos>);
	// Leitura de livros no formato do Flutter:
	// { versao, livros: { slug: { concluidas, posicao, lidos } }, destaques }.
	// A v2 antiga gravava só { slug: capitulo }; essa forma é convertida sem
	// apagar posição, capítulos lidos, voltas ou destaques vindos da v1.
	type LivroRemoto = {
		concluidas?: number;
		posicao?: { capitulo: number; fracao: number; em: number };
		lidos?: number[];
		[chave: string]: unknown;
	};
	const brutoLivros = (dados.livros ?? {}) as Record<string, unknown>;
	const livrosRemotos = (
		brutoLivros.livros && typeof brutoLivros.livros === 'object'
			? brutoLivros.livros
			: {}
	) as Record<string, LivroRemoto>;
	const livros: Record<string, LivroRemoto> = { ...livrosRemotos };
	for (const [slug, valor] of Object.entries(brutoLivros)) {
		if (typeof valor === 'number' && valor > 0 && !livros[slug]) {
			livros[slug] = {
				concluidas: 0,
				posicao: { capitulo: valor, fracao: 0, em: 0 },
				lidos: []
			};
		}
	}
	for (const [slug, remoto] of Object.entries(livros)) {
		const capituloRemoto = remoto.posicao?.capitulo ?? 0;
		const local = Number(localStorage.getItem(`tabernaculo:livro:${slug}`) ?? 0);
		if (capituloRemoto > local) {
			localStorage.setItem(`tabernaculo:livro:${slug}`, String(capituloRemoto));
		}
	}
	for (let i = 0; i < localStorage.length; i++) {
		const chave = localStorage.key(i) ?? '';
		if (!chave.startsWith('tabernaculo:livro:')) continue;
		const slug = chave.slice('tabernaculo:livro:'.length);
		const capitulo = Number(localStorage.getItem(chave) ?? 0);
		if (!slug || !(capitulo > 0)) continue;
		const atual = livros[slug] ?? { concluidas: 0, lidos: [] };
		const posicaoAtual = atual.posicao;
		livros[slug] = {
			...atual,
			concluidas: atual.concluidas ?? 0,
			posicao:
				posicaoAtual && posicaoAtual.capitulo >= capitulo
					? posicaoAtual
					: { capitulo, fracao: 0, em: Date.now() },
			lidos: [...new Set(atual.lidos ?? [])].sort((a, b) => a - b)
		};
	}
	const campoLivros = {
		...Object.fromEntries(
			Object.entries(brutoLivros).filter(([, valor]) => typeof valor !== 'number')
		),
		versao: typeof brutoLivros.versao === 'number' ? brutoLivros.versao : 1,
		livros,
		destaques: fundirDestaques(Array.isArray(brutoLivros.destaques) ? brutoLivros.destaques as Destaque[] : [])
	};
	// Uso das Conversas: usadas se somam e nunca voltam.
	const usoRemoto = (dados.usoDasConversas ?? {}) as { usadas?: string[]; foraDoMenu?: boolean; foraDoMenuEm?: number };
	const usadas = [...new Set([...(usoRemoto.usadas ?? []), ...JSON.parse(localStorage.getItem('tabernaculo:conversas-usadas') ?? '[]')])].sort();
	localStorage.setItem('tabernaculo:conversas-usadas', JSON.stringify(usadas));

	const campos: Record<string, unknown> = {
		copia: { ...((dados.copia ?? {}) as Record<string, unknown>), ...copiaLocal() },
		planos: { ...((dados.planos ?? {}) as Record<string, unknown>), ...copiaPlanosLocal() },
		livros: campoLivros,
		conversas: fundirConversas(typeof dados.conversas === 'string' ? dados.conversas : ''),
		usoDasConversas: { ...usoRemoto, usadas, foraDoMenu: usoRemoto.foraDoMenu ?? false, foraDoMenuEm: usoRemoto.foraDoMenuEm ?? 0 },
		atualizadoEm: serverTimestamp()
	};
	const mergeFields = ['copia', 'planos', 'livros', 'conversas', 'usoDasConversas', 'atualizadoEm'];
	if (consentiu && !dados.consentimento) {
		campos.consentimento = {
			em: serverTimestamp(),
			versao: '2026-12-27',
			finalidade:
				'sincronizar favoritos, anotações, progresso e conversas entre os aparelhos da conta'
		};
		mergeFields.push('consentimento');
	}
	await setDoc(referencia, campos, { mergeFields });
	// Quem está com a tela aberta (Conversas, por exemplo) recarrega o que
	// veio da conta. Evento próprio, não o de mudança pessoal: aquele
	// agenda outra sincronia e viraria um ciclo.
	if (typeof window !== 'undefined') {
		window.dispatchEvent(new CustomEvent('tabernaculo:sincronia-terminou'));
	}
}

// Denúncia de resposta das Conversas, no mesmo formato da coleção
// denuncias do app Flutter. Exige conta, como lá.
export async function denunciar(dados: {
	persona: string;
	pergunta: string;
	resposta: string;
	motivo: string;
}): Promise<void> {
	const { auth, db } = await carregar();
	if (!auth.currentUser) throw new Error('sem conta');
	const { addDoc, collection, serverTimestamp } = await import('firebase/firestore');
	await addDoc(collection(db, 'denuncias'), {
		uid: auth.currentUser.uid,
		criadoEm: serverTimestamp(),
		motivo: dados.motivo,
		detalhe: '',
		persona: dados.persona.slice(0, 40),
		conversaId: '',
		mensagemId: '',
		pergunta: dados.pergunta.slice(0, 20000),
		resposta: dados.resposta.slice(0, 30000),
		versao: 'sveltekit',
		plataforma: 'web'
	});
}

// Lembretes push: cadastro na coleção lembretes com os seis horários, no
// mesmo formato que a Function atual consulta. O id do documento é o FID
// deste navegador, como no Flutter (lib/dados/lembretes.dart): o
// register() cadastra e o FID chega pelo onRegistered. O token
// depreciado não entra: misturar os dois desfaz o registro e o push para
// sem o interruptor mostrar nada errado.

/** Pede a permissão de notificação; devolve se foi concedida. */
export async function pedirPermissaoDeLembretes(): Promise<boolean> {
	if (!('Notification' in window)) return false;
	return (await Notification.requestPermission()) === 'granted';
}

export async function ativarLembretes(horarios: {
	manha: number;
	promessas: number;
	leitura: number;
	noite: number;
	interpreteManha: number;
	interpreteNoite: number;
}): Promise<void> {
	const vapid = import.meta.env.VITE_FIREBASE_VAPID_KEY as string | undefined;
	if (!vapid) throw new Error('sem chave VAPID');
	if (!(await pedirPermissaoDeLembretes())) throw new Error('permissão negada');
	const { db } = await carregar();
	const [{ getMessaging, onRegistered, register }, firestore] = await Promise.all([
		import('firebase/messaging'),
		import('firebase/firestore')
	]);
	const { initializeApp, getApp } = await import('firebase/app');
	let app;
	try {
		app = getApp();
	} catch {
		app = initializeApp(config);
	}
	// Sem service worker ativo o ready nunca resolve e o cadastro trava
	// calado; o teto transforma a espera em erro visível.
	const registro = await Promise.race([
		navigator.serviceWorker.ready,
		new Promise<never>((_, rejeitar) =>
			setTimeout(() => rejeitar(new Error('service worker não ativou')), 15000)
		)
	]);
	const mensageria = getMessaging(app);
	const fid = await new Promise<string>((resolver, rejeitar) => {
		const teto = setTimeout(() => {
			cancelar();
			rejeitar(new Error('sem FID'));
		}, 15000);
		// O ouvinte entra antes do register(): sem ele o cadastro é
		// recusado, e é por ele que o FID chega.
		const cancelar = onRegistered(mensageria, (id) => {
			clearTimeout(teto);
			cancelar();
			resolver(id);
		});
		register(mensageria, { vapidKey: vapid, serviceWorkerRegistration: registro }).catch(
			(erro) => {
				clearTimeout(teto);
				cancelar();
				rejeitar(erro);
			}
		);
	});
	// O fid guardado é o que permite desligar depois apagando o cadastro,
	// mesmo se a permissão tiver sido revogada no aparelho
	// (Lembretes.cancelar do Flutter apaga o documento do fid).
	localStorage.setItem('tabernaculo:lembrete-token', fid);
	const cadastro = {
		fid,
		minutosManha: horarios.manha,
		minutosPromessas: horarios.promessas,
		minutosLeitura: horarios.leitura,
		minutosNoite: horarios.noite,
		minutosInterpreteManha: horarios.interpreteManha,
		minutosInterpreteNoite: horarios.interpreteNoite,
		planoAnual: planoAnualDoAno(new Date().getFullYear()),
		fuso: Intl.DateTimeFormat().resolvedOptions().timeZone
	};
	const documento = firestore.doc(db, 'lembretes', fid);
	const gravado = (await firestore.getDoc(documento)).data();
	const mesmoCadastro =
		gravado &&
		Object.entries(cadastro).every(([campo, valor]) => gravado[campo] === valor);
	if (mesmoCadastro && gravado.proximoEnvio != null) return;
	if (mesmoCadastro) {
		// Cadastro certo, mas sem proximoEnvio a consulta da Function
		// nunca o enxerga: recriar dispara o gatilho que marca o campo
		// (DecisaoDoCadastro.recriar do Flutter).
		await firestore.deleteDoc(documento);
		await firestore.setDoc(documento, cadastro);
		return;
	}
	// Mescla em vez de substituir: o set completo apagava o proximoEnvio
	// da Function a cada troca de horário. Os ultimoEnvio* saem na
	// mescla, para a troca valer reenvio no mesmo dia.
	await firestore.setDoc(
		documento,
		{
			...cadastro,
			ultimoEnvioManha: firestore.deleteField(),
			ultimoEnvioPromessas: firestore.deleteField(),
			ultimoEnvioLeitura: firestore.deleteField(),
			ultimoEnvioNoite: firestore.deleteField(),
			ultimoEnvioInterpreteManha: firestore.deleteField(),
			ultimoEnvioInterpreteNoite: firestore.deleteField()
		},
		{ merge: true }
	);
}

// Desligar apaga o cadastro deste aparelho na coleção lembretes, como o
// Lembretes.cancelar do Flutter: sem documento, a Function não envia.
// Sem token guardado (cadastro feito numa versão anterior), nada a apagar.
export async function desativarLembretes(): Promise<void> {
	const token = localStorage.getItem('tabernaculo:lembrete-token');
	if (!token) return;
	const { db } = await carregar();
	const { deleteDoc, doc } = await import('firebase/firestore');
	await deleteDoc(doc(db, 'lembretes', token));
	localStorage.removeItem('tabernaculo:lembrete-token');
}

export async function lerRecursos(): Promise<Record<string, unknown>> {
	const { db } = await carregar();
	const { doc, getDoc } = await import('firebase/firestore');
	const foto = await getDoc(doc(db, 'config', 'recursos'));
	return foto.exists() ? foto.data() : {};
}

// Painel admin (admin.dart + config_admin.dart do Flutter): o mesmo
// documento config/recursos, ouvido ao vivo, e os convidados do chat um
// documento por e-mail em convidados/{email}. Só a conta do dono escreve e
// lista os convidados; quem barra é o firestore.rules, como no app atual.
export async function observarRecursos(
	aoMudar: (recursos: Record<string, unknown>) => void,
	aoFalhar: () => void
): Promise<() => void> {
	const { db } = await carregar();
	const { doc, onSnapshot } = await import('firebase/firestore');
	return onSnapshot(
		doc(db, 'config', 'recursos'),
		(foto) => aoMudar(foto.exists() ? foto.data() : {}),
		() => aoFalhar()
	);
}

export async function gravarRecurso(chave: string, valor: boolean): Promise<void> {
	const { db } = await carregar();
	const { doc, serverTimestamp, setDoc } = await import('firebase/firestore');
	await setDoc(
		doc(db, 'config', 'recursos'),
		{ [chave]: valor, atualizadoEm: serverTimestamp() },
		{ merge: true }
	);
}

export async function observarConvidados(
	aoMudar: (emails: string[]) => void,
	aoFalhar: () => void
): Promise<() => void> {
	const { db } = await carregar();
	const { collection, onSnapshot } = await import('firebase/firestore');
	return onSnapshot(
		collection(db, 'convidados'),
		(consulta) => aoMudar(consulta.docs.map((documento) => documento.id)),
		() => aoFalhar()
	);
}

// A mesma validação do painel do Flutter (ConfigAdmin.validarEmail), com
// os mesmos motivos: o e-mail é o id do documento do convite.
export function validarEmailConvidado(cru: string): string {
	const email = cru.trim().toLowerCase();
	if (!email) throw new Error('Digite um e-mail.');
	if (!email.includes('@') || !email.includes('.'))
		throw new Error('Isto não parece um e-mail.');
	if (email.includes(' ')) throw new Error('E-mail não tem espaço.');
	if (email.includes('/')) throw new Error('E-mail não tem barra.');
	return email;
}

export async function adicionarConvidado(cru: string): Promise<void> {
	const email = validarEmailConvidado(cru);
	const { db } = await carregar();
	const { doc, serverTimestamp, setDoc } = await import('firebase/firestore');
	await setDoc(doc(db, 'convidados', email), { criadoEm: serverTimestamp() });
}

export async function removerConvidado(email: string): Promise<void> {
	const { db } = await carregar();
	const { deleteDoc, doc } = await import('firebase/firestore');
	await deleteDoc(doc(db, 'convidados', email.trim().toLowerCase()));
}

// Leva a lista antiga de config/recursos para convidados/{email} e apaga o
// campo, tudo num lote só, como o migrarConvidados do Flutter.
export async function migrarConvidados(emailsLegados: string[]): Promise<void> {
	const { db } = await carregar();
	const { deleteField, doc, serverTimestamp, writeBatch } = await import(
		'firebase/firestore'
	);
	const lote = writeBatch(db);
	for (const email of emailsLegados)
		lote.set(doc(db, 'convidados', email), { criadoEm: serverTimestamp() });
	lote.set(
		doc(db, 'config', 'recursos'),
		{ emailsComConversas: deleteField(), atualizadoEm: serverTimestamp() },
		{ merge: true }
	);
	await lote.commit();
}

export async function ehConvidado(email: string): Promise<boolean> {
	const { db } = await carregar();
	const { doc, getDoc } = await import('firebase/firestore');
	const foto = await getDoc(doc(db, 'convidados', email.trim().toLowerCase()));
	return foto.exists();
}

export async function compartilharPlano(uid: string, plano: { id: string; titulo: string; livros: string[]; dias: number; origem?: string }): Promise<string> {
	const { db } = await carregar();
	const { doc, setDoc, serverTimestamp } = await import('firebase/firestore');
	await setDoc(doc(db, 'planos', plano.id), {
		titulo: plano.titulo, livros: plano.livros, dias: plano.dias,
		// A origem separa as áreas: plano da Biblioteca compartilhado
		// continua da Biblioteca em quem recebe, e o da Bíblia idem.
		origem: plano.origem === 'biblioteca' ? 'biblioteca' : 'biblia', incluirDevocionais: false, devocionalAntes: false,
		criadoPor: uid, criadoEm: serverTimestamp(),
		participantes: { [uid]: { diasLidos: [] } }
	});
	return `${location.origin}${location.pathname.replace(/\/meus-planos.*$/, '')}/meus-planos?plano=${plano.id}`;
}

export async function lerPlanoCompartilhado(id: string): Promise<{ titulo: string; livros: string[]; dias: number; origem: string } | null> {
	const { db } = await carregar();
	const { doc, getDoc } = await import('firebase/firestore');
	const foto = await getDoc(doc(db, 'planos', id.split('-').pop() ?? id));
	if (!foto.exists()) return null;
	const d = foto.data();
	return { titulo: String(d.titulo ?? 'Plano compartilhado'), livros: (d.livros as string[]) ?? [], dias: Number(d.dias ?? 30), origem: d.origem === 'biblioteca' ? 'biblioteca' : 'biblia' };
}

// Tokens que o proxy das Conversas exige: o da conta logada e o do App
// Check. A chave da Gemini mora no servidor; aqui não há chave nenhuma.
export async function cabecalhosDoProxy(): Promise<Record<string, string>> {
	const { auth, appCheck } = await carregar();
	if (!auth.currentUser) throw new Error('sem conta');
	const cabecalhos: Record<string, string> = {
		'Content-Type': 'application/json',
		Authorization: `Bearer ${await auth.currentUser.getIdToken()}`
	};
	// Sem o token do App Check o proxy responde 401 sempre: melhor
	// falhar aqui, com o motivo no console, do que mandar o pedido
	// condenado. Foi o 401 das Conversas da v2 em 30/12/2026: o build
	// do deploy não recebia VITE_RECAPTCHA_V3_SITE_KEY.
	if (!appCheck) throw new Error('sem App Check: VITE_RECAPTCHA_V3_SITE_KEY fora do build');
	const { getToken } = await import('firebase/app-check');
	const { token } = await getToken(appCheck);
	if (!token) throw new Error('sem token do App Check');
	cabecalhos['X-Firebase-AppCheck'] = token;
	return cabecalhos;
}
