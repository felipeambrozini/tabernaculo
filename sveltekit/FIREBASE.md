# SvelteKit em produção

Transição feita em 30/12/2026, com o ok do Felipe depois da validação:
o SvelteKit mora em `https://www.felipeambrozini.com.br/tabernaculo/` e
o Flutter em `https://www.felipeambrozini.com.br/tabernaculo-flutter/`.
O endereço de teste `/tabernaculo-v2/` acabou: só responde a página de
despedida de `legado/tabernaculo-v2/`, que leva ao mesmo caminho em
`/tabernaculo/` e desregistra o worker antigo. Projeto Firebase:
`devocional-15815`, o mesmo dos dois apps.

## Como publica

Um deploy só, pelo `.github/workflows/deploy-web.yml` da `main`: monta o
Flutter com `--base-href /tabernaculo-flutter/`, monta o SvelteKit desta
pasta com `BASE_PATH=/tabernaculo`, copia os dois para o mesmo `public/`
e publica functions, hosting e regras juntos. Um deploy do Hosting
substitui o site inteiro, então nunca publicar um app sem o outro.

Os secrets são os mesmos do environment `github-pages`, incluindo
`FIREBASE_SERVICE_ACCOUNT`, as chaves web do Firebase, `AUDIO_BASE_URL`,
`FCM_VAPID_KEY` e `RECAPTCHA_V3_SITE_KEY` (como
`VITE_RECAPTCHA_V3_SITE_KEY`, para o App Check). A chave da Gemini não
vai no build: é segredo da Cloud Function do proxy das Conversas
(`firebase functions:secrets:set GEMINI_API_KEY`).

## PWA e lembretes na troca

O manifesto do SvelteKit tem o mesmo `id`, `scope` e `start_url`
relativos do Flutter, então o PWA instalado em `/tabernaculo/` atualiza
para o SvelteKit sem reinstalar. O worker antigo do Flutter
(`firebase-messaging-sw.js` nesse escopo) atualiza para o de despedida
de `legado/tabernaculo/`, que apaga o cache offline do Flutter, se
desregistra e recarrega já no SvelteKit, que registra o
`service-worker.js` dele no mesmo escopo.

Os cadastros de lembrete continuam separados: o SvelteKit usa um app
Firebase secundário só para a mensageria (nome interno
`tabernaculo-v2`, mantido para não trocar o FID) e o Flutter o app
padrão. Sem isso os dois, na mesma origem, dividiam o mesmo FID e um
desfazia o cadastro do outro.

## Voltar atrás

O Hosting tem histórico de versões no console do Firebase: três pontos
na versão anterior, **Reverter**, volta o site inteiro ao estado de
antes da transição, Flutter em `/tabernaculo/` incluído. Regras e
functions voltam com `git revert` do commit da transição e um novo push.

## O que não precisa fazer

- Não criar projeto Firebase novo nem segundo site de Hosting.
- Não mexer em DNS nem cadastrar secret novo no GitHub.
- Não publicar regras ou functions à mão por causa da troca de endereço:
  o workflow publica tudo junto.

## Login no domínio próprio

O `authDomain` é `www.felipeambrozini.com.br`, para a sessão do Auth
não virar armazenamento de terceiros. Por isso o popup e o iframe do
login pedem `/__/auth/handler` e `/__/auth/iframe` neste domínio.
Quem servia esse caminho era o Firebase Hosting; com o site na
Cloudflare, o worker em `hospedagem/cloudflare/worker.js` repassa
`/__/auth/*` para `devocional-15815.firebaseapp.com`, sem seguir o
redirecionamento para o provedor. Sem esse repasse o login com Google
cai em 404. A CSP em `hospedagem/cloudflare/_headers` mantém `'self'`
no `frame-src` pelo mesmo motivo.

## Jogo em /jogo/ no mesmo projeto

O jogo Spurgeon: A Espada e a Colher de Pedreiro, em `/jogo/` no mesmo
domínio, usa este mesmo projeto Firebase (`devocional-15815`) para login
com Google e saves na conta: mesma conta do Tabernáculo, coleção própria
`jogo_saves/{uid}` nas regras, só o dono lê e grava, sem listagem. O jogo
nunca toca em `usuarios/{uid}` e o Tabernáculo nunca toca em
`jogo_saves/{uid}`. A config pública do jogo é gerada no deploy, dos
mesmos secrets do app, sobrescrevendo o `conta-config.js` do repo do jogo
(que vai com a apiKey vazia; sem ela o jogo roda com saves só no
aparelho). O domínio autorizado é o mesmo do Tabernáculo,
`www.felipeambrozini.com.br`, e o repasse de `/__/auth/*` acima serve os
dois. A CSP do jogo, só na rota `/jogo/` no worker, libera o SDK do
gstatic e os googleapis do Auth e do Firestore.
