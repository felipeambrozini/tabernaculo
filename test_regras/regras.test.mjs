// Checa firestore.rules e storage.rules contra o emulador — as regras vão
// para produção a cada push na main (deploy-web.yml), então rodar isto antes
// de mexer nelas. Pela raiz do repositório (precisa de Java para o emulador):
//   npm --prefix test_regras install
//   npm --prefix test_regras test
//
// Host e porta vêm das variáveis que `firebase emulators:exec` define; o
// projeto `demo-` nunca fala com o Firebase de verdade.
import {readFileSync} from 'node:fs';
import {
  initializeTestEnvironment,
  assertSucceeds,
  assertFails,
} from '@firebase/rules-unit-testing';
import {
  doc, getDoc, setDoc, updateDoc, deleteDoc, deleteField, serverTimestamp,
  collection, query, where, getDocs, arrayUnion, arrayRemove,
} from 'firebase/firestore';
import {ref, uploadBytes, deleteObject, listAll} from 'firebase/storage';

const daRaiz = (arquivo) =>
  readFileSync(new URL(`../${arquivo}`, import.meta.url), 'utf8');

const env = await initializeTestEnvironment({
  projectId: 'demo-regras',
  firestore: {rules: daRaiz('firestore.rules')},
  storage: {rules: daRaiz('storage.rules')},
});

const google = {firebase: {sign_in_provider: 'google.com'}};
const apple = {firebase: {sign_in_provider: 'apple.com'}};
const alice = env.authenticatedContext('alice', google);
const bob = env.authenticatedContext('bob', google);
const ana = env.authenticatedContext('ana', apple);
const semGoogle = env.authenticatedContext('carol',
  {firebase: {sign_in_provider: 'password'}});
const anonimo = env.unauthenticatedContext();
const carolDoGoogle = env.authenticatedContext('carol-google', google);
const dono = env.authenticatedContext('dono', {
  email: 'felipe.anegrini@gmail.com', email_verified: true, ...google,
});
const donoPorApple = env.authenticatedContext('dono-apple', {
  email: 'felipe.anegrini@gmail.com', ...apple,
});
const outroEmail = env.authenticatedContext('intruso', {
  email: 'outro@example.com', email_verified: true, ...google,
});

let falhas = 0;
async function caso(nome, promessa) {
  try {
    await promessa;
    console.log(`ok    ${nome}`);
  } catch (erro) {
    falhas++;
    console.log(`FALHA ${nome}\n      ${erro.message}`);
  }
}

const jpeg = new Uint8Array([0xff, 0xd8, 0xff, 0xe0]);
const fotoDaAlice = (ctx) => ref(ctx.storage(), 'fotos_de_perfil/alice.jpg');

// --- Storage: sem upload próprio (só áudio público) ---------------------- //
// O avatar é só exibição (foto da conta Google): nada sobe para o Storage —
// upload e delete em `fotos_de_perfil/` são negados para todo mundo,
// inclusive o dono. O único caminho com leitura é `audio/` (MP3 pré-gerados,
// escrita só por deploy).
await caso('dono NÃO envia foto (upload próprio removido)',
  assertFails(uploadBytes(fotoDaAlice(alice), jpeg, {contentType: 'image/jpeg'})));
await caso('dono NÃO apaga foto (nada para apagar)',
  assertFails(deleteObject(fotoDaAlice(alice))));
await caso('outro usuário não apaga a foto alheia',
  assertFails(deleteObject(fotoDaAlice(bob))));
await caso('anônimo não apaga foto',
  assertFails(deleteObject(fotoDaAlice(anonimo))));
await caso('anônimo não lista os áudios (get público, list negado)',
  assertFails(listAll(ref(anonimo.storage(), 'audio'))));
await caso('ninguém sobe arquivo com o nome de outro uid',
  assertFails(uploadBytes(ref(bob.storage(), 'fotos_de_perfil/alice.jpg'), jpeg,
    {contentType: 'image/jpeg'})));

// --- Firestore: planos compartilhados ---------------------------------- //
const planoValido = () => ({
  titulo: 'Gênesis em 10 dias',
  livros: ['genesis'],
  dias: 10,
  incluirDevocionais: false,
  devocionalAntes: true,
  criadoPor: 'alice',
  criadoEm: serverTimestamp(),
  participantes: {alice: {nome: 'Alice', lidos: []}},
});
const plano = (ctx, id) => doc(ctx.firestore(), 'planos', id);

await caso('cria plano com os campos de compartilhar()',
  assertSucceeds(setDoc(plano(alice, 'p1'), planoValido())));
await caso('cria plano sem os bools de devocionais (documento antigo)', (() => {
  const {incluirDevocionais, devocionalAntes, ...semBools} = planoValido();
  return assertSucceeds(setDoc(plano(alice, 'p2'), semBools));
})());
await caso('cria plano da Biblioteca com origem',
  assertSucceeds(setDoc(plano(alice, 'p2-biblioteca'),
    {...planoValido(), origem: 'biblioteca'})));
await caso('recusa origem desconhecida',
  assertFails(setDoc(plano(alice, 'p2-origem'),
    {...planoValido(), origem: 'livros'})));
await caso('recusa campo extra na criação',
  assertFails(setDoc(plano(alice, 'p3'), {...planoValido(), lixo: 'x'.repeat(100)})));
await caso('recusa incluirDevocionais que não é bool',
  assertFails(setDoc(plano(alice, 'p4'), {...planoValido(), incluirDevocionais: 'sim'})));
await caso('recusa devocionalAntes que não é bool',
  assertFails(setDoc(plano(alice, 'p5'), {...planoValido(), devocionalAntes: 1})));
await caso('recusa criador fora de participantes',
  assertFails(setDoc(plano(alice, 'p6'), {...planoValido(), participantes: {}})));
await caso('recusa plano criado por login fora dos provedores do app',
  assertFails(setDoc(plano(semGoogle, 'p7'),
    {...planoValido(), criadoPor: 'carol',
      participantes: {carol: {nome: 'Carol', lidos: []}}})));
await caso('plano criado por conta Apple passa',
  assertSucceeds(setDoc(plano(ana, 'p-apple'), {
    ...planoValido(),
    criadoPor: 'ana',
    participantes: {ana: {nome: 'Ana', lidos: []}},
  })));
await caso('conta Apple lê o próprio plano',
  assertSucceeds(getDoc(plano(ana, 'p-apple'))));

// Os updates não mudaram, mas dependem do documento que o create exige:
// sem isto nada acusaria se uma mudança futura no create os quebrasse.
await caso('bob entra no plano pelo link',
  assertSucceeds(updateDoc(plano(bob, 'p1'),
    {'participantes.bob': {nome: 'Bob', lidos: []}})));
await caso('bob marca os próprios dias',
  assertSucceeds(updateDoc(plano(bob, 'p1'), {'participantes.bob.lidos': [1, 2]})));
await caso('bob não mexe nos dias da alice',
  assertFails(updateDoc(plano(bob, 'p1'), {'participantes.alice.lidos': [1]})));
await caso('criadora renomeia o plano',
  assertSucceeds(updateDoc(plano(alice, 'p1'), {titulo: 'Gênesis devagar'})));
// A origem é decidida na criação: planos antigos (sem o campo) continuam
// valendo, mas nem o criador a troca depois.
await caso('criadora não troca a origem do plano',
  assertFails(updateDoc(plano(alice, 'p2-biblioteca'), {origem: 'biblia'})));
await caso('criadora não acrescenta origem a plano antigo',
  assertFails(updateDoc(plano(alice, 'p2'), {origem: 'biblioteca'})));
await caso('participante não renomeia o plano',
  assertFails(updateDoc(plano(bob, 'p1'), {titulo: 'Outro nome'})));
// Revisão: o criador troca livros ou dias e grava uma revisão nova; cada
// participante zera a própria entrada ao vê-la (PlanosNaNuvem.alinharRevisao).
await caso('criadora muda os dias e grava a revisão',
  assertSucceeds(updateDoc(plano(alice, 'p1'), {dias: 5, revisao: 1700000000000})));
await caso('revisão que não é int é recusada',
  assertFails(updateDoc(plano(alice, 'p1'), {revisao: 'nova'})));
await caso('participante não grava a revisão do plano',
  assertFails(updateDoc(plano(bob, 'p1'), {revisao: 1700000000001})));
await caso('criadora zera a própria entrada na revisão nova',
  assertSucceeds(updateDoc(plano(alice, 'p1'),
    {'participantes.alice.lidos': [], 'participantes.alice.revisao': 1700000000000})));
await caso('bob zera a própria entrada e carimba a revisão',
  assertSucceeds(updateDoc(plano(bob, 'p1'),
    {'participantes.bob.lidos': [], 'participantes.bob.revisao': 1700000000000})));
await caso('revisão da entrada que não é int é recusada',
  assertFails(updateDoc(plano(bob, 'p1'), {'participantes.bob.revisao': 'x'})));
await caso('campo extra na entrada é recusado',
  assertFails(updateDoc(plano(bob, 'p1'), {'participantes.bob.lixo': 'x'})));
await caso('bob não carimba a revisão na entrada da alice',
  assertFails(updateDoc(plano(bob, 'p1'), {'participantes.alice.revisao': 1})));
await caso('entrada inteira com campo extra é recusada',
  assertFails(updateDoc(plano(bob, 'p1'),
    {'participantes.bob': {nome: 'Bob', lidos: [], revisao: 1700000000000, lixo: 'x'}})));
// [1], não []: os dias do bob já estão vazios aqui, e gravar o mesmo valor
// não muda a entrada, então a regra nem a veria.
await caso('criadora não mexe na entrada do bob junto com a revisão',
  assertFails(updateDoc(plano(alice, 'p1'),
    {revisao: 1700000000002, 'participantes.bob.lidos': [1]})));
await caso('carol entra pelo link num plano já revisado (arrayUnion, como entrar())',
  assertSucceeds(updateDoc(plano(carolDoGoogle, 'p1'), {
    'participantes.carol-google.nome': 'Carol',
    'participantes.carol-google.lidos': arrayUnion(),
  })));
await caso('criação com revisao é recusada',
  assertFails(setDoc(plano(alice, 'p8'), {...planoValido(), revisao: 1})));
await caso('bob sai do plano',
  assertSucceeds(updateDoc(plano(bob, 'p1'), {'participantes.bob': deleteField()})));
await caso('quem não criou não exclui o plano',
  assertFails(deleteDoc(plano(bob, 'p1'))));
await caso('criadora exclui o plano',
  assertSucceeds(deleteDoc(plano(alice, 'p1'))));

await caso('cria A Semana que Mudou o Mundo',
  assertSucceeds(setDoc(plano(alice, 'p14'), {
    ...planoValido(),
    titulo: 'A Semana que Mudou o Mundo',
  })));
await caso('participante entra em A Semana que Mudou o Mundo',
  assertSucceeds(updateDoc(plano(bob, 'p14'),
    {'participantes.bob': {nome: 'Bob', lidos: []}})));
await caso('participante sai de A Semana que Mudou o Mundo',
  assertSucceeds(updateDoc(plano(bob, 'p14'), {'participantes.bob': deleteField()})));
await caso('criadora não renomeia A Semana que Mudou o Mundo',
  assertFails(updateDoc(plano(alice, 'p14'), {titulo: 'Outro nome'})));
await caso('criadora não exclui A Semana que Mudou o Mundo',
  assertFails(deleteDoc(plano(alice, 'p14'))));
// O título reservado vale só para os planos da Bíblia: um plano da Biblioteca
// que chegue com o mesmo nome pode ser renomeado e excluído.
await caso('cria A Semana com origem Biblioteca',
  assertSucceeds(setDoc(plano(alice, 'p15'), {
    ...planoValido(),
    titulo: 'A Semana que Mudou o Mundo',
    origem: 'biblioteca',
  })));
await caso('criadora renomeia A Semana de origem Biblioteca',
  assertSucceeds(updateDoc(plano(alice, 'p15'), {titulo: 'Outro nome'})));
await caso('criadora exclui A Semana de origem Biblioteca', (async () => {
  await assertSucceeds(setDoc(plano(alice, 'p16'), {
    ...planoValido(),
    titulo: 'A Semana que Mudou o Mundo',
    origem: 'biblioteca',
  }));
  await assertSucceeds(deleteDoc(plano(alice, 'p16')));
})());
// A Semana de origem Bíblia, criada com o campo explícito, continua protegida.
await caso('criadora não renomeia A Semana com origem bíblia', (async () => {
  await assertSucceeds(setDoc(plano(alice, 'p17'), {
    ...planoValido(),
    titulo: 'A Semana que Mudou o Mundo',
    origem: 'biblia',
  }));
  await assertFails(updateDoc(plano(alice, 'p17'), {titulo: 'Outro nome'}));
  await assertFails(deleteDoc(plano(alice, 'p17')));
})());

// Dias escritos à mão (`diasProprios`): plano que não é uma receita de
// livros e dias, como o da série de sermões (ver PlanoDoUsuario.diasProprios
// em sveltekit/src/lib/planos.ts). `dias` tem de concordar com a lista: é o total
// que o progresso dos participantes usa para filtrar os dias lidos.
const diaEscrito = (n) => ({
  numero: n,
  titulo: `Dia ${n}`,
  descricao: 'Leitura',
  faixas: [{book: 'genesis', fromChapter: n, toChapter: n}],
});
const planoComDias = (dias) => ({
  ...planoValido(),
  dias,
  diasProprios: Array.from({length: dias}, (_, i) => diaEscrito(i + 1)),
});

await caso('cria plano com dias escritos à mão',
  assertSucceeds(setDoc(plano(alice, 'p9'), planoComDias(2))));
await caso('recusa dias escritos à mão que não é lista',
  assertFails(setDoc(plano(alice, 'p11'), {...planoValido(), diasProprios: 'x'})));
await caso('recusa dias escritos à mão com mais de 730 dias',
  assertFails(setDoc(plano(alice, 'p12'), planoComDias(731))));
await caso('recusa dias escritos à mão que divergem de dias',
  assertFails(setDoc(plano(alice, 'p13'), {...planoComDias(2), dias: 1})));
await caso('bob entra no plano de dias escritos à mão',
  assertSucceeds(updateDoc(plano(bob, 'p9'),
    {'participantes.bob': {nome: 'Bob', lidos: []}})));
await caso('participante não troca os dias escritos à mão',
  assertFails(updateDoc(plano(bob, 'p9'), {diasProprios: [diaEscrito(1)]})));
await caso('criadora não troca os dias escritos à mão sem ajustar dias',
  assertFails(updateDoc(plano(alice, 'p9'), {diasProprios: [diaEscrito(1)]})));
await caso('criadora apaga os dias escritos à mão',
  assertSucceeds(updateDoc(plano(alice, 'p9'), {diasProprios: deleteField()})));

// O Carisma é plano fixo do dono pelo título com os dias escritos à mão: um
// plano comum chamado Carisma (receita de livros e dias) segue editável.
await caso('Carisma com dias escritos à mão não é renomeado nem excluído', (async () => {
  await assertSucceeds(setDoc(plano(alice, 'p18'),
    {...planoComDias(7), titulo: 'Carisma'}));
  await assertSucceeds(updateDoc(plano(bob, 'p18'),
    {'participantes.bob': {nome: 'Bob', lidos: []}}));
  await assertSucceeds(updateDoc(plano(bob, 'p18'), {'participantes.bob': deleteField()}));
  await assertFails(updateDoc(plano(alice, 'p18'), {titulo: 'Outro nome'}));
  await assertFails(deleteDoc(plano(alice, 'p18')));
  // Apagar os dias tiraria a proteção no passo seguinte: também é negado.
  await assertFails(updateDoc(plano(alice, 'p18'), {diasProprios: deleteField()}));
})());
await caso('plano comum chamado Carisma é renomeado e excluído', (async () => {
  await assertSucceeds(setDoc(plano(alice, 'p19'), {...planoValido(), titulo: 'Carisma'}));
  await assertSucceeds(updateDoc(plano(alice, 'p19'), {titulo: 'Outro nome'}));
  await assertSucceeds(deleteDoc(plano(alice, 'p19')));
})());

// --- Firestore: planos, leitura, listagem e exclusão ------------------- //
const planoDaAlice = (id) => setDoc(plano(alice, id),
  {...planoValido(), participantes: {alice: {nome: 'Alice', lidos: [1]}}});
const consultaDeParticipante = (ctx, uid) => getDocs(query(
  collection(ctx.firestore(), 'planos'), where(`participantes.${uid}`, '!=', null)));

await caso('seed: plano da alice com bob dentro', (async () => {
  await assertSucceeds(planoDaAlice('p10'));
  await assertSucceeds(updateDoc(plano(bob, 'p10'),
    {'participantes.bob': {nome: 'Bob', lidos: [2]}}));
})());
await caso('list por participantes passa para o próprio uid',
  assertSucceeds(consultaDeParticipante(bob, 'bob')));
await caso('list por participantes devolve o plano em que participa', (async () => {
  const resultado = await consultaDeParticipante(bob, 'bob');
  if (!resultado.docs.some((d) => d.id === 'p10')) throw new Error('p10 ausente');
})());
await caso('list por participantes falha para o uid alheio',
  assertFails(consultaDeParticipante(bob, 'alice')));
await caso('list sem filtro de participante falha',
  assertFails(getDocs(collection(bob.firestore(), 'planos'))));
await caso('get de plano existente em que não participa falha',
  assertFails(getDoc(plano(carolDoGoogle, 'p10'))));
await caso('get de plano apagado devolve exists=false para quem tem login', (async () => {
  const snapshot = await assertSucceeds(getDoc(plano(bob, 'nunca-existiu')));
  if (snapshot.exists()) throw new Error('deveria não existir');
})());
await caso('get de plano apagado falha sem login Google',
  assertFails(getDoc(plano(anonimo, 'nunca-existiu'))));
await caso('delete de plano já apagado passa',
  assertSucceeds(deleteDoc(plano(bob, 'nunca-existiu'))));
await caso('delete de plano alheio existente continua falhando',
  assertFails(deleteDoc(plano(bob, 'p10'))));
await caso('delete de plano inexistente falha sem login Google',
  assertFails(deleteDoc(plano(anonimo, 'nunca-existiu'))));

// arrayUnion/arrayRemove nos dias lidos e o entrar com arrayUnion([]).
await caso('arrayUnion nos próprios lidos passa',
  assertSucceeds(updateDoc(plano(bob, 'p10'),
    {'participantes.bob.lidos': arrayUnion(3)})));
await caso('arrayRemove nos próprios lidos passa',
  assertSucceeds(updateDoc(plano(bob, 'p10'),
    {'participantes.bob.lidos': arrayRemove(2)})));
await caso('arrayUnion nos lidos da alice falha para o bob',
  assertFails(updateDoc(plano(bob, 'p10'),
    {'participantes.alice.lidos': arrayUnion(9)})));
await caso('arrayRemove nos lidos da alice falha para o bob',
  assertFails(updateDoc(plano(bob, 'p10'),
    {'participantes.alice.lidos': arrayRemove(1)})));
await caso('lidos do bob ficaram [3] após union e remove', (async () => {
  const lidos = (await getDoc(plano(bob, 'p10'))).data().participantes.bob.lidos;
  if (JSON.stringify(lidos) !== '[3]') throw new Error(JSON.stringify(lidos));
})());

await caso('seed: plano só da alice',
  assertSucceeds(planoDaAlice('p11')));
await caso('entrar com nome e arrayUnion([]) cria lidos=[] quando falta', (async () => {
  await assertSucceeds(updateDoc(plano(bob, 'p11'), {
    'participantes.bob.nome': 'Bob',
    'participantes.bob.lidos': arrayUnion(),
  }));
  const entrada = (await getDoc(plano(bob, 'p11'))).data().participantes.bob;
  if (entrada.nome !== 'Bob' || entrada.lidos.length !== 0) {
    throw new Error(JSON.stringify(entrada));
  }
})());
await caso('entrar de novo com arrayUnion([]) preserva os lidos existentes', (async () => {
  await assertSucceeds(updateDoc(plano(bob, 'p11'),
    {'participantes.bob.lidos': arrayUnion(4, 5)}));
  await assertSucceeds(updateDoc(plano(bob, 'p11'), {
    'participantes.bob.nome': 'Bob',
    'participantes.bob.lidos': arrayUnion(),
  }));
  const lidos = (await getDoc(plano(bob, 'p11'))).data().participantes.bob.lidos;
  if (JSON.stringify(lidos) !== '[4,5]') throw new Error(JSON.stringify(lidos));
})());
await caso('entrar com nome e arrayUnion([]) na entrada alheia falha',
  assertFails(updateDoc(plano(bob, 'p11'), {
    'participantes.alice.nome': 'Falsa',
    'participantes.alice.lidos': arrayUnion(),
  })));

// --- Firestore: config/recursos ----------------------------------------- //
const recursos = (ctx) => doc(ctx.firestore(), 'config', 'recursos');
const configValida = () => ({conversasAtivas: true, atualizadoEm: serverTimestamp()});

await caso('só o dono grava config/recursos',
  assertSucceeds(setDoc(recursos(dono), configValida())));
await caso('dono grava comentarioNoCapituloAtivo em config/recursos',
  assertSucceeds(setDoc(recursos(dono),
    {comentarioNoCapituloAtivo: true, atualizadoEm: serverTimestamp()}, {merge: true})));
await caso('recusa comentarioNoCapituloAtivo que não é bool',
  assertFails(setDoc(recursos(dono),
    {comentarioNoCapituloAtivo: 'sim', atualizadoEm: serverTimestamp()})));
await caso('dono grava loginAppleAtivo em config/recursos',
  assertSucceeds(setDoc(recursos(dono),
    {loginAppleAtivo: true, atualizadoEm: serverTimestamp()}, {merge: true})));
await caso('recusa loginAppleAtivo que não é bool',
  assertFails(setDoc(recursos(dono),
    {loginAppleAtivo: 'sim', atualizadoEm: serverTimestamp()})));
await caso('dono grava recursosExtrasAtivo em config/recursos',
  assertSucceeds(setDoc(recursos(dono),
    {recursosExtrasAtivo: true, atualizadoEm: serverTimestamp()}, {merge: true})));
await caso('recusa recursosExtrasAtivo que não é bool',
  assertFails(setDoc(recursos(dono),
    {recursosExtrasAtivo: 'sim', atualizadoEm: serverTimestamp()})));
await caso('dono grava interpreteAtivo em config/recursos',
  assertSucceeds(setDoc(recursos(dono),
    {interpreteAtivo: false, atualizadoEm: serverTimestamp()}, {merge: true})));
await caso('recusa interpreteAtivo que não é bool',
  assertFails(setDoc(recursos(dono),
    {interpreteAtivo: 'sim', atualizadoEm: serverTimestamp()})));
await caso('dono grava bibliotecaDivididaAtivo em config/recursos',
  assertSucceeds(setDoc(recursos(dono),
    {bibliotecaDivididaAtivo: false, atualizadoEm: serverTimestamp()}, {merge: true})));
await caso('recusa bibliotecaDivididaAtivo que não é bool',
  assertFails(setDoc(recursos(dono),
    {bibliotecaDivididaAtivo: 'sim', atualizadoEm: serverTimestamp()})));
await caso('recusa campo desconhecido em config/recursos, mesmo vindo do dono',
  assertFails(setDoc(recursos(dono), {campoInventado: 1, atualizadoEm: serverTimestamp()})));
await caso('outro e-mail não grava config/recursos',
  assertFails(setDoc(recursos(outroEmail), configValida())));
await caso('dono por Apple não grava config/recursos',
  assertFails(setDoc(recursos(donoPorApple), configValida())));
await caso('usuário comum não grava config/recursos',
  assertFails(setDoc(recursos(alice), configValida())));
await caso('anônimo não grava config/recursos',
  assertFails(setDoc(recursos(anonimo), configValida())));
await caso('usuário logado lê config/recursos',
  assertSucceeds(getDoc(recursos(alice))));
await caso('anônimo também lê config/recursos',
  assertSucceeds(getDoc(recursos(anonimo))));
await caso('dono apaga a lista antiga de convidados de config/recursos',
  assertSucceeds(setDoc(recursos(dono),
    {emailsComConversas: deleteField(), atualizadoEm: serverTimestamp()}, {merge: true})));

// --- Firestore: convidados/{email} --------------------------------------- //
const convite = (ctx, email) => doc(ctx.firestore(), 'convidados', email);
const conviteValido = () => ({criadoEm: serverTimestamp()});
const convidados = (ctx) => getDocs(collection(ctx.firestore(), 'convidados'));

await caso('dono convida um e-mail',
  assertSucceeds(setDoc(convite(dono, 'outro@example.com'), conviteValido())));
await caso('dono convida de novo o mesmo e-mail',
  assertSucceeds(setDoc(convite(dono, 'outro@example.com'), conviteValido())));
await caso('recusa convite com campo a mais',
  assertFails(setDoc(convite(dono, 'x@example.com'), {...conviteValido(), nota: 'a'})));
await caso('recusa convite com e-mail em maiúsculas',
  assertFails(setDoc(convite(dono, 'X@example.com'), conviteValido())));
await caso('convidado NÃO lê o próprio convite, só o dono e o servidor',
  assertFails(getDoc(convite(outroEmail, 'outro@example.com'))));
const comEmail = (uid, email, provedor = 'google.com') =>
  env.authenticatedContext(uid, {email, email_verified: true, firebase: {sign_in_provider: provedor}});

await caso('conta sem e-mail no token não lê o convite alheio',
  assertFails(getDoc(convite(alice, 'outro@example.com'))));
await caso('outro convidado não lê o convite alheio',
  assertFails(getDoc(convite(comEmail('vizinho', 'vizinho@example.com'),
    'outro@example.com'))));
await caso('mesmo e-mail por senha, fora dos provedores do app, não lê o convite',
  assertFails(getDoc(convite(comEmail('senha', 'outro@example.com', 'password'),
    'outro@example.com'))));
await caso('convidado Apple NÃO lê o próprio convite',
  assertFails(getDoc(convite(
    comEmail('ana', 'ana@example.com', 'apple.com'), 'ana@example.com'))));
await caso('e-mail de relay da Apple NÃO lê o convite do relay',
  assertFails(getDoc(convite(
    comEmail('ana-relay', 'ana@privaterelay.appleid.com', 'apple.com'),
    'ana@privaterelay.appleid.com'))));
await caso('e-mail em maiúsculas no token NÃO lê o convite',
  assertFails(getDoc(convite(comEmail('caixa', 'Outro@Example.com'),
    'outro@example.com'))));
await caso('conta sem convite NÃO lê o próprio caminho',
  assertFails(getDoc(convite(comEmail('vizinho', 'vizinho@example.com'),
    'vizinho@example.com'))));
await caso('anônimo não lê convite',
  assertFails(getDoc(convite(anonimo, 'outro@example.com'))));
await caso('convidado não lista os convidados',
  assertFails(convidados(outroEmail)));
await caso('anônimo não lista os convidados',
  assertFails(convidados(anonimo)));
await caso('dono lista os convidados',
  assertSucceeds(convidados(dono)));
await caso('conta comum não se convida',
  assertFails(setDoc(convite(outroEmail, 'outro2@example.com'), conviteValido())));
await caso('convidado não apaga o próprio convite',
  assertFails(deleteDoc(convite(outroEmail, 'outro@example.com'))));
await caso('dono remove o convite',
  assertSucceeds(deleteDoc(convite(dono, 'outro@example.com'))));

// --- Firestore: privado/acessoIlimitado --------------------------------- //

const acesso = (ctx) => doc(ctx.firestore(), 'privado', 'acessoIlimitado');

await caso('dono grava a lista privada de acesso ilimitado',
  assertSucceeds(setDoc(acesso(dono),
    {emailsComConversas: ['outro@example.com'], atualizadoEm: serverTimestamp()})));

await caso('dono lê a lista privada',
  assertSucceeds(getDoc(acesso(dono))));

await caso('quem pagou NÃO lê a lista privada',
  assertFails(getDoc(acesso(outroEmail))));

await caso('anônimo NÃO lê a lista privada',
  assertFails(getDoc(acesso(anonimo))));

await caso('usuário comum NÃO grava a lista privada',
  assertFails(setDoc(acesso(alice),
    {emailsComConversas: ['alice@example.com'], atualizadoEm: serverTimestamp()})));

await caso('lista de e-mails NÃO volta ao config público',
  assertFails(setDoc(recursos(dono),
    {emailsComConversas: ['outro@example.com'], atualizadoEm: serverTimestamp()},
    {merge: true})));


// --- Firestore: usuarios/{uid}, campos do contrato ---------------------- //
const mesclar = (ctx, uid, campos) => setDoc(doc(ctx.firestore(), 'usuarios', uid),
  {...campos, atualizadoEm: serverTimestamp()}, {merge: true});
const copiaValida = () => ({versao: 1, marcacoes: [], dias_lidos: []});
const planosDoUsuario = () => ({planos: [], planos_lidos: {}});
const livrosDoUsuario = () => ({versao: 1, livros: {}, destaques: []});
const lembretesValidos = () =>
  ({ativo: true, manha: 360, promessas: 360, leitura: 480, noite: 1260});

await caso('grava a própria copia',
  assertSucceeds(mesclar(alice, 'alice', {copia: copiaValida()})));
await caso('copia com a escolha do plano anual é aceita',
  assertSucceeds(mesclar(alice, 'alice', {copia: {...copiaValida(),
    plano_anual: {'2027': {plano: 'cronologico', em: 1764000000000}}}})));
await caso('copia com plano_anual que não é mapa é recusada',
  assertFails(mesclar(alice, 'alice',
    {copia: {...copiaValida(), plano_anual: 'cronologico'}})));
await caso('copia com chave extra é recusada',
  assertFails(mesclar(alice, 'alice', {copia: {...copiaValida(), extra: 1}})));
await caso('chave extra no topo do documento é recusada',
  assertFails(mesclar(alice, 'alice', {lixo: 1})));
await caso('não grava a copia do bob',
  assertFails(mesclar(alice, 'bob', {copia: copiaValida()})));
await caso('grava os próprios planos',
  assertSucceeds(mesclar(alice, 'alice', {planos: planosDoUsuario()})));
await caso('planos com chave extra são recusados',
  assertFails(mesclar(alice, 'alice', {planos: {...planosDoUsuario(), x: 1}})));
await caso('planos aceita planos_concluidos e planos_recomecados',
  assertSucceeds(mesclar(alice, 'alice', {planos: {...planosDoUsuario(),
    planos_concluidos: {p1: 1764000000000},
    planos_recomecados: {p1: 1763000000000}}})));
await caso('planos recusa chave desconhecida',
  assertFails(mesclar(alice, 'alice', {planos: {...planosDoUsuario(),
    planos_concluidos: {}, planos_pausados: {}}})));
await caso('planos_concluidos como lista é recusado',
  assertFails(mesclar(alice, 'alice', {planos: {...planosDoUsuario(),
    planos_concluidos: ['p1']}})));
await caso('planos_recomecados como número é recusado',
  assertFails(mesclar(alice, 'alice', {planos: {...planosDoUsuario(),
    planos_recomecados: 1}})));
const mapaCom = (n) => Object.fromEntries(
  Array.from({length: n}, (_, i) => [`p${i}`, 1764000000000]));
await caso('planos_concluidos com 5000 chaves é recusado',
  assertFails(mesclar(alice, 'alice', {planos: {...planosDoUsuario(),
    planos_concluidos: mapaCom(5000)}})));
await caso('planos_recomecados com 5000 chaves é recusado',
  assertFails(mesclar(alice, 'alice', {planos: {...planosDoUsuario(),
    planos_recomecados: mapaCom(5000)}})));
await caso('planos_concluidos abaixo do teto é aceito',
  assertSucceeds(mesclar(alice, 'alice', {planos: {...planosDoUsuario(),
    planos_concluidos: mapaCom(4999)}})));
await caso('planos aceita planos_apagados',
  assertSucceeds(mesclar(alice, 'alice', {planos: {...planosDoUsuario(),
    planos_apagados: {p1: 1764000000000}}})));
await caso('planos_apagados como lista é recusado',
  assertFails(mesclar(alice, 'alice', {planos: {...planosDoUsuario(),
    planos_apagados: ['p1']}})));
await caso('planos_apagados com 5000 chaves é recusado',
  assertFails(mesclar(alice, 'alice', {planos: {...planosDoUsuario(),
    planos_apagados: mapaCom(5000)}})));
await caso('não grava os planos do bob',
  assertFails(mesclar(alice, 'bob', {planos: planosDoUsuario()})));
await caso('grava a própria leitura de livros',
  assertSucceeds(mesclar(alice, 'alice', {livros: livrosDoUsuario()})));
await caso('livros com chave extra são recusados',
  assertFails(mesclar(alice, 'alice', {livros: {...livrosDoUsuario(), x: 1}})));
await caso('não grava os livros do bob',
  assertFails(mesclar(alice, 'bob', {livros: livrosDoUsuario()})));
await caso('grava os próprios lembretes',
  assertSucceeds(mesclar(alice, 'alice', {lembretes: lembretesValidos()})));
await caso('lembretes com horário fora da faixa são recusados',
  assertFails(mesclar(alice, 'alice', {lembretes: {...lembretesValidos(), manha: 1440}})));
await caso('grava os lembretes com os horários de O Intérprete',
  assertSucceeds(mesclar(alice, 'alice', {lembretes:
    {...lembretesValidos(), interpreteManha: 390, interpreteNoite: 1140}})));
await caso('horário de O Intérprete fora da faixa é recusado',
  assertFails(mesclar(alice, 'alice', {lembretes:
    {...lembretesValidos(), interpreteNoite: 1440}})));
await caso('horário de O Intérprete que não é int é recusado',
  assertFails(mesclar(alice, 'alice', {lembretes:
    {...lembretesValidos(), interpreteManha: '390'}})));
await caso('grava os lembretes com o carimbo da última mudança',
  assertSucceeds(mesclar(alice, 'alice',
    {lembretes: {...lembretesValidos(), alteradoEm: 1767000000000}})));
await caso('carimbo dos lembretes que não é int é recusado',
  assertFails(mesclar(alice, 'alice',
    {lembretes: {...lembretesValidos(), alteradoEm: 'ontem'}})));
await caso('não grava os lembretes do bob',
  assertFails(mesclar(alice, 'bob', {lembretes: lembretesValidos()})));

// --- Firestore: usuarios/{uid}.conversas ------------------------------- //
const usuario = (ctx) => doc(ctx.firestore(), 'usuarios', 'alice');
await caso('conversas como mapa passa',
  assertSucceeds(setDoc(usuario(alice),
    {conversas: {spurgeon: []}, atualizadoEm: serverTimestamp()})));
await caso('conversas como string é recusada',
  assertFails(setDoc(usuario(alice),
    {conversas: 'não é mapa', atualizadoEm: serverTimestamp()})));
await caso('conversas como lista é recusada',
  assertFails(setDoc(usuario(alice),
    {conversas: ['não', 'é', 'mapa'], atualizadoEm: serverTimestamp()})));
await caso('login fora dos provedores do app não ganha documento',
  assertFails(setDoc(doc(semGoogle.firestore(), 'usuarios', 'carol'),
    {conversas: {}, atualizadoEm: serverTimestamp()})));
await caso('conta Apple grava o próprio documento',
  assertSucceeds(setDoc(doc(ana.firestore(), 'usuarios', 'ana'),
    {conversas: {}, atualizadoEm: serverTimestamp()})));
await caso('conta Apple não grava no documento alheio',
  assertFails(setDoc(doc(ana.firestore(), 'usuarios', 'alice'),
    {conversas: {}, atualizadoEm: serverTimestamp()})));
await caso('outro usuário não grava no documento alheio',
  assertFails(setDoc(doc(bob.firestore(), 'usuarios', 'alice'),
    {conversas: {}, atualizadoEm: serverTimestamp()})));

// --- Firestore: usuarios/{uid}.consentimento --------------------------- //
// A prova do aceite da LGPD: grava uma vez, com a hora do servidor, e
// depois não troca nem sai do documento (só some no Apagar conta).
const davi = env.authenticatedContext('davi', google);
const documentoDoDavi = () => doc(davi.firestore(), 'usuarios', 'davi');
const consentimentoValido = () => ({
  em: serverTimestamp(),
  versao: '2026-12-19',
  finalidade: 'sincronizar favoritos, anotações, progresso e conversas ' +
    'entre os aparelhos da conta',
});

await caso('grava o registro de consentimento no próprio documento',
  assertSucceeds(mesclar(davi, 'davi',
    {consentimento: consentimentoValido()})));
await caso('sincronia seguinte, sem mexer no registro, continua passando',
  assertSucceeds(mesclar(davi, 'davi', {copia: copiaValida()})));
await caso('não troca o registro de consentimento já gravado',
  assertFails(mesclar(davi, 'davi', {consentimento: {
    ...consentimentoValido(), versao: '2030-01-01',
  }})));
await caso('não apaga o registro de consentimento',
  assertFails(updateDoc(documentoDoDavi(),
    {consentimento: deleteField(), atualizadoEm: serverTimestamp()})));
await caso('não reescreve o documento inteiro sem o registro',
  assertFails(setDoc(documentoDoDavi(),
    {copia: copiaValida(), atualizadoEm: serverTimestamp()})));
await caso('registro com data do relógio do cliente é recusado',
  assertFails(mesclar(bob, 'bob', {consentimento: {
    ...consentimentoValido(), em: new Date('2020-01-01T00:00:00Z'),
  }})));
await caso('registro com chave extra é recusado',
  assertFails(mesclar(bob, 'bob', {consentimento: {
    ...consentimentoValido(), extra: 1,
  }})));
await caso('registro sem finalidade é recusado',
  assertFails(mesclar(bob, 'bob', {consentimento: {
    em: serverTimestamp(), versao: '2026-12-19',
  }})));
await caso('não grava o registro de consentimento alheio',
  assertFails(mesclar(bob, 'davi',
    {consentimento: consentimentoValido()})));

// --- Firestore: lembretes (sem login, de propósito) -------------------- //
const token = 'tok' + 'x'.repeat(140);
const lembrete = {
  token, minutosManha: 360, minutosPromessas: 360, minutosLeitura: 480,
  minutosNoite: 1260, fuso: 'America/Sao_Paulo',
};
await caso('anônimo ainda registra lembrete (não pode quebrar)',
  assertSucceeds(setDoc(doc(anonimo.firestore(), 'lembretes', token), lembrete)));
await caso('lembrete com token diferente do id é recusado',
  assertFails(setDoc(doc(anonimo.firestore(), 'lembretes', 'outro'), lembrete)));

const fid = 'fid' + 'y'.repeat(20);
const lembretePorFid = {
  fid, minutosManha: 360, minutosPromessas: 360, minutosLeitura: 480,
  minutosNoite: 1260, fuso: 'America/Sao_Paulo',
};
const lembreteAnonimo = (id) => doc(anonimo.firestore(), 'lembretes', id);
await caso('lembrete por fid grava com id igual ao fid',
  assertSucceeds(setDoc(lembreteAnonimo(fid), lembretePorFid)));
await caso('lembrete por fid com id diferente do fid é recusado',
  assertFails(setDoc(lembreteAnonimo('outro-fid'), lembretePorFid)));
await caso('lembrete por fid regravado por inteiro, sem proximoEnvio, continua válido',
  assertSucceeds(setDoc(lembreteAnonimo(fid), {...lembretePorFid, minutosManha: 400})));
const lembreteComInterprete = {
  ...lembretePorFid, minutosInterpreteManha: 390, minutosInterpreteNoite: 1140,
};
await caso('lembrete com os horários de O Intérprete é aceito',
  assertSucceeds(setDoc(lembreteAnonimo(fid), lembreteComInterprete)));
await caso('lembrete com horário de O Intérprete fora da faixa é recusado',
  assertFails(setDoc(lembreteAnonimo(fid),
    {...lembreteComInterprete, minutosInterpreteManha: -1})));
await caso('lembrete com horário de O Intérprete que não é int é recusado',
  assertFails(setDoc(lembreteAnonimo(fid),
    {...lembreteComInterprete, minutosInterpreteNoite: '1140'})));
await caso('cliente não grava ultimoEnvioInterpreteManha (só a Function)',
  assertFails(setDoc(lembreteAnonimo(fid),
    {...lembreteComInterprete, ultimoEnvioInterpreteManha: '2026-12-26'})));
await caso('cliente não grava proximoEnvio (só a Function, via Admin SDK)',
  assertFails(setDoc(lembreteAnonimo(fid), {...lembretePorFid, proximoEnvio: 'x'})));
await caso('lembrete com fuso fora do formato IANA é recusado',
  assertFails(setDoc(lembreteAnonimo(fid),
    {...lembretePorFid, fuso: 'America/Sao Paulo'})));
await caso('lembrete com o plano anual escolhido é aceito',
  assertSucceeds(setDoc(lembreteAnonimo(fid),
    {...lembretePorFid, planoAnual: 'cronologico'})));
await caso('lembrete com plano anual desconhecido é recusado',
  assertFails(setDoc(lembreteAnonimo(fid),
    {...lembretePorFid, planoAnual: 'outro'})));
await caso('lista de lembretes é negada',
  assertFails(getDocs(collection(anonimo.firestore(), 'lembretes'))));
// A mescla do app preserva o proximoEnvio que a Function marcou e apaga os
// ultimoEnvio*; criar ou trocar esses campos continua proibido.
await env.withSecurityRulesDisabled(async (ctx) => {
  await setDoc(doc(ctx.firestore(), 'lembretes', fid), {
    ...lembretePorFid, proximoEnvio: serverTimestamp(),
    ultimoEnvioManha: '2026-12-29',
  });
});
await caso('mescla que preserva proximoEnvio e apaga ultimoEnvio passa',
  assertSucceeds(setDoc(lembreteAnonimo(fid),
    {...lembretePorFid, minutosManha: 400, ultimoEnvioManha: deleteField()},
    {merge: true})));
await caso('cliente não troca o proximoEnvio existente',
  assertFails(setDoc(lembreteAnonimo(fid),
    {...lembretePorFid, proximoEnvio: 'x'}, {merge: true})));
await caso('cliente não cria lembrete já com proximoEnvio',
  assertFails(setDoc(lembreteAnonimo('fid' + 'z'.repeat(20)),
    {...lembretePorFid, fid: 'fid' + 'z'.repeat(20), proximoEnvio: 'x'})));

// --- Firestore: denúncias de resposta da IA ---------------------------- //
const denunciaValida = () => ({
  uid: 'alice',
  criadoEm: serverTimestamp(),
  motivo: 'doutrina',
  detalhe: 'A referência do versículo está trocada.',
  persona: 'spurgeon',
  conversaId: 'c1',
  mensagemId: 'm2',
  pergunta: 'O que significa Gênesis 1:1?',
  resposta: 'Uma resposta gerada pela IA.',
  versao: '1.22.0',
  plataforma: 'web',
});
const denuncia = (ctx, id = 'd1') => doc(ctx.firestore(), 'denuncias', id);

await caso('denúncia com o próprio uid e os campos do contrato passa',
  assertSucceeds(setDoc(denuncia(alice), denunciaValida())));
await caso('denúncia com uid de outra conta é recusada',
  assertFails(setDoc(denuncia(bob, 'd2'), {...denunciaValida(), uid: 'alice'})));
await caso('denúncia anônima é recusada',
  assertFails(setDoc(doc(anonimo.firestore(), 'denuncias', 'd3'),
    {...denunciaValida(), uid: 'ninguem'})));
await caso('denúncia de login fora dos provedores do app é recusada',
  assertFails(setDoc(doc(semGoogle.firestore(), 'denuncias', 'd4'),
    {...denunciaValida(), uid: 'carol'})));
await caso('denúncia de conta Apple passa',
  assertSucceeds(setDoc(denuncia(ana, 'd-apple'),
    {...denunciaValida(), uid: 'ana'})));
await caso('denúncia com motivo fora da lista é recusada',
  assertFails(setDoc(denuncia(alice, 'd5'),
    {...denunciaValida(), motivo: 'qualquer coisa'})));
await caso('denúncia com campo extra é recusada',
  assertFails(setDoc(denuncia(alice, 'd6'),
    {...denunciaValida(), extra: 'x'})));
await caso('denúncia com resposta acima do teto é recusada',
  assertFails(setDoc(denuncia(alice, 'd7'),
    {...denunciaValida(), resposta: 'x'.repeat(30001)})));
await caso('denúncia não é legível pelo cliente',
  assertFails(getDoc(denuncia(alice))));
await caso('denúncias não podem ser listadas',
  assertFails(getDocs(collection(alice.firestore(), 'denuncias'))));
await caso('denúncia não pode ser alterada',
  assertFails(updateDoc(denuncia(alice), {detalhe: 'outro texto'})));
await caso('denúncia não pode ser apagada',
  assertFails(deleteDoc(denuncia(alice))));

// --- Firestore: erros (só a Function, via Admin SDK) ------------------- //
await caso('cliente não grava relatório de erro',
  assertFails(setDoc(doc(alice.firestore(), 'erros', 'e1'),
    {origem: 'dart', mensagem: 'x'})));
await caso('cliente não lê relatório de erro',
  assertFails(getDoc(doc(alice.firestore(), 'erros', 'e1'))));

// --- Firestore: jogo_saves/{uid} (saves do jogo em /jogo/) -------------- //
const saveDoJogo = (ctx, uid = 'alice') =>
  doc(ctx.firestore(), 'jogo_saves', uid);
const savesValidos = () => ({
  versao: 1,
  saves: [{capitulo: 1, modo: 'Jornada', inicio: '02/01/2027'}, null, null],
  atualizadoEm: serverTimestamp(),
});
await caso('dono grava os próprios saves do jogo',
  assertSucceeds(setDoc(saveDoJogo(alice), savesValidos())));
await caso('dono lê os próprios saves do jogo',
  assertSucceeds(getDoc(saveDoJogo(alice))));
await caso('dono atualiza os próprios saves do jogo',
  assertSucceeds(updateDoc(saveDoJogo(alice),
    {saves: [null, null, null], atualizadoEm: serverTimestamp()})));
await caso('outro usuário não lê save do jogo alheio',
  assertFails(getDoc(saveDoJogo(bob))));
await caso('outro usuário não grava save do jogo alheio',
  assertFails(setDoc(saveDoJogo(bob), savesValidos())));
await caso('anônimo não lê save do jogo',
  assertFails(getDoc(saveDoJogo(anonimo))));
await caso('anônimo não grava save do jogo',
  assertFails(setDoc(saveDoJogo(anonimo), savesValidos())));
await caso('login fora dos provedores do app não grava save do jogo',
  assertFails(setDoc(saveDoJogo(semGoogle, 'carol'), savesValidos())));
await caso('conta Apple grava os próprios saves do jogo',
  assertSucceeds(setDoc(saveDoJogo(ana, 'ana'), savesValidos())));
await caso('saves do jogo não podem ser listados',
  assertFails(getDocs(collection(alice.firestore(), 'jogo_saves'))));
await caso('save do jogo com campo extra é recusado',
  assertFails(setDoc(saveDoJogo(alice), {...savesValidos(), extra: 'x'})));
await caso('save do jogo com mais de três espaços é recusado',
  assertFails(setDoc(saveDoJogo(alice),
    {...savesValidos(), saves: [null, null, null, null]})));
await caso('save do jogo sem versão é recusado',
  assertFails(setDoc(saveDoJogo(alice),
    {saves: [null, null, null], atualizadoEm: serverTimestamp()})));
await caso('dono apaga os próprios saves do jogo',
  assertSucceeds(deleteDoc(saveDoJogo(alice))));

await env.cleanup();
console.log(falhas === 0 ? '\nTodas as regras ok.' : `\n${falhas} falha(s).`);
process.exit(falhas === 0 ? 0 : 1);
