# Tabernáculo em SvelteKit (branch experimental)

Fatia vertical da migração do PWA de Flutter para SvelteKit, feita para ver
como o Tabernáculo ficaria substituindo o Flutter na web. Não é paridade
total e não substitui o app atual.

## Como rodar

```powershell
cd sveltekit
npm install
npm run dev
```

Para gerar a versão estática e conferir os tipos:

```powershell
npm run check
npm run build
npm run preview
```

O script `scripts/preparar-dados.mjs` roda antes de `dev`, `build` e
`check`. Ele copia os textos reais de `../assets` para `static/dados`
(pasta ignorada pelo Git) e gera `src/lib/gerado/canon.json`,
`catalogo.json` e `cronograma.json`. Os textos continuam morando só em
`assets/`, como no Flutter, sem duplicação no repositório.

## O que entrou

- Hoje, com a leitura do plano, o devocional do período e a promessa do dia.
- Bíblia completa, 66 livros, um capítulo por rota pré-renderizada, com
  busca por referência (`João 3:16`, `jo 3 16`), versículo destacado por
  `?v=`, marcar como lido e favoritar neste aparelho.
- Devocional Manhã e Noite e Promessas de Deus por data, 366 rotas
  pré-renderizadas.
- Biblioteca pública com as 48 obras de Livros e Sermões, capas reais,
  busca, filtro por seção, sumário pré-renderizado e leitor de capítulo.
  Nos recursos extras (conta do dono ou interruptor ligado), a aba
  Revistas com A Espada e a Colher de Pedreiro e os dois púlpitos em
  Sermões, em inglês, como no app atual.
- Plano de leitura anual com o cronograma real e marcação local dos dias.
- Tema claro em pergaminho e escuro em couro, com Cinzel e Montserrat, nos
  tokens do `DESIGN.md`.
- PWA com manifesto, ícones reais e service worker próprio: o shell entra
  no precache e textos e capas entram no cache depois de abertos, que é o
  offline que o app atual promete. Instalar como app igual ao Flutter:
  cartão na Hoje, item em Sobre, escolha do ícone claro ou escuro antes
  da janela do navegador (cada um com o seu manifesto) e passos pelo
  menu onde não há convite.
- Título, descrição e Open Graph por rota pré-renderizada, para busca e
  compartilhamento com prévia.

## O que falta para paridade

- Conta, sincronização de progresso, favoritos, notas e planos
  compartilhados com o Firestore.
- Conversas com as personas e os limites de uso.
- Notificações push e lembretes, incluindo o service worker do Firebase
  Messaging dividido com o cache do PWA.
- Áudio: o padrão de caminho dos MP3 está em `lib/dados/voz.dart`, mas o
  bucket do Storage vem de variável de ambiente e não está no repositório.
  Com o bucket confirmado, entra o player com Media Session e o download
  offline.
- Comentários de Spurgeon por versículo, introduções dos 66 livros na
  interface, busca de texto na Bíblia e na Biblioteca, filtros por tema e
  ano, recursos extras, painel admin e as animações de assinatura.
- Testes automatizados equivalentes à suíte atual.

## Mapa Flutter para SvelteKit

| Flutter atual | Nesta branch |
| --- | --- |
| `lib/telas/` e `lib/widgets/` | `src/routes/` e `src/lib/` |
| `lib/estilo/tema.dart` e `DESIGN.md` | variáveis CSS em `src/app.css` |
| `assets/` divididos por capítulo | os mesmos JSON, servidos de `static/dados` |
| `lib/dados/canon.dart` e `biblioteca.dart` | índices gerados em `src/lib/gerado/` |
| service worker e cache do PWA | `src/service-worker/index.ts` |
| Firebase Hosting servindo o build web | adapter estático gerando `build/` |

## Duas versões no ar

Dá para manter as duas. O caminho recomendado é um segundo site no mesmo
projeto do Firebase Hosting, num subdomínio beta, com deploy só desta
branch para esse destino. A `main` continua publicando o Flutter no
domínio atual, sem tocar em regras, functions ou no PWA instalado de
ninguém. Subcaminho no mesmo domínio também funciona, mas mistura escopo
de service worker, manifesto e armazenamento das duas versões, então é o
caminho pior para testar.
