# Lançamento público (1º de janeiro de 2027)

O público do lançamento é a web e o PWA em
`https://www.felipeambrozini.com.br/tabernaculo/`, publicado na Cloudflare. Não
há aplicativo em loja. O código Flutter saiu em 1/1/2027 e continua no
histórico do git (o código completo está no commit `9dfdab4a`).

Este arquivo separa o que já está no código do que depende de console ou DNS.
A última seção lista o roteiro de virada.

## Pronto no código

- **Offline no PWA.** Um service worker
  (`sveltekit/src/service-worker/index.ts`) cuida do cache offline e do push do
  lembrete. O `install` guarda o app, as fontes, os ícones, os manifestos e as
  páginas principais; textos e capas entram em cache quando são abertos, ou
  pelo botão de textos offline nos Ajustes. Navegação é rede primeiro e cai na
  cópia guardada.
- **PWA e SEO.** Os manifestos em `sveltekit/static/` trazem `id`, `scope`,
  `lang`, `dir`, `start_url` e `categories`; `sveltekit/src/app.html` tem
  `lang="pt-BR"` e Open Graph. `robots.txt`, `sitemap.xml` e `llms.txt` saem de
  `hospedagem/` para a raiz do domínio. Sobre, FAQ, Privacidade e Termos são
  pré-renderizados, e o Worker serve o HTML próprio de cada um. A página de
  links do Felipe sobe em `/links` (`hospedagem/links/`).
- **Portão de 18 anos.** A tela de Conversas pede a declaração antes do chat;
  ela fica por aparelho/navegador (`tabernaculo:maior-de-idade`) e não sobe
  para a nuvem.
- **Denúncia de resposta da IA.** "Denunciar resposta" nas falas das personas
  grava `denuncias/{id}` (create-only, uid da própria conta) com pergunta,
  resposta, motivo e detalhe opcional, sem e-mail nem nome no texto.
- **Relatórios de erro.** O app não envia nenhum hoje. A Function
  `registrarErro`, a rota `/tabernaculo/api/erro` no Worker e o TTL de 90 dias
  (campo `expiraEm`, ligado no console) seguem no ar (SECURITY.md, 2.4). Sem
  Sentry e sem Analytics.
- **Licenças.** Sobre → "Licenças de código aberto" lista os pacotes npm e a
  OFL das fontes Cinzel e Montserrat.
- **Cache e cabeçalhos.** `hospedagem/cloudflare/_headers`: o app sob
  `/tabernaculo/` sem cache no navegador (`no-cache`) e os cabeçalhos de
  segurança (`nosniff`, CSP de frame-ancestors, HSTS, Referrer-Policy,
  Permissions-Policy).
- **Testes.** No CI, só os das regras no emulador e os das Functions, que
  seguram a publicação no Firebase, não a do site na Cloudflare. Os do app
  (`npm run check`, `npm test`, `npm run build` em `sveltekit/`) são manuais.

## Depende de console ou DNS (fora do repositório)

Estes itens não se resolvem em código e precisam ser feitos à mão antes ou
depois da virada:

1. **DNS e domínio.** O `felipeambrozini.com.br` e o `www` respondem pela
   Cloudflare (conferido em 1/1/2027), e `/` redireciona para `/tabernaculo/`
   (`hospedagem/cloudflare/_redirects`).
2. **OAuth consent screen.** Feito (conferido em 10/12/2026): o app já está
   publicado, e contas fora da lista de testadores entram com Google.
3. **Firestore: PITR, backup e proteção contra exclusão.** Feito (conferido em
   27/11/2026): point-in-time recovery ligado (7 dias), backup diário com
   retenção de 7 dias e `deleteProtectionState` ligado. Nada disso tem
   configuração no repositório.
4. **Permissão do service account do deploy.** Já concedido neste projeto
   (19/11/2026): **Cloud Functions Admin**
   (`roles/cloudfunctions.admin`) na conta de serviço de
   `FIREBASE_SERVICE_ACCOUNT`. Publicar a primeira Function HTTPS pública
   (`registrarErro`, `invoker: public`) exige
   `cloudfunctions.functions.setIamPolicy`, que o papel usado para Hosting e
   Firestore não dá. Num projeto novo, conceder antes do primeiro deploy.
5. **Orçamento e cotas.** Alertas de orçamento no Cloud Billing (alerta só
   avisa, não corta o gasto) e teto de cota para a Gemini API. A chave da
   Gemini é segredo da Cloud Function; o teto de cota é o limite de fundo.
   No console, Gemini API → Cotas e limites do sistema → "Generate content
   requests per model", por dia e por minuto, no modelo
   `gemini-3.5-flash-lite`. Teto aplicado em 27/11/2026 nos três níveis
   pagos: 2.000 pedidos por dia, 60 por minuto e 300 mil tokens de entrada
   por minuto (a variante "prio", que o app não usa, com 100/dia, 10/min e
   100 mil tokens/min). Trocar de modelo exige repetir o teto no novo. A
   Function de erro já tem `maxInstances: 10` e limite de taxa por instância.
   Alerta de orçamento feito (conferido em 10/12/2026).
6. **Restrições das chaves.** A chave web do Firebase é restrita por
   referenciador (conferido em 27/11/2026). Depois da virada, revisar no
   console se o site de produção e `localhost` continuam na lista.
7. **Teste em aparelho real.** iPhone (Safari, instalar na tela de início e
   push) e Android (Chrome), com rede instável e offline. Feito em 10/12/2026
   com o app anterior: repetir com o SvelteKit e depois de mudança no service
   worker.
8. **Search Console e Bing Webmaster Tools.** Feito (conferido em
   10/12/2026): domínio verificado nos dois e `sitemap.xml` enviado. O índice
   do Bing é o que o ChatGPT e o Copilot usam. Nenhum dos dois põe rastreio
   no visitante. Depois da virada, pedir a indexação de `/faq` nos dois.

## Roteiro de virada

1. Confirmar os itens de console/DNS acima.
2. Rodar localmente `npm run check && npm test && npm run build` em
   `sveltekit/`, `npm --prefix functions test` e `npm --prefix test_regras
   test`.
3. Fazer o push para `main`: o `deploy-web.yml` publica o site na Cloudflare e
   as functions e regras no Firebase.
4. Abrir o site publicado no celular: instalar como app, abrir um capítulo,
   ativar o modo avião e reabrir a mesma leitura.
5. Divulgar o link público.
