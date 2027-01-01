# Instruções do projeto

## O app é só o SvelteKit

O Tabernáculo é o SvelteKit da pasta `sveltekit/`, publicado em
`/tabernaculo/`. A versão Flutter (web, Android e iOS) saiu do repositório em
1/1/2027, por decisão do Felipe, e não volta. Quem precisar consultar o código
dela acha no histórico do git (está inteiro no commit `9dfdab4a`).
Detalhes da publicação em [sveltekit/FIREBASE.md](sveltekit/FIREBASE.md).

- Sempre que implementar algo (feature, fix, refactor), após codificar, rode
  dentro de `sveltekit/`: `npm run check`, `npm test` e `npm run build`.
- Sempre que implementar algo (feature, fix, refactor), após codificar, atualize
  a documentação relevante (README.md, PRODUCT.md, etc.) se a mudança afetar o
  que está documentado.
- Feature flags são controladas no Firestore (`config/recursos`, ver
  [sveltekit/src/lib/conta.ts](sveltekit/src/lib/conta.ts)): interruptores
  booleanos, mais os convidados do chat em `convidados/{email}`, lidas por
  [sveltekit/src/lib/recursos.ts](sveltekit/src/lib/recursos.ts) (conversas,
  planos personalizados, voz, etc.). O painel `/admin` (só o dono) edita sem
  reimplantar. Use esse mecanismo em vez de reimplementar gating na mão.
- O [AGENTS.md](AGENTS.md) é o espelho deste arquivo para o OpenCode e o
  Codex, e o [GEMINI.md](GEMINI.md) para o Gemini CLI. Ao mudar uma regra
  aqui, mude nos dois também.
- O `.env.json` da raiz guarda chaves (Firebase/Gemini) só nesta máquina: nunca
  versione o conteúdo dele. As chaves do site vêm do ambiente, como mostra o
  [sveltekit/.env.example](sveltekit/.env.example).
- Versionamento (`version` em `sveltekit/package.json`, formato `X.Y.Z`, o
  mesmo número nos dois primeiros `version` do `package-lock.json`): bug fix e
  refactor somam 1 ao patch (`1.15.0` → `1.15.1`). Funcionalidade nova soma 1
  à minor e zera o patch (`1.15.1` → `1.16.0`). Bumpe quando o push para `main`
  estiver prestes a acontecer. Ajuste de texto/documentação e iteração local
  não mexem na versão. O rodapé do Perfil mostra esse número.
- Trabalhe sempre direto na branch `main`. Nunca crie branch nem worktree para
  implementar tarefas deste projeto — nada de isolamento por branch/worktree,
  mesmo quando um skill ou processo sugerir isso por padrão.
- O skill `diletta-fluxo` (GitFlow, Bitbucket, OpenSpec) não vale neste
  projeto: branch, commit e versão seguem as regras acima.
- Sempre que uma tela (`sveltekit/src/routes/`) ou componente de UI
  (`sveltekit/src/lib/*.svelte`) for criado ou alterado, após codificar, rode o
  agente `ui-reviewer` nos arquivos mudados e corrija os achados de gravidade
  alta antes de dar a tarefa por concluída.
- Sempre que um texto visível ao usuário for criado ou alterado (telas de
  `sveltekit/src/routes/`, componentes e textos de `sveltekit/src/lib/`, o
  `boasVindas` das personas em `sveltekit/scripts/preparar-dados.mjs`, e os
  metadados de `sveltekit/src/app.html`, dos manifestos de `sveltekit/static/`
  e de `hospedagem/`), após codificar, aplique o skill `stop-slop` nos textos
  mudados e reescreva o que cair nas regras dele antes de dar a tarefa por
  concluída. Ficam de fora os comentários e introduções de `assets/` e as
  instruções de sistema das personas. O skill fica em
  [.agents/skills/stop-slop/SKILL.md](.agents/skills/stop-slop/SKILL.md). Se
  ele não aparecer na lista, leia pelo caminho: num clone com
  `core.symlinks=false`, `.claude/skills` vira um arquivo de texto e os skills
  do projeto somem. No Windows, isso se resolve com o Modo de Desenvolvedor,
  `git config core.symlinks true` e um novo checkout de `.claude/skills`.
- Sempre que uma tela (`sveltekit/src/routes/`) ou componente de UI
  (`sveltekit/src/lib/*.svelte`) for criado ou alterado, após codificar, aplique
  o skill `unslop` (plugin `unslop@heydamir`; se não aparecer na lista de
  skills, instale com `claude plugin install unslop@heydamir`) nos arquivos
  mudados, junto com o `ui-reviewer`. Use só o modo polimento do skill: audite
  pela lista de sinais (`references/signs.md`), corrija o que achar e leve
  ideias maiores para o relato como sugestão, sem os nove passes, sem nova
  direção, sem imagem gerada e sem vídeo. O [DESIGN.md](DESIGN.md) é a marca e
  vence onde os dois divergirem. Decisões já tomadas, que o unslop não deve
  reabrir:
  - Cinzel com os pesos do DESIGN.md (700 nos `display`, 600 nos títulos) e
    superfícies de pergaminho e couro, não cinza neutro;
  - a escala de espaçamento do DESIGN.md, com 6, 10, 14 e 18 (não é grade de
    4px);
  - a saudação "Bom dia, Nome" da aba Hoje e a voz das personas (o
    `boasVindas` e as instruções de sistema, inclusive o emoji do modelo de
    descrição do YouTube);
  - ponto final: avisos curtos, subtítulos curtos, estados vazios e erros de
    uma linha vão sem ponto; frases descritivas completas, passos de
    instrução, corpo de diálogo e parágrafos mantêm (PRODUCT.md, "Regras de
    texto do produto");
  - itálico em citações, títulos formais de livros e notas; referência da
    epígrafe em caixa-alta; os gradientes funcionais do filete, da alça de
    deslize e do esmaecimento no fim do texto.

## Código

Antes de escrever código novo, procure o que já existe e fique com a primeira
opção que resolve a tarefa inteira:

1. o que o projeto já tem: os componentes de `sveltekit/src/lib/` e as
   variáveis de cor e medida de `sveltekit/src/app.css` vêm antes de estilo
   ou componente novo, e as funções dos `.ts` de `sveltekit/src/lib/` antes de
   uma versão nova;
2. o navegador, o Svelte e o SvelteKit, ou um pacote já declarado no
   `sveltekit/package.json`. Não adicione dependência para o que cabe em
   poucas linhas;
3. só então código novo, o menor que funciona, sem opção, parâmetro, camada
   ou abstração que a tarefa não pediu.

- Bug fix: antes de editar, procure todos os chamadores da função e corrija a
  causa uma vez, no código compartilhado, em vez de remendar cada chamador.
- Código movido ou juntado mantém a validação e o tratamento de erro que
  tinha.

## Orquestração por modelo

A sessão principal (Opus) orquestra: planeja, decide o que delegar, junta os
resultados e faz a revisão final antes do push. Ao delegar, escolha o modelo
pela tarefa:

- Haiku: busca e leitura (agente `Explore`, levantar onde algo é usado,
  resumir arquivos) e mudanças mecânicas sem decisão (renomear, ajustar
  import, aplicar textos já aprovados). Passe `model: haiku` na chamada
  quando o agente não tiver modelo fixo.
- Sonnet: implementação com escopo já definido, testes e as revisões
  obrigatórias (`ui-reviewer`, `security-rules-reviewer`). Revisor que barra
  qualidade não desce para Haiku.
- Opus: plano e arquitetura, mudanças que cruzam várias camadas, bugs sem
  causa clara e a revisão de acabamento (`impeccable-finish-reviewer`).

O modelo fixo de cada agente fica no campo `model:` de
`.claude/agents/*.md`. Tarefa que cabe em poucas chamadas de ferramenta a
sessão principal faz sozinha, sem delegar: cada repasse perde contexto.

## Testes de tela

- Ao criar ou alterar tela ou componente, cubra o comportamento com um teste em
  `sveltekit/tests/` (`node --test`), no estilo dos que já existem.
- Confira a mudança com o app rodando (`npm run dev` em `sveltekit/`), nos dois
  temas e na largura de celular.

## Skills de divulgação, SEO e vídeo

Para lançamento, SEO, primeiro uso, boca a boca, redes sociais, vídeo,
conferência do site publicado ou revisão extra de UI, use antes o skill
`divulgacao`: ele diz qual skill da conta claude.ai usar em cada caso. Vídeo
feito com Remotion fica num projeto à parte, nunca neste repositório.

Não use neste projeto: `analytics`, `attribution`, `conversion-tracking`,
`ab-testing`, `ads` e `ad-creative` (o app não tem Analytics nem anúncio, por
decisão); `pricing`, `paywalls`, `offers` e `churn-prevention` (o app é
gratuito); `cold-email`, `prospecting`, `sales-enablement`, `revops`, `emails`
e `sms`; `programmatic-seo`; os de GSAP, `ui-styling`, `design`, `brand`,
`design-system`, `banner-design` e `slides` (a marca está no DESIGN.md);
`motion-design`; e os de Blender.

## Plugin EGM (Elephant-Goldfish Model)

EGM artifact directory: docs/designs

Briefs, rascunhos e relatórios dos comandos `/egm:...` (brainstorm, draft,
review, drift report) ficam nessa pasta, e as especificações aprovadas também,
em vez de soltos na raiz do projeto.
