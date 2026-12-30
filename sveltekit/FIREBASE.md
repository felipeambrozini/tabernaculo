# O que Felipe precisa fazer no Firebase, no Google Cloud e no GitHub

Para a versão SvelteKit ir ao ar em
`https://www.felipeambrozini.com.br/tabernaculo-v2/`, ao lado do Flutter
em `/tabernaculo/`. Projeto Firebase: `devocional-15815`.

## Resumo

Quase nada é novo. O domínio já é o mesmo, os secrets já existem no
GitHub e o projeto Firebase é o mesmo. Falta subir um arquivo de
workflow, rodar ele uma vez e conferir três coisas no console.

## 1. GitHub: subir o workflow

O Alfred não tem permissão para criar arquivo em `.github/workflows/`
pela integração, então este passo é seu:

1. Na branch `sveltekit`, crie o arquivo
   `.github/workflows/deploy-v2.yml` com o conteúdo que o Alfred te
   entregou em anexo.
2. Faça commit dele na branch.

Esse workflow monta os dois builds juntos, Flutter da `main` em
`/tabernaculo/` e SvelteKit da branch em `/tabernaculo-v2/`, e publica
uma vez só no mesmo site do Hosting. Ele reusa os secrets que já estão
no environment `github-pages`, incluindo `FIREBASE_SERVICE_ACCOUNT`,
as chaves web do Firebase, `AUDIO_BASE_URL`, `FCM_VAPID_KEY` e
`RECAPTCHA_V3_SITE_KEY` (como `VITE_RECAPTCHA_V3_SITE_KEY`, para o App
Check da v2). Nenhum secret novo precisa ser cadastrado: a chave da
Gemini não vai mais no build, ela é segredo da Cloud Function do proxy
das Conversas (`firebase functions:secrets:set GEMINI_API_KEY`).

## 2. GitHub: rodar a primeira vez

1. Aba **Actions** do repositório.
2. Workflow **Deploy Tabernáculo v2**.
3. **Run workflow**, na branch `sveltekit`.

Ele só roda à mão. Nada publica sozinho a partir da branch.

## 3. Firebase Console: conferir, sem criar nada

1. **Hosting**: depois da execução, o site continua sendo o mesmo, com
   uma versão nova no histórico. Se algo der errado, o rollback é ali:
   três pontos na versão anterior, **Reverter**. Isso volta o site
   inteiro, incluindo o Flutter, para como estava.
2. **Authentication, Settings, Authorized domains**: confirme que
   `www.felipeambrozini.com.br` está na lista. Como a v2 mora no mesmo
   domínio, o login com Google usa a mesma autorização do app
   atual. Nenhum domínio novo entra.
3. **Firestore e Storage**: nada muda. A v2 escreve nos mesmos
   documentos `usuarios/{uid}`, `lembretes` e `denuncias`, no mesmo
   formato do Flutter. Regras e functions não são publicadas pelo
   workflow da v2, de propósito.

## 4. Google Cloud: só se o login falhar

Se o login com Google na v2 der erro de origem ou de cliente OAuth,
confira em **Google Cloud Console, APIs e serviços, Credenciais** se o
cliente OAuth web do projeto tem `https://www.felipeambrozini.com.br`
nas origens JavaScript autorizadas. Como é o mesmo domínio do app
atual, o esperado é já estar lá e nada precisar mudar.

As Conversas da v2 chamam o mesmo proxy em Cloud Function do Flutter,
com o token da conta e o do App Check. A chave da Gemini mora só no
servidor, como segredo; nenhuma chave dela entra no ambiente da v2.

## 5. O cuidado que continua valendo

Um deploy do Hosting substitui o site inteiro. Hoje o deploy da `main`
publica só o Flutter, então um push na `main` apaga o
`/tabernaculo-v2/` até o workflow da v2 rodar de novo. Para as duas
versões conviverem de vez, o `deploy-web.yml` da `main` precisa ganhar
o mesmo passo de montar a v2. Isso é mudança na `main` e só entra com o
seu sim.

## O que não precisa fazer

- Não criar projeto Firebase novo.
- Não criar segundo site de Hosting nem subdomínio.
- Não mexer em DNS.
- Não cadastrar secret novo no GitHub.
- Não publicar regras do Firestore, do Storage nem functions por causa
  da v2.
