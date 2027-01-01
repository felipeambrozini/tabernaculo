---
name: release-checklist
description: Roda a sequência de checagens antes de um push para main com funcionalidade nova ou bug fix (check, testes, build, teste no navegador, docs, bump de versão). Use quando o usuário disser que vai subir/publicar/dar push em main, ou pedir para preparar um release.
disable-model-invocation: true
---

# Checklist de release

Siga cada passo em ordem. Não pule etapa nem execute fora de ordem — a ordem
existe porque testes e checagem precisam passar **antes** de decidir o bump de
versão, e o bump precisa acontecer **antes** do push.

## 1. Confirme o que está sendo entregue

Pergunte-se (ou confirme com o usuário) se este push contém **funcionalidade
nova**, **bug fix** ou só refactor, ajuste de texto/documentação e iteração
local — esse último caso não mexe na versão.

## 2. Check, testes e build

Dentro de `sveltekit/`:

```text
npm run check && npm test && npm run build
```

Não prossiga com erro ou aviso novo do check, nem com teste falhando.

## 3. Teste no navegador

Se a mudança aparece na tela (UI, fluxo ou lógica visível), abra o app com
`npm run dev` e teste o caminho principal e os casos de borda da
funcionalidade antes de seguir.

## 4. Documentação

Se a mudança afeta o que está documentado em README.md, PRODUCT.md ou
DESIGN.md, atualize esses arquivos agora — não depois do push.

## 5. Bump de versão (funcionalidade nova ou bug fix)

Com o push iminente, ajuste `version` no `sveltekit/package.json` (e nos dois
primeiros `version` do `package-lock.json`) conforme o passo 1:

- Bug fix: soma 1 ao patch (`1.15.0` → `1.15.1`).
- Funcionalidade nova: soma 1 à minor e zera o patch (`1.15.1` → `1.16.0`).
- Só refactor, texto ou documentação: pule este passo.

## 6. Commit e push

Só depois de 2-5 completos. Siga as instruções de commit já vigentes na
sessão (mensagem, atribuição etc.).
