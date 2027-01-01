# Tabernáculo em SvelteKit (produção)

Este é o Tabernáculo em produção, em
`https://www.felipeambrozini.com.br/tabernaculo/`. A versão do app mora no
campo `version` do [package.json](package.json). Como publica, PWA, lembretes e
volta atrás: [FIREBASE.md](FIREBASE.md).

O código Flutter saiu em 1/1/2027 e continua no histórico do git (o código
completo está no commit `9dfdab4a`).

## Como rodar

```powershell
cd sveltekit
npm install
npm run dev
```

Para conferir tipos, testes e a versão estática:

```powershell
npm run check
npm test
npm run build
npm run preview
```

O script `scripts/preparar-dados.mjs` roda antes de `dev`, `build`,
`check` e `test`. Ele copia os textos reais de `../assets` para
`static/dados` (pasta ignorada pelo Git) e gera os índices em
`src/lib/gerado/`. Os textos continuam morando só em `assets/`, sem
duplicação no repositório.

## Mapa do código

| Assunto | Onde fica |
| --- | --- |
| Telas e rotas | `src/routes/` |
| Componentes e lógica | `src/lib/` |
| Tema e tokens do `DESIGN.md` | variáveis CSS em `src/app.css` |
| Movimento (DESIGN.md) | blocos em `src/lib/movimento.ts` e nos componentes `MarcaDeLido`, `Celebracao`, `NumeroQueConta`, `ProgressoFino`, `Capa` e `Parallax`; rota direcional e saída de folhas no layout |
| Textos (Bíblia, devocionais, Biblioteca) | `../assets/`, servidos de `static/dados` |
| Índices gerados | `src/lib/gerado/` |
| Service worker e cache do PWA | `src/service-worker/index.ts` |
| Testes | `tests/` |
| Publicação | adapter estático gerando `build/`, ver [FIREBASE.md](FIREBASE.md) |
