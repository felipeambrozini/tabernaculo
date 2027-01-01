# Política de Segurança

Este documento descreve as diretrizes e práticas de segurança aplicadas ao
projeto **Tabernáculo**, incluindo o processo para reporte de vulnerabilidades,
arquitetura de proteção de dados e gestão de segredos.

---

## 1. Versões Suportadas

Apenas a versão mais recente em produção, o app web em
`https://www.felipeambrozini.com.br/tabernaculo/` (publicado na Cloudflare, com
Functions e regras no Firebase), recebe atualizações de segurança.

| Plataforma | Suporte a Correções de Segurança |
| :--- | :--- |
| Web e PWA | :white_check_mark: Suportado (Versão Atual) |
| Aplicativos nativos antigos e builds não oficiais | :x: Não suportado |

O código Flutter saiu do repositório em 1/1/2027 e continua no histórico do git
(o código completo está no commit `9dfdab4a`).

---

## 2. Arquitetura de Segurança e Privacidade de Dados

O aplicativo foi projetado com o princípio de exposição mínima de dados e
processamento prioritariamente local. Os pontos em que algo sai do aparelho
estão descritos abaixo: a sincronia da conta (2.3), o cadastro do lembrete
diário (2.2 e 3.4), o chat com IA, que fala com a API Gemini (2.5), e as
denúncias de resposta (2.6). O app não envia relatório de erro hoje (2.4).

### 2.1 Ausência de Cookies, Publicidade e SDKs de Terceiros

O aplicativo **não grava cookie próprio**, não tem anúncio, não vende nem
compartilha dados com terceiros para fins de publicidade e **não usa SDK de
terceiros para monitoramento nem Analytics**. "Relatar um problema" (Sobre)
abre o WhatsApp com a mensagem já preenchida, sem versão do app. As
preferências e o progresso ficam no `localStorage`, os textos e áudios para uso
sem rede no Cache Storage e a sessão do Firebase Auth no `IndexedDB`:
armazenamento necessário ao funcionamento, sob o domínio do próprio app. O
único terceiro que pode gravar cookie é o reCAPTCHA v3 do App Check (ver 3.3),
para separar o app de scripts, sem finalidade de rastreamento nem de anúncio; a
política de privacidade o declara. Por isso não há banner de cookies.

O que há é o consentimento da LGPD para os dados sensíveis da conta (favoritos,
anotações, progresso, planos e conversas revelam convicção religiosa). O diálogo
aparece antes do primeiro login no aparelho (`FolhaDeEntrar.svelte`) e, para
quem já tinha a sessão aberta sem o registro local, ao abrir o app
(`PortoesDaConta.svelte`); recusar ali sai da conta. Nesse segundo caso, se o
documento da conta já traz o aceite, o aparelho o herda sem perguntar. Sem a
marca local, a sincronia automática do documento da conta não começa
(`sincronizar`, em `sveltekit/src/lib/conta.ts`). As gravações de plano
compartilhado não conferem essa marca: dependem de a sessão existir só depois do
diálogo.

### 2.2 Armazenamento Local

Progresso de leitura, anotações e versículos favoritos ficam no `localStorage`
do navegador. Sem conta dá para ler o app inteiro, e a leitura não sai do
aparelho. A gravação remota sem conta é opcional: ao ligar o lembrete diário, o
app grava em `lembretes/{fid}` o identificador da instalação do Firebase (FID),
os seis horários escolhidos, o plano anual e o fuso horário, para a Cloud
Function saber quando mandar o push (ver 2.3 e 3.4); desligar o lembrete apaga
o documento.

### 2.3 Sincronização na Nuvem e Autenticação

- **Login:** Google e Apple (a opção Apple fica atrás do interruptor
  `loginAppleAtivo`, desligado por padrão), sempre com `signInWithPopup`,
  inclusive no navegador do celular. A reautenticação usa
  `reauthenticateWithPopup` com o provedor da sessão.
- **Segurança no Firestore:** Os dados da conta (cópia de favoritos, notas,
  progresso e última leitura da Bíblia, conversas, horários do lembrete, planos,
  leitura da Biblioteca e uso das Conversas) ficam num único documento por
  usuário,
  `usuarios/{uid}`. Os planos compartilhados e o cadastro do lembrete moram em
  coleções à parte, com regras
  próprias (abaixo).
- **Regras de Acesso (`firestore.rules`, publicadas pelo CI a cada push na
  `main`):** o padrão do Firestore nega tudo, e cada coleção abre só o
  necessário:
  - `usuarios/{uid}`: só o dono lê, cria, altera e apaga, com
    `request.auth.uid == uid` e login por um dos provedores do app, Google ou
    Apple (`sign_in_provider in ['google.com', 'apple.com']`). Toda escrita
    passa ainda por validação de esquema: só os campos do contrato (`copia`,
    `conversas`, `lembretes`,
    `planos`, `livros`, `usoDasConversas`, `consentimento`, `atualizadoEm`),
    com tipos e tetos de
    tamanho. O `usoDasConversas` guarda as personas cuja mensagem grátis já
    foi usada e a preferência de menu, com ids conhecidos e lista de usadas
    que só cresce: as regras recusam a remoção de uma persona da lista e a
    saída do campo do documento. O `consentimento` é a prova do aceite da
    LGPD (hora do servidor,
    versão dos textos e finalidade), gravado uma vez só: as regras exigem a
    hora do servidor na gravação e não deixam trocar nem apagar o campo, que
    só some com o documento no Apagar conta.
  - `planos/{planoId}` (planos compartilhados): exige um dos provedores do
    app. Qualquer participante lê o documento inteiro, inclusive o **nome e os
    dias lidos dos outros participantes**, que é o que mostra o progresso de
    todos. Cada um
    escreve só a própria entrada (entrar, marcar dias, sair); só o criador edita
    título, livros, dias e devocionais ou apaga o plano. Quem tem o link (o id
    do plano) pode se incluir como participante e, daí em diante, lê o plano.
  - `config/recursos` (interruptores do painel admin): leitura (`get`) pública,
    sem login, porque o gating precisa funcionar antes de qualquer login; listar
    é negado; só o dono (e-mail da conta Google mais provedor Google) escreve,
    com esquema validado. Não guarda dado de usuário. A Apple fica fora de
    propósito: o painel é a conta do dono.
  - `convidados/{email}` (convidados do chat sem limite): cada conta lê só o
    próprio convite, por Google ou Apple (o convite é o e-mail verificado,
    inclusive o de relay de quem esconde o endereço na Apple); só o dono
    lista, cria e apaga. Ter o convite dispensa a mensagem grátis; sem ele, a
    conta tem uma mensagem grátis por persona.
  - `lembretes/{fid}` (cadastro do lembrete diário): **sem login**, porque o
    lembrete não pede conta. O id é o FID da instalação (documentos legados usam
    o token FCM). O app grava só `fid`, `minutosManha`, `minutosPromessas`,
    `minutosLeitura`, `minutosNoite`, `minutosInterpreteManha`,
    `minutosInterpreteNoite`, `planoAnual` e `fuso`; os campos de
    controle de envio (`ultimoEnvio*`, `proximoEnvio`) são gravados pela Cloud
    Function via Admin SDK; o cliente só pode mantê-los intactos ao mesclar
    o cadastro, ou apagá-los, nunca criar nem trocar o valor. Qualquer
    cliente pode criar ou alterar um documento de formato válido e ler ou
    apagar um documento pelo id (`get`,
    `delete: if true`), mas listar a coleção é negado: só quem já conhece o
    identificador alcança o documento, e o pior abuso é reagendar o lembrete
    daquela instalação. Nenhum dado de conta ou de leitura passa por aqui.
  - `denuncias/{id}` (denúncia de resposta da IA): só cria, e só com login
    Google ou Apple e `uid` igual ao da conta. O contrato aceita motivo de uma
    lista fixa, a persona, os ids de conversa e mensagem, a pergunta, a
    resposta, o detalhe e a versão, com tetos de tamanho (20.000 e 30.000
    caracteres para pergunta e resposta). Ler, alterar e apagar é negado ao
    cliente: quem revisa é o dono, pelo Admin SDK/console.
  - `erros/{hash}` (relatório de erro, ver 2.4): leitura e escrita negadas ao
    cliente. Só a Function `registrarErro` grava, com o Admin SDK, agregando
    por hash.
- **Regras do Storage (`storage.rules`):** `/audio/**` (os MP3 pré-gerados da
  leitura em voz alta) tem leitura pública e escrita negada ao app; o resto do
  bucket fica no padrão, que nega tudo.
- **Sincronização e exclusão:** A remoção de dados locais não apaga registros
  na nuvem, porque a sincronização funde os dois lados (*merge*). "Apagar conta
  e dados", no Perfil, apaga o documento `usuarios/{uid}`, a própria conta e a
  cópia do navegador, e tenta tirar a conta dos planos compartilhados; se essa
  saída falhar, o restante é apagado mesmo assim e a entrada no plano fica.

### 2.4 Relatórios de Erro

O app não tem SDK de terceiros de reporte nem de medição e, hoje, **não envia
relatório de erro**: nada em `sveltekit/src` chama o canal abaixo, que continua
no ar no servidor.

- **Destino e limites:** POST em `/tabernaculo/api/erro`, que o Worker
  (`hospedagem/cloudflare/worker.js`) repassa à Function `registrarErro`
  (`invoker: public`, `maxInstances: 10`). Ela grava em `erros/{hash}` com
  `FieldValue.increment(1)`, recusa corpo acima de 32 KB, recorta e rejeita o
  que estiver fora do contrato (`functions/src/erro.ts`), descarta a query
  string da URL e aplica um limite de taxa por instância, com o hash do IP só
  em memória.
- **Leitura:** só o dono, pelo console/Admin SDK; o cliente não tem acesso à
  coleção.
- **Retenção:** cada gravação põe `expiraEm` 90 dias depois da ocorrência
  (`expiracaoDoErro` em `functions/src/erro.ts`), e a política de TTL do
  Firestore no campo `expiraEm` do grupo `erros` apaga o documento depois
  dessa data. Falha que continua acontecendo empurra a data; a que parou sai
  90 dias depois da última vez, como a política de privacidade promete. A
  política de TTL mora no console (ligada em 27/11/2026), não no repositório.
  As denúncias não têm TTL: o dono apaga cada uma depois de revisar.

### 2.5 Conversas com IA (Gemini)

Quando o chat está ligado (`conversasAtivas` em `config/recursos`) e a conta
está logada, cada mensagem vai do navegador ao proxy das Conversas em Cloud
Function (`functions/src/proxy_conversas.ts`), com o token da conta e o do App
Check (`cabecalhosDoProxy` em `sveltekit/src/lib/conta.ts`). A chave da Gemini
mora no servidor, como segredo do Secret Manager, e não vai no build do app. O
proxy confere conta, App Check, interruptor, quem conversa sem limite e a
mensagem grátis da persona, fixa modelo e teto de tokens, e só então chama a
API Gemini do Google. Junto com a mensagem nova seguem as falas mais recentes
daquela conversa e a instrução de sistema da persona; o proxy não guarda
pergunta nem resposta. O processamento da resposta é do Google, nos termos da
Gemini API (plano pago por uso). Fora o Firebase da própria conta (2.3), esse é
o único serviço que recebe texto escrito pelo leitor; quem não usa o chat não
envia nada a ele.

Toda conta tem uma mensagem grátis para cada persona; o dono e os convidados
em `convidados/{email}` conversam sem limite. O registro das mensagens grátis
usadas (`usoDasConversas` em `usuarios/{uid}`, ver 2.3) sobe para a conta como
o histórico e é relido do servidor antes de cada pergunta, para um segundo
aparelho não render outra mensagem grátis. Quem esgota a mensagem grátis vê o
link "Falar no WhatsApp" para o número do Felipe (`VITE_WHATSAPP_NUMERO`); o
número vem do ambiente do build, nunca do repositório, e sem ele o link não
aparece. O
limite é aplicado no servidor, pelo proxy: a mensagem grátis é reservada
antes da chamada e confirmada só quando a resposta chega com texto e sem
bloqueio, então falha e queda no meio não a gastam, e duas chamadas
simultâneas não passam as duas. A reserva vive em
`reservasDasConversas/{uid}`, coleção sem regra de cliente, só do Admin
SDK. O teto de cota e o alerta de faturamento no console (ver LAUNCH.md)
seguem como limite de fundo contra abuso de conta convidada.

O chat é restrito a maiores de 18 anos: a tela de Conversas não mostra
histórico nem campo de mensagem sem a declaração de idade
(`tabernaculo:maior-de-idade`), feita uma vez por aparelho/navegador. É
autodeclaração documentada no aviso, não prova de idade.

### 2.6 Denúncias de Resposta da IA

Cada resposta das personas tem "Denunciar resposta". Ao enviar, o app grava
`denuncias/{id}` com a pergunta que antecedeu (se ainda estiver no histórico), a
resposta, o motivo escolhido (`inadequada`, `doutrina`, `fora_do_tema`,
`outro`), o detalhe opcional, a persona, os ids de conversa e mensagem, a versão
(hoje o texto fixo `sveltekit`) e a plataforma (`web`). O `uid` do documento é o
da conta que denunciou e as regras exigem que seja igual ao `request.auth.uid`;
o e-mail e o nome não entram no texto. A denúncia serve só para o mantenedor
revisar conteúdo e funcionamento do chat: não é pública, não é lida por outros
usuários e não altera a conversa.

---

## 3. Gestão de Chaves de API e Segredos

### 3.1 Injeção de Variáveis em Tempo de Compilação

As chaves e parâmetros dos serviços não ficam escritos no código: chegam no
build como variáveis `VITE_*` (GitHub Secrets no CI, ver
`.github/workflows/deploy-web.yml`) e são lidas por `import.meta.env`. Todas vão
para o JavaScript publicado, então são públicas por desenho (ver 3.2). Sem as
chaves do Firebase, o app funciona sem conta.

- `VITE_FIREBASE_API_KEY`, `VITE_FIREBASE_AUTH_DOMAIN`,
  `VITE_FIREBASE_PROJECT_ID`, `VITE_FIREBASE_STORAGE_BUCKET`,
  `VITE_FIREBASE_MESSAGING_SENDER_ID`, `VITE_FIREBASE_APP_ID`
- `VITE_FIREBASE_VAPID_KEY` (chave pública do Web Push, para o lembrete)
- `VITE_AUDIO_BASE_URL` (origem dos MP3 pré-gerados da leitura em voz alta)
- `VITE_RECAPTCHA_V3_SITE_KEY` (App Check, ver 3.3)
- `VITE_EMAIL_DE_CONTATO` (canal da política de privacidade e dos termos para
  pedidos sobre os dados)
- `VITE_WHATSAPP_NUMERO` (destino de "Relatar um problema" em Sobre e do link
  "Falar no WhatsApp" em Conversas, depois de a mensagem grátis acabar; vazio
  esconde os dois itens)
- `VITE_BASE_PATH` (prefixo do site, `/tabernaculo`)

A chave da Gemini não vai no cliente: ela mora como segredo da Cloud Function
do proxy das Conversas (`GEMINI_API_KEY` no Secret Manager, ver 2.5). As
antigas chaves de Gemini e de Text-to-Speech por plataforma, que o build não
lê, devem ser apagadas no Google Cloud Console e nos Secrets do GitHub, depois
de conferir que nenhuma delas é o valor atual do segredo `GEMINI_API_KEY`. Os
convidados do chat sem limite moram no Firestore, um documento por conta em
`convidados/{email}`, e o painel admin (`/admin`, só o dono) os edita sem
reimplantar: nenhum convidado fica versionado no repositório. Cada conta lê
apenas o próprio convite, e só o dono lista a coleção: a lista não fica em
`config/recursos` porque esse documento tem leitura pública.

### 3.2 Proteção de Chaves Públicas

Conforme a arquitetura padrão para aplicações no lado do cliente, as chaves do
Firebase e do Google Cloud presentes no build são públicas por desenho. A
segurança dos serviços é assegurada por:

1. **Restrição de Origem no Google Cloud Console:** a chave de API da Web é
   restrita por referenciador HTTP ao site de produção e a `localhost`, para o
   desenvolvimento. Essa configuração mora no Google Cloud Console e não é
   verificável pelo repositório.
2. **Chave da Gemini só no servidor:** a chave paga do chat é segredo da Cloud
   Function do proxy (2.5), e o proxy exige conta logada, App Check válido e a
   cota da conta antes de usá-la. As restrições da própria chave moram no
   console. Cota diária e alerta de faturamento no projeto seguem como limite
   de fundo.
3. **Regras do Banco de Dados:** O acesso aos dados no Firestore independe da
   chave de API, sendo controlado integralmente pelas regras de segurança do
   Firebase (`firestore.rules` e `storage.rules`, ver 2.3).

### 3.3 Firebase App Check

Além da chave, o cliente obtém do Firebase App Check um token que atesta que o
pedido vem do próprio aplicativo, e não de um cliente forjado com a mesma chave
pública copiada do bundle. A atestação é por reCAPTCHA v3, com renovação
automática do token (`carregar`, em `sveltekit/src/lib/conta.ts`), e sem
`VITE_RECAPTCHA_V3_SITE_KEY` no build o App Check nem é ativado. O token vai nos
pedidos ao Firebase e, num cabeçalho próprio, no pedido ao proxy das Conversas,
que o exige e o verifica no servidor.

**Fora o proxy das Conversas, o repositório garante só a atestação do lado do
cliente.** Se um pedido ao Firestore sem token válido é recusado depende da
imposição (*enforcement*) do App Check, ligada por serviço no console do
Firebase, configuração que não fica no repositório e não é verificável por ele.
As regras não checam `request.app` em coleção nenhuma: em `usuarios`, `planos`,
`config` e `convidados` a proteção é o login Google ou Apple e o dono do
documento; em `lembretes` o próprio `firestore.rules` registra o App Check como
opcional de propósito. Por isso o App Check deve ser lido como camada
adicional, não como barreira garantida: a barreira que o repositório garante
são as regras (2.3).

Sem a chave no build, a sincronia e o login seguem sem token, e só o chat deixa
de funcionar. Se a imposição estiver ligada no console para um serviço, os
pedidos sem token são recusados até a configuração ser concluída.

### 3.4 Lembrete Diário por Push

Uma Cloud Function agendada (`functions/src/index.ts`, `enviarLembretes`) lê a
coleção `lembretes` do Firestore a cada minuto e envia push via FCM; o
documento é identificado pelo FID da instalação (o token FCM só permanece nos
documentos gravados antes da migração) e é gravado sem login (regras em 2.3).
O navegador pede a permissão de notificação quando a pessoa liga o lembrete, e
o service worker (`sveltekit/src/service-worker/index.ts`) exibe o aviso. Não há
reserva local.

---

## 4. Segurança do Pipeline de Integração e Implantação (CI/CD)

- **Cabeçalhos de Segurança:** `hospedagem/cloudflare/_headers` define
  `X-Content-Type-Options: nosniff`,
  `Referrer-Policy: strict-origin-when-cross-origin`, `Permissions-Policy`
  negando geolocalização, câmera, microfone, pagamento e USB,
  `Content-Security-Policy: frame-ancestors 'none'` (proteção contra
  *clickjacking*) e `Strict-Transport-Security`.
- **Fixação de Commit SHA no GitHub Actions:** as ações usadas no deploy
  (`.github/workflows/deploy-web.yml`) estão fixadas pelo SHA completo do
  *commit*. As ferramentas `wrangler` (só a versão maior) e `firebase-tools`
  não estão travadas numa versão exata.
- **O que o CI confere antes de publicar:** o job `firebase` (functions, regras
  do Firestore e do Storage) só começa depois que `regras-e-functions` passa:
  testes das regras no emulador (`test_regras`) e build e testes das Functions.
  O job `site-cloudflare`, que publica o site, não espera esses testes, e o
  workflow não roda `npm run check` nem `npm test` do SvelteKit.
- **Segredos do Repositório:** as chaves de produção são gerenciadas pelos
  *GitHub Secrets* (environment `github-pages`), incluindo o token da
  Cloudflare e a conta de serviço `FIREBASE_SERVICE_ACCOUNT`.
- **Job agendado do lembrete diário:** não é um workflow do GitHub Actions, é a
  Cloud Function `enviarLembretes`, publicada pelo job `firebase`.

---

## 5. Reportando uma Vulnerabilidade

Caso você identifique uma falha de segurança, vulnerabilidade de exposição de
dados ou comportamento inadequado no aplicativo, pedimos que faça o reporte de
maneira responsável.

### Como Reportar

**Não abra uma issue pública no GitHub para reportar vulnerabilidades de
segurança.**

Em vez disso, utilize o recurso de **Security Advisories** na guia de segurança
do repositório no GitHub ou entre em contato diretamente com o mantenedor do
projeto.

Ao enviar o relatório, inclua:

1. Descrição clara da vulnerabilidade ou falha encontrada.
2. Passos detalhados para reprodução do problema.
3. Cenário e impacto potencial de exploração.
4. Sugestões de correção, caso possua.

### Prazos de Resposta

- **Confirmação do Recebimento:** Até 48 horas úteis.
- **Análise e Validação:** Até 5 dias úteis.
- **Aplicação da Correção:** As correções validadas serão aplicadas
  prioritariamente no pipeline e publicadas em produção assim que homologadas.
