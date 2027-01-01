# Tabernáculo

Aplicativo devocional do Felipe, chamado Devocional até a versão 1.27. É um
site em SvelteKit (pasta `sveltekit/`), instalável como app, publicado em
[felipeambrozini.com.br/tabernaculo/](https://www.felipeambrozini.com.br/tabernaculo/).
A versão mora no campo `version` de `sveltekit/package.json`, e o rodapé do
Perfil a lê de lá.

O app começou em Flutter; o código saiu em 1/1/2027 e continua no histórico do
git (o commit `9dfdab4a` é o último com ele).

## O que o app faz

- **Bíblia completa em tradução inédita:**
  - **King James 1611**, uma tradução interna autoral, com 31.102 versículos
    (bate exatamente com o canon).
- **Devocional diário**, três leituras por dia, na voz de Charles Spurgeon:
  - **Manhã** e **Noite** (*Morning and Evening*), uma virada automática entre
    as duas: 0h-17h59 mostra o devocional da manhã, 18h-23h59 o da noite,
    pelo horário do próprio aparelho.
  - **Promessas de Deus** (*Faith's Checkbook*), uma promessa bíblica por dia,
    com título, referência e comentário.
  - Nas três, e nos comentários de *O Intérprete*, os hinos e poemas que
    Spurgeon cita vêm em estrofe centralizada, um verso por linha, como no
    original; o verso solto segue no parágrafo. No JSON, uma linha em branco
    (`\n\n`) separa a estrofe e `\n` separa os versos; a prévia, a busca e as
    notas leem o texto corrido.
  - Calendário para ver o devocional de qualquer data, passada ou futura.
  - ***O Intérprete*** (*The Interpreter*), a leitura bíblica em família de
    Spurgeon: 366 dias, manhã e noite, com o comentário dele entre os
    versículos. Divide Manhã e Noite em dois blocos que se abrem e se
    recolhem, e tem um cartão próprio na aba Hoje e dois lembretes. Aberto a
    todos, com interruptor próprio no painel (`interpreteAtivo`).
- **Biblioteca** de livros de Spurgeon, lidos por capítulo, com continuar de
  onde
  parou, progresso por livro, favoritos e notas por parágrafo (ver "A
  Biblioteca" abaixo). São 48 livros, na ordem de publicação em inglês: a
  estante abre com *Um Catecismo Puritano*, de 1855.
- **Cronograma de leitura anual**, 365 dias (366 em ano bissexto), agrupado por
  mês, com marcação de lido e barra de progresso do ano. São três planos para
  ler a Bíblia inteira: o do Tabernáculo, o cronológico e o de Gênesis a
  Apocalipse. Quem tem conta escolhe um no primeiro login e de novo a cada ano,
  e ele vale até 31 de dezembro. Sem conta, o calendário e a leitura de hoje
  aparecem sem nada pessoal; marcar pede conta, e o toque em "Marcar como lido"
  abre o convite de entrar.
- **Dia marcado ao terminar a leitura**: a Bíblia aberta pela faixa de um dia
  (a leitura de hoje, o cronograma, um plano) recebe o dia e todos os capítulos
  dele na URL
  (`/ler/genesis/1?diaDoCronograma=2026-11-24&capitulos=genesis.1,salmos.1`,
  ou `plano` e `diaDoPlano`). Cada capítulo do dia lido até o fim fica guardado
  no aparelho (até 60 dias em andamento), e o dia só é marcado quando todos
  estão lidos, mesmo em momentos diferentes: Gênesis de manhã, Salmos à noite.
  Marca com aviso e "Desfazer" (sem conta, o fim da leitura de um dia do
  cronograma só avisa "Entre para guardar a leitura do dia", com "Entrar");
  plano compartilhado grava na nuvem.
- **A Vida de Jesus em 30 dias**: plano fixo (`planoDeJesus` em
  `sveltekit/src/lib/planos.ts`) que toda conta ganha em Meus Planos, os quatro
  evangelhos em harmonia. Não pode ser editado, excluído nem compartilhado; só
  o progresso é salvo. No primeiro login o app mostra uma mensagem de
  boas-vindas que o apresenta (na tela de um plano aberto por link, só com
  "Entendi"). Planos em andamento aparecem na Hoje; vários viram uma lista
  horizontal.
- **Planos personalizados**: escolher um ou mais livros e em quantos dias, com
  nome opcional e prévia antes de confirmar. O seletor tem atalhos para marcar
  o Antigo ou o Novo Testamento inteiros de uma vez, e com 2+ livros dá para
  escolher a ordem de leitura ("Alterar ordem de leitura"). A aba Biblioteca
  tem a variante "Meus planos" para livros da Biblioteca, com as mesmas regras,
  exceto devocionais. Dá para compartilhar por link pelo botão de compartilhar
  do cartão do plano (o convite vai com o nome do plano); cada participante
  entra com a própria conta (Google ou Apple) e o progresso de todos aparece
  junto (Meus Planos). O cartão do plano em Meus Planos ganha o ícone de grupo
  quando mais alguém, além de quem criou, entrou nele. Quem criou pode excluir
  o plano (some para todos os participantes, com o progresso de cada um) ou,
  quando já há outros participantes, sair só ele e deixar o plano para os
  outros; quem só participa pode sair, e some só o próprio progresso. Quem
  criou também edita o plano depois — nome, livros, ordem de leitura, dias e a
  inclusão/posição dos devocionais — pelo menu de opções; mudar livros
  (inclusive só a ordem) ou dias pede confirmação e reinicia o progresso
  marcado. Os planos personalizados exigem conta Google ou Apple e o
  interruptor `planoPersonalizadoAtivo` ligado no painel.
- **Leitura em voz alta**: o botão Ouvir narra capítulos da Bíblia, Manhã e
  Noite, *O Intérprete* (quando o áudio dele for publicado), Promessas de Deus,
  as introduções, o comentário de Spurgeon de cada versículo e os capítulos dos
  livros da Biblioteca (o botão só aparece onde já há áudio), numa voz que
  remete ao tom de Charles Spurgeon (não é clone da voz do Felipe), em MP3
  pré-gerado. Dá para baixar o áudio e guardá-lo no aparelho: nos Ajustes
  ("Áudio offline"), por categoria ou livro a livro da Bíblia ("Escolher livros
  da Bíblia"), e na página do livro, no seletor de capítulos da Bíblia ou no
  sumário da Biblioteca. Os comentários não têm download. Também dá para ligar
  "Ouvir capítulos em sequência" (desligado por padrão): ao terminar um
  capítulo da Bíblia, o leitor vira a página e o próximo começa sozinho. Trocar
  de aba para a leitura, a não ser que esteja pausada.
- **Conversas com IA**: duas personas para conversar, Charles Spurgeon e Felipe
  Ambrozini, cada uma com o próprio jeito de falar (Gemini). Histórico salvo
  por conversa, numa aba própria. Toda conta tem uma mensagem grátis para cada
  persona, marcada nas cartas da aba e no rodapé do chat; depois de usada, o
  chat oferece falar com o Felipe pelo WhatsApp (`VITE_WHATSAPP_NUMERO`, vazio
  esconde o link). O dono e os convidados em `convidados/{email}` (ver o painel
  admin abaixo) conversam sem limite. Sem conta, a aba mostra o cartão de
  entrar, como Meus planos; com as duas mensagens grátis usadas, dá para tirar
  a aba Conversas do menu e devolvê-la depois, pela própria aba ou pelos
  Ajustes. A persona do Spurgeon leva no sistema uma ficha de fatos verificados
  da vida dele, os limites do que ele nunca fez nem poderia saber
  (anacronismos, viagens, títulos, frases apócrifas) e a regra de não inventar
  datas, nomes nem citações; a ficha vem de
  `tools/introducoes/spurgeon_fontes.md`, e as regras de português e doutrina
  vêm das skills `spurgeon-comentarios` e `spurgeon-introducao`
  (`sveltekit/dados-fonte/instrucoes-do-spurgeon.txt`). A persona do Felipe
  segue as instruções unificadas do projeto (sermões, esboços, pacote de 7
  cortes, descrições de devocionais para o YouTube e resenhas), em
  `sveltekit/dados-fonte/instrucoes-do-felipe.txt`; por isso a pergunta dele
  aceita até 20 mil caracteres (uma transcrição de sermão) e a resposta até 16
  mil tokens, contra 2 mil e 2048 do Spurgeon. As duas recebem no sistema a
  lista dos livros da Biblioteca. O Spurgeon remete aos livros pelo título,
  nunca pelo número do capítulo: o app escolhe o capítulo e o transforma em
  link, que abre em modo consulta, sem iniciar leitura nem mexer no progresso
  (ver "A Biblioteca"). Mensagem fora do tema de cada persona (receita
  culinária, por exemplo) recebe só "Não posso ajudar com isso.", e a
  orientação de crise prevalece sobre essa recusa.
- **Introduções aos 66 livros**, escritas com inteligência artificial no estilo
  de Spurgeon (obra imaginada, não textos dele), com título formal do livro
  vindo da King James 1611.
- **Favoritos e notas**: qualquer versículo pode ser marcado, anotado, copiado
  ou compartilhado — o compartilhar gera um cartão-imagem na identidade do app
  (fundo couro, filete dourado) com o texto junto, pronto para WhatsApp e
  Instagram; tela própria lista os favoritos e os que têm anotação (cada aba —
  Bíblia, Devocional e Biblioteca — abre a tela só com os seus; no Devocional e
  na Biblioteca o toque no texto abre a folha de Favoritar, Anotar e, no
  Devocional, Copiar e Compartilhar; os do Devocional vivem junto dos destaques
  de livros, com os slugs `devocional_manha|noite|promessas` e o dia como
  capítulo, e sobem com a conta), com busca por referência ou por texto da
  nota, e exporta uma cópia de segurança de favoritos, notas e dias lidos do
  cronograma para reimportar em outro aparelho (planos, conversas e a leitura
  dos livros não entram na cópia).
- **Comentário de Spurgeon por versículo**: a mesma folha que abre ao tocar um
  versículo (Copiar, Compartilhar, Anotar, Favoritar) mostra também o
  comentário no estilo de Spurgeon para aquele versículo (escrito com IA, e o
  rótulo diz isso: "Comentário no estilo de Spurgeon"), nos 31.102 versículos
  dos 66 livros, com o botão de ouvir. Copiar e Compartilhar um versículo com
  comentário perguntam a parte: só o versículo, só o comentário, ou os dois,
  com referência e link.
- **Conta Google ou Apple**: ler é livre (Bíblia, devocionais, Biblioteca,
  busca), mas o que é pessoal exige a conta: os dias lidos do cronograma, os
  planos, o progresso dos livros, os favoritos, as notas, o capítulo onde a
  Bíblia parou e o chat com as personas. Sem conta, essas telas mostram o
  convite de entrar (o cronograma e a leitura de hoje aparecem, e o convite
  abre ao marcar um dia) e a folha do versículo só oferece Copiar (e
  Compartilhar). Favoritos, notas, progresso, conversas, o registro das
  mensagens grátis e da aba Conversas no menu, horários dos lembretes, planos,
  a leitura dos livros da Biblioteca e a última leitura da Bíblia sobem
  sozinhos para a conta de quem entrar (depois do consentimento da LGPD neste
  aparelho), para não perder nada se o navegador limpar o armazenamento e para
  o mesmo plano, o mesmo livro e o mesmo capítulo aparecerem no celular e no
  computador. O botão Entrar abre uma folha com "Entrar com Google" e, quando o
  interruptor `loginAppleAtivo` está ligado no painel, "Entrar com Apple". Quem
  entra vê o próprio avatar (a foto que o provedor envia, quando houver, ou a
  inicial do nome) na saudação da aba Hoje. Os dados pessoais do aparelho têm
  dono (`tabernaculo:dono-dos-dados`, o uid da conta que os sincronizou):
  quando outra conta entra, eles saem do aparelho antes de qualquer fusão, para
  nada de uma conta subir para outra.
- **Perfil** (`/perfil`): tocar na foto da Hoje abre
  uma página com nome e e-mail, o cronograma de anos anteriores (cada ano abre
  em `/perfil/cronograma/AAAA`, só para consulta), os planos concluídos com a
  data e o "Fazer de novo", a contagem de favoritos e notas das três origens
  (com "Ver favoritos e notas", que abre `/notas?aba=todas`, a única tela que
  junta as marcações de todas as origens) e a conta: Sair, que confirma na
  conta tudo o que ainda não subiu (os envios que falharam são refeitos) e
  depois limpa os dados pessoais do aparelho, e Apagar conta e dados,
  que também limpa o aparelho. Sair sem o consentimento da nuvem só
  desloga e limpa, já que nada foi sincronizado. O cabeçalho da Hoje não
  tem mais o botão Sair, e o Sobre não tem mais o Apagar conta. Os anos
  anteriores abrem só para consulta: ver um dia não registra leitura. "Fazer
  de novo" devolve o plano concluído a Meus Planos sem nenhum dia lido. Na
  espera da conta, as telas mostram "Verificando sua conta".
- **Busca** no texto da Bíblia, dos devocionais e dos livros da Biblioteca, em
  três abas. A lupa na barra da Bíblia, do Devocional e da Biblioteca abre a
  busca na aba correspondente, e o resultado de um livro abre o capítulo no
  parágrafo achado.
- **Filtro por livro da Bíblia**: no sumário de um livro de sermões
  (*Esboços de Sermões* e os outros da lista `deSermoes`), um filtro pelos
  66 livros mostra só os sermões com texto-base naquele livro.
- **Revista e púlpitos**: *A Espada e a Colher de Pedreiro*, *O Púlpito de
  New Park Street* (sermões 1 a 347) e *O Púlpito do Tabernáculo
  Metropolitano* (348 a 3563) ainda não têm tradução: ocupam as seções
  Revistas e Sermões da Biblioteca dividida, só nos recursos extras, e
  abrem pelo original em inglês dividido na pasta da obra
  (`assets/biblioteca/<seção>/<slug>/`, `indice_en.json` e um
  `N_en.json` por capítulo, sem zero à esquerda; na revista, uma pasta
  por ano). O `_en` completo fica em `tools/biblioteca/`, só como fonte
  da divisão. Quando cada tradução fechar, cada arquivo final substitui
  o `_en` correspondente e a obra entra no catálogo público. Um
  capítulo por sermão ou texto; na revista, só os de Spurgeon, de 1865 a
  1892. O sumário da revista tem busca pelo título e filtros por tema e
  por ano, e o dos púlpitos, busca pelo nome ou pelo número do sermão e
  filtros por tema, livro da Bíblia e ano, todos combináveis, com a
  contagem de cada opção dentro do recorte. Cada capítulo do JSON traz os
  metadados ao lado de `titulo` e `paragrafos`: `ano` e `tema` na revista,
  e `numero`, `ano` e `tema` nos púlpitos.
- **Linha do tempo** da vida de Spurgeon, de 1834 a 1892, no sumário da
  *Autobiografia*: cada marco abre o capítulo dela que o conta.
- **Palavras de Deus em vermelho**: na Bíblia, as falas de Deus Pai, de Jesus
  e do Espírito Santo saem em vermelho (carmim no claro, vermelho claro no
  escuro), ligado por padrão e desligável nos Ajustes ("Palavras de Deus em
  vermelho"). As edições comuns de letra vermelha marcam só Jesus; aqui segue
  as que marcam as três Pessoas, em toda a Bíblia (ver a regra abaixo). Os
  trechos vêm de `assets/biblia/falas_divinas/<slug>.json`,
  gerados por `tools/falas_divinas/gerar.py` a partir do MACULA Quotation and
  Speaker Data (Clear Bible, CC BY 4.0, crédito na tela Sobre). Como a King
  James não
  tem aspas, o corte dentro do versículo é aproximado pela pontuação ("disse
  Deus: **Haja luz.** E houve luz."), e isso errava nos diálogos (em Gênesis
  3:13 a fala da mulher saía em vermelho e a pergunta de Deus, em preto). Por
  isso cada livro foi revisado à mão: a revisão mora em
  `tools/falas_divinas/correcoes/<slug>.json` (a lista completa de trechos
  literais que ficam em vermelho no versículo; lista vazia tira o vermelho),
  aplicada por `aplicar_correcoes.py` por cima do MACULA, inclusive quando o
  `gerar.py` roda de novo. Regra do produto: é vermelho o que é palavra de
  Deus Pai, de Jesus ou do Espírito Santo, ou seja, Deus falando ou uma fala
  que a Escritura comprova que Ele disse. Isso inclui:
  - a fala direta das três Pessoas;
  - o oráculo do profeta que vem depois de "Assim diz o SENHOR" (ou "Isto diz
    o Espírito Santo"), mesmo quando fala de Deus em terceira pessoa;
  - a palavra de Deus repetida por quem a ouviu (Moisés, Jacó, Davi, Paulo
    contando a visão de Jesus) ou citada de boa-fé por outra pessoa, quando a
    fala está registrada (Salomão citando a promessa a Davi, Pedro lembrando
    "Antes que o galo cante", os judeus repetindo o que Jesus disse);
  - a citação do Antigo Testamento que o Novo atribui a Deus, ao Senhor, a
    Cristo ou ao Espírito ("como diz o Espírito Santo", "diz o Senhor", "como
    Deus disse"). O texto de origem no AT também fica vermelho, mesmo quando
    lá quem fala é o salmista ou o profeta (Salmos 2:1–2, 40:6–8, Isaías
    7:14), porque o NT revela que a fala é de Deus.

  Ficam em preto: a fórmula ("Assim diz o SENHOR", "diz o Senhor" antes da
  fala) e a introdução narrada; a fala que alguém atribui a Deus sem registro
  nem comprovação (1 Samuel 24:4, os homens de Davi; 2 Samuel 3:18, Abner); a
  citação com palavras trocadas ou acrescentadas (Gênesis 3:3) ou distorcida
  por inimigos (as falsas testemunhas sobre o templo); o falso profeta; e a
  citação do AT apresentada só como "está escrito", "a Escritura diz" ou "diz
  o profeta". O anjo do SENHOR segue a fonte. Os casos
  de fronteira deixados como estão ficam anotados, com o motivo, em
  `tools/falas_divinas/excecoes/<slug>.json`. Em Deuteronômio, que o MACULA
  quase
  não marca, entraram as falas de Deus citadas por Moisés em primeira pessoa.
- **Comentário no capítulo** (modo estudo): por padrão o comentário de Spurgeon
  fica na folha que abre ao tocar no versículo. Quem ligar "Comentário junto do
  texto" nos Ajustes (padrão desligado) o vê abaixo de cada versículo, em corpo
  menor, com o botão de ouvir antes dele, e a folha não repete nenhum dos dois.
  O interruptor `comentarioNoCapituloAtivo` do painel `/admin` (ligado quando o
  campo falta) é a chave-mestra: desligado, a opção some dos Ajustes e o
  comentário volta só para a folha. A leitura em voz alta do capítulo não lê os
  comentários.
- **Tamanho do texto** ajustável e **tema claro ou escuro**, na folha de
  Ajustes. O padrão segue o aparelho, e dá para fixar um dos dois.
- **Lembrete diário**, opcional, por notificação push do navegador: 6 horários
  ajustáveis (Manhã, Noite, Promessas de Deus, Leitura do Dia do cronograma e
  *O Intérprete* da manhã e da noite). A notificação traz só a referência do dia
  ("Venha ler a reflexão para sua manhã em Gênesis 1:2"), sem o versículo no
  corpo (recusado de propósito, ver abaixo), e abre a leitura certa ao ser
  tocada; se a leitura estiver desligada no painel, cai na Hoje.
- Layout responsivo: barra de navegação embaixo no celular, trilho lateral em
  janela larga (a partir de 720px), coluna de leitura com largura confortável
  e centralizada no desktop.
- Navegação por gesto e por teclado: na barra de baixo, deslizar o dedo para a
  direita passa para a próxima aba e para a esquerda volta para a anterior, sem
  dar a volta nas pontas (Hoje não tem anterior; Conversas não tem próxima);
  deslizar troca de capítulo no celular; no computador as setas do teclado
  passam de capítulo e `Ctrl+F` (`Cmd+F` no Mac) abre a busca, que já nasce com
  o cursor no campo quando aberta pelo teclado ou pelo mouse (no toque fica
  sem, para o teclado do celular não cobrir a lista). O capítulo termina com o
  botão "Próximo: Êxodo 1", e o título da barra de cima é o seletor: abre a
  grade de capítulos do livro aberto, com o capítulo atual marcado e "Todos os
  livros" para trocar de livro. A lista de livros tem busca e chips dos grupos
  do cânon (Pentateuco, Livros Históricos, Evangelhos, Epístolas Paulinas etc.;
  Hebreus conta como Paulina); a busca procura dentro do grupo escolhido. As
  setas ‹ › do rodapé do leitor nascem ligadas no computador e desligadas no
  celular, e os Ajustes (seção "Navegação") mudam isso. Ao esconder, o app
  avisa o que fica: o deslize no celular; setas, Enter ou espaço no computador.

## Telas

| Aba | Conteúdo |
| --- | --- |
| Hoje | Saudação, cartão "Como usar" na primeira visita, leitura do cronograma com o progresso do ano (só com conta), planos em andamento, prévia da leitura da hora (Manhã ou Noite), *O Intérprete* e Promessas, livros em leitura ("Seus livros") |
| Bíblia | Leitor por capítulo, os 66 livros, introdução de cada um |
| Devocional | Manhã, Noite e Promessas de Deus, com calendário |
| Biblioteca | Os livros de Spurgeon: estante, sumário e leitor por capítulo |
| Plano | Cronograma anual por mês, com marcação de lido (marcar pede conta); Meus Planos (personalizados e compartilhados) |
| Conversas | Chat com Spurgeon e Felipe (IA, 1 mensagem grátis por persona; dono e convidados sem limite); cada persona abre o histórico de conversas; a aba pode sair do menu depois das duas mensagens grátis |

Notas não é aba: abre pelo ícone de marcador na barra de cima, com URL própria
(`/notas`). Sobre, Perguntas frequentes e Política de privacidade moram na
folha de Ajustes, com URL própria cada uma; Termos de serviço e Licenças de
código aberto abrem de dentro de Sobre. A de licenças (`/licencas`) lista os
pacotes de produção (gerados por `sveltekit/scripts/gerar-licencas.mjs`) e as
fontes Cinzel e Montserrat, com a OFL de `assets/licencas/OFL.txt`. Para a
conta do dono aparece ainda "Administração": o painel `/admin`, que liga e
desliga recursos e libera contas do chat sem limite (os convidados).

Os caminhos abaixo vão depois de `/tabernaculo`:

- `/hoje`, `/biblia`, `/devocional`, `/biblioteca`, `/plano` e `/conversas` são
  as abas; dá para abrir, atualizar ou compartilhar qualquer uma direto.
- `/devocional` mostra a leitura do horário, com `?leitura=manha`, `noite` ou
  `promessas` para escolher; `/devocional/<mês>-<dia>` (por exemplo
  `/devocional/1-31`) abre outra data. Os caminhos antigos (`/manha`,
  `/noite`, `/promessas` e `/devocional/manha?data=dd-mm-aaaa`) redirecionam.
  Com *O Intérprete* ligado, `?livro=interprete` ou `?livro=manha-e-noite` diz
  qual bloco abre expandido.
- `/biblioteca/<slug>` abre o sumário de um livro, `/biblioteca/<slug>/<n>` o
  capítulo e `/biblioteca/linha-do-tempo` a linha do tempo.
- `/plano/novo` cria um plano, `/plano/<id>` o abre, `/plano/<id>/editar` o
  edita e `/meus-planos?plano=<id>` é o convite de um plano compartilhado.
- `/perfil` e `/perfil/cronograma/<ano>` são o perfil e os anos anteriores.
- `/ler/<livro>/<capítulo>` (com `?versiculos=16` ou `16-18` para destacar) é a
  Bíblia aberta por cima de qualquer aba, pela epígrafe do devocional, a
  leitura do dia, a busca e as marcações.
- `/charles-spurgeon` e `/felipe-ambrozini` abrem o histórico de cada persona,
  e `/<slug>/conversa/<id>` uma conversa salva.
- Na raiz, `?ler=joao.3.16` vira `/ler/joao/3?versiculos=16` e
  `?plano=<slug>-<id>` vira `/plano/<id>`. `?lembrete=<chave>` (o toque na
  notificação) abre a leitura do lembrete.

## Stack

- SvelteKit com Svelte 5 e TypeScript, publicado como site estático
  (`adapter-static`) e instalável como PWA.
- O armazenamento local é o `localStorage` (progresso, favoritos, notas e
  planos), sem banco. Quem entra com uma conta também espelha tudo num
  documento do Firestore: ver a conta na nuvem, acima.
- Firebase (`firebase` 13) para conta, Firestore, App Check (reCAPTCHA v3) e
  mensageria dos lembretes.
- As Conversas passam pelo proxy em Cloud Function
  (`functions/src/proxy_conversas.ts`): a chave da Gemini
  (`gemini-3.5-flash-lite`, plano pago por uso; nome fixo, não um alias que
  pode migrar para um modelo mais caro sem aviso) mora só no servidor, como
  segredo. O cliente manda o token da conta e o do App Check; o servidor confere
  os dois, o interruptor, quem conversa sem limite e a mensagem grátis antes de
  chamar a Gemini, e devolve o streaming como veio.
- A leitura em voz alta toca MP3 pré-gerados (`sveltekit/src/lib/voz.ts`),
  servidos a partir de `VITE_AUDIO_BASE_URL`. O botão só aparece quando o
  arquivo existe (um HEAD no Storage). Os caminhos são
  `biblia/<livro>/<n>.mp3`, `biblia/introducoes/<livro>.mp3`,
  `biblia/comentarios/<livro>/<c>-<v>.mp3`, `devocionais/...` e
  `biblioteca/<seção>/<slug>/<n>.mp3`. O download guarda os arquivos no
  Cache Storage `tabernaculo-audios`. A geração dos MP3 é em lotes, fora deste
  repositório.
- Fontes Cinzel e Montserrat servidas pelo próprio app.
- O conteúdo (Bíblia, comentários, falas divinas, introduções, devocionais,
  cronogramas e livros) são os JSON de `assets/`, carregados sob demanda: na
  Bíblia, um arquivo por capítulo na pasta de cada livro, com o índice leve
  `indice.json` (a divisão é do `tools/biblia/dividir_biblia.py`); um arquivo
  por livro nos comentários, nas falas divinas e nas introduções; na
  Biblioteca, um arquivo por capítulo; um por dia em cada devocional anual
  (`tools/devocionais/dividir_devocionais.py`); e os cronogramas anuais. O
  `preparar-dados.mjs` gera os índices de busca no build.

## Estrutura

```text
sveltekit/
  src/routes/      telas, uma pasta por rota
  src/lib/         componentes e lógica (estado, conta, voz, planos, livros...)
  src/service-worker/  offline e push
  scripts/         preparação dos dados e das licenças
  dados-fonte/     catálogo da Biblioteca, instruções das personas, tempos do
                   áudio e marcos
  icones/          ícones do PWA
  static/          manifestos, abertura; textos, capas e fontes são gerados
  tests/           testes (node --test)
assets/            biblia/, devocionais/ (manha_noite/, promessas/,
                   interprete/), biblioteca/ (livros/, sermoes/, revista/),
                   planos/, imagens, fontes e licencas/
test_regras/       testes das regras do Firestore e do Storage no emulador
functions/         Cloud Functions (TypeScript)
hospedagem/        raiz do site e Worker da Cloudflare
legado/            despedidas dos endereços antigos
tools/             scripts de apoio ao conteúdo (Python)
```

## Conteúdo

Todo o conteúdo bíblico e devocional já está carregado e verificado, inclusive
os comentários de Spurgeon por versículo. Os scripts de apoio moram em `tools/`:
`validar_comentarios.py` (31.102 comentários, 0 erros; confere estrutura,
citações contra a King James e proibições), `quase_literal.py` (acha nos
comentários versículos citados sem aspas e com palavras trocadas),
`introducoes/checar_intro.py` (as 66 introduções passam), `capa_para_webp.py`
(capas da Biblioteca), `biblioteca/` (pipeline dos livros, ver "A Biblioteca")
e `falas_divinas/` (as palavras de Deus em vermelho). Os validadores ficam como
rede de proteção para quando um texto for editado. A geração de áudio (TTS) e a
validação dos MP3 com Whisper ficam fora do repo, em `C:\Users\felip\audio_gen`,
e não são versionadas aqui.

| Conteúdo | Situação |
| --- | --- |
| King James 1611 | 66 livros, 1189 capítulos, **31.102 versículos, bate exatamente com o canon** |
| Manhã e Noite | 366 dias, todos com manhã e noite (732 entradas) |
| Promessas de Deus | 366 de 366 traduzidos |
| *O Intérprete* | 366 dias, manhã e noite (732 leituras), revisados; falta o áudio |
| Cronogramas anuais | Três planos (Tabernáculo, cronológico e Gênesis a Apocalipse), de 365 dias (366 em ano bissexto); o do Tabernáculo tem 455 faixas e os 1.189 capítulos |
| Biblioteca | 48 livros de Spurgeon traduzidos e revisados, na ordem de publicação em inglês: *Um Catecismo Puritano*, *A Confissão de Fé Batista de 1689*, *O Santo e o Seu Salvador*, *Pedras Lisas Tiradas de Antigos Riachos*, *Respigas entre os Feixes*, *Nosso Próprio Hinário*, *Conversas de João Lavrador*, *Tesouro de Davi* (só o texto de Spurgeon, 149 salmos; o Salmo 119 está no *Alfabeto de Ouro*), *Penas para Flechas*, *Lições aos Meus Alunos*, *Tipos e Emblemas*, *Comentando e Comentários*, *O Tabernáculo Metropolitano*, *As Gloriosas Realizações de Cristo*, *A Bíblia e o Jornal*, *O Consolador dos Aflitos*, *Pregadores Excêntricos*, *A Hora Livre*, *Retratos de João Lavrador*, *Conversas com Lavradores*, *Flores de um Jardim Puritano*, *Esboços de Sermões*, *Somente pela Graça*, *Alfabeto de Ouro*, *Segundo a Promessa*, *Os Saleiros*, *Ao Redor do Portão Estreito*, *Sermões em Velas*, *Memórias de Stambourne*, *O Maior Combate do Mundo*, *Mensagens à Multidão*, *O Fio do Labirinto*, *O Evangelho do Reino*, *O Pastor em Oração*, *A Arte de Ilustrar*, *O Ganhador de Almas*, *Até que Ele Venha*, *Conselhos aos Obreiros Cristãos*, *Flechas Farpadas*, *Nós nos Esforçamos*, *Autobiografia*, *Pescadores de Crianças*, *Cristo no Antigo Testamento*, *Um Ministério Completo*, *Apenas uma Reunião de Oração*, *Quadros do Peregrino*, *As Orações de C. H. Spurgeon* e *Cartas de Spurgeon* |
| 66 introduções | Completas, revisadas em fatos e linguagem; a frase final de cada uma conferida no original |
| Comentários por versículo | 31.102, um por versículo, escritos e validados livro a livro |

Regras que valem para os assets anuais (os dias em
`assets/devocionais/*/*.json` e
`assets/planos/*.json`):

- **Chave de data é DD-MM**, dia primeiro, como se escreve a data em português.
- **O versículo dos devocionais não é traduzido**: vem da fonte do devocional
  (não da Bíblia do app), e em dias com 2+ epígrafes verdadeiras todos os
  versículos entram no campo `versiculo`.
- **Sem travessões** nos textos do Tabernáculo e nos do Felipe (por pedido do
  usuário; nos de Spurgeon eles são permitidos, com moderação) e **sem aspas
  curvas**: vírgula, ponto e vírgula ou ponto, e aspas retas `"`.
- **Referências no JSON precisam resolver no canon do app** (montado dos
  `indice.json` de `assets/biblia/` e resolvido em
  `sveltekit/src/lib/referencias.ts`). Atenção às acentuações não óbvias:
  "Oseias" **sem** acento.
- **Voz vitoriana de Spurgeon**, tratando o leitor por "tu"; citações bíblicas
  no registro King James do app.

### Fidelidade da tradução do Manhã e Noite

Decisões por dia, com a fonte em inglês preservada verbatim onde o original
estava truncado/corrompido: 08-05 manhã usa ref "1 João 5:13" mas o corpo trata
do homem impotente de João 5 (assim na fonte EN); 11-06 noite preserva o trecho
corrompido "a e a batalha"; 18-05 e 24-11 começam com marcadores de versículo
("Colossenses 2:9,10" etc.); 29-08 manhã traz o epitáfio de William Carey.
Candidatos a revisão manual, se algum dia houver versão editorial.

### As 66 introduções

- As **frases** finais foram conferidas no original em inglês em out/2026: cada
  uma traz `quoteOriginal` e `quoteUrl` (spurgeon.org, ccel.org), e a fonte
  traduzida no formato "Sermão N: Título traduzido". Frase sem original
  conferido não pode ir com `quoteAttributed: true`.
- O **cartão da frase** é um link para a obra de onde ela vem. Com `quoteWork`
  e `quoteChapter` abre o capítulo da Biblioteca em modo consulta
  (`/consultar/<slug>/<capítulo>`, o mesmo do chat); com `quoteReading`
  (`manha`, `noite` ou `promessas`) e `quoteDay` (`dd-mm`) abre a leitura do
  devocional nesse dia, no ano corrente. Sem destino que exista na estante, o
  cartão é só texto. A frase com link vem copiada da tradução do app, e o link
  é a prova dela: o `checar_intro.py` confere o trecho no capítulo, e a
  frase com link dispensa `quoteOriginal` e `quoteUrl`. As 66 têm destino:
  Salmos (*O Tesouro de Davi*), Eclesiastes (*Manhã e Noite*) e as outras
  64 nos dois Púlpitos, ainda em inglês nos recursos extras, com
  `quoteOriginal` e `quoteUrl` mantidos até a tradução substituir cada
  `_en` pelo arquivo final; fora dos recursos extras o cartão dessas 64
  é só texto. O cartão não tem linha de link: o cartão inteiro abre o
  destino. No texto das seções, obra ou sermão citado também é link: o
  "Sermão N" sublinhado, no estilo da referência de versículo dos cards da
  Hoje, abre o capítulo do púlpito em modo consulta, e o título inteiro de
  uma obra da estante abre o sumário dela; em "Spurgeon em", esses links
  usam a cor primária do tema. Sermão de púlpito ainda em
  inglês só vira link nos recursos extras. A reescrita das 66 está em
  `tools/introducoes/REESCRITA.md`.
- Os **fatos** (autoria tradicional, capítulos, episódios bíblicos e da vida de
  Spurgeon) foram revisados contra `tools/introducoes/spurgeon_fontes.md`; a
  seção "Spurgeon em [Livro]" só conta episódio com fonte.
  `python tools/introducoes/checar_intro.py <slug>` confere citações da King
  James,
  pontuação, vocabulário e o formato da frase.
- O **tom** foi calibrado em 07/08/2026 para soar como Spurgeon de verdade
  (355 pontos de exclamação em 63.042 palavras, 56,3 por 10 mil): ajustes
  pontuais de clímax, quase todos em "Contribuição para a Bíblia" e "Spurgeon
  em [Livro]"; "Estrutura" ficou sem nenhum toque.
- O endereçamento por **"tu"** foi corrigido (a "vós" predominava); texto
  bíblico citado com referência e plural histórico legítimo continuam "vós" de
  propósito, porque é a King James do app e precisa continuar byte a byte igual
  ao asset.
- Nenhuma construção retórica virou tique: "Aqui está" é o mais comum, com
  19/66, abaixo do teto de 22/66.

### A Biblioteca (livros de Spurgeon)

Livros de Spurgeon em domínio público, traduzidos para o app e lidos por
capítulo. É uma aba da barra de baixo (no lugar de Notas): a Hoje mostra os
livros em leitura ("Seus livros"), e cada nível tem URL própria
(`/biblioteca`, `/biblioteca/<slug>` para o sumário, `/biblioteca/<slug>/<n>`
para o capítulo *n*, a partir de 1). O interruptor `bibliotecaAtiva` do painel
liga e desliga a aba.

- **Catálogo**: `sveltekit/dados-fonte/catalogo.json` (slug, título, subtítulo,
  seção, capa e tema), na ordem da estante. Um livro só entra aí depois de
  traduzido e auditado por inteiro; a estante não mostra livro pela metade. O
  slug é em português e vale para a pasta da obra em
  `assets/biblioteca/<seção>/<slug>/`, a URL e a capa. O total de capítulos vem
  do índice da obra, contado pelo `preparar-dados.mjs`, sem carregar o texto.
- **Compartilhar**: o cartão do livro, na estante e no sumário, oferece
  compartilhar o livro, e o capítulo, o capítulo. A mensagem convida a ler
  ("Venha ler *\<livro\>* na Biblioteca do Tabernáculo") e traz o link
  absoluto.
- **Consulta**: quem chega a um capítulo por fora da leitura (a resposta do
  chat, a busca, a linha do tempo) o abre por `/consultar/<slug>/<n>`, que não
  grava posição nem marca leitura. Com `?paragrafo=<p>` (a partir de 1), abre
  rolado até o parágrafo. "Terminar a leitura" não aparece e o livro continua
  com o progresso que já tinha.
- **Filtro de sermões por livro da Bíblia**: o texto-base é reconhecido nos
  primeiros parágrafos de cada capítulo, em português e, nos púlpitos, em
  inglês. As obras com o filtro estão na lista `deSermoes` de
  `sveltekit/src/routes/biblioteca/[obra]/+page.server.ts`; livro de sermões
  novo entra ali.
- **Busca no texto**: o `preparar-dados.mjs` monta um índice invertido em 16
  pedaços, e a busca baixa só o que precisa.
- **Linha do tempo**: os marcos ficam em
  `sveltekit/src/lib/linha-do-tempo.ts`, com data e fato tirados da
  *Autobiografia* do app.
- **Trocar de capítulo**: o mesmo comportamento da Bíblia. No celular, deslizar
  na horizontal, com "Desfazer"; no teclado, as setas esquerda e direita; e a
  barra de setas no rodapé quando "Setas para virar o capítulo" está ligado.
  Deslizar para fora da borda, no primeiro ou no último capítulo, fecha o livro
  com o som de livro fechando e devolve à estante, sem concluir a leitura; na
  Bíblia, em Gênesis 1 e Apocalipse 22, devolve à Hoje.
- **Terminar a leitura**: no último capítulo, avançar pelo botão "Terminar a
  leitura" pede confirmação, dá o livro como lido e volta à estante com a
  posição e os capítulos lidos zerados; destaques e notas ficam. O livro sai de
  "Seus livros" na Hoje e só volta quando for aberto de novo, do primeiro
  capítulo. O sumário tem o mesmo "Terminar a leitura" enquanto há leitura em
  andamento.
- **Capítulo lido sozinho**: rolar até o fim de um capítulo o marca como lido
  (o botão "Marcar como lido" vira "Capítulo lido" e desmarca num toque).
- **Asset**: obra dividida na pasta dela,
  `assets/biblioteca/<seção>/<slug>/` (`livros/`, `sermoes/` ou `revista/`):
  um `indice.json` leve e um JSON por capítulo sem zero à esquerda (`1.json`,
  `2.json`...). Na revista é uma pasta por ano (`1865/1.json`...). Quem divide é
  o `tools/biblioteca/dividir_biblioteca.py`, que confere contagem e conteúdo
  antes de tirar o JSON único. Enquanto está em inglês, os arquivos levam `_en`
  (`indice_en.json`, `1_en.json`...), e traduzido, cada capítulo substitui o
  seu. O sumário e os filtros leem só o índice, e o leitor abre um capítulo por
  vez.
- **Capa**: `assets/imagens/capa_<slug>.webp`, 450x600, na família das capas de
  livro descrita em `DESIGN.md` (couro na cor da obra, pintura do tema,
  Spurgeon num medalhão). `python tools/capa_para_webp.py <imagem> <slug>` tira
  o fundo claro do render e grava o WebP. Livro da mesma cor do fundo precisa
  vir em PNG com fundo transparente.
- **O que o usuário guarda** (`sveltekit/src/lib/livros.ts`): onde parou
  (capítulo e fração da rolagem), capítulos lidos e destaques com nota por
  parágrafo. Fica no aparelho e, com a conta, sobe para o campo `livros` de
  `usuarios/{uid}`, com a regra em `firestore.rules`. Por livro, a "volta"
  (quantas vezes foi terminado) maior vence por inteiro; na mesma volta, os
  capítulos lidos se somam e vale a posição mais recente; os destaques se somam
  e, no mesmo parágrafo, vale a mudança mais nova. O envio usa `mergeFields`, e
  não `merge: true`: a mescla do Firestore une os mapas por dentro, e a
  `posicao` que "Terminar a leitura" tira continuava na nuvem.
- **Fonte e tradução**: o texto em inglês vem do CCEL (domínio público) e a
  tradução é nossa; as edições em português existentes não são livres. Os
  versículos **não são traduzidos de novo**: toda citação da Escritura é
  copiada literalmente da King James do app. Registro de Spurgeon ao leitor
  ("tu"), português do Brasil, com o travessão onde o original tem e sem aspas
  curvas.
- **Pipeline** (`tools/biblioteca/`):
  1. `livro.py --extrair <slug> <txt>` gera `<slug>_en.json`.
  2. A tradução fica em `<slug>_pt/NN.json` (NN = índice do capítulo + 1), um
     arquivo por capítulo, com os mesmos parágrafos do inglês e o campo
     `citacoes` (`{ref, trecho}`, cada trecho literal da King James).
  3. `checar_capitulo.py <slug> <índice>` confere paridade de parágrafos,
     proibições e as citações contra a King James.
  4. `auditar_livro.py <slug>` roda tudo no livro e acusa citação sem registro,
     trecho entre aspas fora da King James, frases perdidas e suspeitas de
     português de Portugal.
  5. `revisar_livro.py <slug>` resume a revisão para ler de uma vez, e
     `checar_en.py <slug>` confere o inglês extraído antes de traduzir. A
     omissão de frases é o erro mais comum do tradutor: parágrafo com muito
     menos palavras ou frases que o original se refaz por inteiro.
  6. `livro.py --montar <slug>` valida e grava
     `tools/biblioteca/montados/<slug>.json`, arquivo de trabalho que nunca vai
     para `assets/`. O livro só passa para
     `assets/biblioteca/<seção>/<slug>/`, já dividido, depois da revisão, junto
     com a entrada no catálogo.

  Os JSON de trabalho (`<slug>_en.json` e `<slug>_pt/`) só existem enquanto o
  livro está sendo traduzido: depois do `--montar`, o que vale é o asset.

## Decisões que não devem ser refeitas

Registro das decisões de arquitetura e de produto, para não serem reabertas sem
motivo novo.

### Produto

- **Sequência de dias (streak)** — recusada de propósito: transformar um dia
  perdido em perda visível corta contra o espírito de um app devocional.
- **Áudio** — recusado inicialmente: voz sintética lendo Escritura mal é pior
  que não ter. Revisto em 17/08/2026 com a Google Cloud Text-to-Speech (voz de
  barítono, qualidade de narrador). Revisto de novo em 26/08/2026: trocado por
  MP3 pré-gerados numa voz que remete ao tom de Charles Spurgeon, mais natural
  que TTS em tempo real, com download opcional — ver
  "Leitura em voz alta" acima.
- **Cores de marcação** — mais taxonomia do que um leitor só precisa.
- **Sincronização entre aparelhos** — a cópia por exportar/importar cobria o
  risco real (perder as notas). Reaberta em 09/08/2026 quando o motivo mudou
  (o app passou a ser compartilhado com dezenas de pessoas): a conta Google ou
  Apple é a forma atual de não perder nada (ver "Conta Google ou Apple"
  acima); exportar/importar continua como cópia manual.

### Arquitetura e comportamento

- **A virada manhã/noite é por horário fixo do aparelho, não pelo sol do
  lugar.** 0h-17h59 manhã, 18h-23h59 noite. A versão por geolocalização
  (nascer e pôr do sol) foi removida junto das permissões de localização.
- **As setas de capítulo nascem ligadas só onde não há gesto de toque**: no
  celular, deslizar já passa a página e a alça na borda indica o gesto. A
  opção continua nos Ajustes, para quem usa leitor de tela, que não faz o
  deslize (`setasDoRodape` em `sveltekit/src/lib/preferencias.ts`).
- **As três leituras do devocional se alternam por chips**: três segmentos do
  tamanho de "Promessas de Deus" nunca cabem num celular.
- **As fontes são variáveis** (Cinzel e Montserrat), servidas pelo próprio app.
  Os arquivos de `assets/fontes/` devem ser enxugados para o latim que o app
  escreve por `tools/enxugar_fontes.py` (cerca de 870 KB para 275 KB, eixo
  `wght` inteiro): trocou o arquivo da fonte, roda o script de novo antes de
  commitar.
- **Há dois temas, e as telas leem as variáveis de `sveltekit/src/app.css`**,
  não a cor direto. **O claro não é o escuro invertido**: o dourado sobre
  pergaminho dá 2,1:1 e é ilegível, então o destaque vira bronze.
- **O tamanho do texto escala por inteiro só no corpo de leitura** (de 0,7× a
  2×); títulos e os demais textos escalam só 30% do pedido, sem encolher e com
  teto de 1,3×, para não empurrar a barra de baixo nem quebrar o cabeçalho. Só
  os valores de `escalasDeLeitura` valem.
- **A cópia de segurança das notas sai como texto**, pela folha de compartilhar
  ou copiada, não por arquivo. Importar **funde**, nunca substitui.
- **A busca das Marcações filtra referência e nota, não o corpo do versículo**:
  o texto é carregado sob demanda, e trazer todos para uma busca em memória
  derrubaria esse carregamento tardio.
- **Compartilhar gera cartão-imagem**
  (`sveltekit/src/lib/cartao-imagem.ts`): o versículo ou a citação sai como
  PNG na identidade do app, com o texto junto e o link que reabre a leitura.
  O navegador que recusa arquivo, como o Firefox no computador, recebe só o
  texto. Copiar continua só texto.
- **A assinatura de Spurgeon é uma imagem tingida pela cor do metal do tema**,
  em vez de dois arquivos para manter em sincronia.
- **O avatar da Hoje é a foto que o provedor envia (ou a inicial do nome),
  nunca uma imagem fixa do app** (20/08/2026). Sem upload, sem Storage. O toque
  abre o perfil (`/perfil`), onde moram o Sair e o Apagar conta.
- **Excluir um plano e sair dele são ações diferentes** (20/08/2026): excluir
  apaga o plano para todos os participantes, e só quem criou pode; sair apaga
  apenas a própria participação.
- **O criador escolhe entre excluir para todos e sair só ele** (24/12/2026),
  quando o plano já tem outros participantes.
- **Plano excluído não volta** (25/12/2026): excluir ou sair de um plano grava
  uma lápide (`planos_apagados`, id → instante) que sobe com a conta e vence a
  união dos dois lados.
- **Editar um plano depois de criado** (04/09/2026): nome, livros, dias e a
  inclusão e posição dos devocionais, pelo mesmo formulário da criação; num
  plano compartilhado, só o criador. Mudar livros ou dias remonta o plano e
  apaga o progresso, e o botão vira "Mudar e reiniciar". A regra do Firestore
  (`planoEditavelPeloCriador` em `firestore.rules`) não deixa o criador mexer
  na entrada alheia: ele grava uma `revisao` nova no documento, e o app de cada
  participante, ao ver revisão diferente, zera os próprios dias e carimba a
  revisão. Até lá, os dias dele não contam.
- **Devocionais dentro do plano personalizado** (31/08/2026): o plano pode
  incluir os devocionais cuja referência cai nos capítulos do dia (Manhã,
  Noite, Promessas e *O Intérprete*), antes ou depois deles, sem repetir. Só
  planos criados pelo usuário têm a opção; o cronograma anual não muda
  (`sveltekit/src/lib/planos.ts`).
- **Os players de voz separam pausar de parar**: tocando, um toque pausa e
  outro botão encerra; pausado, tocar de novo retoma de onde parou.
- **Velocidade da leitura em voz** (22/09/2026): 1x → 1,25x → 1,5x → 1,75x →
  2x, vale para o app inteiro e fica salva.
- **Selecionar vários versículos do capítulo**: toque longo entra no modo de
  seleção, e nele o toque simples marca ou desmarca. Copiar e Compartilhar
  juntam os vizinhos em faixa ("João 3:16-18, 20"), com o texto na ordem do
  capítulo. O texto do leitor da Bíblia não é selecionável: a seleção de
  palavras brigaria com o toque longo.
- **Funcionalidades se ligam e desligam pelo painel admin, sem reimplantar**:
  os valores moram no Firestore (`config/recursos`), o app os lê por
  `sveltekit/src/lib/recursos.ts` e o painel `/admin` (só a conta do dono, com
  entrada nos Ajustes) os edita na hora. Os campos são
  `planoPersonalizadoAtivo`, `ouvirTextosAtivo`, `cronogramaAtivo`,
  `manhaAtivo`, `noiteAtivo`, `promessasAtivo`, `bibliotecaAtiva`,
  `comentarioNoCapituloAtivo`, `interpreteAtivo` e `conversasAtivas`, mais
  `loginAppleAtivo` (desligado por padrão), `recursosExtrasAtivo` (também
  desligado: a revista e os púlpitos; só é ligado com os áudios publicados, e a
  conta do dono vê tudo antes disso) e `bibliotecaDivididaAtivo` (ligado por
  padrão desde 28/12/2026: a Biblioteca em Livros e Sermões para todos). Sem o
  documento, cada campo vale o padrão ligado, exceto o Apple e os recursos
  extras. Sem Remote Config: o Firestore que o app já usa é o
  servidor de configuração.
- **Conversas abertas a toda conta, com uma mensagem grátis por persona**
  (27/12/2026): o registro mora no campo `usoDasConversas` de `usuarios/{uid}`,
  fora do histórico do chat, e apagar a conversa não devolve a mensagem. Quem
  decide é o servidor (`functions/src/proxy_conversas.ts`): a mensagem é
  reservada e só conta quando chega uma resposta com texto. Antes de perguntar,
  o chat confere a conta, para um segundo aparelho não ganhar outra. Depois da
  grátis, o campo de mensagem dá lugar ao convite de falar com o Felipe pelo
  WhatsApp (`VITE_WHATSAPP_NUMERO`, vazio esconde o link; um número brasileiro
  de 10 ou 11 dígitos ganha o 55). Com as duas usadas, dá para tirar a aba do
  menu e devolvê-la, pela própria aba ou pelos Ajustes.
- **Convidados conversam sem limite**: o dono e os e-mails em
  `convidados/{email}` (id em minúsculas). Os convites ficam fora de
  `config/recursos` porque esse documento é público: a lista que morava nele
  entregava o e-mail de todos a qualquer pessoa. Cada conta lê só o próprio
  convite; só o dono lista e escreve. Enquanto o campo antigo existir, o painel
  mostra "Migrar convidados".
- **Planos próprios não têm allowlist**: basta a conta logada e o interruptor
  `planoPersonalizadoAtivo`.
- **Dias lidos do cronograma têm ano** (`AAAA-MM-DD`, com o prefixo do plano
  anual quando não é o padrão): a chave `DD-MM` sem ano faria o que foi lido em
  2026 aparecer como lido em 2027. Chaves `DD-MM` antigas são convertidas na
  leitura: de 28/07 em diante é 2026, antes é 2027
  (`sveltekit/src/lib/estado.ts`). As chaves de `assets/devocionais` e
  `assets/planos` continuam `DD-MM`: identificam o dia do calendário, não uma
  leitura feita.
- **Nota tem carimbo de edição** (`em`, opcional, ms desde a época): no
  importar e na sincronia, em conflito vence a nota mais recente, e nota vazia
  que chega nunca apaga a local.
- **Nada sobe para a conta antes de um puxar bem-sucedido**: a sincronia lê o
  documento, funde e só então grava. Senão um navegador novo trocaria o campo
  inteiro da conta pelo quase nada local.
- **Apagar conta reautentica antes de apagar qualquer coisa** quando o login
  tem mais de 5 min; cancelado, nada é apagado.
- **Os dados do aparelho têm dono**: quando outra conta entra, eles saem antes
  de qualquer fusão, para nada de uma conta subir para outra.
- **Plano compartilhado não perde progresso**: marcar um dia grava só aquele
  dia (`arrayUnion`/`arrayRemove` em `participantes.<uid>.lidos`), e entrar no
  plano é idempotente. A regra de `planos` separa `get` (participante ou
  documento inexistente, para o app ver "plano apagado") de `list` (só
  participante).
- **Apoio em crise no chat**: palavras de uma lista acendem o aviso com o CVV
  (188, cvv.org.br) e o 192, e toda persona leva no sistema a orientação de
  indicar essa ajuda.
- **Consentimento da LGPD**: sem o consentimento neste aparelho, nada sobe nem
  desce da conta, e recusar sai dela. O aceite também fica provado no documento
  da conta, no campo `consentimento` (`em` com a hora do servidor, `versao` e
  `finalidade`), gravado uma vez; as regras não deixam trocar nem apagar, e ele
  só some no Apagar conta.
- **O chat manda só as últimas 20 falas** ao proxy. A resposta vem em
  streaming; se a conexão cair, o parcial fica à vista com o erro e o tentar de
  novo. Resposta que bate o teto de tokens sai com um aviso de corte. A
  política de privacidade diz que o app usa o plano pago da API Gemini, no qual
  o Google não usa o conteúdo para treinar nem melhorar os produtos; se o
  faturamento for desligado, revisar esse trecho. A seção Contato da política
  mostra o `VITE_EMAIL_DE_CONTATO` para pedidos de acesso, correção ou
  exclusão.

### Lembretes diários

O lembrete é só push, sem reserva local: a Cloud Function agendada
(`functions/src/index.ts`, `enviarLembretes`, a cada minuto) manda a mensagem
pelo FCM, só com dados, e o service worker
(`sveltekit/src/service-worker/index.ts`) exibe o aviso. O cron do GitHub
Actions da primeira versão atrasava 10 a 30 min; o scheduler do Google não, e
mesmo assim há tolerância: até 60 min depois do horário cadastrado ainda
envia, uma vez por dia e por slot, marcada no próprio documento
(`ultimoEnvioManha`, `ultimoEnvioPromessas`, `ultimoEnvioLeitura`,
`ultimoEnvioNoite`, `ultimoEnvioInterpreteManha` e
`ultimoEnvioInterpreteNoite`, escritos só pela Function). A Function não lê a
coleção inteira a cada minuto: cada documento tem `proximoEnvio`, o instante em
que volta a ser lido, e a execução consulta só os vencidos (até 500), envia com
`sendEach` e grava num `batch()`. `proximoEnvio` é o próximo slot, com teto de
60 min (marcado com `ponytail:` no código: evita converter fuso para UTC).
Cadastro novo é marcado pelo gatilho `prepararLembrete`
(`onDocumentWritten` em `lembretes/{id}`, na região do banco,
`southamerica-east1`). O app grava mesclando, preservando o `proximoEnvio` e
apagando os `ultimoEnvio*` (troca de horário vale reenvio no mesmo dia); se
achar o cadastro certo mas sem `proximoEnvio`, recria o documento para o
gatilho remarcar. Só o erro de cadastro que não existe mais no FCM apaga o
documento: mensagem malformada não pode calar o aparelho. A mensagem leva
urgência alta e TTL de 1h, para o Chrome não segurar o push do PWA fechado. A
lógica de horário vive em `functions/src/regras.ts`, testada com
`npm --prefix functions run build` e depois `npm --prefix functions test`. O
log traz "N lembrete(s) vencido(s)": perto de zero nos minutos sem horário é o
sinal de que está funcionando.

- **Formato das notificações**: seis slots, cada um com o próprio horário e o
  próprio envio do dia (`SLOTS` em `functions/src/slots.ts`): Devocional da
  Manhã ("Venha ler a reflexão para sua manhã em Josué 5:12"), Promessas de
  Deus ("Venha ler a Promessa de Deus para o seu dia em Gênesis 3:15"), Leitura
  do Dia (a faixa do cronograma anual escolhido, como "Marcos 1 a 3"),
  Devocional da Noite ("Venha ler a reflexão para sua noite em Cantares 1:4") e
  O Intérprete da Manhã e da Noite ("Venha ler os comentários de Spurgeon para
  sua manhã em Gênesis 1:1-5; João 1:1-14"). Cada slot só sai com o seu
  interruptor ligado em `config/recursos`.
- **Contrato do Firestore** (`lembretes/{fid}`, id = FID; documentos antigos
  `lembretes/{token}`, id = token FCM): `{fid, minutosManha, minutosPromessas,
  minutosLeitura, minutosNoite, minutosInterpreteManha,
  minutosInterpreteNoite, planoAnual, fuso}` escritos pelo app, mais
  `ultimoEnvio*` e `proximoEnvio` escritos só pela Function. A proteção é o
  formato estrito de `valido()` em `firestore.rules` e a proibição de `list`.
- **Identificador é o FID**: o app (`sveltekit/src/lib/conta.ts`) liga o
  ouvinte `onRegistered` antes de chamar `register`, sem ele o cadastro é
  recusado, e não usa `getToken`: misturar as duas APIs desfaz o registro e o
  push para de chegar. A mensageria roda num app Firebase secundário
  (`tabernaculo-v2`, nome mantido para não trocar o FID). O app só regrava o
  cadastro quando algo mudou (horários, plano anual ou fuso).
- **Conteúdo da Function**:
  `functions/src/assets/conteudo-lembretes.json` (366 dias) traz só as
  referências de Manhã, Noite e *O Intérprete*, o título e a referência da
  promessa e as faixas dos três cronogramas. Regenerar se o conteúdo anual
  mudar.
- **Na web do iPhone, só instalado na tela de início**: o Safari entrega Web
  Push apenas a site adicionado à tela de início (iOS 16.4+), e a permissão tem
  de ser pedida por gesto já dentro do app instalado. Android/Chrome recebe em
  aba comum. Por isso, no iPhone fora do app instalado
  (`lembretesPedemInstalar` em `sveltekit/src/lib/instalacao.ts`), os Ajustes
  levam aos passos de instalar em vez de ligar o lembrete.
- **Toque na notificação**: reaproveita a aba aberta e abre a Hoje com
  `?lembrete=<chave>`, que leva à leitura certa. Leitura desligada no painel
  cai na Hoje. A Leitura do Dia de um capítulo só abre a Bíblia com o contexto
  do dia; de vários, o Plano no dia certo (31/12/2026).
- **Deploy**: o job `firebase` do `deploy-web.yml` publica regras e functions.
  Requer plano Blaze (billing ativa; consumo fica dentro do free tier).

### Web

- **Cada aba com a própria URL** (09/08/2026), pelas rotas em
  `sveltekit/src/routes/`. O Worker da Cloudflare entrega o `200.html` para os
  caminhos do app, então abrir `/tabernaculo/biblia` direto ou dar F5 funciona.
- **Aba Conversas** (19/08/2026): as conversas têm a própria aba
  (`/conversas`), com uma carta por persona abrindo o histórico. É a única
  entrada do chat em todas as larguras.
- **Prévia de link (Open Graph)**: `og:image` absoluta (o WhatsApp não resolve
  caminho relativo). É uma prévia só para o site inteiro.
- **Link direto**, formato `?ler=joao.3.16` (capítulo sem versículo:
  `?ler=joao.3`). Parâmetro de consulta, não caminho: a escolha vem da época do
  GitHub Pages, que devolvia 404 para caminho desconhecido, e o formato ficou
  para os links já enviados continuarem abrindo.
- **Planos só para quem tem conta**: a aba "Meus planos" continua visível, mas
  sem login mostra o cartão de entrar. Um link de plano compartilhado aberto
  sem conta também pede o login.
- **Identidade neutra**: `<title>`, `apple-mobile-web-app-title` e
  `short_name` são "Tabernáculo" (a foto e o nome do usuário saíram da web
  pública). `orientation` do manifesto é `any` (a trava em retrato contradizia
  o trilho lateral).
- **Aviso de perda de notas**: faixa no alto de Notas com "Exportar cópia".
  O risco de o navegador limpar o armazenamento não some porque a pessoa viu o
  aviso.
- **Conta Google ou Apple e cópia na nuvem** (19/08/2026): o documento
  `usuarios/{uid}` tem os campos `copia`, `conversas`, `usoDasConversas`,
  `lembretes`, `planos`, `livros`, `consentimento` e `atualizadoEm`
  (`sveltekit/src/lib/conta.ts`), gravados com `mergeFields`. O que muda no
  aparelho sobe pouco mais de um segundo depois, e o app sincroniza de novo
  quando a janela volta a ficar visível. **Remoção não sincroniza** nas
  marcações (funde e nunca apaga); planos apagados têm lápide própria.
- **Login com `signInWithPopup`** (07/12/2026), no computador e no celular: um
  retorno de página inteira pode ser entregue ao PWA instalado e deixar a aba
  original sem concluir o login. O botão Entrar abre uma folha com as opções
  (`sveltekit/src/lib/FolhaDeEntrar.svelte`). A opção Apple fica atrás de
  `loginAppleAtivo`, desligado por padrão. O login começa dentro do toque,
  nunca depois de um `await`, para o navegador não bloquear a janela.
- **As chaves entram no build como `VITE_*`**: localmente por
  `sveltekit/.env`, no CI pelos secrets do GitHub. São públicas por desenho:
  quem protege os dados são as regras do Firestore (`firestore.rules`) e a
  lista de domínios autorizados.
- **FAQ, Política de privacidade e Termos** têm rota própria (`/faq`,
  `/privacidade`, `/termos`), e o Sobre traz os links do YouTube e do
  Instagram. A política é a versão completa e a fonte da verdade sobre o que
  sobe para a nuvem. Os termos preenchem o campo exigido pela tela de
  consentimento OAuth do Google Cloud.
- **`hospedagem/robots.txt`, `llms.txt` e `sitemap.xml`** (20-21/08/2026):
  liberação de rastreamento, resumo do produto no formato `llms.txt` e sitemap
  com as rotas conhecidas, na raiz do domínio, que é onde rastreador e
  ferramenta de IA olham.
- **Páginas com HTML pré-renderizado**: o adapter estático grava o HTML das
  rotas fixas, e `/sobre`, `/faq`, `/privacidade` e `/termos` saem com o
  próprio texto, para o buscador não tratá-las como cópia da inicial.
- **Página de links** (`hospedagem/links/`, 10/12/2026): em
  `felipeambrozini.com.br/links`, com a foto em arquivo próprio
  (`felipe.webp` na página, `felipe.jpg` na prévia) e caminhos absolutos,
  porque `/links` sem a barra final resolveria um relativo a partir da raiz.
- **Convite do lembrete na Hoje** (10/12/2026): depois do primeiro dia marcado
  como lido, um cartão convida a ligar o lembrete diário, com "Agora não" por
  navegador. Fica na vaga do "Como usar" e do convite de instalar, depois
  deste, e de fora no iPhone na aba do navegador.
- **Sem Google Analytics, Sentry ou outra ferramenta de terceiros, de
  propósito.** Hoje o app também não envia relatório de erro: a Function
  `registrarErro` e o repasse `/tabernaculo/api/erro` continuam no ar, sem
  chamador (ver SECURITY.md 2.4). "Relatar um problema" (Sobre) abre o WhatsApp
  com a mensagem preenchida.
- **Instalar como app (PWA)** (14/11/2026): o `app.html` guarda o
  `beforeinstallprompt` do Chrome/Edge, e a Hoje mostra o cartão de instalar na
  vaga do "Como usar", depois que ele é dispensado, até o "Agora não". O Sobre
  tem o item fixo, para quem mudou de ideia. Sem convite do navegador (Safari,
  Firefox), o app mostra o caminho pelo menu. No computador, o
  `launch_handler` (`navigate-existing`) do manifesto faz o link abrir na
  janela do PWA já aberta.
- **Offline**: o service worker (o mesmo que exibe o push) pré-cacheia o shell
  do app com `cache: 'reload'` e guarda textos e capas, num cache à parte
  (`tabernaculo-textos`), depois de abertos. Navegação é rede primeiro e cai no
  cache sem conexão. Nos Ajustes, "Textos offline" mostra o que está guardado
  e baixa os comentários e os livros da Biblioteca.
- **Portão de 18 anos no chat** (19/11/2026): sem a confirmação não há
  histórico nem campo de mensagem. A resposta fica por navegador
  (`tabernaculo:maior-de-idade`), fora da cópia da nuvem. É autodeclaração, não
  prova de idade.
- **Denúncia de resposta da IA** (19/11/2026): o botão "Denunciar resposta"
  aparece nas falas da persona e grava em `denuncias/{id}` (create-only nas
  regras, uid igual ao da conta). Vão a pergunta que antecedeu, a resposta, o
  motivo, o detalhe opcional, a persona, os ids de conversa e mensagem, a
  versão e a plataforma; nunca o e-mail ou o nome.

### Ícone, abertura e fontes

- **O ícone é o desenho do Tabernáculo** (25/11/2026, com o nome novo): a
  tenda de Êxodo 26, com o telhado de coberturas, as colunas sustentando a
  cortina da porta e a candeia acesa lá dentro, que também lembra o pórtico do
  Metropolitan Tabernacle de Spurgeon. É geometria pura, numa cor só. Antes foi
  a marca-texto "Devocional" (20/08/2026) e, antes dela, a foto do Felipe. Os
  PNGs prontos moram em `sveltekit/icones/` e o `preparar-dados.mjs` os copia
  para o app.
- **A abertura** (01/01/2027) é um vídeo do app, um para o tema escuro e outro
  para o claro (`sveltekit/static/abertura-dark-longa.mp4` e
  `abertura-light-longa.mp4`), sem som; as versões curtas são GIF. Quem pede
  menos movimento vê o quadro parado. Nos Ajustes a pessoa escolhe quando a
  abertura passa inteira ("Sempre", "Primeira do dia", o padrão, ou "Nunca") e
  a duração (`sveltekit/src/lib/abertura.ts`). Se o app não montar, o
  `sveltekit/src/app.html` tira a abertura da frente e recarrega uma vez.
- **A tela que o Android mostra antes do app instalado nasce vazia**, só na
  cor do tema, por um truque deliberado (27/12/2026): o `name` do manifesto é
  um espaço (o `short_name` continua "Tabernáculo", para o lançador), não há
  ícone `maskable` na lista e o único ícone grande é o vazio
  (`Icon-vazio-512.png`). A splash do Chrome pega o vazio e o lançador pega o
  ícone de 192 de verdade. Riscos: numa densidade diferente o Chrome pode
  escolher outro ícone, e sem `maskable` o ícone do lançador pode ganhar fundo
  ou recorte do Android. Mudança no manifesto só vale depois de desinstalar e
  reinstalar o PWA.
- **Na instalação do PWA a pessoa escolhe o ícone, claro ou escuro**
  (27/12/2026). São dois manifestos em `sveltekit/static/`
  (`manifest-claro.webmanifest` e `manifest-escuro.webmanifest`), com o mesmo
  `id`, `start_url` e `scope`; só ícones, `background_color` e `theme_color`
  mudam. O `manifest.webmanifest` é o padrão escuro. Um script no `<head>` do
  `app.html` lê `?icone=` ou a escolha salva (`localStorage`, chave
  `icone_do_app`) e aponta o manifesto e o `apple-touch-icon`; trocar de ícone
  recarrega a página, com `?instalar=1` para o passo reabrir sozinho
  (`sveltekit/src/lib/instalacao.ts`).
- **O movimento do app** segue o DESIGN.md: curto, `easeOutCubic`, e parado
  com animações reduzidas. As peças ficam em `sveltekit/src/lib/movimento.ts` e
  nos componentes. Fechar a leitura de um dia toca um sino curto, e os sons são
  sintetizados no navegador (`sveltekit/src/lib/sons.ts`), sem arquivo para
  baixar.

## Rodando

```bash
cd sveltekit
npm ci
npm run dev
```

Para ter conta (Google ou Apple), IA, áudio e lembretes, crie o
`sveltekit/.env` a partir de `sveltekit/.env.example` e preencha as variáveis
`VITE_*`. O `VITE_EMAIL_DE_CONTATO`, que o deploy também passa, ainda não está
no exemplo. Sem as chaves o app abre e degrada só nesses recursos.

O `sveltekit/scripts/preparar-dados.mjs` roda sozinho antes de `dev`, `build`,
`check` e `test`: copia os textos de `assets/` para `sveltekit/static/dados`
(fora do git), gera os índices e o catálogo em `sveltekit/src/lib/gerado/` e
monta o índice de busca, as capas, as fontes e os ícones.

### Login com Apple

O botão "Entrar com Apple" precisa de configuração fora do código, porque a
Apple exige o Apple Developer Program pago. Ele nasce escondido: o interruptor
`loginAppleAtivo` (painel `/admin`, desligado por padrão) só deve ser ligado
depois desta configuração:

- no Firebase, Authentication → Sign-in method → Apple, com o Service ID, o
  Team ID, o Key ID e a chave privada criados no Apple Developer;
- no Apple Developer, o Service ID com o retorno
  `https://<projeto>.firebaseapp.com/__/auth/handler` e o domínio do app em
  "Domains and Subdomains";
- o e-mail de relay da Apple (`noreply@<projeto>.firebaseapp.com`) para quem
  escolhe esconder o endereço.

## Testes e análise

Dentro de `sveltekit/`:

```bash
npm run check
npm test
npm run build
```

O `npm test` roda os arquivos de `sveltekit/tests/` com o `node --test`.

As regras do Firestore e do Storage têm testes no emulador, que precisa de
Java, e a Cloud Function tem os dela:

```bash
npm --prefix test_regras install
npm --prefix test_regras test
npm --prefix functions run build
npm --prefix functions test
```

O Markdown do projeto quebra em 80 colunas, com as exceções do MD013 em
`.markdownlint.jsonc` (tabela e bloco de código). No Claude Code, o hook
`.claude/hooks/markdownlint.mjs` roda o `markdownlint-cli2` (via `npx`) a cada
`.md` editado e devolve os alertas para serem corrigidos na hora.

## Publicação na web

O site mora em `https://www.felipeambrozini.com.br/tabernaculo/`, na
Cloudflare; o Firebase cuida de login, Firestore, Storage e Functions. O push
na `main` dispara o "Deploy web" (`.github/workflows/deploy-web.yml`), que
também roda à mão (`workflow_dispatch`). Push só de `.md` não dispara nada.
São três jobs:

- `regras-e-functions` roda os testes das regras no emulador e os da Function;
- `site-cloudflare` monta o `sveltekit/` com `BASE_PATH=/tabernaculo`, junta o
  build, `hospedagem/` e `legado/` e publica com `wrangler deploy`. Não espera
  os testes, e o workflow não roda o `npm run check` nem o `npm test`: rode os
  dois antes do push;
- `firebase` publica functions e as regras do Firestore e do Storage, depois
  que `regras-e-functions` passa.

Uma mudança em `firestore.rules` ou `storage.rules` vai para produção no
próximo push, sem publicar à mão no console. As chaves de API vêm dos secrets
do environment `github-pages` e entram no build como `VITE_*` (ver
[sveltekit/FIREBASE.md](sveltekit/FIREBASE.md) e `SECURITY.md §3.1`). As
actions estão fixadas em commit SHA completo, não em tag mutável. O service
account do deploy precisa do papel **Cloud Functions Admin**
(`roles/cloudfunctions.admin`) para publicar a Function HTTPS pública
(`registrarErro`, `invoker: public`).

Em `hospedagem/cloudflare/`:

- `worker.js` repassa o POST de `/tabernaculo/api/erro` para `registrarErro`,
  responde as despedidas de `/devocional/` e `/tabernaculo-v2/` e entrega o
  `200.html` nas rotas do app sem extensão (Sobre, FAQ, privacidade e termos
  têm HTML próprio, pré-renderizado);
- `_redirects` leva `/` e o antigo `/tabernaculo-flutter/` para
  `/tabernaculo/` e serve a página de `/links`;
- `_headers` traz os cabeçalhos de segurança e de cache.

Para voltar atrás, reverta o commit (`git revert`) e faça um novo push.

O endereço antigo, `/devocional/` (até a versão 1.27), continua respondendo
com a página de `legado/devocional/`, que troca o começo do caminho por
`/tabernaculo/` e mantém o resto, a busca e o fragmento (`?plano=`, `?ler=`,
lembretes). O `legado/devocional/firebase-messaging-sw.js` entra no lugar do
worker antigo e se desregistra. O PWA instalado no endereço antigo não migra
sozinho: quem tinha instalado precisa instalar de novo. O `/tabernaculo-v2/`,
endereço de teste, tem a despedida dele em `legado/tabernaculo-v2/`. Em
`/tabernaculo/` vai ainda o `legado/tabernaculo/firebase-messaging-sw.js`: o
PWA instalado na versão antiga do app atualiza para esse worker, que apaga o
cache velho, se desregistra e recarrega o app atual, sem reinstalar.

A página de links do Felipe (`hospedagem/links/`) sai em
`felipeambrozini.com.br/links`. O `404.html`, o `robots.txt`, o `llms.txt` e o
`sitemap.xml` de `hospedagem/` vão para a raiz do domínio, onde rastreador e
ferramenta de IA os procuram.
