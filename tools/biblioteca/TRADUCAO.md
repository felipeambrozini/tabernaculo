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
- A estante segue a ordem da primeira publicação em inglês. Livros do mesmo ano
  ficam em ordem alfabética do título em português como aparece na estante,
  com o artigo (*Mensagens à Multidão* antes de *O Fio do Labirinto*).
- Ficaram de fora por decisão do usuário (não sugerir de novo sem motivo novo):
  *Em Defesa do Calvinismo* (capítulo da *Autobiografia* vendido como livreto),
  o sermão *Eleição* (nº 41-42), a revista *The Sword and the Trowel*, as
  coleções *The New Park Street Pulpit* e *The Metropolitan Tabernacle Pulpit*
  (seleção nossa seria compilação) e *Words of Cheer for Daily Life* (trechos
  soltos).
- O próximo livro é o que tem capa em `assets/imagens/capa_<slug>.webp` e ainda
  não tem `assets/livros/<slug>.json`, na ordem da estante.

## Processo

Esta seção é para quem orquestra a tradução; o tradutor de lote pode pulá-la.

- Subagentes Sonnet traduzem os lotes de parágrafos; o Opus valida (sessão
  principal ou subagente Opus).
- Ao terminar cada livro, entregue ao usuário um prompt pronto para o
  `/compact`, com o livro concluído, o que ficou pendente e o próximo livro.
- Nada de commit durante a tradução, nem por capítulo nem por volume. Os
  arquivos de trabalho (`<slug>_en.json`, `<slug>_pt/`, briefs, lotes, scripts
  auxiliares) nunca vão para o git.
- Depois de montar (`livro.py --montar`) e revisar (`revisar_livro.py`) um
  livro, apague `<slug>_en.json` e a pasta `<slug>_pt` na hora, sem esperar o
  fim da leva.
- No fim da leva, um commit só: assets dos livros, capas, entradas em
  `obrasDaBiblioteca`, teste, docs e o que ficar em `tools/`, com o bump de
  versão (livro novo é funcionalidade nova: minor +1, patch 0, `+N` +1). A
  mensagem segue o formato de notas de versão ("Versão X.Y.Z: ...", corpo para
  quem lê ou testa), porque o `distribute-android.yml` usa o último commit como
  release notes. Commit e push só com o OK do usuário.
- Depois de montar, copie `assets/livros/<slug>.json` para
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
- Mantenha as perguntas retóricas, as exclamações e as repetições de efeito.

## Escritura

- Não traduza versículo bíblico. Copie o texto literal de
  `assets/biblia/<livro>.json` (campo `capitulos.<capítulo>.versiculos.<versículo>`),
  com a referência no nome português do livro (`João 3:16`, `Salmo 119:18`). O
  texto do asset é a versão que o app exibe; a tradução não pode divergir dele.
- Citações bíblicas entre aspas retas. Quando o original citar a King James de
  forma literal e a frase aparecer isolada, use o versículo correspondente do
  asset, de modo que a citação continue reconhecível.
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
- Nada de comentários, notas de rodapé ou texto fora do JSON.
