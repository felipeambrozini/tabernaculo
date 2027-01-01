# SvelteKit em produção

O app mora em `https://www.felipeambrozini.com.br/tabernaculo/`. O site é
publicado na Cloudflare; o Firebase (projeto `devocional-15815`) cuida de
login, Firestore, Storage e Functions. Os endereços `/tabernaculo-flutter/` e
`/` redirecionam para `/tabernaculo/`
(`hospedagem/cloudflare/_redirects`), e `/tabernaculo-v2/` só responde a página
de despedida de `legado/tabernaculo-v2/`. O código Flutter saiu em 1/1/2027 e
continua no histórico do git (o código completo está no commit `9dfdab4a`).

## Como publica

Pelo `.github/workflows/deploy-web.yml`, no push para `main`:

- `site-cloudflare` monta esta pasta com `BASE_PATH=/tabernaculo`, junta o
  build, `hospedagem/` e `legado/` e publica com `wrangler deploy`. Não espera
  os testes.
- `firebase` publica functions e as regras do Firestore e do Storage, depois
  que `regras-e-functions` passa.

Os secrets moram no environment `github-pages`: `CLOUDFLARE_API_TOKEN`,
`CLOUDFLARE_ACCOUNT_ID`, `FIREBASE_SERVICE_ACCOUNT`, as chaves web do Firebase,
`AUDIO_BASE_URL`, `FCM_VAPID_KEY`, `RECAPTCHA_V3_SITE_KEY`, `WHATSAPP_NUMERO` e
`EMAIL_DE_CONTATO`, que o build recebe como `VITE_*`. A chave da Gemini não vai
no build: é segredo da Cloud Function do proxy das Conversas
(`firebase functions:secrets:set GEMINI_API_KEY`).

## PWA e lembretes

O manifesto mantém o `id`, o `scope` e o `start_url` relativos de antes da
transição, então o PWA instalado em `/tabernaculo/` atualiza sem reinstalar. O
worker antigo (`firebase-messaging-sw.js` nesse escopo) atualiza para o de
despedida de `legado/tabernaculo/`, que apaga o cache antigo, se desregistra e
recarrega o app, que registra o `service-worker.js` dele no mesmo escopo.

Os cadastros de lembrete usam um app Firebase secundário só para a mensageria
(nome interno `tabernaculo-v2`, mantido para não trocar o FID).

## Voltar atrás

Reverter o commit (`git revert`) e fazer um novo push: o workflow publica de
novo o site, as functions e as regras.
