# Tabernáculo

Aplicativo devocional do Felipe, chamado Devocional até a versão 1.27.
Desde a transição de 30/12/2026, o app em produção é o SvelteKit
(pasta `sveltekit/`), em `/tabernaculo/`; o Flutter, em
`/tabernaculo-flutter/`, está congelado como reserva para voltar atrás.
Toda alteração entra só no SvelteKit, sem replicar no Flutter: a regra
para qualquer IA que mexer no projeto está em [AGENTS.md](AGENTS.md),
[CLAUDE.md](CLAUDE.md) e [GEMINI.md](GEMINI.md).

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
  mês, com marcação de lido e barra de progresso do ano. Sem conta, o
  calendário e a leitura de hoje aparecem sem nada pessoal (nenhum dia lido,
  sem a linha "Progresso do ano", com os blocos do cartão espalhados
  pela mesma altura); marcar pede conta, e o toque em "Marcar como
  lido" abre o convite de `lib/funcoes/convite_para_marcar.dart`, que
  marca o dia se o login der certo. O botão de marcar é um só
  (`TabernaculoBotaoDeLido`, com texto) na Hoje e nas listas de dias. Na
  restauração da sessão a leitura de hoje já aparece, com o botão e o
  progresso do ano em blocos de espera estáticos
  (`TabernaculoCartaoLeituraProgresso.verificandoConta`).
- **Dia marcado ao terminar a leitura**: a Bíblia aberta pela faixa de um dia
  (a leitura de hoje, o cronograma, um plano) recebe o dia e todos os
  capítulos dele na URL
  (`/ler/genesis/1?diaDoCronograma=2026-11-24&capitulos=genesis.1,salmos.1`,
  ou `plano` e `diaDoPlano`; ver `DiaDaLeitura` em
  `lib/dados/dia_da_leitura.dart`). Cada capítulo do dia lido até o fim (mesma
  regra do "capítulo lido" da Biblioteca) fica guardado no aparelho
  (`ProgressoDosDias`, até 60 dias em andamento), e o dia só é marcado quando
  todos estão lidos, mesmo em momentos diferentes: Gênesis de manhã, Salmos à
  noite. Marca com aviso e "Desfazer"; no cronograma o aviso traz a leitura
  de amanhã quando o cronograma já está carregado (`avisoDaLeituraDoDia`,
  `Conteudo.diaDoPlanoEmCache`, 10/12/2026) (sem conta, o fim da leitura de um
  dia
  do cronograma só avisa "Entre para guardar a leitura do dia", com
  "Entrar"); plano compartilhado grava na nuvem, como o botão do dia. Ficam
  de fora: o dia com devocional (a leitura dele não
  passa pela Bíblia), a mesma leitura aberta direto pela aba Bíblia e, na
  prática, o dia com um recorte de versículos (Salmos 119:1 a 56), que só
  conta ao fim do capítulo inteiro.
- **A Vida de Jesus em 30 dias**: plano fixo (`planoDeJesus`, dias em
  `lib/dados/plano_de_jesus_dias.dart`) que toda conta ganha em Meus Planos —
  os quatro evangelhos em harmonia. Não vive no armazenamento nem na nuvem:
  não pode ser editado, excluído nem compartilhado; só o progresso é salvo. No
  primeiro login o app mostra uma mensagem de boas-vindas que o apresenta
  (na tela de um plano aberto por link, só com "Entendi", sem levar a pessoa
  para A Vida de Jesus). Planos
  em andamento (algum dia lido, nem todos) aparecem na Hoje, entre a leitura
  do dia e os devocionais; vários viram uma lista horizontal. Todo dia de
  plano marcado, pelo toque ou ao fim da leitura, passa por
  `lib/funcoes/dia_do_plano.dart` (`gravarDiaDoPlano`, que grava na nuvem o
  plano compartilhado e desfaz o espelho se falhar) e avisa com "Desfazer".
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
  criou também edita o plano depois — nome, livros,
  ordem de leitura, dias e a inclusão/posição dos devocionais — pelo menu de
  opções; mudar livros (inclusive só a ordem) ou dias pede confirmação e
  reinicia o progresso marcado. Os planos personalizados exigem conta Google
  ou Apple e o interruptor `planoPersonalizadoAtivo` ligado no painel.
- **Leitura em voz alta**: botão Ouvir narra capítulos da Bíblia, Manhã e
  Noite, Promessas de Deus, as introduções, o comentário de Spurgeon de cada
  versículo (na folha do versículo) e os capítulos dos livros da Biblioteca
  (abaixo do filete do título, um MP3 por capítulo em
  `livros/<slug>/<n>.mp3`, publicados livro a livro: o botão só aparece no
  livro que já tem áudio), numa voz que remete ao tom de
  Charles Spurgeon (não é clone da voz do Felipe), em MP3 pré-gerado
  (hospedado em `AUDIO_BASE_URL`). No app, na web e no PWA dá para baixar
  o áudio e ouvir offline: nos Ajustes ("Áudio offline"), por categoria
  (Bíblia, introduções, Manhã e Noite e Promessas) ou livro a livro da Bíblia
  ("Escolher livros da Bíblia"). Também dá para baixar um livro na página
  dele: na Bíblia, no seletor de capítulos (a folha que abre pelo nome do
  livro); na Biblioteca, no sumário ("Baixar o áudio"). Os três lugares usam
  o mesmo componente, `TabernaculoBaixarLivro`
  (`lib/widgets/baixar_livro.dart`), sobre um `LivroParaBaixar` da Bíblia ou
  da Biblioteca. O botão de baixar um livro só aparece quando o áudio dele
  já está no Storage (HEAD no capítulo 1). Os comentários não têm download e só
  tocam com rede. Nos Ajustes também dá para
  ligar "Ouvir capítulos em sequência" (desligado por padrão): ao terminar um
  capítulo da Bíblia, o leitor vira a página e o próximo começa sozinho. Nos
  livros da Biblioteca o próximo capítulo não encadeia, a posição do áudio
  não fica guardada ao fechar o app, e sair do capítulo (outro capítulo, o
  sumário, o voltar do sistema) para a leitura dele; enquanto toca, a barra
  de cima mostra os controles, como na Bíblia.
- **Conversas com IA**: duas personas para conversar, Charles Spurgeon e
  Felipe Ambrozini, cada uma com o próprio jeito de falar (Gemini). Histórico
  salvo por conversa, numa aba própria em todas as plataformas. Toda conta
  tem uma mensagem grátis para cada persona, marcada nas cartas da aba e no
  rodapé do chat; depois de usada, o chat oferece falar com o Felipe pelo
  WhatsApp (`WHATSAPP_NUMERO`, vazio esconde o link). O dono e os convidados
  em `convidados/{email}` (ver o painel admin abaixo) conversam sem limite.
  Sem conta, a aba mostra o cartão de entrar, como Meus planos; com as duas
  mensagens grátis usadas, dá para tirar a aba Conversas do menu e devolvê-la
  depois, pela própria aba ou pelos Ajustes. A
  persona do
  Spurgeon leva no sistema uma ficha de fatos verificados da vida dele, os
  limites do que ele nunca fez nem poderia saber (anacronismos, viagens,
  títulos, frases apócrifas) e a regra de não inventar datas, nomes nem
  citações; a ficha vem de `tools/introducoes/spurgeon_fontes.md`, e as regras
  de português e doutrina vêm das skills `spurgeon-comentarios` e
  `spurgeon-introducao` (`lib/dados/instrucoes_do_spurgeon.dart`). A persona
  do Felipe segue as instruções unificadas do projeto (sermões, esboços,
  pacote de 7 cortes, descrições de devocionais para o YouTube e resenhas), em `lib/dados/instrucoes_do_felipe.dart`;
  por isso a pergunta dele aceita até 20 mil caracteres (uma transcrição de
  sermão) e a resposta até 16 mil tokens, contra 2 mil e 2048 do Spurgeon.
  As duas recebem no sistema a lista dos livros da Biblioteca e o texto exato
  das leituras de hoje (Manhã, Noite e Promessa); numa linha `dd/mm | Tipo |
  Referência` entram também as leituras daquela data
  (`lib/dados/leituras_da_conversa.dart`). O Spurgeon remete aos livros pelo
  título, nunca pelo número do capítulo: o app escolhe o capítulo lendo o texto
  real do livro citado e a tela mostra "capítulo N de \<livro\>", com o toque
  abrindo o capítulo em modo consulta, que não inicia leitura nem mexe no
  progresso (ver "A Biblioteca"). Mensagem fora do tema de cada
  persona (receita culinária, por exemplo) recebe só "Não posso ajudar com
  isso.", e a orientação de crise prevalece sobre essa recusa.
- **Introduções aos 66 livros**, escritas com inteligência artificial no estilo
  de Spurgeon (obra imaginada, não textos dele), com título formal do livro
  vindo da King James 1611.
- **Favoritos e notas**: qualquer versículo pode ser marcado, anotado, copiado
  ou
  compartilhado — o compartilhar gera um cartão-imagem na identidade do app
  (fundo couro, filete dourado) com o texto junto, pronto para WhatsApp e
  Instagram; tela própria lista os favoritos e os que têm anotação (cada aba
  — Bíblia, Devocional e Biblioteca — abre a tela só com os seus; no
  Devocional e na Biblioteca o toque no texto abre a folha de Favoritar,
  Anotar e, no Devocional, Copiar e Compartilhar; os do Devocional vivem
  junto dos destaques de livros, com os slugs
  `devocional_manha|noite|promessas` e o dia como capítulo, e sobem com a
  conta), com busca por referência ou por texto da nota, e exporta uma cópia
  de segurança de favoritos, notas e dias lidos do cronograma para reimportar
  em outro aparelho (planos, conversas e a leitura dos livros não entram na
  cópia).
- **Comentário de Spurgeon por versículo**: a mesma folha que abre ao tocar um
  versículo (Copiar, Compartilhar, Anotar, Favoritar) mostra também o
  comentário no estilo de Spurgeon para aquele versículo (escrito com IA, e o
  rótulo diz isso: "Comentário no estilo de Spurgeon"), nos 31.102 versículos
  dos 66 livros. Com "Comentário junto do texto" ligado, o comentário fica
  abaixo do versículo com o botão de ouvir antes dele, e a folha não repete
  nenhum dos dois nem encerra a leitura ao fechar. Sem a opção, comentário e
  botão de ouvir moram na folha, e fechá-la encerra a leitura — a mesma regra
  de não deixar áudio tocando sem o botão à vista da troca de aba e de
  capítulo. Copiar e Compartilhar um versículo com comentário perguntam a
  parte: só o versículo, só o comentário, ou os dois, com referência e link.
- **Conta Google ou Apple (Web, Android e iOS)**: ler é livre (Bíblia,
  devocionais, Biblioteca, busca), mas o que é pessoal
  exige a conta: os dias lidos do cronograma, os planos, o progresso dos livros,
  os favoritos, as notas, o capítulo onde a Bíblia parou e o chat com as
  personas. Sem conta, essas
  telas mostram o convite de entrar (o cronograma e a leitura de hoje aparecem,
  e o convite abre ao marcar um dia) e a folha do versículo só oferece Copiar (e
  Compartilhar). Favoritos, notas, progresso, conversas, o registro das
  mensagens grátis e da aba Conversas no menu, horários dos lembretes,
  planos (com a data de conclusão de cada um), a leitura dos livros da
  Biblioteca e a última leitura da Bíblia sobem sozinhos para a conta de quem
  entrar (depois do consentimento da LGPD neste aparelho), para não perder nada
  se o navegador limpar o armazenamento e para o mesmo plano, o mesmo livro e o
  mesmo capítulo aparecerem no celular e na web. O botão Entrar abre uma folha
  com "Entrar com Google" e, quando o interruptor `loginAppleAtivo` está ligado
  no painel, "Entrar com Apple". Quem entra vê o próprio avatar (a foto que o
  provedor envia, quando houver, ou a inicial do nome) na saudação da aba Hoje.
  Ao abrir, nome e foto voltam assim que o Firebase Auth restaura a sessão salva
  — sem esperar o App Check, que só o Firestore precisa. Nesse instante curto o
  cabeçalho mostra "Verificando conta" em vez do botão Entrar, que só aparece
  quando se sabe que não há sessão. Se o Firebase não inicia (a web sem rede não
  baixa o SDK) ou não responde em 10 s, a conta resolve pela última sessão que
  ele confirmou no aparelho (`ultima_sessao_uid`): com ela, as telas pessoais
  mostram e gravam a cópia local, sem sincronia, e o Sair falha sem apagar nada;
  sem ela, aparece o convite de entrar. Os dados pessoais do aparelho têm dono
  (`dono_dos_dados`, o uid da conta que os sincronizou): quando outra conta
  entra, eles saem do aparelho antes de qualquer fusão, para nada de uma conta
  subir para outra. Sem dono gravado (a primeira abertura desta versão), a conta
  que entra o adota sem limpar.
- **Perfil** (`/perfil`, `lib/telas/perfil.dart`): tocar na foto da Hoje abre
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
  (*Esboços de Sermões* e os outros declarados `deSermoes`), um filtro pelos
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
  `gerar.py` roda de novo. `test/falas_divinas_test.dart` confere que os assets
  batem com as correções. Regra do produto: é vermelho o que é palavra de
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
  fica
  na folha que abre ao tocar no versículo. Quem ligar "Comentário junto do
  texto"
  nos ajustes de leitura (`Estado.comentarioNoTexto`, padrão desligado) o vê
  abaixo
  de cada versículo, em corpo menor e com o fio do metal à esquerda. A folha
  então não repete o texto e fica só com o botão "Ouvir o comentário", que não
  aparece no capítulo para não pôr uma pílula de áudio embaixo de cada
  versículo. O interruptor `comentarioNoCapituloAtivo` do painel
  `/admin`
  (`Recursos.comentarioNoCapitulo`, ligado quando o campo falta) é a
  chave-mestra:
  desligado, a opção some dos ajustes e o comentário volta só para a folha. Os
  comentários do capítulo carregam uma vez, depois do texto bíblico; a leitura
  em
  voz alta do capítulo não lê os comentários.
- **Tamanho do texto** ajustável e **tema claro ou escuro**, pela barra do
  leitor
  ou do devocional. O padrão segue o aparelho, e dá para fixar um dos dois.
- **Lembrete diário**, opcional, em Android e web: 6 horários ajustáveis —
  Manhã, Noite, Promessas de Deus, Leitura do Dia (cronograma) e *O Intérprete*
  da manhã e da noite —, push de uma
  Cloud Function agendada mais uma reserva local no Android. A notificação traz
  só a referência do dia ("Venha ler a reflexão para sua manhã em Gênesis
  1:2"), sem o versículo no corpo (recusado de propósito, ver abaixo), e abre
  a leitura certa ao ser tocada — se a leitura estiver desligada no painel,
  cai na Hoje.
- Layout responsivo: barra de navegação embaixo no celular, trilho lateral em
  janela larga (a partir de 720px), coluna de leitura com largura confortável
  e centralizada no desktop.
- Navegação por gesto e por teclado: na barra de baixo, deslizar o dedo para a
  direita passa para a próxima aba e para a esquerda volta para a anterior, sem
  dar a volta nas pontas (Hoje não tem anterior; Conversas não tem próxima);
  deslizar troca de capítulo no celular; na
  web as setas passam de capítulo e `Ctrl+F` (`Cmd+F` no Mac) abre a busca
  com o cursor no campo, que também nasce com foco quando a busca é aberta
  pelo teclado ou pelo mouse (no toque fica sem, para o teclado do celular
  não cobrir a lista). Em todas as
  plataformas o capítulo termina com o botão "Próximo: Êxodo 1", e o título da
  barra de cima é o único seletor: abre a grade de capítulos do livro aberto,
  com o capítulo atual marcado e "Todos os livros" para trocar de livro. A
  lista de livros tem busca e chips dos grupos do cânon (Pentateuco, Livros
  Históricos, Evangelhos, Epístolas Paulinas etc., `GrupoDoCanon` em
  `lib/dados/canon.dart`; Hebreus conta como Paulina); a busca procura dentro
  do grupo escolhido, e a escolha é limpa ao voltar para a Bíblia depois de
  abrir outra aba. Os
  chevrons ‹ › do rodapé do leitor são exclusivos da web: nascem ligados no
  computador e desligados no navegador do celular, e a folha de ajustes (seção
  "Navegação") muda isso. Ao esconder, o app avisa o que fica: o deslize no
  celular; setas, Enter ou espaço no computador.

## Telas

| Aba | Conteúdo |
| --- | --- |
| Hoje | Saudação, cartão de ajuda na primeira visita, leitura do cronograma com o progresso do ano (só com conta), planos em andamento, prévia da leitura da hora (Manhã ou Noite) e das Promessas, livros em leitura ("Seus livros") |
| Bíblia | Leitor por capítulo, os 66 livros, introdução de cada um |
| Devocional | Manhã, Noite e Promessas de Deus, com calendário |
| Biblioteca | Os livros de Spurgeon: estante, sumário e leitor por capítulo |
| Plano | Cronograma anual por mês, com marcação de lido (marcar pede conta); Meus Planos (personalizados e compartilhados) |
| Conversas | Chat com Spurgeon e Felipe (IA, 1 mensagem grátis por persona; dono e convidados sem limite), numa aba própria em todas as plataformas; cada persona abre o histórico de conversas (`lib/telas/historico.dart`); a aba pode sair do menu depois das duas mensagens grátis |

Notas não é aba: abre pelo ícone de marcador na barra de cima do Devocional,
da Bíblia e da Biblioteca (na estante, no sumário e no capítulo de cada
livro), com URL própria (`/notas`).

Sobre (créditos, fonte da tradução, canais e ajuda), Perguntas frequentes e
Política de privacidade não são abas: moram no fim da folha de ajustes (seção
"Sobre e ajuda"), com URL própria cada uma. Termos de serviço e Licenças de
código aberto abrem de dentro de Sobre. A de licenças (`/licencas`) é a
`LicensePage` padrão: os pacotes do pub entram sozinhos (o crédito CC BY
dos ícones do Font Awesome vem no LICENSE do pacote), e as fontes Cinzel e
Montserrat, que não vêm do pub, entram com a OFL de `assets/licencas/OFL.txt`
por `registrarLicencasDasFontes` (`lib/dados/licencas.dart`). Na mesma
seção, só na web e só para a conta do dono, aparece
"Administração": o painel `/admin` (`lib/telas/admin.dart`), que liga e
desliga recursos e libera contas do chat sem limite (os convidados).

Na web, cada aba tem a própria URL (`/hoje`, `/biblia`, `/devocional`,
`/biblioteca`, `/plano`, `/conversas`) — dá para abrir, atualizar ou
compartilhar qualquer uma direto. Dentro das abas:

- `/devocional` só redireciona para a leitura do horário
  (`/devocional/manha` ou `/devocional/noite`), levando junto o `?data=`; cada
  leitura tem a própria URL (`/devocional/manha`, `/devocional/noite`,
  `/devocional/promessas`), com `?data=dd-mm-aaaa` para outro dia (o antigo
  `aaaa-mm-dd` continua abrindo o dia certo). Os caminhos de antes da 1.28
  (`/manha`, `/noite`, `/promessas`) redirecionam para os novos, com a data.
  Com *O Intérprete* ligado, `?livro=interprete` ou `?livro=manha-e-noite`
  diz qual bloco abre expandido; data sem livro abre *Manhã e Noite*, e sem
  nenhum dos dois os blocos ficam recolhidos.
- `/biblioteca/<slug>` abre o sumário de um livro e `/biblioteca/<slug>/<n>` o
  capítulo. São esses os links que os botões de compartilhar da Biblioteca
  enviam: o do cartão do livro leva ao sumário, o do cabeçalho do capítulo leva
  ao capítulo.
- `/biblioteca/linha-do-tempo` abre a linha do tempo de Spurgeon.
- `/plano/novo` cria um plano e `/plano/<id>` abre um plano.

Fora das abas, `/notas`, `/sobre`, `/faq`, `/privacidade`, `/termos` e
`/admin` também têm URL própria. `/ler/<livro>/<capítulo>` (com
`?versiculos=16` ou `?versiculos=16-18` para destacar) é a Bíblia aberta por
cima de qualquer aba: a epígrafe do devocional, a faixa da leitura do dia, o
"Começar por João 1", a busca e as marcações a abrem por
`abrirNaBiblia` (`lib/funcoes/abrir_na_biblia.dart`), com `push` do go_router
em vez do `Navigator.push` avulso de antes, para a URL mostrar o capítulo, o
F5 reabri-lo e a barra de baixo não seguir marcando a aba de origem. Chegando
sozinha na pilha (F5, link), o voltar dela leva à Hoje
(`TabernaculoAppBar.voltarPara`). O "Ler tudo" das prévias da Hoje vai para a
aba Devocional (`DevocionalControlador.caminhoDaLeitura`); no SvelteKit, com
`&livro=manha-e-noite`, para o bloco já abrir expandido. Cada persona do
chat também tem URL própria:
`/charles-spurgeon` (ou `/felipe-ambrozini`) abre o histórico,
`/<slug>/conversa` uma conversa nova e `/<slug>/conversa/<id>` uma conversa
salva. Parâmetros na URL: `?ler=joao.3.16` vira `/ler/joao/3?versiculos=16`;
`?plano=<id>` (ou `?plano=<slug>-<id>`, com o título do plano na frente só por
estética) vira `/plano/<id>`. A tradução é do redirect geral do go_router
(`rotaDoLinkDoSite` em `lib/funcoes/link_do_site.dart`), que também tira o
prefixo `/tabernaculo` dos links abertos no app Android (ver "Links do site
abrem o app"). `?lembrete=<chave>` (o toque na notificação na web) abre a
leitura do lembrete.

## Stack

- Flutter (Dart), `flutter_localizations` para `pt_BR`.
- `shared_preferences` é o armazenamento local (progresso, favoritos, notas e
  planos), igual em todas as plataformas, sem banco. Quem entra com uma conta
  Google ou Apple (Android, iOS ou web) também espelha favoritos, notas,
  progresso, conversas, lembretes, planos e livros num documento do Firestore
  — ver a conta na nuvem, acima.
- `share_plus` para compartilhar um versículo (cartão-imagem + texto, ver
  `lib/funcoes/cartao_imagem.dart`) ou exportar a cópia. O lembrete
  diário é híbrido, Android e web (ver `lembretesSuportados` em
  `lib/dados/lembretes.dart`): push de uma Cloud Function agendada via
  `firebase_messaging`, mais `flutter_local_notifications` + `flutter_timezone`
  +
  `timezone` para o alarme local de reserva no Android, no fuso detectado — ver
  a seção Lembretes diários abaixo. O lembrete respeita os interruptores do
  painel: leitura desligada não dispara nem abre.
- `go_router` para as rotas por aba, com `StatefulShellRoute.indexedStack` (a
  `TabernaculoMoldura` continua preservando a rolagem e o capítulo aberto de cada
  aba,
  como o `IndexedStack` antigo fazia).
- `firebase_core` + `firebase_auth` + `cloud_firestore` para a conta na
  nuvem (sempre disponível, sem gating por plataforma).
- `http` fala com o proxy das Conversas em Cloud Function
  (`functions/src/proxy_conversas.ts`, chamado de `lib/dados/ia.dart`): a
  chave da Gemini (`gemini-3.5-flash-lite`, plano pago por uso; nome fixo,
  não o alias `gemini-flash-latest`, que pode migrar para um modelo mais
  caro sem aviso) mora só no servidor, como segredo
  (`firebase functions:secrets:set GEMINI_API_KEY`, chave nova restrita à
  Generative Language API). O cliente manda o token da conta e o do App
  Check; o servidor confere os dois, o interruptor, quem conversa sem
  limite e a mensagem grátis da persona antes de chamar a Gemini, e
  devolve o streaming como veio. Nenhuma chave da Gemini vai no build.
- `just_audio` toca os MP3 pré-gerados da leitura em voz alta
  (`lib/dados/voz.dart`), servidos a partir de `AUDIO_BASE_URL`
  (`lib/dados/audio_config.dart`); `AudioOffline`
  (`lib/dados/audio_offline.dart`) baixa e guarda esses arquivos para ouvir
  sem internet, por categoria (`baixarCategoria`) ou
  por livro (`baixarLivro` de um `LivroParaBaixar`, pela pasta
  `biblia/<livro>` ou `livros/<slug>`;
  para no primeiro 403/404, porque os livros ganham áudio inteiros). Onde
  guarda é o `ArmazemDeAudio` da plataforma (`lib/dados/armazem_de_audio*.dart`,
  import condicional): a pasta `audio_offline/` no app instalado; na web e no
  PWA, o Cache Storage `devocional-audio`, com a URL do MP3 como chave. Na web
  o player não lê esse cache: quando o áudio está guardado, `Voz` pede a URL
  com `?devocional-guardado=1` (`urlDoAudioGuardado`), e o service worker
  (`web/firebase-messaging-sw.js`, `servirAudioGuardado`) responde do cache,
  com 206 e o pedaço pedido quando o player manda `Range` (o Safari só toca
  assim). O áudio não baixado segue direto para a rede, sem passar pelo
  worker. A web só oferece download com o service worker no controle da
  página (`ArmazemDeAudio.suportado`), e pede `navigator.storage.persist()`
  no primeiro download. Limites: o Safari dá cerca de 1 GB por site e apaga o
  que um site sem visita guardou depois de alguns dias, a menos que o PWA
  esteja na tela inicial; no iPhone, o download para quando se sai do app. A
  geração dos MP3 é em lotes (roda por semanas fora deste repo, na pasta
  `audio_gen` citada em "Conteúdo"), então o botão de ouvir só aparece quando
  o áudio já existe: `Voz.disponibilidadeRemota` faz um HEAD
  no arquivo do Storage (com cache por chave e timeout, para não repetir o
  HEAD a cada navegação nem travar sem rede), além de checar o cache offline.
  As chaves e o caminho de cada MP3 moram em `voz.dart`
  (`caminhoRelativoParaChave`): `biblia/<livro>/<n>.mp3`,
  `biblia/introducoes/<livro>.mp3`,
  `biblia/comentarios/<livro>/<c>-<v>.mp3`, `devocionais/...` e
  `biblioteca/livros/<slug>/<n>.mp3`,
  `biblioteca/sermoes/<slug>/<n>.mp3` ou
  `biblioteca/revista/<slug>/<n>.mp3` (Biblioteca pela seção da obra,
  `<n>` a partir de 1, gerado pelos `audio_gen/gerar_*.py` da seção).
  A virada da constante `audioDaBibliotecaPorSecao` em `voz.dart` foi em
  28/12/2026, com a cópia dos prefixos no Storage; o cache offline
  continua reconhecendo as pastas antigas (`livros/<slug>/`,
  `introducoes/`, `comentarios/`) de quem baixou antes.
- Fontes empacotadas localmente (Cinzel e Montserrat), sem depender de rede na
  primeira execução.
- Conteúdo (Bíblia, comentários, falas divinas, introduções, devocionais,
  cronograma e livros da Biblioteca) vem de arquivos JSON em `assets/`,
  carregados sob demanda: na Bíblia, um arquivo por capítulo na pasta de
  cada livro (`assets/biblia/<slug>/1.json`..., sem zero à esquerda, com
  o índice leve `indice.json` ao lado, sem texto de versículo; a divisão
  e a conferência são do `tools/biblia/dividir_biblia.py`, livro ainda
  no JSON único continua lido na transição e divisão antiga com zero
  (`0001.json`) continua aceita); um arquivo por livro nos comentários,
  nas falas divinas e nas introduções; na Biblioteca, um arquivo por
  capítulo na pasta de cada obra, com o índice leve ao lado (ver
  "Biblioteca" abaixo; obra ainda não dividida continua no JSON único);
  um arquivo por
  dia em cada devocional anual (Manhã e Noite, Promessas e
  *O Intérprete*, `1-1.json`..., sem zero à esquerda, manhã e noite
  juntas no mesmo arquivo, com o índice
  leve `indice.json` ao lado, sem texto de leitura, só data, arquivo,
  referência e título; a divisão e a conferência são do
  `tools/devocionais/dividir_devocionais.py`, e devocional ainda no JSON
  único continua lido na transição); e um arquivo anual para o
  cronograma (comum e bissexto). A busca na Bíblia varre os arquivos de
  capítulo livro por livro, e a dos devocionais os arquivos de dia, só
  quando a pessoa busca: o índice leve não duplica o texto num índice
  de busca, e abrir um dia, aquecer o índice dos planos ou mostrar o
  título da promessa não baixa texto de leitura além do dia aberto.

## Estrutura

```text
lib/
  dados/       serviços (estado, voz, nuvem, lembretes...), canon (os 66 livros),
               leitura de conteúdo; modelos/ tem os tipos de dado, um domínio
               por arquivo (bíblia, cronograma, devocional, marcações, busca,
               chat, livro da Biblioteca, preferências de leitura), reunidos
               no barril `dados/modelos.dart`
  controladores/ um controller por tela (biblia, busca, chat, devocional,
               leitor de livro, notas, novo plano, plano, sobre)
  telas/       uma tela por arquivo (hoje, bíblia, devocional, plano, notas,
               busca, conversas, sobre...)
  widgets/     widgets compartilhados entre telas, um por arquivo, reunidos no
               barril `widgets/widgets.dart`
  funcoes/     funções livres sem widget próprio (avisos, diálogos, ações que
               tocam dados, formatação de data e afins)
  estilo/      cores.dart (as duas paletas: marrom e dourada, pergaminho e
               bronze), espacamento.dart (ritmo de espaçamento), toque.dart
               (alvo mínimo de toque) e tema.dart (monta o ThemeData)
  main.dart    navegação (barra/trilho), rotas e ponto de entrada
assets/        biblia/ (66 pastas de livro, um JSON por capítulo mais o
               indice.json, com introducoes/, comentarios/ e
               falas_divinas/), devocionais/ (manha_noite/, promessas/,
               interprete/), biblioteca/ (livros/, sermoes/, revista/),
               cronograma, imagens, fontes e icone/ (fontes do ícone e da
               splash)
test/          testes de unidade e de widget
test_regras/   testes das regras do Firestore e do Storage no emulador
functions/     Cloud Function dos lembretes (TypeScript)
tools/         scripts de apoio ao conteúdo (Python)
web/           index.html, manifesto, service worker (push e offline) e raiz
```

## Conteúdo

Todo o conteúdo bíblico e devocional já está carregado e verificado, inclusive
os comentários de Spurgeon por versículo. Os scripts de apoio moram em `tools/`:
`icones.py` (ícone e splash), `validar_comentarios.py` (31.102 comentários, 0
erros; confere estrutura, citações contra a King James e proibições),
`quase_literal.py` (acha nos comentários versículos citados sem aspas e com
palavras trocadas), `introducoes/checar_intro.py` (as 66 introduções passam),
`capa_para_webp.py` (capas da Biblioteca), `biblioteca/` (pipeline dos livros,
ver "A Biblioteca") e `falas_divinas/` (as palavras de Deus em vermelho). Os
validadores ficam como rede de proteção para quando um texto for editado. A
geração de áudio (TTS) e a
validação dos MP3 com Whisper ficam fora do repo, em `C:\Users\felip\audio_gen`,
e não são versionadas aqui.

| Conteúdo | Situação |
| --- | --- |
| King James 1611 | 66 livros, 1189 capítulos, **31.102 versículos, bate exatamente com o canon** |
| Manhã e Noite | 366 dias, todos com manhã e noite (732 entradas) |
| Promessas de Deus | 366 de 366 traduzidos |
| *O Intérprete* | 366 dias, manhã e noite (732 leituras), revisados; falta o áudio |
| Cronograma anual | 365 dias (366 em ano bissexto), 455 faixas, os 1.189 capítulos |
| Biblioteca | 48 livros de Spurgeon traduzidos e revisados, na ordem de publicação em inglês: *Um Catecismo Puritano*, *A Confissão de Fé Batista de 1689*, *O Santo e o Seu Salvador*, *Pedras Lisas Tiradas de Antigos Riachos*, *Respigas entre os Feixes*, *Nosso Próprio Hinário*, *Conversas de João Lavrador*, *Tesouro de Davi* (só o texto de Spurgeon, 149 salmos; o Salmo 119 está no *Alfabeto de Ouro*), *Penas para Flechas*, *Lições aos Meus Alunos*, *Tipos e Emblemas*, *Comentando e Comentários*, *O Tabernáculo Metropolitano*, *As Gloriosas Realizações de Cristo*, *A Bíblia e o Jornal*, *O Consolador dos Aflitos*, *Pregadores Excêntricos*, *A Hora Livre*, *Retratos de João Lavrador*, *Conversas com Lavradores*, *Flores de um Jardim Puritano*, *Esboços de Sermões*, *Somente pela Graça*, *Alfabeto de Ouro*, *Segundo a Promessa*, *Os Saleiros*, *Ao Redor do Portão Estreito*, *Sermões em Velas*, *Memórias de Stambourne*, *O Maior Combate do Mundo*, *Mensagens à Multidão*, *O Fio do Labirinto*, *O Evangelho do Reino*, *O Pastor em Oração*, *A Arte de Ilustrar*, *O Ganhador de Almas*, *Até que Ele Venha*, *Conselhos aos Obreiros Cristãos*, *Flechas Farpadas*, *Nós nos Esforçamos*, *Autobiografia*, *Pescadores de Crianças*, *Cristo no Antigo Testamento*, *Um Ministério Completo*, *Apenas uma Reunião de Oração*, *Quadros do Peregrino*, *As Orações de C. H. Spurgeon* e *Cartas de Spurgeon* |
| 66 introduções | Completas, revisadas em fatos e linguagem; a frase final de cada uma conferida no original |
| Comentários por versículo | 31.102, um por versículo, escritos e validados livro a livro |

Regras que valem para os assets anuais (os dias em
`assets/devocionais/*/*.json` e
`assets/planos/cronograma*.json`):

- **Chave de data é DD-MM**, dia primeiro, como se escreve a data em português.
- **O versículo dos devocionais não é traduzido**: vem da fonte do devocional
  (não da Bíblia do app), e em dias com 2+ epígrafes verdadeiras todos os
  versículos entram no campo `versiculo`.
- **Sem travessões** nos textos do Tabernáculo e nos do Felipe (por pedido do
  usuário; nos de Spurgeon eles são permitidos, com moderação) e **sem aspas
  curvas**: vírgula, ponto e vírgula ou ponto, e aspas retas `"`.
- **Referências no JSON precisam resolver no canon do app**
  (`lib/dados/canon.dart`
  usa `_livroEPrefixo`). Atenção às acentuações não óbvias: "Oseias" **sem**
  acento.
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
livros em leitura (um vira cartão; vários, a lista "Seus livros"), e cada nível
tem URL própria (`/biblioteca`,
`/biblioteca/<slug>` para o sumário, `/biblioteca/<slug>/<n>` para o capítulo
*n*, a partir de 1). O interruptor `bibliotecaAtiva` do painel liga e desliga
(`Recursos.biblioteca`); desligada, a aba mostra um aviso e o link direto
para um livro volta para a estante.

- **Catálogo**: `obrasDaBiblioteca` em `lib/dados/biblioteca.dart` (slug,
  título, subtítulo e caminho da capa). Um livro só entra aí depois de
  traduzido e auditado por inteiro; a estante não mostra livro pela metade. O
  slug é em português, no padrão de `manha_noite`, e vale para a pasta
  da obra em `assets/biblioteca/<seção>/<slug>/`, a URL e a capa.
- **Total de capítulos**: o cartão da estante usa `totalDeCapitulos` do
  catálogo e não carrega o texto. Carregar o livro só para contar baixava a
  estante inteira na web (`test/biblioteca_test.dart` confere os números).
- **Compartilhar**: o cartão do livro, na estante e no sumário, oferece
  "Compartilhar livro", e o cabeçalho do capítulo oferece "Compartilhar
  capítulo". A mensagem convida a ler a obra ("Venha ler *\<livro\>* na
  Biblioteca do Tabernáculo") ou o capítulo ("Venha ler o capítulo
  *\<título\>* de *\<livro\>* na Biblioteca do Tabernáculo") e traz
  o link absoluto, que reabre o sumário ou aquele capítulo na web e no app
  instalado. O texto e o link saem de
  `lib/funcoes/compartilhar_biblioteca.dart`.
- **Consulta**: quem chega a um capítulo por fora da leitura (a resposta do
  chat, a busca, a linha do tempo) o abre por
  `/consultar/<slug>/<n>`, que não grava posição nem marca leitura. Com
  `?paragrafo=<p>` (a partir de 1), abre rolado até o parágrafo. As telas usam
  `abrirNaBiblioteca` (`lib/funcoes/abrir_na_biblioteca.dart`).
- **Filtro de sermões por livro da Bíblia**: `lib/dados/texto_base.dart`
  reconhece o texto-base nos primeiros parágrafos de cada capítulo (abrindo
  o parágrafo ou fechando a citação). Livro de sermões novo entra no filtro
  declarando `deSermoes: true` em `obrasDaBiblioteca`, sem código por slug:
  é assim que o Púlpito de New Park Street e o Púlpito do Tabernáculo
  Metropolitano vão nascer com o filtro.
- **Busca no texto**: `lib/dados/busca_na_biblioteca.dart` lê um livro por vez
  e entrega os achados conforme chegam. Só começa com a aba Biblioteca aberta,
  para quem busca na Bíblia não baixar os 25 MB da estante na web.
- **Linha do tempo**: os marcos ficam em `lib/dados/linha_do_tempo.dart`, com
  data e fato tirados da *Autobiografia* do app
  (`test/linha_do_tempo_test.dart` confere as datas no texto).
- **Trocar de capítulo**: o mesmo comportamento da Bíblia. No celular, só
  deslizar na horizontal, sem mexer na página: ela fica parada sob o dedo
  e o capítulo troca ao soltar (`lib/widgets/pagina_que_vira.dart`),
  "Desfazer" e a alça na borda.
  Deslizar para fora da borda, no primeiro ou no último capítulo, fecha o
  livro com o som de livro fechando e devolve à estante, sem concluir a
  leitura; na Bíblia, em Gênesis 1 e Apocalipse 22, devolve à Hoje. Nos
  livros esse deslize usa o `replace` do go_router, e não o `pushReplacement`
  dos botões: a tela continua a mesma, sem a transição de rota mexendo na
  página. No teclado, as
  setas esquerda e direita; na web, a barra de setas no rodapé quando a opção
  "Setas para virar o capítulo" dos ajustes está ligada. No computador o texto
  não é selecionável (a seleção por arrasto brigaria com o gesto), e "Copiar"
  fica na folha do parágrafo.
- **Listas dentro do parágrafo**: a lista que vem corrida num parágrafo (`1.`,
  `(1)`, `I.`, `a)` e afins) aparece com um item por linha, nos livros e nos
  devocionais (`lib/funcoes/itens_de_lista.dart`, chamada por
  `TabernaculoParagrafoDeLivro`). A divisão é só da exibição: nos dados o
  parágrafo continua um só, com o mesmo índice de favorito, nota e progresso,
  e Copiar, Compartilhar e Ouvir levam o texto como está no JSON. Para não
  pegar referência bíblica, data ou abreviatura, o marcador só conta depois de
  fim de frase e em sequência de pelo menos dois (1, 2...); a enumeração em
  prosa ("(1) ...; (2) ...; e (3) ...") fica inteira. Os casos estão em
  `test/itens_de_lista_test.dart`.
- **Terminar a leitura**: no último capítulo, avançar (gesto, seta ou o botão
  "Terminar a leitura") pede confirmação, dá o livro como lido e volta à
  estante com a posição e os capítulos lidos zerados; destaques e notas
  ficam. O livro sai de "Seus livros" na Hoje e só volta quando o usuário abrir
  o livro de novo, que então começa do primeiro capítulo. O sumário do livro
  tem o mesmo "Terminar a leitura" enquanto há leitura em andamento, para quem
  leu o livro em outro lugar ou quer recomeçar sem ir ao último capítulo; os
  dois usam `terminarLeituraDoLivro` (`lib/funcoes/terminar_leitura.dart`).
- **Capítulo lido sozinho**: chegar ao fim de um capítulo marca ele como lido
  (o botão "Marcar como lido" vira "Capítulo lido" à vista, e desmarca num
  toque). Conta a rolagem feita pelo usuário até o fim, ou, num capítulo que
  cabe na tela, ficar 20 s com ele aberto, à vista e sem outra tela por cima.
  A volta automática ao ponto em que se parou não conta. Marca uma vez por
  abertura do capítulo: quem desmarcar não é contrariado. A regra mora em
  `TabernaculoVigiaDoFim` (`lib/widgets/vigia_do_fim.dart`), a mesma da Bíblia.
- **Consulta pelo chat**: a menção a um livro numa resposta do Spurgeon abre o
  capítulo por `/consultar/<slug>/<n>`, por cima da conversa. É só consulta:
  não restaura a fração salva, não grava posição e não marca o capítulo como
  lido ao chegar ao fim; "Terminar a leitura" não aparece e o fim do livro só
  volta ao sumário. O livro continua com o progresso que já tinha.
- **Asset**: obra dividida na pasta dela,
  `assets/biblioteca/<seção>/<slug>/` (`livros/`, `sermoes/` ou
  `revista/`, pela seção da obra): `indice.json` leve ao lado
  (`{slug, capitulos: [{titulo, numero, ano, tema, arquivo, inicio}]}`,
  `inicio` com os 4 primeiros parágrafos nos sermões, onde o filtro
  pelo livro da Bíblia precisa deles, e só o primeiro nos livros comuns
  e na revista) e um JSON
  por capítulo sem zero à esquerda (`1.json`, `2.json`..., cada um
  `{titulo, paragrafos}` mais os metadados que a obra traz). Na revista
  é uma pasta por ano dentro da pasta dela (`1865/1.json`...`1892/N.json`,
  numerando dentro do ano). Quem divide é o
  `tools/biblioteca/dividir_biblioteca.py`, do menor para o maior,
  conferindo contagem e conteúdo antes de tirar o JSON único e
  acrescentando a entrada de asset de cada pasta ao `pubspec.yaml` só
  depois de ela existir. Obra ainda não dividida continua lida do
  `<slug>.json` único (`{slug, capitulos: [{titulo, paragrafos: []}]}`),
  que é a queda da transição, e divisão antiga com zero (`0001.json`)
  continua aceita na leitura. Enquanto está em inglês, os arquivos levam
  `_en` (`indice_en.json`, `1_en.json`...): os divididos dos dois
  Púlpitos e da revista sobem no git como recurso extra, e o `_en`
  completo fica fora, em `tools/biblioteca/`, só como fonte da divisão;
  traduzido, cada capítulo vai para o git sozinho, nenhum arquivo perto
  do limite do GitHub. Carregado sob demanda: o sumário, a busca por título ou
  número e os filtros leem só o índice leve, sem baixar a obra toda; o
  leitor abre um capítulo por vez (`Biblioteca.capitulo`) e a busca no
  texto lê um capítulo por vez, sem guardar a estante em memória.
- **Capa**: `assets/imagens/capa_<slug>.webp`, 450x600, na família das capas
  de livro descrita em `DESIGN.md` (couro na cor da obra, pintura do tema,
  Spurgeon num medalhão). Sem o arquivo, aparece uma capa tipográfica.
  `python tools/capa_para_webp.py <imagem> <slug>` tira o fundo claro do render
  e grava o WebP. Livro da mesma cor do fundo (capa creme sobre creme) precisa
  vir em PNG com fundo transparente: o script usa o alfa que já vem e não
  recorta.
- **O que o usuário guarda** (`lib/dados/leitura_de_livros.dart`, dentro do
  `Estado`): onde parou (capítulo e fração da rolagem, para o "continuar de
  onde parei"), capítulos lidos e destaques com nota por parágrafo. Fica no
  aparelho e, **com a conta Google ou Apple, sobe para a nuvem**
  (campo `livros` do documento `usuarios/{uid}`, com a regra em
  `firestore.rules`):
  celular e web logados mostram o mesmo progresso. Por livro, a "volta" (quantas
  vezes foi terminado) maior vence por inteiro; na mesma volta, os capítulos
  lidos se somam e vale a posição mais recente; os destaques se somam e, no
  mesmo parágrafo, vale a mudança mais nova. Tirar um destaque não sincroniza
  (mesma limitação das marcações da Bíblia). O que vem da conta é conferido
  (livro do catálogo, números em faixa, carimbo de tempo sem futuro) e a nota
  tem no máximo 2.000 caracteres, por causa do teto de 1 MiB do documento.
  O envio de cada campo (`_empurrarCampo` em `lib/dados/nuvem.dart`) usa
  `SetOptions(mergeFields: [...])` e não `merge: true`: a mescla do Firestore
  une os mapas por dentro, e a `posicao` que "Terminar a leitura" tira da cópia
  continuava na nuvem e trazia o livro de volta ao abrir o app. Quem já tinha
  terminado um livro antes dessa correção ainda tem a posição velha na conta;
  terminar o livro de novo a apaga.
- **Fonte e tradução**: o texto em inglês vem do CCEL (domínio público) e a
  tradução é nossa; as edições em português existentes não são livres. Os
  versículos **não são traduzidos de novo**: toda citação da Escritura é
  copiada literalmente da King James do app. Registro de Spurgeon ao leitor
  ("tu"),
  português do Brasil, com o travessão onde o original tem e sem aspas curvas.
- **Pipeline** (`tools/biblioteca/`):
  1. `livro.py --extrair <slug> <txt>` gera `<slug>_en.json`.
  2. A tradução fica em `<slug>_pt/NN.json` (NN = índice do capítulo + 1), um
     arquivo por capítulo, com os mesmos parágrafos do inglês e o campo
     `citacoes` (`{ref, trecho}`, cada trecho literal da King James).
  3. `checar_capitulo.py <slug> <índice>` confere paridade de parágrafos,
     proibições e as citações contra a King James.
  4. `auditar_livro.py <slug>` roda tudo no livro e acusa citação sem
     registro, trecho entre aspas fora da King James, frases perdidas e
     suspeitas de
     português de Portugal.
  5. `revisar_livro.py <slug>` resume a revisão para ler de uma vez (razão de
     tamanho, citações sem registro, trechos que parecem versículo mas não são
     literais da King James, parágrafos encurtados, inglês solto, português de
     Portugal).
     `checar_en.py <slug>` confere o inglês extraído antes de traduzir. A
     omissão de frases é o erro mais comum do tradutor: parágrafo com muito
     menos
     palavras ou frases que o original se refaz por inteiro.
  6. `livro.py --montar <slug>` valida e grava
     `tools/biblioteca/montados/<slug>.json`, arquivo de trabalho que
     nunca vai para `assets/`. O livro só passa para
     `assets/biblioteca/<seção>/<slug>/`, já dividido (`indice.json`
     leve e um JSON por capítulo sem zero), depois da revisão, junto
     com a entrada no catálogo: asset fora do catálogo quebra o teste
     da Biblioteca.
  Os JSON de trabalho (`<slug>_en.json` e `<slug>_pt/`) só existem enquanto o
  livro
  está sendo traduzido: depois do `--montar`, o que vale é o asset, e eles saem
  do
  repositório (ficam no histórico do Git).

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
  que TTS em tempo real, com download opcional para uso offline — ver
  "Leitura em voz alta" acima.
- **Cores de marcação** — mais taxonomia do que um leitor só precisa.
- **Widget na tela inicial** — código nativo nas duas plataformas para pouco
  retorno.
- **Lembretes em iOS** — recusado por ora: o lembrete híbrido (push + reserva
  local) já cobre Android e web (ver acima e "Lembretes diários" abaixo);
  iOS exigiria a chave APNs que este projeto não tem cadastrada no Console.
- **Sincronização entre aparelhos** — a cópia por exportar/importar cobria o
  risco real (perder as notas). Reaberta em 09/08/2026 quando o motivo mudou
  (o app passou a ser compartilhado com dezenas de pessoas): a conta Google ou
  Apple, na web, no Android e no iOS, é a forma atual de não perder nada (ver
  "Conta Google ou Apple" acima); exportar/importar continua como cópia
  manual, sem conta.
- **Camada monocromática do ícone do Android** — a silhueta de rosto vira o
  avatar de "sem foto"; testada e descartada. Não reabrir sem trocar a marca
  por um monograma ou símbolo.

### Arquitetura e comportamento

- **A virada manhã/noite é por horário fixo do aparelho, não pelo sol do
  lugar.**
  0h-17h59 manhã, 18h-23h59 noite (`Periodo.pelaHora` em
  `lib/dados/modelos/devocional.dart`).
  A versão por geolocalização (nascer/pôr do sol, pacote `geolocator`) foi
  removida junto das permissões de localização.
- **29 de fevereiro** não precisa de tratamento especial: `DateTime` do Dart já
  o impede em ano comum (provado em `test/bissexto_test.dart`).
- **Os chevrons de capítulo nascem ligados só onde não há gesto de toque**: no
  celular, no app ou no navegador, deslizar já passa a página e a alça na borda
  indica o gesto (`aparelhoDeToque`, `lib/dados/aparelho.dart`, 27/12/2026). No
  navegador do celular a opção continua nos ajustes, para quem usa leitor de
  tela, que não faz o deslize (`Estado.setasDoRodape`). Não é a única
  ramificação por plataforma: o app testa `kIsWeb`/`defaultTargetPlatform` em
  vários pontos (lembretes, painel admin, seleção de texto, alça de deslize,
  App Check, login).
- **O alternador das três leituras usa chips, não `SegmentedButton`** — o
  `SegmentedButton` iguala a largura dos segmentos à do maior, e três vezes
  "Promessas de Deus" nunca cabe num celular.
- **O peso das fontes vem de `fontVariations`, não do `weight` do pubspec**:
  Cinzel e Montserrat são variáveis, e declarar `weight:` só rotula o arquivo.
  `lib/estilo/tema.dart` põe `FontVariation('wght', N)` em todo estilo. Guardado
  por
  dois testes (`test/tema_test.dart` e `test/fontes_test.dart`, que mede o
  texto de verdade). Os arquivos de `assets/fontes/` devem ser enxugados
  para o latim que o app escreve por `tools/enxugar_fontes.py` (cerca de
  870 KB para 275 KB, eixo `wght` inteiro): trocou o arquivo da fonte,
  roda o script de novo antes de commitar.
- **Há dois temas, e nenhuma tela lê a paleta direto**: `TabernaculoCores`
  (`lib/estilo/cores.dart`) tem as duas paletas e só `tema.dart` a importa;
  as telas leem tudo de `Theme.of(context).colorScheme`. Se aparecer um
  `TabernaculoCores.` em `lib/telas/`, é um vazamento. O mapa dos papéis:
  `surface` fundo, `surfaceContainer` cartão,
  `surfaceContainerHighest` citação e chip, `primary` título e ícone,
  `secondary` destaque, `outline` borda, `onSurface` corpo, `onSurfaceVariant`
  apoio. **O claro não é o escuro invertido**: o dourado sobre pergaminho dá
  2,1:1 e é ilegível, então o destaque vira bronze. `test/tema_test.dart`
  calcula os contrastes da WCAG e falha se clarearem o bronze.
- **A `TabernaculoLarguraDeLeitura` fica no corpo de cada tela**, nunca em volta
  do
  Scaffold nem do `IndexedStack` — em volta do stack ela prendia a AppBar e a
  régua de meses do Plano, e deixava de fora as telas abertas por
  `MaterialPageRoute`.
- **O tamanho do texto escala por inteiro só no corpo de leitura**: `bodyLarge`
  e `bodyMedium` acompanham a escala pedida inteira (de 0,7× a 2×); títulos e
  os demais textos escalam só 30% do pedido, sem encolher e com teto de 1,3×
  (`escalarTitulo` em
  `lib/estilo/tema.dart`), para não empurrar a barra de baixo nem quebrar o
  cabeçalho. O `Estado` recusa valores fora de `escalasDeLeitura`.
- **Toda tela distingue carregando, erro e vazio** (`TabernaculoAvisoDeErro` em
  `lib/widgets/aviso_vazio.dart`); o padrão antigo confundia os três e
  deixava o spinner girando para sempre.
- **A cópia de segurança das notas sai pela folha de compartilhar**, não por
  arquivo, para não ramificar por plataforma. O texto é o mesmo de antes (o
  que o importar sabe ler, colando), então a simetria continua: a folha tem
  Copiar, e quem prefere o app de Notas manda direto para lá. Importar
  **funde**, nunca substitui; em conflito vence quem tem nota.
- **A busca das Marcações filtra referência e nota, não o corpo do versículo**
  — o texto é carregado sob demanda, e trazer todos para uma busca em memória
  derrubaria o carregamento tardio. Limitação deliberada, documentada em
  `lib/telas/notas.dart`.
- **Compartilhar gera cartão-imagem** (`lib/funcoes/cartao_imagem.dart`): o
  versículo (na Bíblia) ou a citação (no Devocional, assinada com a leitura e
  a data) sai como PNG na identidade do app, com "TABERNÁCULO" no alto e o
  texto de sempre junto (e o link que reabre a leitura). Na web o PNG vai da
  memória (27/12/2026), e o navegador que recusa arquivo, como o Firefox no
  computador, recebe só o texto. Copiar continua só
  texto (`_textoDoVersiculo` em `lib/widgets/linha_de_versiculo.dart`). Em
  teste,
  `Clipboard.getData` trava para sempre;
  a forma de verificar é um `setMockMethodCallHandler` capturando o argumento
  de `Clipboard.setData`.
- **A assinatura de Spurgeon é tinta dourada chapada (`#E3C567`)**, tingida
  pelo tema com `BlendMode.srcIn`, em vez de dois arquivos para manter em
  sincronia. Aparece no fim do devocional e no fim do capítulo de livro cujo
  último parágrafo é só a assinatura ("C. H. Spurgeon", ver
  `TabernaculoAssinaturaDeSpurgeon`): o leitor troca esse parágrafo pela
  imagem, e os índices de favoritos e notas não mudam.
- **O avatar da Hoje é a foto que o provedor envia (ou a inicial do nome),
  nunca uma imagem fixa do app** (20/08/2026) — antes era a foto do Felipe
  embutida no app, escondida na web. `Nuvem.fotoUrl` lê
  `FirebaseAuth.currentUser?.photoURL`;
  sem conta ou sem foto, cai na inicial do nome. Sem upload, sem Storage. O
  toque abre o perfil (`/perfil`), onde moram o Sair e o Apagar conta.
- **Plano que só existia no celular não aparecia na web** (02/09/2026):
  `Sincronia.comecar()` em `lib/dados/nuvem.dart` puxava a cópia da conta,
  fundia com a local e só então passava a ouvir o `Estado` — mas comparando
  com a cópia local de antes da fusão. Com a conta ainda sem aquele domínio
  (`puxar` devolvendo `null`, o caso de todo plano criado antes de existir a
  sincronia de planos), a fusão não trazia novidade, a comparação não via
  diferença e nada subia: o plano ficava preso no aparelho, e a mesma conta
  na web nunca o via. Agora a base de comparação passa a ser o que a conta
  tem, e o que só existe aqui sobe no primeiro envio. A comparação ali é de
  conteúdo (`_mesmoConteudo`), não de string, porque o Firestore devolve as
  chaves de um mapa em outra ordem que a de quem gravou — por string, toda
  entrada na conta viraria uma escrita à toa. Vale para os cinco domínios
  (cópia, conversas, lembretes, planos e livros), e só depois de a fusão ter
  dado
  certo: com a cópia da conta ilegível, mandar a local por cima apagaria o
  que estava lá.
- **Excluir um plano e sair dele são ações diferentes** (20/08/2026):
  `excluirPlano` (`lib/funcoes/planos_acoes.dart`) apaga o plano da nuvem para
  todos
  os participantes, e só quem criou pode chamar; `sairDoPlano` apaga apenas a
  própria participação, para quem só entrou no plano de outra pessoa. Os dois
  ficam disponíveis pela lixeira no cartão de "Meus Planos" e pelo menu
  dentro do plano.
- **O criador escolhe entre excluir para todos e sair só ele** (24/12/2026):
  quando o plano compartilhado já tem outros participantes, `excluirPlano`
  mostra um diálogo com "Sair do plano" (apaga só a própria participação, como
  `sairDoPlano`) e "Excluir para todos" (apaga o documento da nuvem). Sem
  outros participantes, a confirmação única de exclusão continua igual.
- **Plano excluído voltava** (25/12/2026): `Estado.fundirPlanos` só somava os
  planos dos dois lados, então a exclusão se perdia: outro aparelho que ainda
  tinha o plano o devolvia à conta, e fechar o app antes de a exclusão subir
  também o trazia de volta. Agora excluir ou sair de um plano grava uma lápide
  (`planos_apagados`, id → instante) que sobe com a conta e vence a união. Só
  uma participação confirmada pelo servidor depois da lápide traz o plano de
  volta: é o caso de quem sai e entra de novo pelo link.
- **Novo plano e o detalhe de um plano viraram rotas de verdade sob `/plano`**
  (04/09/2026): antes eram `Navigator.push(MaterialPageRoute(...))` avulso a
  partir de dentro da aba Plano. O botão físico de voltar do Android já
  funcionava com isso (`GoRouterDelegate.popRoute` prioriza o Navigator da
  aba ativa antes do raiz), mas `goBranch(initialLocation: true)` — o reset
  que `TabernaculoMoldura._irParaAba` (`lib/widgets/moldura.dart`) usa ao voltar
  para uma aba — só
  descarta rotas que o próprio go_router controla; uma rota empurrada por
  fora sobrevive ao reset porque ele nem sabe que ela existe. Por isso trocar
  para Bíblia e voltar para Planos continuava mostrando o plano aberto antes,
  em vez da lista. A correção: `/plano/novo` e `/plano/:id` (`main.dart`),
  navegadas com `context.push`/`context.pop` (hoje em
  `lib/widgets/aba_dos_meus_planos.dart`, `lib/widgets/cartao_de_plano.dart` e
  `lib/controladores/novo_plano_controlador.dart`) em vez de
  `Navigator.push`/`pop` cru. Provado
  com um teste de widget que cria um plano, troca de aba pela barra inferior
  e volta (`test/planos_test.dart`) — sem ele o bug não reproduzia de forma
  confiável só lendo o código.
- **Editar um plano depois de criado** (04/09/2026): nome, livros, dias e a
  inclusão/posição dos devocionais, tudo pelo mesmo formulário da criação,
  agora num diálogo (`mostrarEditorDePlano`, `lib/telas/editar_plano.dart`)
  aberto pelo menu de opções (`lib/telas/meu_plano.dart`) — só quem criou o
  plano vê a opção, num compartilhado. Mudar livros ou dias remonta os dias
  do plano (`PlanoDoUsuario.diasDoPlano`), reaproveitando o número de cada
  dia para um conteúdo diferente — por isso `Estado.atualizarPlano` apaga o
  progresso deste aparelho junto, e o diálogo confirma isso antes de salvar.
  Num plano compartilhado, a regra do Firestore (`planoEditavelPeloCriador`
  em `firestore.rules`) só deixa o criador tocar `titulo`/`livros`/`dias`/
  `incluirDevocionais`/`devocionalAntes` do documento — nunca a lista de
  participantes, além de `revisao`. Mudar livros ou dias grava uma
  `revisao` nova (int) no documento e zera a entrada de quem edita já nessa
  revisão (`PlanosNaNuvem.substituirDias(id, [], revisao: ...)`, em
  `lib/funcoes/planos_acoes.dart`). As regras não deixam o criador escrever
  na entrada alheia, então cada participante guarda na própria entrada a
  `revisao` que viu, e o app dele, ao ler o documento com revisão diferente
  (na tela do plano ou na sincronia ao entrar na conta), zera os próprios
  dias e carimba a revisão (`PlanosNaNuvem.alinharRevisao`). Até isso
  acontecer, `lidosValidos` não conta os dias dele, e nenhuma contagem passa
  dos dias do plano.
- **Funcionalidades se ligam/desligam pelo painel admin, sem reimplantar**:
  `lib/dados/recursos.dart` reúne os interruptores — `planoPersonalizado`
  (aba "Meus planos"), `ouvirTextos` (`TabernaculoBotaoDeVoz`, único ponto de
  entrada
  da leitura em voz alta), `cronograma` (aba "Cronograma"), `devocionalManha`,
  `devocionalNoite`, `promessas` (cada leitura em separado), `biblioteca` (os
  livros de Spurgeon e as rotas `/biblioteca`), `comentarioNoCapitulo` (a
  opção "Comentário junto do texto"), `interprete` (*O Intérprete*, com os dois
  lembretes dele) e `conversas` (o
  chat de cada persona e as rotas
  `/charles-spurgeon`, `/felipe-ambrozini`). No Firestore, os campos são
  `planoPersonalizadoAtivo`, `ouvirTextosAtivo`, `cronogramaAtivo`,
  `manhaAtivo`, `noiteAtivo`, `promessasAtivo`, `bibliotecaAtiva`,
  `comentarioNoCapituloAtivo`, `interpreteAtivo` e `conversasAtivas`, mais
  `loginAppleAtivo`
  (desligado por padrão: a opção Apple na folha de entrar só aparece depois da
  assinatura paga do Apple Developer e da configuração no Firebase) e
  `recursosExtrasAtivo` (`recursosExtras`, também desligado por padrão: a
  revista e os sermões, quando entrarem no app; só é ligado
  com os áudios publicados, e a conta do dono vê tudo antes disso) e
  `bibliotecaDivididaAtivo` (`bibliotecaDividida`, ligado por padrão desde
  28/12/2026: a Biblioteca em Livros e Sermões para todos; a aba Revistas e
  os dois púlpitos ficam nos recursos extras, só para a conta do dono).
  Os valores
  moram no Firestore
  (`config/recursos`, ver `lib/dados/config_admin.dart`) e o painel `/admin`
  (só web e só a conta do dono, com entrada na folha de ajustes) os edita na
  hora; sem o documento, cada campo vale o padrão ligado, exceto o Apple e
  os recursos extras.
  `conversas` (`Recursos.conversasNoAr` é o interruptor) é de toda conta
  logada: `Recursos.conversas` exige o interruptor ligado, a configuração
  carregada, o convite da conta conferido e `Nuvem.logado`, porque o chat
  chama a API paga do Gemini. Toda conta tem uma mensagem grátis para cada
  persona; o dono (`ehAdmin`) e os convidados em `convidados/{email}` (id =
  e-mail em minúsculas) conversam sem limite (`Recursos.conversasSemLimite`),
  e é por isso que esperar o convite importa: antes de ele ser conferido, um
  convidado passaria um instante pelo limite. Os convites ficam fora de
  `config/recursos` porque esse documento é público: a lista que morava nele
  (`emailsComConversas`) entregava o e-mail de todos os convidados a qualquer
  pessoa. Cada conta lê só o próprio convite (`ConfigAdmin.ouvirConvite`); só
  o dono lista e escreve. Convite agora é conversar sem limite, não mais a
  única forma de entrar; o `--dart-define=EMAILS_COM_CONVERSAS` antigo saiu
  de vez. Enquanto o campo antigo existir, o painel mostra "Migrar
  convidados", que cria os convites e apaga a lista num lote só. Sem
  `firebase_remote_config`: o Firestore que
  o app já usa é o servidor de configuração. Cada interruptor tem o seu
  `*Forcado` (mesmo padrão de `Lembretes.instancia`, mutável) só para teste —
  o login de verdade nunca roda no ambiente de teste, e sem o override os
  testes de Conversas não veriam o recurso.
- **Conversas abertas a toda conta, com uma mensagem grátis por persona**
  (27/12/2026): antes o chat dependia de convite; agora toda conta logada
  entra com uma mensagem grátis para Spurgeon e outra para Felipe, marcadas
  nas cartas da aba e no rodapé do chat antes do envio. O registro mora em
  `lib/dados/uso_das_conversas.dart`, no campo `usoDasConversas` de
  `usuarios/{uid}` (`{usadas, foraDoMenu, foraDoMenuEm}`), fora do histórico
  do chat: apagar a conversa não devolve a mensagem, e uma versão antiga do
  app, que regrava o campo `conversas` inteiro, não apaga este registro. A
  mensagem só é gasta quando a resposta da IA chega (`Conversador`); falha ou
  interrupção não conta. A fusão soma as usadas sem nunca removê-las (as
  regras do Firestore também barram a remoção) e mantém a escolha de menu
  mais nova entre aparelhos. Antes de perguntar, o chat lê esse campo direto
  do servidor (`Nuvem.conferirUsoDasConversas`), para um segundo aparelho não
  ganhar outra mensagem. Depois da grátis usada, o campo de mensagem dá lugar
  a "Sua mensagem grátis foi usada. Para continuar, fale com o Felipe" (ou
  "comigo", na persona dele), com o link "Falar no WhatsApp" montado por
  `lib/funcoes/abrir_whatsapp.dart` a partir de
  `--dart-define=WHATSAPP_NUMERO` (mesmo padrão do `EMAIL_DE_CONTATO`, vazio
  esconde o link); um número brasileiro de 10 ou 11 dígitos ganha o 55. Com as
  duas grátis usadas, a aba oferece "Tirar Conversas do menu" (ou "Devolver
  Conversas ao menu", e a mesma ação nos Ajustes): a escolha fica em
  `usoDasConversas` e em `_destinosNoMenu` (`lib/main.dart`), que tira a aba
  da barra e do trilho menos enquanto ela está aberta, para um link direto
  ainda levar à aba. Sem conta, `TelaConversas` (`lib/telas/conversas.dart`)
  mostra o cartão de entrar, como Meus planos, e o `redirect` do `GoRouter`
  (`lib/main.dart`) devolve `/charles-spurgeon` e `/felipe-ambrozini` para
  `/conversas`. A aba Conversas é a única porta de entrada em todas as
  larguras, sem atalho flutuante duplicado.
- **Planos próprios não têm allowlist** (`Recursos.planos`): basta a conta
  Google ou Apple logada e o interruptor global `planoPersonalizadoAtivo`
  ligado —
  quem entra vê a aba e cria planos. A seção de e-mails dos planos saiu do
  painel; os e-mails do chat agora são os convidados que conversam sem
  limite.
- **`web/index.html` tem fundo marrom e um marcador de carregamento**, retirado
  no evento `flutter-first-frame` (o Flutter acrescenta a `flutter-view` ao
  body em vez de limpar). As duas cores do fundo são por
  `prefers-color-scheme`.
- **O `index.html` é editado à mão, e o `web: false` da splash é de propósito**:
  a abertura da web já está resolvida à mão; deixar o gerador mexer ali
  sobrescreveria isso.
- **A versão do Flutter segue o canal `stable`** (`.fvmrc` com `"flutter":
  "stable"` e `subosito/flutter-action`, fixada por SHA, com `channel: stable`):
  a escolha deliberada é acompanhar o estável mais recente, não travar numa
  patch antiga. **Atualizar o `.fvmrc` quando o `stable` local mudar** e rodar
  a suíte antes de comitar.
- **`TabernaculoAreaDeSelecaoComCompartilhar`
  (`lib/widgets/area_de_selecao.dart`, 20/08/2026)
  envolve `SelectionArea` e acrescenta "Compartilhar" ao menu de seleção**,
  usada no corpo aberto do cartão de introdução do livro
  (`lib/widgets/abertura_de_livro.dart`, na Bíblia e no Devocional) e no
  capítulo da Biblioteca e no cartão de leitura do Devocional, nesses dois só
  em celular e tablet, no app ou no navegador (`textoSelecionavelNoToque`,
  27/12/2026; `lib/widgets/capitulo_aberto.dart`,
  `lib/widgets/cartao_de_leitura.dart`): ali o toque no parágrafo abre a folha
  de ações, e no computador o clique que tira uma seleção também a abriria. O
  texto vira selecionável e copiável de fábrica, e o mesmo clique forte que
  abre a seleção nativa ganha um botão a mais para compartilhar o trecho
  escolhido (via `share_plus`). Como a seleção pode não bater com um parágrafo
  inteiro, o trecho vai com a origem da tela e o link que a reabre
  (`textoDoTrecho`, 10/12/2026): "Introdução de João" e o capítulo 1, o nome da
  leitura e a data no Devocional, a obra e o capítulo na Biblioteca.
  `SelectableRegionState` não expõe o texto selecionado publicamente; o widget
  captura pelo `onSelectionChanged` do `SelectionArea` e lê o valor mais
  recente ao montar o menu. **O texto dos versículos no leitor da Bíblia não é
  selecionável**: ali o toque longo seleciona versículos (abaixo), e a seleção
  de palavras brigaria com ele. Compartilhar um versículo vive na folha de
  ações (Copiar, Compartilhar, Anotar, Favoritar, a mesma ordem das folhas do
  Devocional e da Biblioteca), aberta pelo toque na linha, e na barra da
  seleção.
- **Selecionar vários versículos do capítulo**
  (`BibliaControlador.selecionados`,
  `TabernaculoBarraDaSelecao` em `lib/widgets/barra_da_selecao.dart`): toque
  longo num versículo
  entra no modo de seleção, e nele o toque simples marca ou desmarca. A barra
  de baixo mostra a contagem e oferece Copiar e Compartilhar (cartão-imagem,
  como o de um versículo). A referência junta os vizinhos em faixa
  ("João 3:16-18, 20", `referenciaDeVersiculos` em `lib/dados/canon.dart`), o
  texto sai na ordem do capítulo e o link aponta para o primeiro marcado.
  "Voltar", o X da barra e a troca de capítulo saem do modo.
- **O cartão do Devocional tem um botão de Compartilhar próprio**
  (`TabernaculoCartaoDeLeitura`
  em `lib/widgets/cartao_de_leitura.dart`, 31/08/2026), ao lado do
  `TabernaculoBotaoDeVoz`: manda
  título, citação (`textoDeCitacao`, extraído de `lib/funcoes/citacao.dart`
  para reuso sem os spans de toque de `spansDeCitacao`) e o comentário do dia,
  terminando no link da leitura (`$enderecoDoSite/{manha,noite,promessas}`,
  com `?data=` só fora de hoje — o mesmo caminho que `main.dart` já declara
  para cada leitura, sem overlay de parâmetro como o de versículo/plano).
  Diferente da seleção de texto (`TabernaculoAreaDeSelecaoComCompartilhar`,
  acima), não
  exige selecionar nada antes.
- **Os dois players de voz separam pausar de parar** (`TabernaculoBotaoDeVoz` e
  `TabernaculoIndicadorDeVozNaBarra`, `lib/widgets/botao_de_voz.dart`,
  21/08/2026): tocando, a
  pílula pausa pelo corpo (ícone de pausa) e encerra pelo X ao lado; o anel
  da barra de cima (Bíblia e Sobre) faz o mesmo — pausa pelo anel
  e encerra por um segundo ícone ao lado, sem anel. Antes só havia o parar, e
  um toque no meio da leitura perdia a posição. Pausada (nos dois lugares),
  tocar de novo retoma de onde parou: o botão de pausa manual (`Voz.pausar`)
  usa o mesmo mecanismo já existente da pausa de fora (chamada, perda de foco
  de áudio) — o player completa o `play()` pausado em vez de parado, e `Voz`
  marca a sessão como "Pausado" sozinho, sem distinguir a origem. Corrigido
  junto: `alternar()` e `retomarDaPausa()` retomavam sem limpar
  `_posicaoDaPausa`, e um `parar()` logo depois (o deslize de capítulo, por
  exemplo) lia a posição da pausa antiga em vez da posição real da leitura em
  andamento.
- **Velocidade da leitura em voz** (`Voz.proximaVelocidade`, 22/09/2026):
  tocando
  ou pausada, a pílula mostra um "1x" entre o rótulo e o X; cada toque passa
  para 1,25x → 1,5x → 1,75x → 2x → 1x. A velocidade vale para o app
  inteiro (não volta a 1x a cada capítulo) e é salva entre aberturas
  (`Estado.velocidadeDaVoz`, restaurada em `Voz.restaurarVelocidade`).

- **Devocionais dentro do plano personalizado** (31/08/2026): `Conteudo` ganhou
  `aquecerIndiceDeDevocionais()`/`devocionaisDoCapitulo(livro, capítulo)`, um
  índice livro+capítulo → devocionais (Manhã, Noite, Promessas de Deus e
  *O Intérprete* da manhã e da noite)
  construído reaproveitando `faixasDaReferencia()` sobre a citação já existente
  de cada devocional. `DiaDePlanoDoUsuario` trocou `faixas: List<Faixa>` por
  `itens: List<ItemDoDia>` (`lib/dados/modelos/cronograma.dart`), um sealed
  class com `ItemDeCapitulo` e `ItemDeDevocional` (tipo + data-chave do
  calendário); `faixas` virou getter derivado, então nada que lia `.faixas`
  quebrou. `montarPlanoDeLeitura` ganhou `incluirDevocionais`/`devocionalAntes`
  (padrão preserva o comportamento de hoje), intercalando o devocional
  correspondente antes ou depois do(s) capítulo(s) do dia.
  `TabernaculoCartaoDeDia`
  (cartão compartilhado do cronograma e dos planos) passou a renderizar uma
  lista de `ItemDoDia`, despachando para `TabernaculoBotaoDeFaixa` (capítulo) ou
  o novo
  `TabernaculoBotaoDeDevocional`, que abre a tela do devocional
  (`/devocional/manha`, `/devocional/noite` ou `/devocional/promessas`) na
  data em que ele foi publicado originalmente. `TelaNovoPlano`
  ganhou a caixa "Incluir devocionais dos livros" (desmarcada por padrão) e,
  quando marcada, dois `ChoiceChip` de antes/depois
  (`lib/widgets/opcoes_de_plano.dart`), os dois já refletidos
  na prévia ao vivo e na criação do plano. Só planos criados pelo usuário
  (`PlanoDoUsuario`, persistido local e no Firestore com os dois campos novos)
  ganham a opção; o cronograma anual fixo não muda.

  Revisão do braço todo (31/08/2026) achou dois furos: `TelaDeUmPlano`
  (`lib/telas/meu_plano.dart`) — abrir um plano já criado, ou por link — nunca
  chamava `aquecerIndiceDeDevocionais()`; como `Conteudo` é singleton do
  processo, sem passar por Novo plano antes os devocionais ficavam vazios a
  sessão toda. Ganhou o mesmo aquecimento de Novo plano; hoje os dois moram
  nos controladores (`PlanoControlador` e `NovoPlanoControlador`, em
  `lib/controladores/`).
  E `_itensComDevocionais` (`lib/dados/planos.dart`) não deduplicava: um
  devocional cuja referência cite dois capítulos da mesma faixa multi-capítulo
  apareceria duas vezes no dia; agora dedupe por `{...}.toList()` antes de
  intercalar, aproveitando a igualdade por valor de `ItemDeDevocional`.
- **O app só regrava o cadastro do lembrete quando algo mudou**
  (`cadastroPrecisaSerGravado`
  em `lib/dados/lembretes.dart`): antes, toda abertura do app dava `.set` em
  `lembretes/{fid}`, apagando o `ultimoEnvio*` e fazendo a Function reenviar o
  aviso do dia no minuto seguinte (na web, tocar no aviso recarrega a página e
  repetia). Agora ele lê o documento e só grava se `fid`, os horários ou o
  fuso mudaram, o que mantém o reenvio ao mudar o horário e a atualização do
  fuso de quem viaja. Um horário entre 23h e 23h59 não chega mais à meia-noite:
  depois da virada o dia de referência é o de ontem (`referenciaDoSlot`).
  Desligar
  os lembretes em outro aparelho, pela conta, agora cancela também o lembrete
  local deste.
- **Dias lidos do cronograma têm ano** (`AAAA-MM-DD`, `lib/dados/estado.dart`):
  a chave `DD-MM` sem ano faria tudo o que foi lido em 2026 aparecer como lido
  em 2027, e em 2028 a variante de 366 dias deslocaria as faixas depois de
  28/02. A migração é idempotente e roda no carregamento e no importar: chaves
  `DD-MM` viram a data a partir do nascimento do app (28/07/2026): de 28/07 em
  diante é 2026, antes é 2027, então um APK velho que grave `05-01` depois da
  virada cai em 2027. O "Progresso do ano" e o contador do mês contam só o ano
  exibido (`diasLidosNoAno`, `progressoDoAno`); a tela de marcações usa o total
  de todos os anos (`diasLidosEmTodosOsAnos`) para decidir se há o que exportar.
  O APK velho trata a chave nova como marca opaca e conta em dobro até
  atualizar. As chaves de `assets/devocionais` e `assets/planos` continuam
  `DD-MM`: elas identificam o dia do calendário, não uma leitura feita.
- **Nota tem carimbo de edição** (`Marcacao.em`, opcional, ms desde a época,
  com o mesmo teto de um dia no futuro de `lib/dados/carimbo.dart`, que também
  serve aos livros): no importar, em conflito vence a nota mais recente; sem
  carimbo dos dois lados fica a daqui, e nota vazia que chega nunca apaga a
  local. Antes, a cópia que chegava vencia sempre e uma nota editada podia
  voltar à versão velha da conta.
- **Nada sobe para a conta antes de um puxar bem-sucedido**
  (`Sincronia` em `lib/dados/nuvem.dart`): se o puxar inicial falha (rede, ou
  navegador novo sem cache), o `mergeFields` do primeiro envio trocaria o campo
  inteiro da conta pelo quase nada local. Agora o primeiro envio tenta puxar e
  fundir de novo e não empurra se falhar. Ao ir para segundo plano
  (`paused`/`hidden`) o app despeja na hora o que esperava o debounce de 2 s. A
  retomada não força mais a atestação do App Check (`revalidarAppCheck(forcar:
  false)`): só o PERMISSION_DENIED força, e aí `revalidarAcessoAoFirestore`
  renova também o token da conta antes da única repetição. Apagar a
  conta para as sincronias e
  reautentica **antes** de apagar qualquer coisa quando o login tem mais de 5
  min; cancelado, nada é apagado.
- **Plano compartilhado não perde progresso** (`lib/dados/planos_nuvem.dart`,
  `lib/controladores/plano_controlador.dart`): marcar um dia grava só aquele dia
  (`arrayUnion`/`arrayRemove` em `participantes.<uid>.lidos`), então marcar num
  aparelho não apaga o que foi marcado noutro; entrar no plano é idempotente
  (`arrayUnion([])`) e uma falha passageira de rede não zera mais o progresso. A
  entrada automática só acontece ao abrir por link de convite; pela lista, um
  plano de que a pessoa saiu noutro aparelho ou que foi apagado sai do espelho
  local com aviso (`decidirAberturaDoPlano`). A regra de `planos` separa `get`
  (participante ou documento inexistente, para o app ver "plano apagado") de
  `list` (só participante), e o delete de um plano já inexistente passa. Só o
  reset de `planos_acoes.dart` substitui a lista inteira (`substituirDias`). A
  busca dos planos da conta oferece só uma repetição, depois de renovar os
  tokens; se a sessão saiu ou trocou no meio da leitura, ela para sem registrar
  erro — o PERMISSION_DENIED ali é esperado, não falha do app. A abertura de um
  plano pela lista faz o mesmo antes de concluir que a pessoa saiu: uma negação
  passageira não tira mais o plano do espelho local.
- **Apoio em crise no chat**: `pedeApoioEmCrise` (`lib/dados/crise.dart`, lista
  de expressões marcada `ponytail:`) liga o `TabernaculoApoioEmCrise` acima do
  campo, com o CVV (188, cvv.org.br) e o 192, até a conversa fechar; e
  `instrucaoDoSistema` (`lib/dados/personas.dart`) anexa a toda persona a
  orientação de indicar essa ajuda.
- **Consentimento da LGPD**: antes do primeiro login no aparelho,
  `entrarNaConta` mostra `TabernaculoConsentimentoDaNuvem`, cujo botão é o
  próprio gesto que abre a janela do provedor; quem já estava logado o recebe ao
  abrir o app (`_pedirConsentimento` em `main.dart`), e recusar sai da conta.
  Sem consentimento neste aparelho (`Estado.consentimentoDaNuvem`) nada sobe
  nem desce: nem o documento `usuarios/{uid}` (`Nuvem`) nem os planos da
  coleção `planos` (`PlanosNaNuvem`, em `lib/dados/planos_nuvem.dart`). Ao
  consentir, `Nuvem.aoConsentir()` liga as sincronias e faz os planos começarem
  a descer. O aceite também fica provado no documento da conta, no campo
  `consentimento` (`em` com a hora do servidor, `versao` dos textos aceitos e
  `finalidade`), gravado uma vez só ao ligar as sincronias, inclusive para
  quem já tinha consentido antes de o registro existir; as regras não deixam
  trocar nem apagar esse campo, que só some no Apagar conta. O sim local
  (`Estado.consentimentoDaNuvem`) fica só para o diálogo não voltar.
- **O chat manda só as últimas 20 falas** ao proxy (`lib/dados/ia.dart`), com a
  primeira sempre do usuário. A resposta vem em streaming
  (`streamGenerateContent?alt=sse`) e aparece conforme é gerada; se a conexão
  cair no meio, o parcial fica à vista com o erro e o tentar de novo.
  Resposta que bate o teto de 2.048 tokens sai com um aviso de corte no
  fim; bloqueio de segurança dá uma mensagem própria pedindo para
  reformular, sem "tente de novo". A política de privacidade diz que o app
  usa o plano pago da API Gemini, no qual o Google não usa o conteúdo para
  treinar nem melhorar os produtos e só o registra por tempo limitado para
  detectar abuso; se o faturamento for desligado, revisar esse trecho. A seção
  Contato da política nomeia o responsável pelos dados e mostra o
  `EMAIL_DE_CONTATO` (`lib/dados/contato.dart`) para pedidos de acesso,
  correção ou exclusão.

### Lembretes diários (Android e web)

Híbrido: **push da Cloud Function agendada** (`functions/src/index.ts`, a cada
minuto na infra do Google — o único caminho de lembrete na web, sem reserva
local possível ali) via FCM data-only + **lembrete local recorrente de
reserva**, só no Android, em T+5 min, todo dia (`flutter_local_notifications`,
`matchDateTimeComponents`). O cron do GitHub Actions da primeira versão
atrasava 10-30 min e pulava a janela de 5 min — o scheduler do Google não; e
mesmo assim sobrou tolerância: 60 min depois do horário cadastrado ainda
envia (60 tentativas na cadência de 1 min, não 12), com um envio único por
dia e por slot marcado no próprio documento (`ultimoEnvioManha`,
`ultimoEnvioPromessas`, `ultimoEnvioLeitura`, `ultimoEnvioNoite`,
`ultimoEnvioInterpreteManha` e `ultimoEnvioInterpreteNoite`, escritos só
pela Function). A Function não lê mais a coleção inteira a cada
minuto (eram 1.440 leituras por aparelho por dia, e o grátis acabava com ~35
aparelhos): cada documento tem `proximoEnvio`, o instante em que volta a ser
lido, e a execução do minuto consulta só `proximoEnvio <= agora`, junta as
mensagens vencidas em `sendEach` de até 500 e grava `ultimoEnvio*` e o novo
`proximoEnvio` num `batch()`. `proximoEnvio` é o próximo slot, com teto de 60
min (marcado com `ponytail:` no código: evita converter fuso para UTC; o preço é
uma leitura por documento por hora no pior caso). Quem não tem o campo (cadastro
novo) é marcado pelo gatilho `prepararLembrete` (`onDocumentWritten` em
`lembretes/{id}`, na região do banco, `southamerica-east1`), e a execução
seguinte o pega. O app grava mesclando, preservando o `proximoEnvio` e
apagando os `ultimoEnvio*` (troca de horário vale reenvio no mesmo dia); se
abrir e achar o cadastro certo mas sem `proximoEnvio`, recria o documento
para o gatilho remarcar — sem isso o aparelho ficava ligado na tela e mudo
para sempre, porque cadastro igual nunca era regravado. `invalid-argument`
do FCM não apaga mais o cadastro (só `UNREGISTERED` apaga): mensagem
malformada não pode calar o aparelho. Na web a mensagem leva urgência alta
e TTL de 1h, para o Chrome não segurar o push do PWA fechado. A varredura a
cada 15 min que cobria os cadastros antigos (`marcarSemProximoEnvio`) saiu em 08/11/2026,
quando todos já tinham o campo: custava ~96 leituras por documento por dia. Sem
ela, um documento cujo gatilho falhe fica fora da consulta até a próxima
gravação do app; se isso aparecer no log, a varredura volta numa execução
avulsa. Se um documento some no meio de um lote, a gravação cai para um
documento por vez em vez de repetir o aviso dos outros. A lógica de horário vive
em
`functions/src/regras.ts`, testada com `npm --prefix functions run build` e
depois `npm --prefix functions test` (o teste importa o JavaScript compilado em
`functions/lib/`). O log traz
"N lembrete(s) vencido(s)": perto de zero nos minutos sem horário é o sinal de
que está funcionando.

- **Formato das notificações do push**: seis slots, cada um com o próprio
  horário e o próprio envio do dia (`SLOTS` em `functions/src/slots.ts`):
  Devocional da Manhã ("Venha ler a reflexão para sua manhã em Josué 5:12"),
  Promessas de Deus ("Venha ler a Promessa de Deus para o seu dia em Gênesis
  3:15"), Leitura do Dia (a faixa do cronograma, como "Marcos 1 a 3", da
  variante bissexta em ano bissexto), Devocional da Noite ("Venha ler a
  reflexão para sua noite em Cantares 1:4") e O Intérprete da Manhã e da Noite
  ("Venha ler os comentários de Spurgeon para sua manhã em Gênesis 1:1-5; João
  1:1-14") —
  referência do dia, calculada dos
  assets. Documento antigo sem `minutosPromessas` ou `minutosLeitura` herda o
  horário da manhã; sem os dois campos de *O Intérprete*, o slot dele não sai,
  porque a versão antiga do app não sabe abri-lo. Cada slot só
  sai com o seu interruptor ligado em
  `config/recursos` (`manhaAtivo`, `promessasAtivo`, `cronogramaAtivo`,
  `noiteAtivo`; os de *O Intérprete* pedem `interpreteAtivo` e o do período,
  lidos por `lerInterruptores` uma vez por execução; sem o
  documento, vale ligado), e no Android o app confere de novo antes de exibir.
  No Android quem
  exibe é o handler Dart (data-only acorda o app morto); na web, o service
  worker. O
  lembrete local de reserva usa um corpo genérico fixo, sem a referência do
  dia (ver bullet abaixo).
- **Reserva permanente, sem exato**: o lembrete local dispara todo dia às
  horário+5min (`atrasoDoFallbackMinutos`), sempre inexato — sem pedir a
  permissão "Alarmes e lembretes" do Android, que é assustadora e
  desnecessária para o que é, no fim, só uma notificação. Recorrente de
  propósito (o Android reagenda a ocorrência de amanhã ao disparar a de
  hoje, sem o app rodar). Quando o push chega a tempo, `_mostrarPush` não
  cancela a reserva do slot (cancelar mataria a recorrência dos próximos
  dias) — em vez disso, `_pularReservaDeHoje` reagenda só a ocorrência de
  hoje daquele slot para amanhã, chamando `zonedSchedule` de novo com o
  mesmo `id` (que substitui qualquer agendamento pendente): a recorrência
  segue intacta, e o slot não avisa duas vezes no mesmo dia. Se esse
  reagendamento falhar (fuso indisponível, plugin não registrado no
  isolate de fundo), a reserva original permanece e dispara normalmente —
  no pior caso, volta a ser a duplicata de antes, nunca "sem lembrete".
  `flutter_local_notifications_web` não implementa `zonedSchedule`, então a
  web fica só com o push mesmo. Falhas são isoladas por slot/conteúdo —
  nenhuma derruba o conjunto.
- **Contrato do Firestore** (`lembretes/{fid}`, id = FID; documentos antigos
  `lembretes/{token}`, id = token FCM): `{fid, minutosManha, minutosPromessas,
  minutosLeitura, minutosNoite, minutosInterpreteManha,
  minutosInterpreteNoite, fuso}` (os dois últimos horários são opcionais nas
  regras) escritos pelo app, com o identificador
  igual ao id, mais `ultimoEnvio*` e `proximoEnvio` escritos só pela Function
  (Admin SDK ignora as regras; o cliente pode mantê-los intactos ao mesclar
  ou apagá-los, nunca criar nem trocar o valor). A
  proteção é o `hasOnly`/formato estrito de `valido()` e a
  proibição de `list`; App Check é opcional nesta coleção (aparelhos sem Play
  Integrity precisam registrar o lembrete).
- **Identificador é o FID**: o app usa `FirebaseInstallations.getId()` e
  `onIdChange` e mantém `fid` no documento. Nada de `getToken` no app: a
  limpeza do documento antigo por token chamava a API depreciada logo
  depois do `register()`, e o guia de migração do Firebase manda não
  misturar as duas — a chamada desfazia o registro por FID e o push parava
  de chegar com o interruptor ligado. Documento legado por token que ainda
  exista recebe pelo token até expirar. A Function
  aceita `fid` (novo) e `token` (legado), preferindo `fid`. No Android, o
  `AndroidManifest.xml` precisa do `<meta-data>`
  `firebase_messaging_installation_id_enabled=true`: sem ele o `register()`
  do firebase_messaging 17 lança "API disabled" e o aparelho nunca é cadastrado.
- **Conteúdo da Function**: `functions/src/assets/conteudo-lembretes.json`
  (cerca de 77 KB, 366 dias) gerado dos JSONs do app só com as referências de
  Manhã e Noite e de *O Intérprete* (`im` e `in`), título e
  referência da promessa e a faixa do cronograma (`l`, e `lb` para o ano
  bissexto).
  Regenerar se o conteúdo anual mudar.
- **Ícone único no Android, tema só na cor de destaque**: um só drawable
   (`ic_lembrete`) para a notificação inteira — presente no
   `res/raw/keep.xml` via `tools:keep`, porque o shrinkResources do R8 (que
   roda no release) apagaria o drawable por não ver referência em nenhuma
   XML — só o Dart aponta para ele — e aí `AndroidInitializationSettings`
   falharia com `PlatformException(invalid_icon)` no release; desde o
   Android 5 (API 21) o
  ícone pequeno da barra de status é máscara alfa, a cor do PNG é sempre
  descartada e repintada pelo sistema, então variar o arquivo por tema não
  mudava nada visível e só era mais uma fonte de
  `PlatformException(invalid_icon)`. O que ainda varia por tema é a cor do
  círculo de destaque atrás do ícone na gaveta expandida
  (`AndroidNotificationDetails.color`, calculada em `_corDoTema()`
  em `lib/dados/lembretes.dart`) — dourado no tema escuro, bronze no claro,
  mesmo par de `TabernaculoCores.dourado`/`TabernaculoCores.bronze` de
  `lib/estilo/cores.dart`
  (duplicado como constante, não importado — `lib/dados` não depende do
  pacote de estilo). Na web, que renderiza o ícone em cor cheia de verdade
  (sem máscara), a página continua espelhando o tema efetivo no Cache
  Storage (`lib/dados/espelho_do_tema.dart`) e o service worker escolhe entre
  `notificacao-tema-claro/escuro.png`.
- **O SDK precisa ouvir onde está o service worker**: `register` recebe
  `serviceWorkerScriptPath: 'firebase-messaging-sw.js'` — relativo, para
  resolver contra o `<base href="/tabernaculo-flutter/">`. Sem esse
  argumento o SDK registra por conta própria `/firebase-messaging-sw.js` na
  **raiz** do
  domínio, onde o Hosting devolve a página 404 em HTML: o registro falha por
  tipo MIME, o `register` lança e nenhum FID web chega ao Firestore — a
  Function fica sem destinatário e a web inteira some do lembrete.
  `web/index.html` registra o mesmo arquivo no carregamento da página (para o
  `notificationclick` responder com o app fechado); mesmo caminho e mesmo
  escopo, então o navegador reaproveita aquele registro em vez de criar um
  segundo.
- **Na web, `register` exige um ouvinte de `onRegistered` antes** (27/11/2026):
  sem ele, o firebase_messaging 17 lança `invalid-on-registered-handler` e o
  navegador não é cadastrado. `registrarNoFcm` (em
  `lib/dados/lembretes.dart`) liga esse ouvinte uma vez e só então chama
  `register`. O erro aparecia na coleção `erros` com contexto
  `Lembretes.registrar` da versão 1.22 à 1.31: nesse intervalo, nenhum
  navegador conseguiu ligar os lembretes. A chave `FIREBASE_API_KEY_WEB`
  também precisa permitir a Firebase Cloud Messaging API
  (`fcmregistrations.googleapis.com`), que o cadastro da web chama.
- **O service worker exibe o push mesmo com o app aberto na tela**: ele tem
  um listener próprio de `push`, e não `onBackgroundMessage` — o SDK só chama
  esse handler quando nenhuma aba do app está visível; com o app aberto ele
  repassa a mensagem à página (`onMessage`), que na web não exibe nada, e o
  lembrete sumia. A versão do SDK importada no SW precisa acompanhar a que o
  `firebase_core_web` carrega na página (`supportedFirebaseJsSdkVersion`):
  um SW anterior ao registro por FID (12.14) renova a inscrição no
  `pushsubscriptionchange` pelo modelo de token e desfaz o registro.
- **Na web do iPhone, só instalado na tela de início**: o Safari entrega Web
  Push apenas a site adicionado à tela de início (iOS 16.4+), e a permissão
  tem de ser pedida por gesto do usuário já dentro do app instalado — em aba
  comum não há caminho, e isso não se resolve em código (daí as meta tags
  `apple-mobile-web-app-*` de `web/index.html`). Android/Chrome recebe em aba
  comum, sem instalar. Por isso, no iPhone fora do app instalado
  (`lembretesPedemInstalar` em `lib/dados/instalacao.dart`), a folha de
  ajustes troca o interruptor dos lembretes por um item que leva aos passos
  de instalar (antes ligar ali dava "Permissão negada", que mandava a pessoa
  procurar nas Configurações algo que não existe); o último passo do iPhone
  lembra de ligar os lembretes de dentro do app instalado.
- **Deploy**: `deploy-web.yml` publica hosting + regras + functions juntos;
  o primeiro deploy cria sozinho o job do Cloud Scheduler. Requer plano Blaze
  (billing ativa; consumo fica dentro do free tier).
- **iOS de fora por ora**: exigiria a chave APNs no Console.

### Web

- **Sessão web presa no Firebase JS SDK 13.1.0** (24/12/2026):
  `dependency_overrides` em `pubspec.yaml` fixa `firebase_core_web` em 4.1.0
  (SDK 13.1.0, `@firebase/auth` 1.13.8), e o service worker importa a mesma
  versão. Do 13.3.0 ao 13.5.1 o Auth desiste do IndexedDB depois de 2,5 s e
  emite "sem sessão" mesmo com o login salvo
  (`firebase/firebase-js-sdk#10837`), então no Chrome Android o IndexedDB
  lento derrubava a conta ao atualizar a página e o app apagava o
  `ultima_sessao_uid`; no navegador do Windows, o IndexedDB respondia rápido e
  não aparecia. Tirar o override e subir o service worker junto quando o
  SDK corrigir o prazo.
- **Cada aba com a própria URL** (09/08/2026) via `go_router` com
  `StatefulShellRoute.indexedStack`. O Firebase Hosting devolve o index.html
  para qualquer caminho sob `/tabernaculo-flutter/` (rewrite em
  `firebase.json`), então abrir `/tabernaculo-flutter/biblia` direto ou dar
  F5 funciona sem truque de 404. O endereço principal, `/tabernaculo/`, é do
  SvelteKit desde a transição de 30/12/2026.
- **Chat com URL própria** (16/08/2026): as conversas (`/charles-spurgeon`,
  `/felipe-ambrozini`, que hoje abrem o histórico, com cada conversa em
  `/<slug>/conversa/<id>`) são empurradas por `push` por cima das abas, e a
  barra
  de endereço acompanha porque `main.dart` liga
  `GoRouter.optionURLReflectsImperativeAPIs` (opção estática do go_router, que
  por padrão não reflete na URL as navegações imperativas — o motivo de a
  tela Sobre ter virado aba em 09/08/2026).
- **Sobre volta para a folha de ajustes** (17/08/2026): com a opção acima
  ligada, o `push` para `/sobre` também atualiza a URL; Sobre deixou de ser
  aba (a navegação inferior ficou com seis destinos) e voltou para o fim da
  folha de ajustes, como os créditos de um aplicativo costumam ficar.
- **Aba Conversas** (19/08/2026): as conversas ganharam a própria aba
  (`/conversas`), com uma carta por persona abrindo o histórico por `push`
  (`/charles-spurgeon`, `/felipe-ambrozini`). É a única entrada do chat em
  todas as plataformas e larguras (os balões flutuantes das telas largas
  foram removidos: duas entradas para o mesmo chat).
- **`usePathUrlStrategy()`** vem de
  `package:flutter_web_plugins/url_strategy.dart`,
  não do barril `flutter_web_plugins.dart` (o barril puxa `dart:ui_web` sem
  condicional e quebra a compilação para a VM, que é o que o `flutter test`
  usa).
- **Prévia de link (Open Graph)**: `og:image` absoluta (o WhatsApp não resolve
  caminho relativo). A imagem é gerada por script, nunca editada à mão.
  **Teto conhecido**: é uma prévia só para o site inteiro; link direto para um
  versículo mostra a mesma imagem genérica (prévia por rota exigiria render no
  servidor).
- **Link direto**, formato `?ler=joao.3.16` (capítulo sem versículo:
  `?ler=joao.3`).
  Parâmetro de consulta, não caminho: a escolha vem da época do GitHub Pages,
  que devolvia 404 para caminho desconhecido. No Firebase Hosting o rewrite do
  SPA já resolveria um caminho, mas o formato ficou. `alvoDoLink` e
  `linkDoVersiculo` em `lib/dados/canon.dart`
  fazem a ida e volta.
- **Planos só para quem tem conta**: a aba "Meus planos" continua visível, mas
  sem login mostra o `TabernaculoCartaoDeEntrar` (aviso + "Entrar", que abre a
  folha de entrar, com Google e, se ligada no painel, Apple)
  no lugar da lista, e o plano fixo "A Vida de Jesus em 30 dias" também some da
  Hoje (`Recursos.planos`). Um link de plano compartilhado aberto sem
  conta continua pedindo login (o mesmo `TabernaculoCartaoDeEntrar`, em
  `lib/telas/meu_plano.dart`).
- **Link do plano compartilhado leva o título como slug** (20/08/2026),
  `?plano=<slug-do-titulo>-<id>` (`linkDoPlano` em
  `lib/dados/planos_nuvem.dart`).
  O slug é só estética: quem abre busca pelo plano sempre pelo `id`, o último
  trecho depois do último hífen (`idDoParametroDePlano`), que nunca tem hífen
  dentro e por isso continua único mesmo com dois planos de mesmo título.
- **Identidade neutra**: `<title>`, `apple-mobile-web-app-title` e
  `name`/`short_name` são "Tabernáculo" (a foto e o nome do usuário saíram da
  web pública). `orientation` do manifesto é `any` (a trava em retrato
  contradizia o trilho lateral e a coluna dupla).
  **Cuidado ao regenerar ícones**: `dart run flutter_launcher_icons` reescreve
  `manifest.json` por completo; conferir se `name` e `orientation` sobreviveram.
- **Aviso de perda de notas na web**: faixa fixa no topo de `TelaNotas`, só
  quando `kIsWeb`, chamando a mesma `_exportar` do menu (sem `Dismissible` de
  propósito: o risco do `localStorage` ser limpo não desaparece porque a
  pessoa fechou o aviso). Ao gravar a primeira nota ou favorito desde a
  abertura, o app também pede ao navegador que não apague os dados sozinho
  (`navigator.storage.persist()`, `lib/dados/protecao_das_notas.dart`,
  27/12/2026). Como anotar pede conta, isso protege o que foi gravado sem rede
  e ainda não subiu, e a própria sessão. O Chrome e o Safari decidem sem
  perguntar; o Firefox pergunta à pessoa. É um pedido, e o navegador pode
  recusar: o aviso continua.
- **Tela Sobre completa**: `lib/telas/sobre.dart`, com dois links (YouTube e
  Instagram) abertos com `launchUrl` do `url_launcher`.
- **As telas `biblia.dart`, `devocional.dart` e `busca.dart` se importam em
  ciclo**, hoje de forma indireta (via
  `lib/controladores/biblia_controlador.dart`,
  `lib/controladores/devocional_controlador.dart` e
  `lib/widgets/item_de_achado*.dart`) — import circular entre arquivos é
  permitido em Dart, não é um erro: a busca
  abre o leitor num versículo ou num devocional, e os leitores abrem a busca
  (`Ctrl+F` ou `Cmd+F` na Bíblia; lupa na barra do devocional, que abre
  direto na aba "Devocionais" via `TelaBusca(abaInicial:)`).
- **Conta Google ou Apple e cópia na nuvem (Web, Android e iOS)** (19/08/2026):
  `Sincronia` em `lib/dados/nuvem.dart` é um ouvinte de fora sobre o
  `ChangeNotifier` do `Estado`, reaproveitando `exportar()`/`importar()` para
  favoritos/notas e `serializarConversas`, `serializarPlanos`,
  `serializarLembretes` e `serializarLeituraDeLivros` para os demais
  domínios. O filtro contra ruído e contra loop é comparar a string
  serializada com a última enviada — só na entrada na conta (`comecar()`) a
  base de comparação é a cópia que veio da conta, e não a local: sem isso, o
  que só existia no aparelho nunca subia sozinho (ver "Plano que só existia
  no celular não aparecia na web" abaixo). Documento único por usuário no
  Firestore
  (`usuarios/{uid}`) com campos `copia`, `conversas`, `lembretes`, `planos` e
  `livros`;
  **remoção não sincroniza** (funde e nunca apaga) nos domínios de cópia e
  planos. Login por `signInWithPopup` na web, para Google e Apple; no
  Android/iOS o Google usa `google_sign_in` nativo e a Apple o
  `signInWithProvider` do Firebase (folha do sistema no iOS, aba do navegador
  no Android).
- **Login web em navegador mobile usa `signInWithPopup`** (07/12/2026): um
  retorno full-page para URL do app pode ser entregue ao PWA ou app instalado,
  deixando a aba web original sem concluir o login. O popup mantém o retorno
  da autenticação com a janela original e evita esse roteamento. `entrar()` e
  `_reautenticar()` em `lib/dados/nuvem.dart` usam popup também no iOS/Android
  móvel, não só no desktop.
- **Login com Google ou Apple numa folha só** (09/12/2026): o botão Entrar
  passou a abrir `TabernaculoFolhaDeEntrar`
  (`lib/widgets/folha_de_entrar.dart`) com as duas opções, em vez de ir direto
  ao Google. `Nuvem.entrar` recebe `ProvedorDeEntrada`: na web os dois usam
  `signInWithPopup`, e fora dela a Apple usa o `signInWithProvider` do
  Firebase. A reautenticação do Apagar conta escolhe o provedor pelo
  `sign_in_provider` do token, a mesma fonte das regras; com o Google fixo, a
  conta Apple não apagava. A opção Apple fica atrás do interruptor
  `loginAppleAtivo` (desligado por padrão, ao contrário dos outros): o
  provedor só funciona depois da assinatura paga do Apple Developer e da
  configuração no Firebase, e o painel `/admin` liga quando estiver pronto. O
  login continua começando dentro do toque (o provedor na folha ou o
  "Concordar e entrar" do consentimento), nunca depois de um `await`, para o
  navegador não bloquear a janela.
- **`lib/firebase_options.dart` lê as chaves por `String.fromEnvironment`**
  (19/08/2026):
  não é mais gerado pelo `flutterfire configure`. As chaves ficam no `.env.json`
  (gitignored) e entram no build como `--dart-define`: localmente por
  `--dart-define-from-file=.env.json`, no CI por um `--dart-define` por secret
  do GitHub. O `.env.json` não é asset nem vai dentro do app; não há
  `flutter_dotenv`.
  As chaves são públicas por desenho: quem protege os dados são as regras do
  Firestore (`firestore.rules`, publicado pelo CI a cada push) e a lista de
  domínios autorizados.
- **Nome do pacote**: `com.felipeambrozini.tabernaculo` (25/11/2026, com o
  nome novo; o iOS passou a usar o mesmo Bundle ID em 27/11/2026), refletido
  no `applicationId` e no `namespace` do `android/app/build.gradle.kts`, no
  pacote do `MainActivity.kt` e no `PRODUCT_BUNDLE_IDENTIFIER` do projeto
  Xcode. Um pacote novo é outro app para o sistema (não atualiza por cima do
  antigo) e para o Firebase (outro app no projeto, outro
  `google-services.json`/`GoogleService-Info.plist`, outro
  `FIREBASE_APP_ID_ANDROID`/`FIREBASE_APP_ID_IOS`). As SHA-1 de debug e de
  release precisam estar no
  app novo do Firebase (login com Google). No iOS, a distribuição
  precisa de App ID e perfil de provisionamento com ele no Apple Developer.
- **Android em Kotlin embutido do AGP 9** (05/11/2026):
  `android.builtInKotlin=true`
  em `android/gradle.properties` e nada de `kotlin-android` no
  `android/app/build.gradle.kts`; `android.newDsl` segue `false` porque o
  Flutter Gradle Plugin ainda usa a DSL antiga. Por isso o `google_api_headers`
  saiu: toda versão publicada aplica o Kotlin Gradle Plugin sem condição e
  quebra o build com a flag ligada. Não adicionar plugin que aplique KGP
  sem condição. Os
  plugins Firebase continuam listados no aviso de KGP do build — o Flutter os
  detecta por regex no texto do `build.gradle` —, mas com a flag ligada não
  aplicam o KGP.
- **`compileSdk` 37** (17/11/2026): o `flutter_local_notifications` 23 (e o
  `androidx.core` 1.19 que vem com ele) é compilado contra o Android SDK 37,
  e o `checkReleaseAarMetadata` recusava o APK com o app no 36, o padrão do
  Flutter estável. `android/app/build.gradle.kts` usa
  `maxOf(flutter.compileSdkVersion, 37)`; `targetSdk` e `minSdk` seguem os do
  Flutter. Localmente o build também pede o NDK 28.2 instalado no SDK.
- **FAQ e Política de privacidade** (20/08/2026): `lib/telas/faq.dart` e
  `lib/telas/privacidade.dart`, com rotas próprias (`/faq`, `/privacidade`) e
  entradas na folha de ajustes, ao lado de Sobre. A política é a versão
  completa e é a fonte da verdade sobre o que sobe para a nuvem; o resumo em
  Sobre (seção Conta e privacidade) só linka para ela; o Apagar conta mora
  no perfil. Escrita para corrigir
  uma lacuna real: o resumo antigo dizia que só favoritos, anotações e dias
  lidos subiam, mas a `Nuvem` (`_empurrarCampo(uid, 'conversas', …)` em
  `lib/dados/nuvem.dart`) também sincroniza o histórico do chat com IA para
  quem tem conta.
- **Termos de serviço** (21/08/2026): `lib/telas/termos.dart`, rota própria
  (`/termos`) e entrada dentro da tela Sobre, com o mesmo
  tratamento visual da política de privacidade. Criada para preencher o campo
  de link de termos exigido pela tela de consentimento OAuth do Google Cloud
  Console (`APIs & Services → OAuth consent screen → Edit app registration`).
- **`web/robots.txt`, `web/llms.txt` e `web/sitemap.xml`** (20-21/08/2026):
  liberação de rastreamento padrão, um resumo do produto no formato `llms.txt`
  (llmstxt.org) e um sitemap estático com as rotas conhecidas (`/`, `/sobre`,
  `/faq`, `/privacidade`, `/termos`), referenciado por uma linha `Sitemap:` no
  `robots.txt`. O domínio `felipeambrozini.com.br` é hoje dedicado só a este
  app, então o passo de deploy que já copiava `404.html` para a raiz do
  `public` (ver acima) também copia estes três: rastreador e ferramenta de IA
  olham a raiz do domínio, não o subcaminho `/tabernaculo/` onde o app mora.
- **Rodapé estático em `<noscript>` no `web/index.html`** (21/08/2026): o app
  inteiro é pintado em canvas (CanvasKit), então nenhum rastreador lê texto de
  dentro das telas Flutter, nem os links de "Onde me encontrar" da tela Sobre.
  Um rodapé só em HTML, dentro de `<noscript>`, repete esses links (YouTube,
  Instagram, FAQ, privacidade, termos) para rastreador e leitor de tela sem
  JavaScript — sem aparecer para quem usa o app normalmente.
- **Páginas de texto com HTML próprio** (10/12/2026): até aqui `/sobre`,
  `/faq`, `/privacidade` e `/termos` entregavam o mesmo `index.html`, com o
  título e o canonical da inicial, e o buscador as tratava como cópia dela.
  No deploy, `tool/paginas_estaticas.mjs` grava `sobre.html`, `faq.html`,
  `privacidade.html` e `termos.html` ao lado do `index.html` do build: o
  mesmo arquivo com título, descrição, canonical e Open Graph de cada página
  e o bloco `main` do `<noscript>` trocado pelo texto dela. O FAQ sai do
  próprio `lib/telas/faq.dart` (a lista `_perguntas`, sem as perguntas do
  chat), com os dados estruturados `FAQPage`; se o formato da lista mudar a
  ponto de o leitor do script não entender, o deploy para. O `firebase.json`
  reescreve `/tabernaculo-flutter/<rota>` para o arquivo (antes do rewrite do
  app) e manda `no-cache`; o canonical continua apontando para
  `/tabernaculo/<rota>`, onde o SvelteKit serve a mesma página
  pré-renderizada.
  `tool/paginas_estaticas.test.mjs` confere o leitor, o sitemap e os
  rewrites, e roda no `deploy-web.yml` antes do build. A inicial ganhou
  título com os termos de busca (King James 1611, Spurgeon), o `main` do
  `<noscript>` com a descrição do app e o `sameAs` (YouTube e Instagram) no
  autor do JSON-LD.
- **Página de links** (`hospedagem/links/`, 10/12/2026): a página de links
  do Felipe em `felipeambrozini.com.br/links`, copiada para `public/links/`
  no deploy, com a foto em arquivo próprio (`felipe.webp` na página,
  `felipe.jpg` na prévia de link) e caminhos absolutos, porque `/links` sem a
  barra final resolveria um caminho relativo a partir da raiz.
- **Convite do lembrete na Hoje** (`TabernaculoCartaoDeLembrete`,
  10/12/2026): depois do primeiro dia marcado como lido (`Estado.temDiaLido`,
  cronograma ou plano), um cartão convida a ligar o lembrete diário, com
  "Ligar lembretes" (o mesmo `alternarLembretes` dos ajustes, com o mesmo
  aviso de permissão negada) e "Agora não"
  (`Estado.conviteDeLembreteDispensado`, por aparelho). Fica na vaga do
  "Como usar" e do convite de instalar, depois
  deste, e de fora onde o lembrete não existe ou pede o app instalado (iPhone
  na aba do navegador).
- **Sem Google Analytics, Sentry ou outra ferramenta de terceiros, de
  propósito** — o `llms.txt` declara publicamente "sem ferramenta de análise
  de uso de terceiros". O que existe é monitoramento próprio, sem PII: na web
  de release, `Registro.erro` chama `Monitoramento.registrar`
  (`lib/dados/monitoramento.dart`), que faz um POST para a Function
  `registrarErro` (máximo de 5 por sessão, um por mensagem distinta, sem query
  string, sem texto digitado, sem e-mail e sem uid); o beacon do `index.html`
  cobre falhas antes do primeiro frame. Cada relatório sai sozinho 90 dias
  depois da última ocorrência (campo `expiraEm` e TTL do Firestore, ver
  SECURITY.md 2.4). "Relatar um problema" (Sobre) abre o
  WhatsApp com a mensagem já preenchida, com a versão no app nativo e sem
  versão no PWA.
- **Instalar como app (PWA)** (14/11/2026): o site já era instalável
  (manifesto com `display: standalone`, ícones maskable, meta tags da Apple);
  faltava avisar. O `web/index.html` guarda o `beforeinstallprompt` do
  Chrome/Edge em `window.convitePraInstalar` (chega antes do Flutter) e
  marca `window.appInstalado` no `appinstalled`; `lib/dados/instalacao.dart`
  (fachada condicional, `_web`/`_io`) lê isso e sabe se o app já está aberto
  como app (`display-mode: standalone` ou `navigator.standalone` do iPhone).
  Dois pontos de entrada, os dois só na web e fora do app instalado: o
  cartão `TabernaculoCartaoDeInstalar` na Hoje, na vaga do "Como usar" depois
  que ele é dispensado (para não empilhar dois cartões de boas-vindas), que
  some com "Agora não" (`Estado.conviteDeInstalarDispensado`, por
  navegador); e o item fixo `TabernaculoItemDeInstalar` em Sobre, para quem
  dispensou e mudou de ideia. Com convite, o toque abre a janela do
  navegador; sem convite (Safari, Firefox) ou se ela falhar, mostra o
  caminho pelo menu para o sistema da pessoa. O `preventDefault` no convite
  troca a faixa automática do Chrome no celular pelo cartão da Hoje.
- **Offline de verdade na web** (19/11/2026): o mesmo service worker que
  entrega o push (`web/firebase-messaging-sw.js`) é o único do site e também
  mantém o app inteiro disponível sem rede. O build usa
  `--web-content-hash --no-web-resources-cdn`
  (`.github/workflows/deploy-web.yml`): todo asset ganha o hash do conteúdo no
  nome (e o CanvasKit sai do próprio Hosting, não do gstatic), o build emite
  `precache_manifest.json`, e o `install` do worker pré-cacheia o shell (HTML,
  bootstrap, `main.dart.<hash>.js`, fontes, CanvasKit da variante do motor,
  ícones, capas) com `cache: 'reload'`, para não guardar a cópia velha de um
  nome sem hash; arquivo com hash que já está no cache não baixa de novo a
  cada deploy, porque o nome já diz que é o mesmo arquivo. O conteúdo entra
  no mesmo cache de dois jeitos: conforme é lido e por `TextosOffline` (ver
  o item abaixo); navegação é rede-primeiro com teto de 2 s e cai no
  `index.html` em cache. O `flutter_bootstrap.js`, que
  não tem hash e aponta o `main.dart.<hash>.js`, também é rede-primeiro (sem o
  cache HTTP): servido do cache, a primeira abertura depois de um deploy
  rodava o build antigo. `activate` apaga do cache o que
  não está no manifesto do build atual. O `flutter_service_worker.js` não é
  registrado (o `web/flutter_bootstrap.js` chama `load()` sem
  `serviceWorkerSettings`) e é removido do `public` no deploy; o `index.html`
  desregistra um que tenha ficado de visitas antigas. Ver `firebase.json`
  para os cabeçalhos: shell sem cache, arquivo com hash imutável por um ano e
  `canvaskit/**` por uma hora.
- **Textos guardados sem precisar abrir antes, na web** (27/12/2026):
  `TextosOffline` (`lib/dados/textos_offline.dart`) lê o
  `precache_manifest.json` e põe no cache `devocional-offline` o que falta.
  Cinco segundos depois da abertura, com o service worker já instalado, baixa
  sozinho a Bíblia, as falas divinas, as introduções, os devocionais e o
  cronograma (cerca de 3 MB de rede). Comentários e livros da Biblioteca
  (cerca de 15 MB de rede, 40 MB guardados) só pelo botão Baixar de "Textos
  offline" nos Ajustes (`TabernaculoTextosOffline`,
  `lib/widgets/textos_offline.dart`). A escolha fica no navegador
  (`Estado.todosOsTextosOffline`) e vale para as versões seguintes: o
  `activate` do worker apaga o arquivo que mudou, e a abertura seguinte baixa o
  novo. Fora da web nada roda, porque os textos já vêm nos assets do app.
- **Portão de 18 anos no chat** (19/11/2026): `TabernaculoPortaoDeIdade`
  (`lib/widgets/portao_de_idade.dart`) é a primeira coisa de `TelaChat`; sem
  `Estado.maiorDeIdade == true` não há histórico nem campo de mensagem. A
  resposta fica por navegador/aparelho (`maior_de_idade` no
  `SharedPreferences`, fora da cópia da nuvem), e "Não tenho" volta para a
  Hoje. É autodeclaração documentada no aviso, não prova de idade.
- **Denúncia de resposta da IA** (19/11/2026): o botão "Denunciar resposta"
  aparece só nas falas da persona (`TabernaculoBalcaoDeMensagem.aoDenunciar`),
  abre o diálogo com os motivos de `lib/dados/denuncias.dart` e grava em
  `denuncias/{id}` (create-only nas regras, uid igual ao da conta).
  Vão a pergunta que antecedeu (se ainda estiver no histórico), a resposta, o
  motivo, o detalhe opcional, a persona, os ids de conversa e mensagem, a
  versão e a plataforma; nunca o e-mail ou o nome.
- **Smoke test do site publicado** (19/11/2026): `tool/smoke_web.mjs` roda no
  fim do `deploy-web.yml` com o SHA do commit e confere o build novo no ar
  (o SHA vai no corpo do service worker), HTML/manifest/precache, o rewrite
  da API de erro, os cabeçalhos de cache e segurança e a rota interna. Falha
  no push, não numa visita dias depois.

### Ícone, splash e fontes

- **O ícone é o desenho do Tabernáculo** (25/11/2026, com o nome novo): a
  tenda de Êxodo 26, com o telhado de coberturas, as colunas sustentando a
  cortina da porta e a candeia acesa lá dentro, que também lembra o pórtico do
  Metropolitan Tabernacle de Spurgeon. É geometria pura, numa cor só, desenhada
  por `tools/icones.py` (`_formas`), nunca editada à mão. Antes foi a
  marca-texto "Devocional" (20/08/2026) e, antes dela, a foto do Felipe.
  `tools/icones.py --marcas` gera o resto: `web/og.png` (o desenho sobre o
  nome), os ícones de notificação da web e o `ic_lembrete.png` do Android.
  As fontes ficam em `assets/icone/`, montadas por
  `tools/icones.py --fontes`; os arquivos por plataforma saem de
  `dart run flutter_launcher_icons` e depois de `tools/icones.py --corrigir`
  (obrigatório: o gerador copia o ícone normal nos `Icon-maskable-*` sem
  saber que o Chrome recorta o maskable em círculo, não conhece o favicon
  claro, e não gera a camada noturna do ícone adaptativo — ver abaixo). Seis
  fontes: `icone.png` (fundo `#2E1B10`) para o Android anterior ao ícone
  adaptativo; `icone_adaptativo.png` (bronze, sem fundo) e
  `icone_adaptativo_escuro.png` (dourado, sem fundo) para as duas camadas de
  frente do ícone adaptativo do Android, uma por tema; `icone_mascaravel.png`
  (fundo chapado) para os `Icon-maskable-*` da web; `icone_claro.png`, que hoje
  alimenta o `favicon-claro.png` da web (por `--corrigir`) e fica pronta para
  quando o iOS 18 tiver variante clara configurada (ainda manual, o
  `flutter_launcher_icons` 0.14.4 não gera isso); `icone_tingido.png`
  (silhueta transparente) para o ícone tingido do iOS 18.
- **A splash também é o desenho do Tabernáculo** (sem texto, dourado no
  tema escuro e em bronze no claro — dourado sobre pergaminho é ilegível,
  mesmo motivo do favicon claro acima), não mais a foto do Felipe (rebrand de
  21/08/2026). As artes ficam em `assets/icone/` (`splash.png`/
  `splash_escuro.png` e as variantes `_android12`, recuadas para caber no
  círculo que o Android 12+ recorta), montadas por `tools/icones.py --splash`.
- **Na web e no PWA o Tabernáculo se ergue enquanto o app carrega**
  (27/12/2026): um SVG com CSS no `web/index.html`, uma peça por `path`, com as
  coordenadas de `_formas` (`tools/icones.py`) copiadas à mão: mudou o desenho
  lá, mude aqui. O app nunca espera a animação, e o `flutter-first-frame` a
  corta com um esmaecer de 200 ms. O nome é Cinzel convertida em traço, porque
  o `--web-content-hash` muda o nome do arquivo da fonte. No PWA instalado no
  Android, o sistema ainda mostra antes a tela dele, parada, com o ícone e o
  `background_color` do `manifest.json`. Para essa tela nascer vazia, só na
  cor do tema, o manifesto usa um truque deliberado (27/12/2026): o `name` é
  um espaço (o `short_name` continua "Tabernáculo", para o lançador), não há
  ícone `maskable` na lista (os arquivos `Icon-maskable-*` ficam no repo) e o
  único ícone grande é o `web/icons/Icon-vazio-512.png`, sólido em `#2E1B10`,
  gerado por `tools/icones.py --marcas`. A splash do Chrome procura ícone
  grande e pega o vazio; o lançador procura ícone menor e pega o
  `Icon-192.png` de verdade. Riscos: numa densidade diferente o Chrome pode
  escolher outro ícone, e sem `maskable` o ícone do lançador pode ganhar
  fundo ou recorte do Android. A mudança só vale depois de regenerar o
  WebAPK: testar desinstalando e reinstalando o PWA, conferindo também o
  ícone da tela inicial. Para reverter, voltar `name` para "Tabernáculo" e a
  lista de ícones anterior (192 e 512 `any`, mais os dois `maskable`).
- **Na instalação do PWA a pessoa escolhe o ícone, claro ou escuro**
  (27/12/2026): a janela do Chrome não tem seletor, então o fluxo do app
  (`instalarComoApp`, usado pelo cartão da Hoje, pelo item de Sobre e pelos
  convites da folha de ajustes) mostra a prévia dos dois antes do convite,
  pré-selecionando a escolha salva ou o tema atual. São dois manifestos,
  `web/manifest-claro.json` e `web/manifest-escuro.json`, com o mesmo `id`,
  `start_url` e `scope`; só ícones, `background_color` e `theme_color`
  mudam, e cada um repete o truque da splash vazia na sua cor
  (`Icon-vazio-claro-512.png` em `#F7F1E3`, com o `Icon-claro-192.png` de
  verdade para o lançador, gerados por `tools/icones.py --marcas` a partir
  de `assets/icone/icone_claro.png`). O `web/manifest.json` continua sendo o
  padrão escuro. Um script no `<head>` do `web/index.html` lê `?icone=` ou a
  escolha salva (`localStorage`, chave `icone_do_app`) e aponta o manifesto
  e o `apple-touch-icon` antes de o navegador fechar a leitura; trocar de
  ícone recarrega a página preservando rota e parâmetros, com
  `?instalar=1` para o passo reabrir sozinho. Instalar direto pelo menu do
  Chrome usa a escolha salva ou o padrão. Testar desinstalando e instalando
  com cada ícone, conferindo tela inicial e abertura.
- **O movimento do app mora em `lib/widgets/movimento.dart`** (27/12/2026):
  entrada em cascata só na primeira aparição, troca de conteúdo no mesmo
  lugar, altura animada, esqueleto com shimmer enquanto baixa, celebração
  curta do metal, pontinhos e typewriter no chat, hover e parallax leves no
  computador. A gramática é a do DESIGN.md (Movimento): curto, `easeOutCubic`,
  e tudo parado com animações reduzidas, inclusive rota, folha, diálogo,
  aviso, tema e indicador de aba na web.
  Fechar a leitura de um dia do plano toca um sino curto e a troca de
  capítulo na reprodução contínua do áudio, um sinal discreto, os dois
  sintetizados no app (`lib/dados/sons.dart`), sem arquivo para baixar,
  em volume baixo e parados com animações reduzidas.
- **Tela de abertura e ícone do lançador são coisas diferentes, e só uma delas
  acompanha o tema em todo lugar.** A **splash** troca por tema nas duas
  plataformas (`image`/`image_dark` do `flutter_native_splash`, configurado no
  `pubspec.yaml`). O **ícone** acompanha o tema no Android (fundo e camada de
  frente do ícone adaptativo trocam por `-night`, a segunda copiada a mão por
  `tools/icones.py --corrigir` já que o gerador só sabe da clara; lançadores
  guardam o ícone em cache, desinstalar para ver a mudança) e no favicon da web
  (por `prefers-color-scheme`); no PWA não, porque lê um arquivo só.
- **O alternador das três leituras usa chips, não `SegmentedButton`** (ver
   decisões de arquitetura).

## Rodando

```bash
flutter pub get
flutter run
```

Para o app ter acesso à nuvem (conta Google ou Apple) e à IA, crie um
`.env.json` com as chaves (baseado no `.env.example.json` da raiz — copie e
preencha). O VS
Code carrega no F5 via `--dart-define-from-file=.env.json`
(`.vscode/launch.json`). Sem ele, o app abre normal e degrada só nesses
recursos. O SDK é gerido pelo FVM (ver `.fvmrc`), canal `stable`.

### Login com Apple

O botão "Entrar com Apple" precisa de configuração fora do código, porque a
Apple exige o Apple Developer Program pago. Ele nasce escondido: o interruptor
`loginAppleAtivo` (painel `/admin`, desligado por padrão) só deve ser ligado
depois desta configuração:

- no Firebase, Authentication → Sign-in method → Apple, com o Service ID, o
  Team ID, o Key ID e a chave privada criados no Apple Developer;
- no Apple Developer, o Service ID com o retorno
  `https://<projeto>.firebaseapp.com/__/auth/handler` e o domínio do app em
  "Domains and Subdomains"; no App ID do iOS, a capability "Sign in with
  Apple" (o `ios/Runner/Runner.entitlements` já declara a permissão, e o
  perfil de provisionamento precisa incluí-la);
- o e-mail de relay da Apple (`noreply@<projeto>.firebaseapp.com`) para quem
  escolhe esconder o endereço.

Sem essa configuração o botão resolve o login em "Entrar com Apple não está
disponível agora." Depois de configurar, ligue `loginAppleAtivo` no painel; o
Google não muda: continua no mesmo provedor do Firebase e no
`GOOGLE_SERVER_CLIENT_ID` do `.env.json`.

## Testes e análise

```bash
flutter test
flutter analyze
```

`test/regras_do_codigo_test.dart` trava as regras que o analyzer não
conhece, inclusive a da documentação: Markdown do projeto (os `.md` da raiz,
as skills e os agentes do projeto e as notas de `tools/`) quebra em 80
colunas, com as mesmas exceções do MD013 em `.markdownlint.jsonc` (tabela,
bloco de código, front matter e URL sem espaço depois da coluna 80). A
extensão markdownlint do VS Code avisa enquanto se edita; o teste pega quem
edita por fora dela. No Claude Code, o hook
`.claude/hooks/markdownlint.mjs` roda o `markdownlint-cli2` (via `npx`, com
todas as regras do `.markdownlint.jsonc`) a cada `.md` editado e devolve os
alertas para serem corrigidos na hora. Arquivos ignorados pelo git ficam de
fora.

## Gerando o app

```bash
# Android
flutter build apk --dart-define-from-file=.env.json
# Web
flutter build web --dart-define-from-file=.env.json
```

(O `.env.json` deve conter todas as chaves — ver `.env.example.json` na raiz
para a lista completa e `SECURITY.md §3.1` para o motivo de cada uma:
`FIREBASE_API_KEY_*`, `AUDIO_BASE_URL`, `FCM_VAPID_KEY`,
`RECAPTCHA_V3_SITE_KEY`, `EMAIL_DE_CONTATO`, `WHATSAPP_NUMERO`,
etc.)

Ícone do app, favicon e tela de abertura são gerados a partir das fontes em
`assets/icone/`; nunca editados à mão:

```bash
python tools/icones.py --fontes
dart run flutter_launcher_icons
python tools/icones.py --corrigir
python tools/icones.py --splash
dart run flutter_native_splash:create
```

O passo `--corrigir` é obrigatório (ver "Ícone, splash e fontes" acima).
Depois de rodar `flutter_launcher_icons`, conferir se o `manifest.json` da web
manteve `name` e `orientation` (o gerador reescreve o arquivo por completo).

A **tela de abertura** acompanha o tema do aparelho em Android e na web. O
**ícone do lançador** acompanha no Android e no favicon da web; no PWA não,
porque lê um arquivo só e não tem variante.
No Android, lançadores guardam o ícone em cache: para ver a mudança é preciso
desinstalar antes de instalar de novo.

## Links do site abrem o app

No Android, um link do site (`https://www.felipeambrozini.com.br/tabernaculo/...`:
devocional com `?data=`, versículo com `?ler=`, convite de plano com `?plano=`)
abre o app instalado, na tela do link, em vez do navegador. Quem não tem o app
continua indo para o site. São Android App Links, que não dependem de loja e
funcionam com o APK do Firebase App Distribution. Três peças:

1. **Manifest** (`android/app/src/main/AndroidManifest.xml`): um
   `intent-filter` com `android:autoVerify="true"` para o host
   `www.felipeambrozini.com.br`, com um `pathPrefix` por rota de topo do app.
   O painel `/tabernaculo/admin` fica de fora de propósito: é só web e continua
   no navegador. Rota de topo nova precisa entrar na lista;
   `test/app_links_test.dart` falha se faltar alguma.
2. **`assetlinks.json`** (`hospedagem/.well-known/assetlinks.json`): o
   `deploy-web.yml` copia para `public/.well-known/`, servido em
   `https://www.felipeambrozini.com.br/.well-known/assetlinks.json`. Lista o
   pacote `com.felipeambrozini.tabernaculo` com o SHA-256 da chave que assina o
   APK distribuído e o da chave debug da máquina de desenvolvimento (para
   `flutter run` também abrir os links). No `firebase.json`, o
   `appAssociation: "NONE"` desliga o arquivo que o Hosting gerava sozinho a
   partir dos apps do projeto (listava só o pacote antigo). O `ignore` não
   tem mais `**/.*`, que
   descartaria a pasta `.well-known` no deploy. O `tool/smoke_web.mjs` confere
   o arquivo publicado. Um `firebase deploy --only hosting` feito à mão, da
   pasta `public/` local, tira o arquivo do ar se ela não tiver o
   `.well-known`: publique pelo workflow ou copie o arquivo antes.
3. **Rotas**: o deep linking nativo do Flutter
   (`flutter_deeplinking_enabled`) entrega o caminho inteiro ao go_router, na
   abertura e com o app já aberto (a Activity é `singleTop`), e
   `rotaDoLinkDoSite` o traduz (ver "Telas").

Continuam no navegador: o endereço antigo `/devocional/...` (a página de
`legado/devocional/` leva ao novo por JavaScript, e o navegador não devolve
esse salto ao Android) e o domínio sem `www`, que nenhum link gerado usa.

**A chave de assinatura.** O APK distribuído é assinado pela
`android/app/upload-keystore.jks` (alias `upload`), que o
`distribute-android.yml` recria a cada build a partir do secret
`KEYSTORE_BASE64`. A chave é a mesma em todo build enquanto o secret não mudar.
Trocar a keystore quebra os App Links (e a atualização por cima do app
instalado) até o SHA-256 novo entrar no `assetlinks.json`. Para ler o SHA-256:

```bash
keytool -list -v -keystore android/app/upload-keystore.jks -alias upload
```

**Conferir no aparelho** (com o app instalado e o `assetlinks.json` no ar):

```bash
adb shell pm verify-app-links --re-verify com.felipeambrozini.tabernaculo
adb shell pm get-app-links com.felipeambrozini.tabernaculo
adb shell am start -a android.intent.action.VIEW -d "https://www.felipeambrozini.com.br/tabernaculo/devocional/manha?data=2026-11-26"
```

O `get-app-links` deve mostrar `www.felipeambrozini.com.br: verified`. O
Android verifica na instalação; um app instalado antes de o arquivo estar no
ar precisa do `--re-verify`, ou de ser reinstalado.

**Se um dia for para a Play Store.** O Play assina o app com a chave de
assinatura dele (Play App Signing); a `upload-keystore.jks` passa a servir só
para enviar o build. O SHA-256 dessa chave do Play (Play Console, Integridade
do app) entra no `assetlinks.json` ao lado do atual. O APK do App Distribution
e o do Play não instalam um por cima do outro, por terem assinaturas
diferentes.

**PWA.** No Android, o PWA instalado pelo Chrome já recebe os links de
`/tabernaculo/` sem configuração. Com o app nativo também instalado, o App
Link verificado tem a preferência. No computador, o `launch_handler`
(`navigate-existing`) do `web/manifest.json` faz o link abrir na janela do PWA
que já está aberta, em vez de uma nova. O Chrome só manda o link para o PWA se
a pessoa ligar "Abrir links compatíveis" nas configurações do app instalado.

**iOS** fica de fora por enquanto: Universal Links precisam do entitlement
Associated Domains no perfil de provisionamento e de um
`apple-app-site-association` de verdade, que o `appAssociation: "NONE"` deixou
de gerar (o que o Hosting gerava estava vazio).

## Publicação na web

O deploy é pelo GitHub Actions (`.github/workflows/deploy-web.yml`), com o
Flutter no canal `stable` (ver `.fvmrc`), para o Firebase Hosting — e junto,
as regras e as functions
(`firebase deploy --only functions,hosting,firestore:rules,storage`), então uma
mudança em `firestore.rules` ou `storage.rules` vai para produção no próximo
push, sem publicar à mão no console. Functions vêm primeiro de propósito: o
`firebase.json` tem um rewrite de `/tabernaculo/api/erro` para `registrarErro`,
e o CLI recusa publicar o Hosting enquanto a Function não existir no projeto.
Por isso, antes de mexer nelas, rode os testes de regras no emulador (precisa
de Java):

```bash
npm --prefix test_regras install
```

```bash
npm --prefix test_regras test
```

O site mora em
`www.felipeambrozini.com.br/tabernaculo/` (Firebase Hosting, não GitHub Pages;
um nível abaixo da raiz do domínio). Desde a transição de 30/12/2026 esse
endereço é do SvelteKit (pasta `sveltekit/`, build para `public/tabernaculo`,
rewrite em `firebase.json` para o `200.html` dele) e o Flutter mora em
`/tabernaculo-flutter/` (build para `public/tabernaculo-flutter`). Os dois
sobem no mesmo deploy, porque um deploy do Hosting substitui o site inteiro.
O build do Flutter usa `--base-href
/tabernaculo-flutter/` e as chaves de API vêm dos Secrets do repositório (21
`--dart-define`, ver `.env.example.json` e `SECURITY.md §3.1` — entre elas
`FIREBASE_API_KEY_WEB`, `AUDIO_BASE_URL`). O deploy usa
`FIREBASE_SERVICE_ACCOUNT` (JSON da conta de serviço do Firebase) e publica
`functions,hosting,firestore:rules,storage` juntos. As actions estão fixadas
em commit SHA completo, não em tag mutável.

O service account precisa do papel **Cloud Functions Admin**
(`roles/cloudfunctions.admin`): publicar a primeira Function HTTPS pública
(`registrarErro`, `invoker: public`) exige
`cloudfunctions.functions.setIamPolicy`, que os papéis de Hosting e Firestore
não dão. Sem ele o deploy falha antes de publicar o site.

O build ainda leva `--web-content-hash --no-web-resources-cdn`: nomes de asset
com hash de conteúdo (o `main.dart.<hash>.js`, os manifestos, as fontes) e
CanvasKit servido pelo próprio Hosting. É o que permite o cache offline do
service worker guardar nomes imutáveis e limpar o build velho sem misturar
arquivo de duas versões (ver "Offline de verdade na web" acima).

Cache (ver `headers` em `firebase.json`): `index.html`, `flutter_bootstrap.js`,
`flutter.js`, o worker, os manifestos e `version.json` saem com `no-cache` —
o navegador guarda, mas pergunta ao Hosting se mudou. Arquivo com hash no nome
(`**/assets/**`, `**/main.dart.*.js`) é imutável por um ano; `canvaskit/**`,
que não tem hash, fica uma hora; PNG solto (favicon, ícones, `og.png`) fica um
dia. Antes do `--web-content-hash`, os assets não tinham hash e um cache de um
ano congelaria uma correção de versículo ou de comentário para quem já tivesse
visitado.

Depois do deploy, `node tool/smoke_web.mjs` (com
`SMOKE_BUILD_ID=${{ github.sha }}`) espera o SHA do commit aparecer no service
worker do Flutter publicado e confere os dois apps: o SvelteKit em
`/tabernaculo/` (HTML, manifest, worker com push e cache, páginas
pré-renderizadas, worker de despedida do Flutter no mesmo endereço) e o
Flutter em `/tabernaculo-flutter/` (o `load()` final do bootstrap sem
`serviceWorkerSettings`, `precache_manifest.json` com o `main.dart` hasheado
e imutável, o worker com push e cache), o rewrite
`/tabernaculo/api/erro` (GET deve responder 405 JSON), a despedida do
`/tabernaculo-v2/` e os arquivos da raiz.
Falha no job, não numa visita dias depois. Para rodar
localmente contra outro endereço:
`SMOKE_BASE_URL=http://localhost:5000 node tool/smoke_web.mjs`.

Antes de publicar, o job `regras-e-functions` do `deploy-web.yml` roda os testes
das regras no emulador (`npm --prefix test_regras test`) e os da Function
(`npm --prefix functions run build` e depois `npm --prefix functions test`);
o `deploy` só começa se ele passar.
Voltar atrás: o Hosting tem histórico de versões no console do Firebase (um
clique em "Reverter"); regras e Function voltam com `git revert` do commit e um
novo push.

O endereço antigo, `/devocional/` (até a versão 1.27), continua respondendo:
o passo copia `legado/devocional/` para `public/devocional/`, e o
`firebase.json` reescreve todo `/devocional/**` para o `index.html` de lá, que
troca o começo do caminho por `/tabernaculo/` e mantém o resto, a busca e o
fragmento (`?plano=`, `?ler=`, lembretes, PWA instalado). Não é um redirect
301 no Hosting de propósito: ele também redirecionaria o service worker
antigo, e o navegador recusa atualizar um worker redirecionado. O
`legado/devocional/firebase-messaging-sw.js` entra no lugar do worker antigo,
se desregistra, apaga só as entradas do build velho no cache offline (o áudio
baixado fica, os caches são do domínio inteiro) e leva as janelas abertas
para o endereço novo. O PWA instalado no endereço antigo não migra sozinho:
quem tinha instalado precisa instalar de novo.

O endereço de teste do SvelteKit, `/tabernaculo-v2/`, acabou na transição:
o passo copia `legado/tabernaculo-v2/` para `public/tabernaculo-v2/`, e o
`firebase.json` reescreve todo `/tabernaculo-v2/**` para a página de lá, que
leva ao mesmo caminho em `/tabernaculo/`; o `service-worker.js` de despedida
desregistra o worker do teste. Em `public/tabernaculo` entra ainda o
`legado/tabernaculo/firebase-messaging-sw.js`: quem tinha o PWA do Flutter
em `/tabernaculo/` atualiza para esse worker, que apaga o cache offline do
Flutter, se desregistra e recarrega já no SvelteKit, sem reinstalar o PWA
(mesmo escopo, id e start_url no manifesto).

Além dos builds em `public/tabernaculo` e `public/tabernaculo-flutter`, o
mesmo passo copia `404.html`,
`robots.txt`, `llms.txt` e `sitemap.xml` para a raiz do `public` — o Hosting só
olha esses
arquivos na raiz do domínio, nunca num subcaminho.
