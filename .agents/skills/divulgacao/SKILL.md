---
name: divulgacao
description: Diz qual skill da conta claude.ai usar neste projeto para lançamento, SEO, primeiro uso, boca a boca, YouTube e Instagram, vídeo, conferência do site publicado e revisão extra de UI. Use antes de qualquer tarefa dessas.
---

# Divulgação, SEO e vídeo

Skills da conta claude.ai que valem neste projeto, e quando usar cada um. A
lista do que não usar fica no [CLAUDE.md](../../../CLAUDE.md).

- Lançamento e roteiro de virada do [LAUNCH.md](../../../LAUNCH.md): `launch`.
- SEO do site: `seo-audit`, `schema` (o JSON-LD do `web/index.html`) e
  `ai-seo` (o `web/llms.txt`). O Flutter web desenha num canvas, então
  buscador e IA só leem o HTML puro do `web/index.html` (metadados, JSON-LD e
  o rodapé `<noscript>`): a auditoria olha isso, não as telas.
- Primeiro uso de quem chega pelo link (consentimento da LGPD, "Entre para
  marcar a leitura", portão de 18 anos): `onboarding` e `signup`, só como
  diagnóstico; a mudança segue as regras de UI e de texto do
  [CLAUDE.md](../../../CLAUDE.md).
- Boca a boca pelos links `?plano=` e `?ler=`: `referrals`, sem programa de
  recompensa.
- Divulgação no YouTube e no Instagram: `social`, `video` e `image` (a
  `web/og.png` e as artes). Vídeo feito com Remotion (`remotion-create`,
  `remotion-best-practices`, `remotion-captions`) fica num projeto à parte,
  nunca neste repositório nem no `pubspec.yaml`.
- Conferência do site publicado no navegador (instalar como app, ficar
  offline, reabrir a leitura): `webapp-testing`, por screenshot e rede, sem
  seletor. A árvore de widgets continua com o MCP do Dart.
- Revisão extra de UI: `ui-ux-pro-max` com a stack `flutter`, só como
  checklist. O [DESIGN.md](../../../DESIGN.md) e as decisões já tomadas
  listadas no item do `unslop` do CLAUDE.md vencem.

Texto que esses skills produzirem para a tela ou para os metadados do site
passa pelo `stop-slop` e pelas "Regras de texto do produto" do PRODUCT.md,
como qualquer outro.
