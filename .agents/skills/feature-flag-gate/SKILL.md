---
name: feature-flag-gate
description: Use sempre que for implementar, esconder ou liberar uma funcionalidade condicionada a um usuário/conta específica (allowlist, gating, "só para alguns e-mails", feature em teste). Nunca reimplemente esse controle na mão.
user-invocable: false
---

# Gating de funcionalidade via `lib/dados/recursos.dart`

Este projeto tem um único mecanismo de feature flag: `Recursos` em
`lib/dados/recursos.dart`. Antes de escrever qualquer `if` que libere ou
esconda algo por e-mail, conta ou "grupo de teste", **leia esse arquivo
primeiro** — o padrão já existente é:

1. Um interruptor no Firestore (`config/recursos`, ver
   `lib/dados/config_admin.dart`), lido por `ConfigAdmin` e exposto como getter
   estático em `Recursos` (ex.: `conversasNoAr`), editável no painel `/admin`
   sem reimplantar.
2. Para recursos restritos por conta: um documento por e-mail em
   `convidados/{email}` (id = e-mail em minúsculas), lido só pela própria
   conta (`ConfigAdmin.ouvirConvite`) e exposto por `Recursos` (ex.:
   `conversasSemLimite`), ou um registro no próprio documento da conta
   (`usoDasConversas` em `usuarios/{uid}`). O dono é `Recursos.ehAdmin`.
3. Um campo `*Forcado` (`static bool? xForcado`) só para testes poderem
   sobrescrever o resultado sem precisar de login real — sempre `null` em
   produção.

## O que fazer

- **Recurso novo ligado/desligado no painel**: adicione o campo em
  `ConfigAdmin`, o interruptor em `lib/telas/admin.dart`, o getter em
  `Recursos` e o `*Forcado` correspondente.
- **Recurso novo restrito por conta**: siga o padrão de `convidados/{email}`
  (sem lista de e-mails no repositório nem em `config/recursos`, que é
  público) ou de `UsoDasConversas` (estado na conta).
- **Nunca**: comparar e-mail diretamente no widget/tela, hardcodar lista de
  e-mails fora de `recursos.dart`, ou usar `firebase_remote_config`/outro
  serviço externo para isso — o Firestore que o app já usa é o servidor de
  configuração.
- Se o recurso precisar de teste, adicione o campo `*Forcado` correspondente
  e resete em `tearDown`, como em `recursos_test.dart`.
