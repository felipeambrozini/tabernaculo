// Conta e sincronização com o mesmo Firebase do app Flutter. As chaves
// públicas vêm do ambiente do deploy (VITE_FIREBASE_*), nunca do Git. Sem
// chaves, o app continua inteiro sem conta, como hoje para quem só lê.
import { fundirConversas } from './conversas.ts';
import {
	copiaLocal,
	copiaPlanosLocal,
	fundirCopia,
	fundirLembretes,
	fundirPlanos,
	fundirUsoDasConversas,
	lembretesLocais,
	type Copia,
	type CopiaPlanos,
	type DiaProprio,
	type ParticipanteDoPlano,
	type PlanoDoUsuario,
	fundirDestaques,
	planoAnualDoAno,
	type Destaque
} from '#lib/estado.ts';
import { fundirLivrosDaConta } from '#lib/livros.ts';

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

// Boas-vindas só na criação da conta, no primeiro login (Felipe,
// 02/01/2027): conta antiga em aparelho novo ou com a marca local
// apagada não as vê de novo. Quem arma a pendência é a criação —
// isNewUser do popup ou, na sessão restaurada, criação e último login
// no mesmo instante — nunca a simples ausência da marca de vistas,
// que era o gatilho antigo e trazia as boas-vindas de volta para a
// conta antiga do Felipe. A marca de vistas é por conta: uma conta
// nova neste aparelho vê as suas mesmo se outra já viu.
const chaveBoasVindasPendentes = (uid: string) =>
	`tabernaculo:boas-vindas-pendentes:${uid}`;
const chaveBoasVindasVistas = (uid: string) => `tabernaculo:boas-vindas-vistas:${uid}`;

function marcarBoasVindasPendentes(uid: string): void {
	if (typeof localStorage === 'undefined') return;
	if (localStorage.getItem(chaveBoasVindasVistas(uid)) === '1') return;
	localStorage.setItem(chaveBoasVindasPendentes(uid), '1');
}

export function boasVindasPendentes(uid: string): boolean {
	return (
		typeof localStorage !== 'undefined' &&
		localStorage.getItem(chaveBoasVindasPendentes(uid)) === '1' &&
		localStorage.getItem(chaveBoasVindasVistas(uid)) !== '1'
	);
}

export function marcarBoasVindasVistas(uid: string): void {
	localStorage.removeItem(chaveBoasVindasPendentes(uid));
	localStorage.setItem(chaveBoasVindasVistas(uid), '1');
	// A marca sem conta é a antiga, compartilhada com a migração do
	// Flutter: fica gravada junto, mas não é mais o gatilho.
	localStorage.setItem('tabernaculo:boas-vindas-vistas', '1');
}

// Conta antiga em aparelho limpo: o consentimento já registrado no
// documento da conta vale, sem pedir de novo a quem já consentiu
// (31/12/2026: login resetado trouxe boas-vindas e portões de volta).
export async function consentimentoJaNaConta(uid: string): Promise<boolean> {
	try {
		const { db } = await carregar();
		const { doc, getDoc } = await import('firebase/firestore');
		const documento = await getDoc(doc(db, 'usuarios', uid));
		if (documento.data()?.consentimento) {
			registrarConsentimentoDaNuvem();
			localStorage.setItem('tabernaculo:boas-vindas-vistas', '1');
			return true;
		}
	} catch {}
	return false;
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
		if (usuario) {
			// Primeiro login da conta recém-criada: criação e último
			// login caem no mesmo instante. Conta antiga entrando em
			// aparelho novo tem o último login agora e a criação longe,
			// então não arma as boas-vindas. Recarregar na mesma sessão
			// mantém o último login da criação, mas a marca de vistas
			// por conta impede repetir.
			const criada = Date.parse(usuario.metadata.creationTime ?? '');
			const ultimoLogin = Date.parse(usuario.metadata.lastSignInTime ?? '');
			if (
				Number.isFinite(criada) &&
				Number.isFinite(ultimoLogin) &&
				Math.abs(ultimoLogin - criada) <= 60_000
			) {
				marcarBoasVindasPendentes(usuario.uid);
			}
		}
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

export type ProvedorDeEntrada = 'google' | 'apple';

// Google é o caminho de sempre. Apple só aparece na folha de entrar com o
// interruptor loginAppleAtivo ligado no painel (desligado por padrão, como
// no Flutter): na web ela exige conta de desenvolvedor paga e o provedor
// configurado no Firebase, então sem o interruptor nada promete Apple.
export async function entrar(provedor: ProvedorDeEntrada = 'google'): Promise<void> {
	const { auth } = await carregar();
	const { getAdditionalUserInfo, GoogleAuthProvider, OAuthProvider, signInWithPopup } =
		await import('firebase/auth');
	const resultado = await signInWithPopup(
		auth,
		provedor === 'apple' ? new OAuthProvider('apple.com') : new GoogleAuthProvider()
	);
	// Conta criada neste login: arma as boas-vindas. Login de conta que
	// já existia, em qualquer aparelho, não arma.
	if (getAdditionalUserInfo(resultado)?.isNewUser) {
		marcarBoasVindasPendentes(resultado.user.uid);
	}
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
					'tabernaculo:lembrete-token',
					'tabernaculo:boas-vindas-vistas',
					// A marca da migração fica: sem ela, o Sair limparia a
					// v2 e a abertura seguinte ressuscitaria os dados do
					// Flutter da conta que saiu.
					'tabernaculo:migracao-flutter-v2'
				].includes(chave))
		) {
			localStorage.removeItem(chave);
		}
	}
	localStorage.removeItem(chaveDonoDosDados);
}

/**
 * Sai da conta. Tenta guardar na conta antes, mas falha de gravação
 * não trava a saída (Felipe, 01/01/2027: sincronia recusada prendia a
 * sessão). Se não guardou, os dados ficam neste aparelho, sem limpar,
 * e o dono registrado faz a próxima conta limpar antes de fundir.
 * Devolve se a conta recebeu tudo.
 */
export async function sair(): Promise<boolean> {
	const { auth } = await carregar();
	const { signOut } = await import('firebase/auth');
	let guardou = true;
	if (auth.currentUser && consentimentoDaNuvem()) {
		try {
			await sincronizar(auth.currentUser.uid, true);
		} catch {
			guardou = false;
		}
	}
	await signOut(auth);
	if (guardou) limparDadosPessoaisDoAparelho();
	return guardou;
}

let relogioDaSincronia: ReturnType<typeof setTimeout> | undefined;
let sincroniaEmAndamento: Promise<void> | null = null;
let sincroniaPendente: { uid: string; consentiu: boolean } | null = null;

export function agendarSincronizacao(imediata = false): void {
	if (!contaConfigurada || !consentimentoDaNuvem()) return;
	clearTimeout(relogioDaSincronia);
	const rodar = () => {
		void (async () => {
			const { auth } = await carregar();
			if (auth.currentUser) await sincronizar(auth.currentUser.uid, true);
		})().catch(() => {});
	};
	// Fechar ou esconder o app não pode perder a última leitura no
	// debounce: nesses momentos a sincronia sai na hora.
	if (imediata) rodar();
	else relogioDaSincronia = setTimeout(rodar, 1200);
}

/**
 * Puxa a conta antes de uma tela decidir pelo estado local (a aba
 * Bíblia abrindo no último capítulo): sem isto, o redirecionamento
 * usava o capítulo velho deste aparelho enquanto a sincronia de
 * abertura ainda descia, e web e PWA não convergiam. Sem login ou
 * sem consentimento volta na hora; com login espera a sincronia,
 * com teto para rede lenta não travar a abertura.
 */
export async function puxarContaAntesDeAbrir(tetoMs = 2500): Promise<void> {
	if (!contaConfigurada || !consentimentoDaNuvem()) return;
	const trabalho = (async () => {
		const { auth } = await carregar();
		const { onAuthStateChanged } = await import('firebase/auth');
		const usuario = await new Promise<{ uid: string } | null>((resolver) => {
			const cancelar = onAuthStateChanged(auth, (atual) => {
				cancelar();
				resolver(atual);
			});
		});
		if (usuario) await sincronizar(usuario.uid, true);
	})();
	await Promise.race([
		trabalho.catch(() => {}),
		new Promise((resolver) => setTimeout(resolver, tetoMs))
	]);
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
	// Leitura de livros no formato do Flutter ({ versao, livros: { slug:
	// { concluidas, posicao, lidos } }, destaques }, capítulos a partir
	// de 0): a fusão mora em livros.ts e já grava o resultado neste
	// aparelho; aqui só monta o campo que sobe, preservando chaves que
	// esta versão não conhece.
	const brutoLivros = (dados.livros ?? {}) as Record<string, unknown>;
	const campoLivros = {
		...Object.fromEntries(
			Object.entries(brutoLivros).filter(
				([chave, valor]) => typeof valor !== 'number' && chave !== 'livros' && chave !== 'destaques'
			)
		),
		versao: typeof brutoLivros.versao === 'number' ? brutoLivros.versao : 1,
		livros: fundirLivrosDaConta(brutoLivros),
		destaques: fundirDestaques(
			Array.isArray(brutoLivros.destaques) ? (brutoLivros.destaques as Destaque[]) : []
		)
	};
	// Lembretes no campo próprio `lembretes`, como no Flutter
	// (serializarLembretes/fundirLembretes): a fusão é pelo alteradoEm.
	// A segunda via dentro da cópia (v2 antiga) já fundiu em fundirCopia
	// acima; o campo próprio funde depois e vence em empate de carimbo
	// por ser a fonte atual. Se o que desceu mudou ativo/horários, o
	// cadastro deste aparelho acompanha: ligado rearma (sem pedir
	// permissão de novo; sem permissão, fica a preferência e nada
	// aparece aqui), desligado apaga o cadastro. Import dinâmico para
	// lembretes.ts, que importa este arquivo, não fechar um ciclo.
	const lembretesAntes = lembretesLocais();
	if (fundirLembretes(dados.lembretes as Record<string, unknown> | undefined)) {
		void (async () => {
			const { lerCadastroDeLembretes } = await import('./lembretes.ts');
			const cadastro = lerCadastroDeLembretes();
			if (cadastro.ativo) {
				if ('Notification' in window && Notification.permission === 'granted') {
					await ativarLembretes(cadastro).catch(() => {});
				}
			} else if (lembretesAntes?.ativo === true) {
				await desativarLembretes().catch(() => {});
			}
		})().catch(() => {});
	}
	const lembretesParaConta = lembretesLocais();
	// Uso das Conversas: usadas se somam e nunca voltam; foraDoMenu é a
	// escolha mais nova que vence (UsoDasConversas do Flutter).
	const usoDasConversas = fundirUsoDasConversas(
		dados.usoDasConversas as
			| { usadas?: string[]; foraDoMenu?: boolean; foraDoMenuEm?: number }
			| undefined
	);

	// Conversas no campo próprio `conversas`, como mapa, igual ao Flutter
	// (_empurrarCampo grava o json.decode do serializado, e o
	// firestore.rules exige `conversas is map`). Ler só string aqui fazia
	// o histórico da conta ser ignorado e a string com só o local ser
	// recusada pelas regras, derrubando o setDoc inteiro da sincronia.
	// Remoto ilegível (null): o campo fica fora deste envio e o que a
	// conta tem não é sobrescrito.
	const conversasDaConta = fundirConversas(dados.conversas);
	const campos: Record<string, unknown> = {
		copia: (() => {
			const { lembretes: _segundaVia, ...resto } = (dados.copia ?? {}) as Record<
				string,
				unknown
			>;
			return { ...resto, ...copiaLocal() };
		})(),
		planos: { ...((dados.planos ?? {}) as Record<string, unknown>), ...copiaPlanosLocal() },
		livros: campoLivros,
		...(conversasDaConta ? { conversas: conversasDaConta } : {}),
		usoDasConversas: {
			...((dados.usoDasConversas ?? {}) as Record<string, unknown>),
			...usoDasConversas
		},
		...(lembretesParaConta ? { lembretes: lembretesParaConta } : {}),
		atualizadoEm: serverTimestamp()
	};
	const mergeFields = [
		'copia',
		'planos',
		'livros',
		...(conversasDaConta ? ['conversas'] : []),
		'usoDasConversas',
		...(lembretesParaConta ? ['lembretes'] : []),
		'atualizadoEm'
	];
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
	detalhe?: string;
	conversaId?: string;
	mensagemId?: string;
}): Promise<void> {
	const { auth, db } = await carregar();
	if (!auth.currentUser) throw new Error('sem conta');
	const { addDoc, collection, serverTimestamp } = await import('firebase/firestore');
	await addDoc(collection(db, 'denuncias'), {
		uid: auth.currentUser.uid,
		criadoEm: serverTimestamp(),
		motivo: dados.motivo,
		detalhe: (dados.detalhe ?? '').slice(0, 1000),
		persona: dados.persona.slice(0, 40),
		conversaId: (dados.conversaId ?? '').slice(0, 100),
		mensagemId: (dados.mensagemId ?? '').slice(0, 100),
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
	// App secundário só para a mensageria: os dois PWAs moram na mesma
	// origem e, no app padrão, dividiam a mesma instalação do Firebase
	// (mesmo FID, mesmo documento em lembretes). Cada abertura de um
	// religava o cadastro no service worker dele e desfazia o do outro:
	// no fim só um recebia, e na troca nenhum. Com nome próprio, a v2
	// tem FID e documento próprios e os dois recebem.
	let app;
	try {
		app = getApp('tabernaculo-v2');
	} catch {
		app = initializeApp(config, 'tabernaculo-v2');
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
	// Cadastro anterior com outro FID (o compartilhado com o Flutter)
	// sai junto, senão o mesmo aparelho recebe o lembrete duas vezes
	// pelo documento velho; o Flutter recria o dele ao reabrir.
	const fidAnterior = localStorage.getItem('tabernaculo:lembrete-token');
	if (fidAnterior && fidAnterior !== fid) {
		await firestore.deleteDoc(firestore.doc(db, 'lembretes', fidAnterior)).catch(() => {});
	}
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

// Painel admin: os interruptores no documento público config/recursos,
// ouvido ao vivo, e o acesso ilimitado liberado pelo e-mail no documento
// privado privado/acessoIlimitado, que só o dono e o servidor leem — nunca
// no config/recursos, que qualquer pessoa lê. O fluxo do dono não muda:
// a pessoa entra em contato, paga, e ele libera pelo e-mail dela no
// painel; quem casa o e-mail com a conta, no login, é o servidor (proxy
// das Conversas e meuAcessoIlimitado), vinculando o uid. Os documentos
// convidados/{email} são o formato anterior: o painel ainda os lista junto
// e a migração os leva para o documento privado e os apaga.
const documentoDeAcesso = ['privado', 'acessoIlimitado'] as const;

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

function emailsDaLista(cru: unknown): string[] {
	if (!Array.isArray(cru)) return [];
	const vistos = new Set<string>();
	for (const item of cru) {
		if (typeof item !== 'string') continue;
		const email = item.trim().toLowerCase();
		if (email) vistos.add(email);
	}
	return [...vistos].sort();
}

// A lista do painel: os e-mails do documento privado mais os convites
// antigos convidados/{email} que ainda não migraram, sem duplicar. O
// segundo valor é só os antigos, para o painel oferecer a migração.
export async function observarConvidados(
	aoMudar: (emails: string[], antigos: string[]) => void,
	aoFalhar: () => void
): Promise<() => void> {
	const { db } = await carregar();
	const { collection, doc, onSnapshot } = await import('firebase/firestore');
	let daListaPrivada: string[] | null = null;
	let antigos: string[] | null = null;
	const publicar = () => {
		if (daListaPrivada === null || antigos === null) return;
		aoMudar([...new Set([...daListaPrivada, ...antigos])].sort(), antigos);
	};
	const cancelarPrivado = onSnapshot(
		doc(db, ...documentoDeAcesso),
		(foto) => {
			daListaPrivada = emailsDaLista(foto.data()?.emailsComConversas);
			publicar();
		},
		() => aoFalhar()
	);
	const cancelarAntigos = onSnapshot(
		collection(db, 'convidados'),
		(consulta) => {
			antigos = consulta.docs.map((documento) => documento.id).sort();
			publicar();
		},
		() => aoFalhar()
	);
	return () => {
		cancelarPrivado();
		cancelarAntigos();
	};
}

// A mesma validação do painel do Flutter (ConfigAdmin.validarEmail), com
// os mesmos motivos.
export function validarEmailConvidado(cru: string): string {
	const email = cru.trim().toLowerCase();
	if (!email) throw new Error('Digite um e-mail.');
	if (!email.includes('@') || !email.includes('.'))
		throw new Error('Isto não parece um e-mail.');
	if (email.includes(' ')) throw new Error('E-mail não tem espaço.');
	if (email.includes('/')) throw new Error('E-mail não tem barra.');
	return email;
}

// Libera o acesso ilimitado pelo e-mail, tenha a pessoa conta ou não: o
// servidor casa o e-mail verificado no login dela e vincula o uid.
export async function adicionarConvidado(cru: string): Promise<void> {
	const email = validarEmailConvidado(cru);
	const { db } = await carregar();
	const { arrayUnion, doc, serverTimestamp, setDoc } = await import(
		'firebase/firestore'
	);
	await setDoc(
		doc(db, ...documentoDeAcesso),
		{ emailsComConversas: arrayUnion(email), atualizadoEm: serverTimestamp() },
		{ merge: true }
	);
}

// Remove da lista privada e apaga o convite antigo, se houver: sair de um
// lugar só deixava o acesso vivo pelo outro. O uid vinculado ao e-mail
// perde o acesso junto, porque o servidor só honra o vínculo com o e-mail
// ainda na lista.
export async function removerConvidado(email: string): Promise<void> {
	const limpo = email.trim().toLowerCase();
	const { db } = await carregar();
	const { arrayRemove, doc, serverTimestamp, writeBatch } = await import(
		'firebase/firestore'
	);
	const lote = writeBatch(db);
	lote.set(
		doc(db, ...documentoDeAcesso),
		{ emailsComConversas: arrayRemove(limpo), atualizadoEm: serverTimestamp() },
		{ merge: true }
	);
	lote.delete(doc(db, 'convidados', limpo));
	await lote.commit();
}

// Migração segura dos formatos antigos para o documento privado, num lote
// só: as listas que ainda estiverem no config/recursos público
// (emailsComConversas e emailsComPlanos) e os convites convidados/{email}
// entram no privado/acessoIlimitado, os dois campos saem do documento
// público e os convites antigos são apagados. Se algo falhar no meio, nada
// muda e o painel oferece de novo; ninguém perde o acesso, porque o
// servidor honra os três lugares durante a transição. Lista grande demais
// para um lote (500 escritas) apaga os convites antigos em lotes seguintes,
// já com os e-mails a salvo no documento privado.
export async function migrarConvidados(
	emailsLegados: string[],
	emailsLegadosPlanos: string[],
	convitesAntigos: string[]
): Promise<void> {
	const { db } = await carregar();
	const { arrayUnion, deleteField, doc, serverTimestamp, writeBatch } =
		await import('firebase/firestore');
	const lote = writeBatch(db);
	const privado: Record<string, unknown> = {
		atualizadoEm: serverTimestamp()
	};
	const conversas = [...new Set([...emailsLegados, ...convitesAntigos])];
	if (conversas.length)
		privado.emailsComConversas = arrayUnion(...conversas);
	if (emailsLegadosPlanos.length)
		privado.emailsComPlanos = arrayUnion(...emailsLegadosPlanos);
	lote.set(doc(db, ...documentoDeAcesso), privado, { merge: true });
	lote.set(
		doc(db, 'config', 'recursos'),
		{
			emailsComConversas: deleteField(),
			emailsComPlanos: deleteField(),
			atualizadoEm: serverTimestamp()
		},
		{ merge: true }
	);
	const primeiros = convitesAntigos.slice(0, 400);
	for (const email of primeiros) lote.delete(doc(db, 'convidados', email));
	await lote.commit();
	for (let i = 400; i < convitesAntigos.length; i += 400) {
		const resto = writeBatch(db);
		for (const email of convitesAntigos.slice(i, i + 400))
			resto.delete(doc(db, 'convidados', email));
		await resto.commit();
	}
}

// A conta logada tem acesso ilimitado? Quem responde é o servidor, pelo
// token da conta: a lista mora no documento privado, que o cliente não lê,
// e a resposta é só o sim ou não desta conta. É também o casamento no
// login de quem foi liberado pelo e-mail antes de ter conta. O parâmetro
// fica para os chamadores atuais; o e-mail que vale é o do token.
export async function ehConvidado(_email: string): Promise<boolean> {
	const resposta = await fetch(
		'https://us-central1-devocional-15815.cloudfunctions.net/meuAcessoIlimitado',
		{
			method: 'POST',
			headers: await cabecalhosDoProxy(),
			body: '{}'
		}
	);
	if (!resposta.ok) throw new Error('não foi possível conferir o acesso');
	const dados = (await resposta.json()) as { semLimite?: unknown };
	return dados.semLimite === true;
}

// --- plano compartilhado (planos_nuvem.dart do Flutter) --- //
// Documento planos/{id}: titulo, livros, dias, origem,
// incluirDevocionais, devocionalAntes, diasProprios (quando os dias são
// escritos à mão), criadoPor, criadoEm, revisao (quando o criador troca
// livros/dias) e participantes { uid: { nome, lidos, revisao? } }.

export type PlanoCompartilhado = {
	id: string;
	titulo: string;
	livros: string[];
	dias: number;
	origem: string;
	incluirDevocionais: boolean;
	devocionalAntes: boolean;
	criadoPor: string | null;
	criadoEm: number;
	diasProprios?: DiaProprio[];
	participantes: ParticipanteDoPlano[];
	outrosParticipantes: number;
	revisao?: number;
};

/** O id de verdade dentro do parâmetro ?plano= (slug legível na frente). */
export function idDoPlanoCompartilhado(parametro: string): string {
	return parametro.split('-').pop() ?? parametro;
}

function planoCompartilhadoDe(id: string, d: Record<string, unknown>): PlanoCompartilhado {
	const participantesBrutos =
		d.participantes && typeof d.participantes === 'object'
			? (d.participantes as Record<string, { nome?: unknown; lidos?: unknown; revisao?: unknown }>)
			: {};
	const participantes: ParticipanteDoPlano[] = Object.entries(participantesBrutos).map(
		([uid, entrada]) => ({
			uid,
			nome: typeof entrada?.nome === 'string' ? entrada.nome : undefined,
			lidos: (Array.isArray(entrada?.lidos) ? entrada.lidos : []).filter(
				(dia): dia is number => Number.isInteger(dia) && dia >= 1
			),
			...(typeof entrada?.revisao === 'number' ? { revisao: entrada.revisao } : {})
		})
	);
	const criadoPor = typeof d.criadoPor === 'string' ? d.criadoPor : null;
	const criadoEmBruto = d.criadoEm as { toMillis?: () => number } | number | undefined;
	const diasProprios = Array.isArray(d.diasProprios)
		? (d.diasProprios as DiaProprio[])
		: undefined;
	return {
		id,
		titulo: String(d.titulo ?? 'Plano compartilhado'),
		livros: Array.isArray(d.livros)
			? d.livros.filter((l): l is string => typeof l === 'string')
			: [],
		dias: diasProprios?.length ?? (Number(d.dias) || 30),
		origem: d.origem === 'biblioteca' ? 'biblioteca' : 'biblia',
		incluirDevocionais: d.incluirDevocionais === true,
		devocionalAntes: d.devocionalAntes !== false,
		criadoPor,
		criadoEm:
			typeof criadoEmBruto === 'number'
				? criadoEmBruto
				: typeof criadoEmBruto?.toMillis === 'function'
					? criadoEmBruto.toMillis()
					: Date.now(),
		...(diasProprios ? { diasProprios } : {}),
		participantes,
		outrosParticipantes: Math.max(
			0,
			participantes.length - (criadoPor && participantesBrutos[criadoPor] ? 1 : 0)
		),
		...(typeof d.revisao === 'number' ? { revisao: d.revisao } : {})
	};
}

function nomeDoParticipante(nome: string | null | undefined): string {
	const limpo = nome?.trim();
	return limpo ? limpo : 'Participante';
}

export async function compartilharPlano(
	uid: string,
	plano: Pick<
		PlanoDoUsuario,
		| 'id'
		| 'titulo'
		| 'livros'
		| 'dias'
		| 'origem'
		| 'incluirDevocionais'
		| 'devocionalAntes'
		| 'diasProprios'
	>,
	nome?: string | null
): Promise<string> {
	const { db } = await carregar();
	const { doc, setDoc, serverTimestamp } = await import('firebase/firestore');
	await setDoc(doc(db, 'planos', plano.id), {
		titulo: plano.titulo,
		livros: plano.livros,
		dias: plano.dias,
		// A origem separa as áreas: plano da Biblioteca compartilhado
		// continua da Biblioteca em quem recebe, e o da Bíblia idem.
		origem: plano.origem === 'biblioteca' ? 'biblioteca' : 'biblia',
		incluirDevocionais: plano.incluirDevocionais === true,
		devocionalAntes: plano.devocionalAntes !== false,
		// Dias escritos à mão: sem eles o participante não remonta o
		// dia a dia a partir de livros e dias.
		...(plano.diasProprios?.length ? { diasProprios: plano.diasProprios } : {}),
		criadoPor: uid,
		criadoEm: serverTimestamp(),
		participantes: {
			[uid]: { nome: nomeDoParticipante(nome), lidos: [] }
		}
	});
	return `${location.origin}${location.pathname.replace(/\/meus-planos.*$/, '')}/meus-planos?plano=${plano.id}`;
}

export async function lerPlanoCompartilhado(
	id: string
): Promise<PlanoCompartilhado | null> {
	const { db } = await carregar();
	const { doc, getDoc } = await import('firebase/firestore');
	const idReal = idDoPlanoCompartilhado(id);
	const foto = await getDoc(doc(db, 'planos', idReal));
	if (!foto.exists()) return null;
	return planoCompartilhadoDe(idReal, foto.data());
}

/**
 * Assina o documento do plano (deUmPlano do Flutter): a tela do plano
 * vê participantes, progresso e edição do criador ao vivo. Devolve a
 * função de cancelar; documento apagado chega como null.
 */
export async function observarPlanoCompartilhado(
	id: string,
	aoMudar: (plano: PlanoCompartilhado | null) => void,
	aoFalhar?: () => void
): Promise<() => void> {
	const { db } = await carregar();
	const { doc, onSnapshot } = await import('firebase/firestore');
	const idReal = idDoPlanoCompartilhado(id);
	return onSnapshot(
		doc(db, 'planos', idReal),
		(foto) => aoMudar(foto.exists() ? planoCompartilhadoDe(idReal, foto.data()) : null),
		() => aoFalhar?.()
	);
}

/**
 * Entra no plano pelo link (entrar do Flutter): grava só a própria
 * entrada, com arrayUnion vazio em lidos para repetir a chamada nunca
 * zerar o progresso de quem já participa.
 */
export async function entrarNoPlanoCompartilhado(id: string): Promise<void> {
	const { auth, db } = await carregar();
	const usuario = auth.currentUser;
	if (!usuario) throw new Error('sem conta');
	const { arrayUnion, doc, updateDoc } = await import('firebase/firestore');
	await updateDoc(doc(db, 'planos', idDoPlanoCompartilhado(id)), {
		[`participantes.${usuario.uid}.nome`]: nomeDoParticipante(usuario.displayName),
		[`participantes.${usuario.uid}.lidos`]: arrayUnion()
	});
}

/** Marca/desmarca um dia na própria entrada (gravarDias do Flutter). */
export async function gravarDiaDoPlanoCompartilhado(
	planoId: string,
	dia: number,
	marcado: boolean
): Promise<void> {
	const { auth, db } = await carregar();
	const usuario = auth.currentUser;
	if (!usuario) throw new Error('sem conta');
	const { arrayRemove, arrayUnion, doc, updateDoc } = await import('firebase/firestore');
	await updateDoc(doc(db, 'planos', planoId), {
		[`participantes.${usuario.uid}.lidos`]: marcado ? arrayUnion(dia) : arrayRemove(dia)
	});
}

/**
 * Espelha a marca do dia no documento compartilhado, quando o plano é
 * compartilhado. Toda tela que marca dia precisa passar por aqui: só a
 * cópia local não basta, porque ao abrir o plano o documento sobrescreve
 * os dias lidos locais com os da própria entrada, e a marca feita na
 * Bíblia, no Hoje ou na Biblioteca sumia do sumário (Felipe, 01/01/2027).
 */
export async function gravarDiaDoPlanoSeCompartilhado(
	plano: Pick<PlanoDoUsuario, 'id' | 'compartilhado'>,
	dia: number,
	marcado: boolean
): Promise<void> {
	if (!plano.compartilhado) return;
	await gravarDiaDoPlanoCompartilhado(plano.id, dia, marcado);
}

/** O criador apaga o plano para todos; já apagado conta como sucesso. */
export async function excluirPlanoCompartilhado(planoId: string): Promise<void> {
	const { db } = await carregar();
	const { deleteDoc, doc } = await import('firebase/firestore');
	try {
		await deleteDoc(doc(db, 'planos', planoId));
	} catch (erro) {
		if ((erro as { code?: string })?.code !== 'not-found') throw erro;
	}
}

/** Sai do plano: apaga só a própria participação; o plano fica. */
export async function sairDoPlanoCompartilhado(planoId: string): Promise<void> {
	const { auth, db } = await carregar();
	const usuario = auth.currentUser;
	if (!usuario) return;
	const { deleteField, doc, updateDoc } = await import('firebase/firestore');
	try {
		await updateDoc(doc(db, 'planos', planoId), {
			[`participantes.${usuario.uid}`]: deleteField()
		});
	} catch (erro) {
		if ((erro as { code?: string })?.code !== 'not-found') throw erro;
	}
}

/**
 * Edição do criador no documento (atualizar do Flutter): título,
 * livros, dias e devocionais. Livros ou dias mudaram, vai uma revisão
 * nova e os diasProprios saem, porque não descrevem mais o plano; cada
 * participante zera a própria entrada ao ver a revisão
 * (alinharRevisao). Devolve a revisão gravada, ou null sem remontagem.
 */
export async function atualizarPlanoCompartilhado(
	planoId: string,
	edicao: {
		titulo: string;
		livros: string[];
		dias: number;
		incluirDevocionais: boolean;
		devocionalAntes: boolean;
		mudouODiaADia: boolean;
	}
): Promise<number | null> {
	const { db } = await carregar();
	const { deleteField, doc, updateDoc } = await import('firebase/firestore');
	const revisao = edicao.mudouODiaADia ? Date.now() : null;
	await updateDoc(doc(db, 'planos', planoId), {
		titulo: edicao.titulo,
		livros: edicao.livros,
		dias: edicao.dias,
		incluirDevocionais: edicao.incluirDevocionais,
		devocionalAntes: edicao.devocionalAntes,
		...(revisao != null ? { revisao, diasProprios: deleteField() } : {})
	});
	if (revisao != null) {
		await zerarDiasDoPlanoCompartilhado(planoId, revisao);
	}
	return revisao;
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

// Apagar conta e dados (retirada do consentimento, como
// Nuvem.apagarDados do Flutter): sai dos planos compartilhados, apaga a
// reserva das Conversas, o lembrete deste aparelho, o documento
// usuarios/{uid} e a conta em si, e limpa a cópia deste navegador.
// Login antigo reautentica antes de apagar qualquer coisa, com o
// provedor da própria conta. As denúncias já enviadas ficam: a política
// de privacidade diz isso, e elas saem depois da revisão.
export async function apagarConta(): Promise<void> {
	const { auth, db } = await carregar();
	const usuario = auth.currentUser;
	if (!usuario) throw new Error('sem conta');
	const ultimoLogin = usuario.metadata.lastSignInTime
		? Date.parse(usuario.metadata.lastSignInTime)
		: 0;
	if (!ultimoLogin || Date.now() - ultimoLogin > 5 * 60 * 1000) {
		const { GoogleAuthProvider, OAuthProvider, reauthenticateWithPopup } =
			await import('firebase/auth');
		const resultado = await usuario.getIdTokenResult();
		const provedor = (resultado.claims.firebase as { sign_in_provider?: string } | undefined)
			?.sign_in_provider;
		await reauthenticateWithPopup(
			usuario,
			provedor === 'apple.com' ? new OAuthProvider('apple.com') : new GoogleAuthProvider()
		);
	}
	const { collection, deleteDoc, deleteField, doc, getDocs, query, updateDoc, where } =
		await import('firebase/firestore');
	// Planos compartilhados: a entrada desta conta sai de cada um; o plano
	// dos outros participantes fica.
	try {
		const meus = await getDocs(
			query(collection(db, 'planos'), where(`participantes.${usuario.uid}`, '!=', null))
		);
		for (const plano of meus.docs) {
			await updateDoc(plano.ref, { [`participantes.${usuario.uid}`]: deleteField() });
		}
	} catch {
		// Sem índice ou sem permissão de listar, o documento e a conta ainda
		// apagam: a entrada órfã num plano não segura a retirada.
	}
	// A reserva da mensagem grátis das Conversas
	// (reservasDasConversas/{uid}, gravada pelo proxy) sai junto, ainda
	// com a conta viva: depois do usuario.delete() não há mais sessão
	// para a regra conferir o dono. Quando der: se a regra nova ainda
	// não foi publicada ou a rede falhar, a retirada não fica presa
	// por um documento que só guarda o instante da reserva.
	await deleteDoc(doc(db, 'reservasDasConversas', usuario.uid)).catch(() => {});
	// O lembrete deste aparelho sai junto, quando der: sem o
	// identificador guardado aqui não há documento para apagar, e
	// falha de rede não segura a retirada. Se não saiu, o
	// identificador fica neste navegador, para o lembrete ainda poder
	// ser desligado depois; o cadastro local sai de qualquer jeito.
	let lembreteSaiu = localStorage.getItem('tabernaculo:lembrete-token') == null;
	if (!lembreteSaiu) {
		try {
			await desativarLembretes();
			lembreteSaiu = true;
		} catch {}
	}
	await deleteDoc(doc(db, 'usuarios', usuario.uid));
	await usuario.delete();
	limparDadosPessoaisDoAparelho();
	// limparDadosPessoaisDoAparelho preserva os lembretes para o Sair;
	// no Apagar conta o cadastro local sai também.
	localStorage.removeItem('tabernaculo:lembretes');
	if (lembreteSaiu) localStorage.removeItem('tabernaculo:lembrete-token');
	localStorage.removeItem(chaveConsentimento);
}

// Fazer um plano compartilhado de novo: zera só a entrada desta conta no
// documento do plano, antes de zerar o espelho local (substituirDias do
// Flutter), senão a sincronia devolveria os dias antigos.
export async function zerarDiasDoPlanoCompartilhado(
	planoId: string,
	revisao?: number
): Promise<void> {
	const { auth, db } = await carregar();
	const usuario = auth.currentUser;
	if (!usuario) throw new Error('sem conta');
	const { doc, updateDoc } = await import('firebase/firestore');
	await updateDoc(doc(db, 'planos', planoId), {
		[`participantes.${usuario.uid}.lidos`]: [],
		...(revisao != null ? { [`participantes.${usuario.uid}.revisao`]: revisao } : {})
	});
}

/**
 * Põe a própria entrada na revisão atual do plano, se ela ficou para
 * trás (alinharRevisao do Flutter): zera os dias na nuvem e carimba a
 * revisão. Devolve se havia dias marcados (o progresso recomeçou).
 * Documento sem revisão nunca deixa ninguém para trás.
 */
export async function alinharRevisaoDoPlano(
	plano: PlanoCompartilhado,
	entrada: { lidos: number[]; revisao?: number } | undefined
): Promise<boolean> {
	if (plano.revisao == null || !entrada || entrada.revisao === plano.revisao) {
		return false;
	}
	const tinhaDias = entrada.lidos.length > 0;
	await zerarDiasDoPlanoCompartilhado(plano.id, plano.revisao);
	return tinhaDias;
}
