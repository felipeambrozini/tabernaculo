# Tradução dos livros da Biblioteca

Regras para traduzir um livro de Spurgeon do inglês para o português do Brasil no
pipeline de `tools/biblioteca`. Valem para todas as tarefas, sem exceção.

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
  - `a_espada_e_a_trolha`: *The Sword and the Trowel*, só os textos de
    Spurgeon, um texto por capítulo, com o mês no título ("January 1865:
    What Shall Be Done for Jesus?"). O inglês está extraído inteiro (1865 a
    1892): 1.046 capítulos, uns 2,76 milhões de palavras.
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
  em uns 14 MB e o *Tabernáculo Metropolitano* em mais de 100 MB, que não cabe
  no pacote do app. Antes de qualquer um entrar na estante, o app precisa
  carregar o livro em partes (por volume ou por sermão, baixando sob demanda),
  e isso é trabalho de código à parte.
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
  `assets/devocionais/o_interprete.json`, com a chave de *Manhã e Noite*
  (`"17-01": {"manha": {...}, "noite": {...}}`). Cada leitura traz título,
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
  criar outro. A tradução por
  capítulo e o conversor foram apagados em 25/12/2026: corrija o texto direto em
  `assets/devocionais/o_interprete.json` (se mudar uma referência, atualize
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
  usuário em 18 e 19/12/2026): 1. *O Intérprete*; 2. *A Espada e a Trolha*;
  3. *O Púlpito de New Park Street*; 4. *O Púlpito do Tabernáculo
  Metropolitano*. A revista entra completa, de 1865 a 1892, numa
  atualização só: nada de lançar por partes ou por ano. Cada obra entra no
  app já com texto e áudio: nada de texto primeiro e mp3 depois. Na geração
  (duas contas do Kaggle, 30h por semana cada), o *New Park Street* leva
  cerca de 67h e o *Tabernáculo Metropolitano* cerca de 674h. Por isso os
  dois púlpitos entram separados: o *New Park Street* completo primeiro, e o
  *Tabernáculo Metropolitano* inteiro numa atualização própria, depois.
- O próximo livro é o que tem capa em `assets/imagens/capa_<slug>.webp` e ainda
  não tem `assets/livros/<slug>.json`, na ordem da estante.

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
  neles. Eles não estão no `.gitignore`, então `git add .` ou `git add -A`
  levaria tudo.
- Os originais a traduzir ficam em `tools/biblioteca/originais/`, que está no
  `.git/info/exclude`: fica no repositório, a salvo da limpeza automática de
  Downloads, e fora do Git. Um `git clean -x` a apagaria.
- O `livro.py --extrair` só lê o texto do CCEL (capítulos separados por linha
  de sublinhados). Fonte em outro formato pede um script de extração próprio,
  que é arquivo de trabalho e grava `<slug>_en.json` no mesmo formato
  (`{"slug", "capitulos": [{"titulo", "paragrafos"}]}`). A tradução só começa
  quando `checar_en.py <slug>` imprime OK.
- Fechamento de cada livro, nesta ordem:
  1. `livro.py --montar <slug>`, que grava em
     `tools/biblioteca/montados/<slug>.json`, nunca em `assets/livros/`;
  2. `revisar_livro.py <slug>` e `auditar_livro.py <slug> --detalhe`, com a
     saída das duas gravada em `tools/biblioteca/<slug>_revisao.txt` (rode
     com `python -X utf8`, porque o console do Windows não é UTF-8);
  3. apague a pasta `<slug>_pt` logo depois, sem esperar o fim da leva. Os
     dois scripts leem o `_pt` e pulam capítulo que falta sem dar erro, então
     rodá-los depois de apagar dá um "OK" falso;
  4. `<slug>_en.json` e `<slug>_revisao.txt` ficam para a revisão do Opus,
     que compara o `_en.json` com `montados/<slug>.json` e com o
     relatório, corrige o livro montado direto e só então apaga os dois;
  5. só com a revisão do Opus aprovada o livro vai de `montados/` para
     `assets/livros/<slug>.json`, junto com a entrada em `obrasDaBiblioteca`.
     Livro em `assets/livros/` fora do catálogo quebra o teste da Biblioteca
     e barra o push.
- No fim da leva, um commit só: assets dos livros, capas, entradas em
  `obrasDaBiblioteca`, teste, docs e o que ficar em `tools/`, com o bump de
  versão (livro novo é funcionalidade nova: minor +1, patch 0, `+N` +1). A
  mensagem segue o formato de notas de versão ("Versão X.Y.Z: ...", corpo para
  quem lê ou testa), porque o `distribute-android.yml` usa o último commit como
  release notes. Commit e push só com o OK do usuário.
- Depois que o livro estiver em `assets/livros/`, copie `<slug>.json` para
  `../audio_gen/assets/livros/` (fora deste repositório), onde o
  `gerar_livros.py` gera os mp3 (`LIVROS=<slug>`).

## Fidelidade

- Traduza frase por frase. Não resuma, não corte, não junte e não divida
  parágrafos, não acrescente ideias e não "melhore" o argumento.
- O número de parágrafos da tradução é **exatamente** o do arquivo de tarefa, na
  mesma ordem. Cada parágrafo traduzido corresponde ao parágrafo de mesmo índice.
- Se o inglês tiver uma frase truncada ou um erro de digitalização evidente,
  traduza o sentido provável e siga; não deixe lacuna nem nota.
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
  Misericórdia. Os demais seguem o mesmo padrão (sentido traduzido, hífen nos
  compostos).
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

- Não traduza versículo bíblico. Copie o texto literal de
  `assets/biblia/<livro>.json` (campo `capitulos.<capítulo>.versiculos.<versículo>`),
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

- Proibidos: travessão (—), meia-risca (–), aspas curvas (“ ” ‘ ’) e dois hífens
  (--). Use aspas retas (") e, para apartes, vírgula ou parênteses.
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
  só é preenchido na parte 0 do capítulo; nas demais, string vazia.
- O arquivo final do capítulo, `<slug>_pt/NN.json` (NN = índice + 1, com dois
  dígitos), junta as partes e acrescenta `"citacoes"`: uma lista de
  `{"ref": "joao 3:16", "trecho": "..."}`, uma por citação bíblica entre
  aspas, com `ref` no nome do arquivo de `assets/biblia` e `trecho` copiado
  literalmente do versículo do asset e do texto traduzido. Sem citação, a
  lista vai vazia (`[]`), mas o campo precisa existir, porque o
  `auditar_livro.py` e o `revisar_livro.py` o leem. Confira cada capítulo com
  `checar_capitulo.py <slug> <índice>` antes de seguir.
- Nada de comentários, notas de rodapé ou texto fora do JSON.
