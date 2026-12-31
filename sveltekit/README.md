# Tabernáculo em SvelteKit (produção)

Este é o Tabernáculo em produção desde a transição de 30/12/2026, em
`https://www.felipeambrozini.com.br/tabernaculo/`. O Flutter mora em
`/tabernaculo-flutter/` congelado, como reserva para voltar atrás, e o
endereço de teste `/tabernaculo-v2/` acabou.

Toda funcionalidade, correção e ajuste entra **só aqui**, sem replicar
no Flutter e sem trabalho de paridade entre os dois. A regra completa
para qualquer IA que mexer no projeto está nos arquivos de instruções
da raiz: [AGENTS.md](../AGENTS.md), [CLAUDE.md](../CLAUDE.md) e
[GEMINI.md](../GEMINI.md). Como publica, PWA, lembretes e volta atrás:
[FIREBASE.md](FIREBASE.md).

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

O código do Flutter (`../lib/`, `../test/`, `../web/`) é só referência
histórica e reserva: não altere, salvo pedido expresso do Felipe,
correção mínima para o build dele continuar passando no deploy, ou
emergência de segurança.
