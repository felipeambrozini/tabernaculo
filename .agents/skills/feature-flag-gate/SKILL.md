---
name: feature-flag-gate
description: Use sempre que for implementar, esconder ou liberar uma funcionalidade condicionada a um usuário/conta específica (allowlist, gating, "só para alguns e-mails", feature em teste). Nunca reimplemente esse controle na mão.
user-invocable: false
---

# Gating de funcionalidade via `sveltekit/src/lib/recursos.ts`

Este projeto tem um único mecanismo de feature flag: o tipo `Recursos` em
`sveltekit/src/lib/recursos.ts`. Antes de escrever qualquer `if` que libere ou
esconda algo por e-mail, conta ou "grupo de teste", **leia esse arquivo
primeiro**. O padrão já existente é:

1. Um interruptor no Firestore (`config/recursos`), ouvido por
   `observarRecursos` em `sveltekit/src/lib/conta.ts`, com o valor padrão em
   `padroes` (`recursos.ts`), editável no painel `/admin` sem reimplantar.
2. Para recursos restritos por conta: um documento por e-mail em
   `convidados/{email}` (id = e-mail em minúsculas), lido só pela própria
   conta, ou um registro no próprio documento da conta (`usoDasConversas` em
   `usuarios/{uid}`). O dono é reconhecido em `recursos.ts`.

## O que fazer

- **Recurso novo ligado/desligado no painel**: adicione o campo em `padroes`, o
  interruptor em `sveltekit/src/routes/admin/+page.svelte` e, se a regra
  validar a lista de campos, em `firestore.rules`.
- **Recurso novo restrito por conta**: siga o padrão de `convidados/{email}`
  (sem lista de e-mails no repositório nem em `config/recursos`, que é
  público) ou de `usoDasConversas` (estado na conta).
- **Nunca**: comparar e-mail diretamente na tela, pôr lista de e-mails fora de
  `recursos.ts`, ou usar Remote Config ou outro serviço externo para isso. O
  Firestore que o app já usa é o servidor de configuração.
