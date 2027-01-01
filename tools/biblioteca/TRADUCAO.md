# Tradução dos livros da Biblioteca

Regras para traduzir um livro de Spurgeon do inglês para o português do Brasil no
pipeline de `tools/biblioteca`. Valem para todas as tarefas, sem exceção.

## Estrutura atual dos livros

- Mudança geral de 28/12/2026: não existe mais uma obra por JSON na
  Biblioteca. Todo livro, comum, de sermões ou revista, é uma pasta em
  `assets/biblioteca/<seção>/<slug>/`, com `seção` sendo `livros`,
  `sermoes` ou `revista`, um `indice.json` leve e um JSON por capítulo,
  sem zero à esquerda (`1.json`, `2.json`...). Na revista, os capítulos
  ficam numa pasta por ano dentro da pasta da obra
  (`a_espada_e_a_colher_de_pedreiro/1865/1.json`...).
- Tradução, revisão e livro novo são entregues nesse formato dividido.
  Um JSON único montado em `tools/biblioteca/montados/` é só arquivo de
  trabalho e conferência, nunca o asset final. O `_en` completo também
  é só fonte em `tools/biblioteca/`; o trabalho é capítulo a capítulo.
- Ao corrigir um capítulo já publicado, corrija o arquivo dele na pasta
  da obra e atualize a entrada correspondente no `indice.json` se
  título, metadados ou o começo do texto (`inicio`) mudarem.
- A mesma divisão vale fora da Biblioteca: a Bíblia é uma pasta por
  livro, com um JSON por capítulo (`assets/biblia/joao/3.json`), e cada
  devocional é uma pasta com um JSON por dia, sem zero
  (`assets/devocionais/manha_noite/1-1.json`), sempre com `indice.json`
  ao lado. Introduções, comentários e falas divinas ficam em
  `assets/biblia/introducoes/`, `assets/biblia/comentarios/` e
  `assets/biblia/falas_divinas/`.
- A Bíblia dividida por capítulo é também a fonte dos versículos
  citados na tradução: versículo bíblico não se traduz, nem do inglês
  do original nem de outra versão. Ele é pego pronto do asset da
  Bíblia, em `assets/biblia/<livro>/<capítulo>.json`, no campo
  `versiculos.<versículo>`, e copiado literalmente para o texto
  traduzido (ver "Escritura" abaixo). É o texto que o app exibe, e a
  tradução não pode divergir dele.

## Fonte e estante

- O original inglês vem de texto em HTML (Grace Gems, CCEL, spurgeon.org,
  Spurgeon Center, Gutenberg). PDF escaneado com OCR só entra quando o texto não
  existe em HTML em lugar nenhum. Antes de usar um HTML, compare um trecho com
  outra fonte: o Grace Gems às vezes edita (em *Conselhos aos Obreiros Cristãos*
  trocou "wont" por "custom" e cortou "who was all that could be wished except a
  Christian"; em *Quadros do Peregrino* modernizou "findeth" e "nosegay"). Uma
  edição digital digitada e fiel (AGES Digital Library, Monergism) vence um HTML
  editado. Numa coletânea de sermões, cada sermão pode
  vir do seu HTML no *Metropolitan Tabernacle Pulpit* em vez do OCR do volume,
  mas só se o livro reproduzir o sermão sem mudança: Spurgeon reviu os sermões
  de *Mensagens à Multidão* para o livro (I/we, frases acrescentadas e
  cortadas). Nesse caso o OCR do livro é o original, e o HTML serve só para
  desfazer palavra parecida mal lida (Curling/Gurling, real/great). O HTML do
  spurgeon.org também veio de OCR e tem erros próprios (gross por cross, Bed
  por Red, hart por hast): na divergência, vale o sentido.
- Entra livro publicado: coletânea de sermões ou discursos inteiros, mesmo
  montada por outros, entra; coletânea de trechos e sermão avulso não.
  Exceção por decisão do usuário: *Barbed Arrows from the Quiver of C. H.
  Spurgeon* (ilustrações de A a W montadas pelo filho, Charles Jr.) entra,
  porque tem o mesmo formato de *Penas para Flechas*.
- A estante segue a ordem da primeira publicação em inglês. Livros do mesmo ano
  ficam em ordem alfabética do título em português como aparece na estante,
  com o artigo (*Mensagens à Multidão* antes de *O Fio do Labirinto*).
- Ficaram de fora por decisão do usuário (não sugerir de novo sem motivo novo):
  *Em Defesa do Calvinismo* (capítulo da *Autobiografia* vendido como livreto),
  o sermão *Eleição* (nº 41-42) como livro avulso, *Words of Cheer for Daily
  Life* (trechos soltos) e *Flashes of Thought* (mil frases que a editora tirou
  dos sermões).
- Os sermões semanais e a revista entram inteiros, por decisão do usuário, cada
  um como um livro só na estante, com um capítulo por sermão ou texto, em
  ordem (o app não tem volumes; o título do capítulo leva o número do sermão,
  como "1. The Immutability of God"). As três ficam para depois do lançamento
  de 1º de janeiro de 2027:
  - `o_pulpito_de_new_park_street`: *The New Park Street Pulpit*, sermões 1 a
    347 (1855-1860), 335 capítulos (alguns PDFs juntam dois ou três
    números). O inglês está extraído inteiro.
  - `o_pulpito_do_tabernaculo_metropolitano`: *The Metropolitan Tabernacle
    Pulpit*, sermões 348 a 3563, 3.225 capítulos. O inglês está extraído
    inteiro; os números 1451, 1452, 1454, 1457, 1459, 1461, 1463, 1465, 1467
    e 1634 são dois sermões cada (1451A e 1451B), um por capítulo.
  - `a_espada_e_a_trolha`: *The Sword and the Trowel* (no app, *A Espada e a
    Colher de Pedreiro*, nome decidido em 24/12/2026 e já usado nos outros
    livros; ao entrar no app, o slug é `a_espada_e_a_colher_de_pedreiro`, e a
    capa nova já está em `assets/imagens/` com ele), só os textos de
    Spurgeon, um texto por capítulo, com o mês no título ("January 1865:
    What Shall Be Done for Jesus?"). O inglês está extraído inteiro (1865 a
    1892), uns 2,76 milhões de palavras. A tradução vai ano a ano, com o
    ano revisado antes de começar o seguinte. O índice de cada ano é refeito
    a partir do PDF antes da tradução, porque a extração colou no artigo
    anterior os textos que a fonte traz sem título (os folhetos de uma
    página) e perdeu os prefácios: cada um desses é um capítulo, e o que
    veio sem título leva o começo do texto, com reticências. 1865 ficou com
    47 capítulos, 1866 com 27, 1867 com 49 e 1868 com 46.
    - 1865 a 1884 (770 capítulos): a fonte são os 7 volumes da coleção
      AGES/Pilgrim, que só trazem obras de Spurgeon, em
      `tools/biblioteca/originais/`. Ficaram fora os textos assinados por
      outros (Mrs. Spurgeon, Thomas e J. A. Spurgeon, o histórico moderno de
      Erie W. Hayden) e os sermões que já estão no Púlpito. As resenhas de
      livros ficam no artigo de resenhas do mês.
    - 1885 a 1892 (276 capítulos): a fonte é a revista inteira escaneada,
      da Spurgeon Library (`Sword-and-Trowel-<ano>.pdf`, do spurgeon.org).
      Só entra o que tem prova de ser dele: "BY C. H. SPURGEON" ou o
      nome dele no subtítulo, a assinatura no fim, e o Preface, as Notes e as
      Notices of Books até junho de 1891 (ele adoeceu em junho e morreu em
      31/1/1892; depois disso outros escrevem essas seções). O resto, uns
      1.300 trechos de outros autores, sem assinatura ou de prestação de
      contas, ficou fora.
    - O texto de 1885 a 1892 vem de OCR: corrija a leitura antes de
      traduzir. A primeira palavra de cada texto costuma perder a letra
      capitular ("HRIST means" é "CHRIST means", "rpHE" é "THE", "F the
      things" é "OF the things"), e há erros como "tho" (the), "Air." (Mr.)
      e "1" no lugar de "!". Cinco títulos góticos ficaram ilegíveis e o
      capítulo leva o começo do texto, com reticências: troque pelo título
      certo se o texto deixar claro.
- Assinatura de Spurgeon no fim de um texto ("C. H. SPURGEON.", "BY C. H.
  SPURGEON" no título): vira o último parágrafo, escrito só "C. H. Spurgeon",
  sem tradução, que o app mostra como a imagem da assinatura, igual aos
  devocionais.
- Mais duas obras, por decisão do usuário, cada uma como um livro só:
  - `nosso_proprio_hinario`: *Our Own Hymn Book* (1866), do Internet
    Archive. Entram só o prefácio e os salmos e hinos que Spurgeon escreveu
    ou adaptou (o livro dá o autor de cada um), um por capítulo; os
    hinos de outros autores ficam fora, como o hino de *O Intérprete*. A
    tradução segue verso por verso e estrofe por estrofe, sem rima, com
    cada estrofe num parágrafo. O texto vem de OCR: corrija a leitura antes
    de traduzir.
  - `confissao_de_fe_batista_de_1689`: *The Baptist Confession of Faith* na
    edição de Spurgeon (1855), do Internet Archive. O prefácio de Spurgeon é
    o primeiro capítulo, e os 32 capítulos da Confissão vêm depois. A
    tradução é nossa, a partir do inglês: as traduções em português que
    existem têm direitos autorais e não servem de base. As provas bíblicas
    ficam como referência, como no original ("João 3:16"), sem o texto do
    versículo.
- `cartas_de_spurgeon`: *The Letters of Charles Haddon Spurgeon* (1923),
  reunidas pelo filho Charles. Traduzido no Claude (Sonnet) e revisado pelo
  Opus em 25/12/2026; está na estante como *Cartas de Spurgeon*, com o
  subtítulo "Cartas à família e aos amigos, de 1850 a 1892".
  - As cartas que também estão na *Autobiografia* partiram da tradução
    revisada dela, e a mesma carta deve ler igual nos dois livros. Mudou uma,
    confira a outra.
  - O tratamento é o da *Autobiografia*: "o senhor" e "a senhora" para pais,
    tios e pessoas de cerimônia; "tu" para esposa, irmãos, filhos e amigos;
    "vós" para igreja, diáconos e grupos.
  - Leituras prováveis do OCR, sem outra fonte: "17 de junho de 1886" e "15 de
    janeiro de 1884".
- Fonte dos sermões: o PDF de cada sermão no Spurgeon Gems
  (`spurgeongems.org/sermon/chs<N>.pdf`). O `<slug>_en.json` dos dois
  púlpitos está extraído inteiro, sem falhas, já sem o rodapé e o cabeçalho
  das páginas do PDF, e os PDFs foram apagados; para conferir um sermão, abra
  o PDF no site. Número publicado em dupla (chs41-42.pdf) é um capítulo só.
  O Spurgeon Gems avisa que corrigiu ortografia e pontuação, pôs maiúscula
  nos pronomes de Deus e atualizou poucas palavras arcaicas; o CCEL, mais
  fiel, bloqueia download automático. O primeiro parágrafo do capítulo é a
  linha "pregado em" (dia, data e lugar) e o segundo o texto-base com a
  referência. Alguns sermões do *Tabernáculo Metropolitano* terminam com
  aviso da editora (índice de textos, venda de volumes): sai na tradução.
- Tamanho: o asset de cada uma dessas obras, no formato de sempre, passa muito
  do maior de hoje (*Tesouro de Davi*, 3,7 MB). O *New Park Street* deve ficar
  em uns 14 MB, dividido como as outras obras, na pasta
  `assets/biblioteca/sermoes/o_pulpito_de_new_park_street/`, com
  `indice.json` e um JSON por sermão. O *Tabernáculo
  Metropolitano* passa de 100 MB inteiro, então ele é dividido, um JSON por
  sermão, e é assim que ele fica traduzido (desenho do usuário, 28/12/2026):
  na pasta `assets/biblioteca/sermoes/o_pulpito_do_tabernaculo_metropolitano/`,
  um arquivo por capítulo na ordem (`1.json` a `3225.json`, sem zero à
  esquerda, cada um
  `{titulo, numero, ano, tema, paragrafos}`) e `indice.json` ao lado
  (`{slug, capitulos: [{titulo, numero, ano, tema, arquivo, inicio}]}`,
  `inicio` com os 4 primeiros parágrafos, para o sumário e os filtros sem
  ler os 3.225 arquivos; o app lê o índice no sumário e um sermão por vez no
  leitor, `Biblioteca.capitulo`). Enquanto está em inglês, os arquivos levam
  `_en` (`indice_en.json`, `1_en.json`...). A divisão dele foi feita com
  zero (`0001_en.json`...), antes da regra do nome sem zero: o
  `tools/biblioteca/ajustar_metropolitano.py` renomeia os arquivos e o
  `arquivo` do índice, conferindo índice e contagem antes e depois, e é
  idempotente; o app aceita os dois nomes na transição. Os divididos do
  *Metropolitano* sobem no git, porque são recurso extra e só o usuário tem
  acesso, e nenhum arquivo chega perto do limite do GitHub; o `_en`
  completo continua fora. Criados os JSON por sermão a partir do `_en`
  completo, conferir a contagem (3.225 sermões mais o índice) e o
  carregamento no app, e o `_en` completo sai de `assets/` e volta para
  `tools/biblioteca/`, fora de `assets/`: ele é só a fonte da divisão, não
  o formato de trabalho. Nada se traduz na divisão.
- Divisão por tamanho (decisão do usuário em 28/12/2026): ao dividir
  obras da Biblioteca, a ordem é crescente de tamanho, da menor para a
  maior. Se a divisão da seção inteira do jeito combinado não couber,
  a entrega é um script `.py` por JSON, igual ao do *Tabernáculo
  Metropolitano* (`tools/biblioteca/dividir_metropolitano.py`), para o
  usuário rodar no PC dele, obra por obra. É o caso desta fase: o script
  é o `tools/biblioteca/dividir_biblioteca.py`, que divide livros (40),
  sermões (8 mais os dois púlpitos) e revista juntos, do menor para o
  maior, conferindo contagem e conteúdo capítulo a capítulo antes de
  tirar o JSON único, e é idempotente. O formato dividido vale para toda
  obra: pasta da obra dentro da seção
  (`assets/biblioteca/<seção>/<slug>/`), `indice.json` leve ao lado
  (título, metadados, `arquivo` e `inicio` de cada capítulo; `inicio`
  com os 4 primeiros parágrafos nos sermões, onde o filtro pelo livro
  da Bíblia precisa deles, e só o primeiro nos livros comuns e na
  revista) e um JSON por
  capítulo sem zero à esquerda (`1.json`, `2.json`...). A revista divide
  por ano: uma pasta por ano dentro da pasta dela
  (`1865/1_en.json`...`1892/N_en.json`, numerando dentro do ano, com o
  `arquivo` do índice levando a pasta junto), e o ano sai do campo `ano`
  ou do título. Em inglês é `indice_en.json` mais `1_en.json`..., fora
  do git, com a exceção dos divididos do *Metropolitano*; conferida a
  divisão, o `_en` inteiro volta para `tools/biblioteca/`, só como fonte.
  O app lê o dividido primeiro e cai para o JSON único antigo
  (`<slug>.json` ou `<slug>_en.json`) enquanto a obra não dividiu, então
  a divisão entra obra por obra sem quebrar as outras; sumário, busca
  por título ou número e filtros trabalham sobre o índice leve, sem
  baixar a obra toda, e a busca no texto lê um capítulo por vez. O
  script acrescenta ao `pubspec.yaml` a entrada de asset de cada pasta
  criada (a da obra e, na revista, a de cada ano) só depois de ela
  existir: antes da divisão o `pubspec.yaml` não muda e o app não quebra.
- Nome sem zero à esquerda (decisão do usuário em 28/12/2026): arquivo
  dividido se chama `1`, não `0001`, na Biblioteca, na Bíblia
  (`assets/biblia/<slug>/1.json`) e nos devocionais
  (`assets/devocionais/<livro>/1-1.json`; a chave `data` do índice
  continua `DD-MM`). Os scripts de divisão geram sem zero
  (`dividir_biblioteca.py`, `dividir_metropolitano.py`,
  `tools/biblia/dividir_biblia.py` e
  `tools/devocionais/dividir_devocionais.py`), divisão já rodada com
  zero continua conferida e aceita como está, e o carregamento aceita os
  dois nomes na transição (`lerAssetAceitandoZero`), para não quebrar o
  que já foi rodado. Só o *Metropolitano* é renomeado, pelo
  `ajustar_metropolitano.py`.
- Tradução de obra dividida (decisão do usuário em 28/12/2026): a tradução
  é feita nesses JSON divididos, um arquivo por capítulo, sermão ou
  texto, e não no `_en` completo. Vale para toda a Biblioteca, livros
  comuns inclusive (*Os Saleiros* e *Tesouro de Davi* também são pasta
  com capítulos), e não só para os púlpitos e a revista. Cada arquivo em
  inglês é a tarefa e a fonte da conferência (`1_en.json` vira `1.json`
  traduzido, com `tema` classificado quando a obra usa tema, e a entrada
  dele no `indice.json` acompanha); não se traduz, revisa nem monta a
  obra a partir do `_en` completo, que fica em `tools/biblioteca/` só
  como fonte da divisão. Capítulo, sermão ou texto traduzido entra no
  git sozinho, com a entrada do índice junto.
- *Farm Sermons* já está na estante como *Conversas com Lavradores*.
- *The Interpreter; or, Scripture for Family Worship* não vai para a
  Biblioteca: as 732 leituras (366 dias, manhã e noite) vão para a aba
  Devocional, ao lado de *Manhã e Noite*. A única fonte era o PDF escaneado, sem
  camada de texto, apagado em 25/12/2026 com a revisão pronta, assim
  como o texto em inglês tirado dele por OCR. Cada
  leitura tem um título curto, uma introdução, o trecho bíblico com
  comentários de Spurgeon entre os versículos, um comentário final e um hino
  ("Let us sing"). O hino não é de Spurgeon e fica fora da tradução.
- Como *O Intérprete* entra no app (desenho aprovado pelo usuário em 16/12/2026,
  ajustado em 17/12/2026): o alternador do topo da aba Devocional (Manhã,
  Promessas e Noite) não muda. Dentro de Manhã e de Noite, a tela passa a ter
  dois blocos, um embaixo do outro: o de *Manhã e Noite* e o de *O Intérprete*,
  cada um com o botão de retrair e expandir (o padrão de
  `TabernaculoSecaoExpansivel`). Quem abre a aba Devocional vê os dois blocos
  recolhidos e expande o que quiser; quem chega pelo "Ler tudo" de uma leitura
  na aba Hoje, ou pelo link, abre a tela com o bloco daquele livro já expandido
  e o outro recolhido. Os blocos são grandes porque cada leitura abre com as
  introduções dos livros do trecho: em 1º de janeiro, *O Intérprete* traz antes
  do texto as introduções de Gênesis e de João (`TabernaculoAberturaDeLivro`,
  uma por livro). A data e o período são os mesmos nos dois blocos. O asset é
  a pasta `assets/devocionais/interprete/`, com `indice.json` e um JSON
  por dia sem zero (`17-1.json`, com `manha` e `noite` dentro; a chave
  `data` do índice continua `DD-MM`). Cada leitura traz título,
  referência da leitura, introdução, a lista de blocos (versículo, do texto do
  app, ou comentário de Spurgeon, em itálico) e o comentário final. O link leva
  o livro (`/devocional/manha?livro=interprete`), e o livro entra desligado, por
  um interruptor novo em `config/recursos`. Na aba Hoje, *O Intérprete* ganha um
  cartão próprio, entre o de *Manhã e Noite* e o de Promessas, com o título da
  leitura da hora (as leituras dele têm título) e o "Ler tudo"; com o livro
  desligado, o cartão não aparece. Busca, favoritos e notas ficam para depois.
- *O Intérprete* está no app desde 22/12/2026 e abre para todos na versão que
  sai quando os áudios estiverem publicados (decisão do usuário em 26/12/2026:
  ele avisa, e só então vem o commit com push), com interruptor próprio
  (`interpreteAtivo`) e dois lembretes, manhã e noite. *A Espada e a Colher de
  Pedreiro* e os dois púlpitos ficam atrás de `recursosExtrasAtivo` ("Recursos
  extras" no painel), desligado até os áudios existirem; a conta do dono vê
  tudo antes disso.
  Quando a revista e os sermões entrarem, use `Recursos.recursosExtras`, sem
  criar outro para as obras. A divisão da Biblioteca em abas tem interruptor
  próprio, `bibliotecaDivididaAtivo` (ver "Sermões e revista na Biblioteca"
  abaixo). A tradução por
  capítulo e o conversor foram apagados em 25/12/2026: corrija o texto
  direto no arquivo do dia em `assets/devocionais/interprete/` (se mudar
  uma referência, atualize
  também `im` e `in` em `functions/src/assets/conteudo-lembretes.json`; o
  `test/interprete_test.dart` acusa a diferença). O áudio é um MP3 por
  leitura, com versículos e comentários, gerado por
  `audio_gen/gerar_interprete.py`.
- *O Intérprete* sai assim que os áudios dele estiverem publicados, sem
  esperar uma atualização depois do lançamento de 1º de janeiro de 2027
  (decisão do usuário em 26/12/2026, que troca a de 18/12). O lançamento
  leva os livros até *Cristo no Antigo
  Testamento*, e o mês de dezembro vai para terminar e revisar esse livro e
  gerar no Kaggle os áudios dos livros novos e dos que ainda não têm. O áudio
  dele, dos comentários e dos versículos, leva cerca de 16h de
  geração (o dobro de *Manhã e Noite*,
  porque os MP3 da Bíblia são por capítulo e não servem para os trechos).
  Como ele é lido por data, chegar em janeiro não faz ninguém perder leitura.
- Depois do lançamento, as grandes atualizações seguem esta ordem (decisão do
  usuário em 18 e 19/12/2026): 1. *O Intérprete*; 2. *O Púlpito de New Park
  Street*, que em 22/12 passou à frente da revista; 3. *A Espada e a Colher de
  Pedreiro*;
  4. *O Púlpito do Tabernáculo Metropolitano*. A revista entra completa, de
  1865 a 1892, numa atualização só: nada de lançar por partes ou por ano. Cada
  obra entra no app já com texto e áudio: nada de texto primeiro e mp3
  depois, exceto os sermões, que são liberados quando estiverem
  traduzidos, sem esperar gerar o áudio (decisão do usuário em
  28/12/2026).
  Na geração (duas contas do Kaggle, 30h por semana cada), o *New Park Street*
  leva cerca de 67h e o *Tabernáculo Metropolitano* cerca de 674h. Por isso os
  dois púlpitos entram separados: o *New Park Street* completo primeiro, e o
  *Tabernáculo Metropolitano* inteiro numa atualização própria, depois.
- Ordem do trabalho (decisão do usuário em 31/12/2026, no lugar das
  anteriores), uma obra de cada vez:
  1. *Os Saleiros*: o Sonnet traduz de novo e inteiro, e o Opus revisa
     (concluído em 31/12/2026);
  2. revisão de *Esboços de Sermões* (concluída em 31/12/2026);
  3. revisão de *O Tesouro de Davi* (concluída em 31/12/2026);
  4. revisão dos sermões do *New Park Street* já traduzidos, antes de traduzir
     os que faltam: os erros que se repetem entram no roteiro da tradução;
  5. a revista, a partir de 1869: o Sonnet traduz e o Opus revisa.
- Revisão dos livros do app: o Opus compara cada capítulo com o inglês do
  livro (domínio público, guardado só no computador) e corrige
  direto no arquivo do capítulo, em
  `assets/biblioteca/<seção>/<slug>/<capítulo>.json`, atualizando a
  entrada dele no `indice.json` da pasta se título ou `inicio` mudarem.
  - os erros que se repetem estão na lista de `a_espada_e_a_trolha_brief.md`,
    seção "Revisão (Opus)";
  - não junte nem divida parágrafos: favoritos e notas do leitor são guardados
    pelo número do parágrafo;
  - copie os capítulos corrigidos para a pasta da obra em
    `audio_gen/assets/biblioteca/<seção>/<slug>/` e liste em
    `audio_gen/textos_alterados.md` só os capítulos que mudaram, para regerar
    o MP3;
  - *Lições aos Meus Alunos*: os capítulos 4 e 12 já foram revisados em 22/12.
    *Cristo no Antigo Testamento* fica de fora, porque passou pela revisão do
    Opus em dezembro;
  - ordem, do menor para o maior: `um_catecismo_puritano`,
    `nosso_proprio_hinario`, `confissao_de_fe_batista_de_1689`,
    `o_fio_do_labirinto`, `ao_redor_do_portao_estreito`,
    `o_maior_combate_do_mundo`, `memorias_de_stambourne`, `sermoes_em_velas`,
    `segundo_a_promessa`, `somente_pela_graca`, `retratos_de_joao_lavrador`,
    `respigas_entre_os_feixes`, `pregadores_excentricos`,
    `conselhos_aos_obreiros_cristaos`, `a_biblia_e_o_jornal`, `a_hora_livre`,
    `pescadores_de_criancas`, `conversas_de_joao_lavrador`,
    `a_arte_de_ilustrar`, `oracoes_de_spurgeon`,
    `as_gloriosas_realizacoes_de_cristo`, `o_consolador_dos_aflitos`,
    `pedras_lisas_tiradas_de_antigos_riachos`,
    `o_tabernaculo_metropolitano_sua_historia_e_obra`, `quadros_do_peregrino`,
    `flechas_farpadas`, `alfabeto_de_ouro`, `tipos_e_emblemas`, `os_saleiros`,
    `penas_para_flechas`, `flores_de_um_jardim_puritano`, `ate_que_ele_venha`,
    `mensagens_a_multidao`, `apenas_uma_reuniao_de_oracao`,
    `comentando_e_comentarios`, `o_ganhador_de_almas`,
    `conversas_com_lavradores`, `o_santo_e_o_seu_salvador`,
    `um_ministerio_completo`, `o_evangelho_do_reino`,
    `licoes_aos_meus_alunos`, `esbocos_de_sermoes`, `autobiografia`,
    `tesouro_de_davi`.
- Como os sermões e a revista entram no app (decisão do usuário em
  22/12/2026, atualizada em 28/12/2026). Desde 28/12/2026 o formato
  dividido vale para toda a Biblioteca, livros comuns inclusive (ver
  "Estrutura atual dos livros" e "Divisão por tamanho" acima):
  - um JSON por texto, como já sai em `<slug>_pt/`, e um índice leve à parte.
    Só o texto aberto é carregado;
  - os textos de todas as obras, inclusive o *Tabernáculo
    Metropolitano*, ficam dentro do app, nos assets, e não no Storage
    (decisão do usuário em 28/12/2026; revisar só se um dia ele decidir
    subir nas lojas). Só os áudios ficam na nuvem, por serem 12 GB;
  - nos assets, cada obra é uma pasta `assets/biblioteca/<seção>/<slug>/`,
    declarada no `pubspec.yaml` pelo script de divisão, com o índice e os
    textos;
  - nome do arquivo: a posição do capítulo na obra, sem zero à esquerda
    (`1.json`, `2.json`...), e o `arquivo` do índice aponta para ele. Na
    revista, a pasta é a do ano e o número segue a ordem dos textos
    dentro do ano (`1865/1.json`). O índice se chama `indice.json`
    (`indice_en.json` em inglês);
  - para o áudio, copie a pasta (os três, inclusive o *Tabernáculo
    Metropolitano*) para `audio_gen/assets/biblioteca/<seção>/<slug>/`.
    Os geradores por seção (`gerar_livros.py`, `gerar_sermoes.py` e
    `gerar_revista.py`) leem a pasta, e a variável `FAIXA` ("348-1900")
    divide a obra entre as contas do Kaggle;
  - índice dos sermões: número, título, referência bíblica e data. O número
    não é a posição na lista (o índice 19 é o sermão 21). Tudo sai do que já
    se traduz: número e título do `titulo`, data do primeiro parágrafo
    ("Pregado em") e referência da epígrafe;
  - índice da revista: título, ano e mês, tirados do `titulo`. A lista se
    divide por ano, porque alguns meses são incertos;
  - busca pelo índice, sem baixar texto: nos sermões, por número ou título;
    na revista, por título, ano ou mês;
  - a divisão da Biblioteca em abas ficou pronta em 28/12/2026 (ver
    "Sermões e revista na Biblioteca" abaixo); a busca pelo índice fica
    pronta antes de o *New Park Street* entrar.
- Sermões e revista na Biblioteca (desenho de 28/12/2026, já implementado,
  que troca o simplificado de 25/12/2026):
  - a Biblioteca é dividida em abas Livros | Revistas | Sermões | Meus
    planos. Desde 28/12/2026 ela está liberada para o público em Livros
    e Sermões, com Meus planos; a aba Revistas, a revista e os dois
    púlpitos continuam só nos recursos extras, até concluírem. O
    interruptor `bibliotecaDivididaAtivo` em `config/recursos` continua
    existindo e o painel pode desligar de volta;
  - obras cujos capítulos são sermões ficam na seção Sermões, inclusive as
    que já estão na estante (*Esboços de Sermões*, *Cristo no Antigo
    Testamento* e as outras declaradas `deSermoes`), além dos dois púlpitos
    quando entrarem. A revista já ocupa a aba Revistas com a capa dela,
    abrindo pelo `_en` local enquanto a tradução não termina;
  - o filtro pelos 66 livros da Bíblia no sumário dos livros de sermões já
    está implementado de forma dinâmica: declarar a obra `deSermoes` basta
    para ela nascer com o filtro, que lê o texto-base de cada capítulo;
  - o áudio no Storage segue a mesma estrutura:
    `audio/biblioteca/livros/<slug>/`, `audio/biblioteca/sermoes/<slug>/`
    e `audio/biblioteca/revista/<slug>/`, com introduções e comentários
    dentro de `audio/biblia/` (migração de 28/12/2026);
  - ao tocar na capa de um púlpito ou da revista, quando a obra existir, a
    tela dela abre com a busca e os filtros no lugar da lista simples de
    capítulos;
  - o botão de filtro (funil) sai da barra de cima da Biblioteca e fica dentro
    do campo de busca, à direita, igual nas três telas: a dos livros, a dos
    sermões e a da revista. Na barra de cima da Biblioteca ficam a lupa (busca
    no texto), as notas e os ajustes;
  - sermões (cada púlpito na sua tela): busca por número ou título e filtro por
    livro da Bíblia (os 66), por tema e por ano, sozinhos ou combinados. Livro
    sem sermão na obra aparece na lista, mas apagado.
    Com um livro da Bíblia escolhido, a lista segue a ordem de capítulo e
    versículo do texto-base, e não a do número. Sermão com dois textos-base
    aparece nos dois livros.
    O ano é o da pregação, tirado da linha "Pregado em". Os póstumos trazem
    duas datas ("Intended for reading on..." e "delivered... on..."): vale a
    segunda. Sem data de pregação, vale o ano da publicação: o da linha do
    sermão ou, se ela não trouxer nenhum, o do volume em que o número saiu.
    Nenhum sermão fica sem ano;
  - revista: busca por título e filtro por tema, por ano (1865 a 1892) ou
    pelos dois;
  - os dois púlpitos e o texto da revista continuam atrás de "Recursos
    extras" até os áudios existirem; as três capas já aparecem nas abas
    delas, abrindo pelo `_en` local;
  - o tema não está nos textos: quem revisa dá um a cada texto, e ele vai para
    o índice. Um só por texto;
  - temas dos sermões: Cristo e a cruz, Salvação, Fé e arrependimento,
    Espírito Santo, Oração, Consolo na aflição, Santidade, Igreja e missão,
    Volta de Cristo e eternidade;
  - temas da revista: Meditações, Vida cristã, Pregação e ministério,
    Evangelização, Biografia e história, Igreja e controvérsia, Obras do
    Tabernáculo;
  - metadados no JSON final (decisão do usuário em 28/12/2026): cada texto
    da revista leva, no capítulo do JSON final, além de `titulo` e
    `paragrafos`, `tema` e `ano` (1865 a 1892, um tema por texto, da lista
    acima). Cada sermão dos dois púlpitos leva, além do número do sermão,
    `tema` (da lista dos sermões), `ano` (pelas regras do ano acima) e o
    livro da Bíblia do texto-base. O livro da Bíblia sai do texto-base no
    capítulo, então a tradução mantém a referência identificável no formato
    que o app reconhece (referência no começo do parágrafo ou fechando a
    citação, com o nome do livro em português e capítulo:versículo, como
    `(Malaquias 3:6)`), sem esconder nem reformular a referência;
  - o mesmo vale para classificar tema nos livros de sermões que já estão na
    estante, começando por *Cristo no Antigo Testamento* e *Esboços de
    Sermões*: um tema por capítulo, da lista dos sermões, gravado nos
    metadados do capítulo, para o filtro por tema valer neles também;
  - enquanto a tradução não termina, a revista e os dois púlpitos abrem pelo
    original em inglês atrás da Biblioteca dividida: o app lê o dividido
    final (`<slug>/indice.json`), depois o dividido em inglês
    (`<slug>/indice_en.json` mais um `N_en.json` por texto, sem zero à
    esquerda; na revista, `1865/1_en.json`...), e só então os JSON
    únicos da transição (`<slug>.json` e `<slug>_en.json`). Os `_en`
    inteiros são locais, fora do git
    (`assets/biblioteca/**/*_en.json` no `.gitignore`), e nada deles vaza
    no pacote publicado; a exceção são os JSON divididos do
    *Metropolitano*, que sobem no git como recurso extra. A tradução é
    feita nesses JSON divididos, um por sermão ou texto, e não no `_en`
    completo, no *Metropolitano* e em qualquer obra que dividir depois.
    Quando a tradução de cada obra terminar e passar pela revisão, o
    `.json` traduzido substitui o `_en` (o app passa a ler o traduzido
    sozinho), e a obra só entra para todos quando o usuário liberar no
    painel.
- Recursos do app que esperam os sermões e a revista (os que não dependem
  deles foram feitos em 24/12/2026; ver "A Biblioteca" no README):
  - a seção "Spurgeon sobre" no fim do capítulo da Bíblia foi apagada em
    28/12/2026, com o índice (`ligacoes_da_biblia.py`) junto: os sermões
    dos púlpitos não entram em índice no fim do capítulo; a ligação com o
    texto bíblico é o filtro pelos 66 livros no sumário da obra;
  - *New Park Street* e a revista entram na busca no texto quando estiverem em
    `assets/`. O *Tabernáculo Metropolitano*, no Storage, fica só na busca por
    número e título.
- `o_pastor_em_oracao` (*The Pastor in Prayer*) e `nos_nos_esforcamos` (*We
  Endeavour*): traduzidos pelo Sonnet e revisados pelo Opus em 25/12/2026,
  estão na estante. O inglês veio da Grace Gems (`originais/pastor_in_prayer.htm`
  e `originais/we_endeavor.htm`), que moderniza o texto e troca "Thine" por
  "Your" sem olhar o sentido; a poesia "In Christ", de Lucy Larcom, faltava lá.
  - Em `o_pastor_em_oracao`, os capítulos 19 e 27 são as mesmas orações dos
    capítulos 26 e 27 de `oracoes_de_spurgeon`, com outra taquigrafia.
  - Quase todo o `nos_nos_esforcamos` é trecho de sermões do *Tabernáculo
    Metropolitano* (entre eles 1952, 1996, 1999, 2044, 2126, 2216, 2261, 2265,
    2449, 2454, 2460, 2465, 2467 e 2480): ao traduzir esses sermões, use as
    palavras do livro.
- *New Park Street* (decisão do usuário em 27/12/2026): Antigravity, Codex e
  OpenCode traduzem do capítulo 20 em diante, cada um numa faixa
  (`LEVA_SERMOES.md`), e o Claude só revisa.
- O próximo livro é o que tem capa em `assets/imagens/capa_<slug>.webp` e ainda
  não tem a pasta `assets/biblioteca/<seção>/<slug>/` com `indice.json`,
  na ordem da estante.

## Processo

Esta seção é para quem orquestra a tradução; o tradutor de lote pode pulá-la.

- O OpenCode traduz. O Antigravity fica com o livro menor da leva, porque o
  limite dele é pequeno. Quem traduz extrai o original, traduz capítulo por
  capítulo, monta e roda as conferências. O Opus (Claude Code) revisa o livro
  montado e fecha a leva. Cada ferramenta tem o roteiro da leva em curso
  (`tools/biblioteca/LEVA_<FERRAMENTA>.md`), que sai junto com os outros
  arquivos de trabalho quando a parte dela termina.
- Ao terminar cada livro, entregue ao usuário um prompt pronto para o
  `/compact`, com o livro concluído, o que ficou pendente e o próximo livro.
- Nada de commit durante a tradução, nem por capítulo nem por volume. Os
  arquivos de trabalho (`<slug>_en.json`, `<slug>_pt/`, `<slug>_revisao.txt`,
  briefs, lotes, scripts auxiliares) nunca vão para o git: não rode `git add`
  neles. No `.gitignore` estão só os originais (`originais/` e `*_en.json`);
  o resto não está, então `git add .` ou `git add -A` o levaria.
- Os originais em inglês ficam em `tools/biblioteca/originais/`, que está no
  `.gitignore` e nunca vai para o git: fica a salvo da limpeza automática de
  Downloads, mas um `git clean -x` a apagaria. A situação de cada obra está em
  `originais/en/LEIA.md`.
- O `livro.py --extrair` só lê o texto do CCEL (capítulos separados por linha
  de sublinhados). Fonte em outro formato pede um script de extração próprio,
  que é arquivo de trabalho e grava `<slug>_en.json` no mesmo formato
  (`{"slug", "capitulos": [{"titulo", "paragrafos"}]}`). A tradução só começa
  quando `checar_en.py <slug>` imprime OK.
- Fechamento de cada livro (decisão do usuário em 31/12/2026: não existe mais
  montagem de livro único), nesta ordem:
  1. confira cada capítulo com o conferidor da obra e passe pela revisão do
     Opus, que compara com o inglês;
  2. grave cada capítulo revisado direto em
     `assets/biblioteca/<seção>/<slug>/<capítulo>.json`, sem zero à esquerda,
     com a entrada dele no `indice.json`. Livro novo leva também a entrada em
     `obrasDaBiblioteca` e a da pasta no `pubspec.yaml`: livro em
     `assets/biblioteca/` fora do catálogo quebra o teste da Biblioteca;
  3. apague os arquivos de trabalho da obra só depois do commit: o que está
     fora do git não tem outra cópia.
- No fim da leva, um commit só: assets dos livros, capas, entradas em
  `obrasDaBiblioteca`, teste, docs e o que ficar em `tools/`, com o bump de
  versão (livro novo é funcionalidade nova: minor +1, patch 0, `+N` +1). A
  mensagem segue o formato de notas de versão ("Versão X.Y.Z: ...", corpo para
  quem lê ou testa), porque o `distribute-android.yml` usa o último commit como
  release notes. Commit e push só com o OK do usuário.
- Depois que o livro estiver em `assets/biblioteca/<seção>/<slug>/`,
  copie a pasta dele para
  `../audio_gen/assets/biblioteca/<seção>/<slug>/` (fora deste
  repositório), onde o gerador da seção gera os mp3.

## Fidelidade

- Traduza frase por frase. Não resuma, não corte, não junte e não divida
  parágrafos, não acrescente ideias e não "melhore" o argumento.
- O número de parágrafos da tradução é **exatamente** o do arquivo de tarefa, na
  mesma ordem. Cada parágrafo traduzido corresponde ao parágrafo de mesmo índice.
- Se o inglês tiver uma frase truncada ou um erro de digitalização evidente,
  traduza o sentido provável e siga; não deixe lacuna nem nota.
- Traduza sempre do inglês em domínio público. Nunca use texto do
  spurgeon.com.br, nem copiado nem adaptado: a tradução de lá é da Editora
  Monergismo e tem direitos autorais. Consulte
  <https://spurgeon.com.br/livros/> só quando um erro no inglês impedir a
  tradução (número ilegível no OCR, tabela sem valores, trecho corrompido),
  para saber o que o original dizia, e depois de procurar em outra edição
  inglesa. Diga no relato o que foi consultado (decisão do usuário em
  24/12/2026).
- Títulos de capítulo também são traduzidos, mantendo o sentido e a força.
- Nomes próprios de pessoas e lugares vão para a forma portuguesa consagrada
  quando ela existe (Moisés, Isaías, Martinho Lutero, João Calvino, Agostinho,
  Teodoro de Beza). Quem é conhecido pelo nome inglês fica como está (John Wesley,
  Whitefield, John Bunyan, Matthew Henry). Nomes de obras citadas
  vão em português quando houver título consagrado; caso contrário, traduza.
- Personagens e lugares de *O Peregrino* (título em português: *O Peregrino*,
  nunca "O Progresso do Peregrino") têm o mesmo nome em todos os livros:
  Cristão, Cristã, Flexível, Obstinado, Evangelista, Auxílio, Pântano do
  Desânimo, Portão Estreito, Boa-Vontade, Intérprete, Palácio Formoso, Casa
  Formosa, Apoliom, Vale da Humilhação, Fiel, Esperançoso, Feira das Vaidades,
  Lisonjeiro, Montes Deleitosos, Terra Encantada, Castelo da Dúvida, Gigante
  Desespero, Colina Dificuldade, Pouca-Fé, Beulá, Cidade Celestial, Cidade da
  Destruição, Resplandecentes, Sr. Medroso, Sr. Grande-Coração, Sr. Mente-Fraca,
  Sr. Pronto-a-Coxear, Sr. Valente-pela-Verdade, Sr. Desânimo, Muito-Medo,
  Misericórdia, Sr. Sábio-Segundo-o-Mundo. Os demais seguem o mesmo padrão
  (sentido traduzido, hífen nos compostos).
- Referências bíblicas ficam como no original, com o nome do livro em português
  (`(Romanos 10:4)`, `Salmo 119:18`).

## Voz

- Registro solene e caloroso de Spurgeon, em português do Brasil atual, sem
  arcaísmo forçado e sem coloquialismo moderno.
- Onde o inglês trata o leitor por "thou/thee/thy", use "tu/te/teu" (é o
  registro dos livros do app). No restante, "você" quando o original for
  impessoal ou plural.
- Sermões (os Púlpitos, *Cristo no Antigo Testamento* e outros livros de
  sermões pregados) seguem os livros de sermão do app: Spurgeon fala à
  congregação por "vós" e a um ouvinte só por "tu", sem misturar os dois no
  mesmo parágrafo; "você" só dentro de diálogo. "You and I" é "vós e eu".
- Mantenha as perguntas retóricas, as exclamações e as repetições de efeito.

## Escritura

- Não traduza versículo bíblico. Os versículos não são traduzidos:
  são pegos dos assets da Bíblia, que também é dividida por capítulo,
  uma pasta por livro. Copie o texto literal de
  `assets/biblia/<livro>/<capítulo>.json` (campo
  `versiculos.<versículo>`),
  com a referência no nome português do livro (`João 3:16`, `Salmo 119:18`). O
  texto do asset é a versão que o app exibe; a tradução não pode divergir dele.
- Citações bíblicas entre aspas retas. Quando o original citar a King James de
  forma literal e a frase aparecer isolada, use o versículo correspondente do
  asset, de modo que a citação continue reconhecível.
- Citação literal é a que repete as palavras da King James: vem do asset,
  palavra por palavra. Se Spurgeon só trocou a pessoa ou cortou um pedaço,
  fique no asset e adapte só isso. Quando ele cita só parte do versículo, a
  tradução cita só essa parte, nas palavras do asset: não complete o
  versículo. Esse foi o erro mais comum na revisão de *Cristo no Antigo
  Testamento* (sete versículos completados num só sermão). Citação de cabeça
  (paráfrase, alusão, o versículo dito com outras palavras) se traduz
  normalmente, sem forçar o texto do asset. Na dúvida, compare o inglês com
  a King James: se as palavras batem, é literal.
- Antes do fechamento, cada citação que o `revisar_livro.py` lista em "parecem
  versiculo mas nao sao literais" precisa ser conferida: se for literal,
  passe para o texto do asset; se for de cabeça, deixe como está. O
  `<slug>_revisao.txt` diz o que foi feito com cada uma.
- Não invente referência que não esteja no original. Se o original traz só a
  citação sem referência, mantenha assim.
- Se o parágrafo inteiro do original for apenas um marcador `[[livro cap:versículo]]`,
  copie o marcador sem alterar nada.

## Tipografia

- **Travessão (—): onde o inglês de Spurgeon tem, a tradução mantém** (decisão
  do Felipe, 31/12/2026), em aposto, ênfase e virada de pensamento, com
  moderação: onde a frase portuguesa pede vírgula ou dois-pontos, use-os. Não
  crie travessão que o original não tem. Escreva-o com espaço dos dois lados
  ("disse — e com que doçura — que"), sem espaço antes de vírgula ou ponto.
  - Vale para os sermões (*New Park Street* e *Tabernáculo Metropolitano*) e
    para a revista, inclusive o que já está traduzido e ainda não saiu: na
    revisão final, compare com o `_en.json` e restaure.
  - `travessao.py lotes <obra> <pasta> <n>` lista cada travessão do original ao
    lado do trecho em português; um modelo escolhe o lugar e escreve as trocas;
    `travessao.py aplicar <obra> <trocas.json>` só grava a troca que não muda
    nenhuma palavra. Nos livros já publicados, só com o OK do Felipe.
  - Nos livros da Biblioteca e nos três devocionais já publicados, os
    travessões do original voltaram em 01/01/2027, só na pontuação. Tradução
    nova de qualquer obra dele segue a regra.
- Proibidos: meia-risca (–), aspas curvas (“ ” ‘ ’) e dois hífens (--). Use
  aspas retas (").
- Hífen simples (-) é permitido em palavras compostas.
- Não use asteriscos, cerquilhas, marcadores de lista nem numeração de parágrafo
  dentro do texto. Exceção: o parágrafo que é nota de rodapé do original começa
  com "* " (como na *Autobiografia*), qualquer que seja o marcador do OCR (†, t,
  J, X, +).
- Acentuação e ortografia do português do Brasil, com aspas retas também nas
  citações dentro de citações (alterne para aspas simples retas).

## Inglês que sobra

- Em inglês fica só o que é inglês de fato: nome de pessoa sem forma portuguesa,
  editora ("Hodder and Stoughton"), periódico, instituição e título em latim. Todo
  o resto vai para o português, inclusive títulos de obras citadas (só a
  tradução, sem o inglês ao lado nem entre parênteses) e o título em maiúsculas
  que abre um verbete de catálogo no lugar do autor.
- Abreviações de lugar por extenso: Lond. = Londres, Edinb. = Edimburgo, Oxf. =
  Oxford, Camb. = Cambridge, Glasg. = Glasgow. Formatos bibliográficos (8vo, 4to,
  Cr. 8vo, royal 8vo) e preços (2/6, S. 7/6) ficam; "small/large 8vo" = "8vo
  pequeno/grande"; "or" entre preços = "ou"; "each" = "cada".
- Cargos e tratamentos: Mr. = o Sr., Dean = Decano, Bishop/Bp. = Bispo,
  Archbishop = Arcebispo, Canon = Cônego, Archdeacon = Arquidiácono.
- Medidas ficam na unidade do original (milhas, pés, jardas, polegadas, libras de
  peso), sem converter para o sistema métrico.
- No inglês vitoriano, "Sabbath" é o domingo (dia do descanso cristão), não o
  sábado.

## OCR

- Cabeçalho e número de página que o OCR grudou no texto ("142 NEW TESTAMENT.",
  "A CHAT ABOUT COMMENTARIES") saem. Parágrafo que é só cabeçalho sai do
  original e da tradução juntos, para a contagem continuar batendo.
- Ao reaproveitar tradução antiga de um catálogo numerado, case os parágrafos
  pelo conjunto de números de verbete de cada um, nunca só pelo número inicial:
  números de página colidem com números de verbete.

## Saída

- Grave JSON válido com `json.dump(..., ensure_ascii=False, indent=2)`.
- Formato: `{"titulo": "...", "paragrafos": ["...", "..."]}`. O campo `titulo`
  só é preenchido na parte 0 do capítulo; nas demais, string vazia. Na
  revista e nos púlpitos, o capítulo final leva também os metadados de
  filtro (`tema` e `ano` na revista; número, `tema`, `ano` e livro da Bíblia
  do texto-base nos púlpitos), como registrado em "Sermões e revista na
  Biblioteca".
- O arquivo de trabalho do capítulo, `<slug>_pt/NN.json` (NN = índice + 1,
  com dois dígitos; o asset final na pasta da obra é sem zero, `1.json`),
  junta as partes e acrescenta `"citacoes"`: uma lista de
  `{"ref": "joao 3:16", "trecho": "..."}`, uma por citação bíblica entre
  aspas, com `ref` no nome do arquivo de `assets/biblia` e `trecho` copiado
  literalmente do versículo do asset e do texto traduzido. Sem citação, a
  lista vai vazia (`[]`), mas o campo precisa existir, porque o
  `auditar_livro.py` e o `revisar_livro.py` o leem. Confira cada capítulo com
  `checar_capitulo.py <slug> <índice>` antes de seguir.
- Nada de comentários, notas de rodapé ou texto fora do JSON.
