# Product

<!-- impeccable:product-schema 1 -->

## Platform

android, web

## Users

Felipe Ambrozini, o criador, é o usuário primário: usa o app todo dia no
celular para a leitura devocional pessoal. A partir de 09/08/2026 o app passou
a ser compartilhado com dezenas de pessoas, que o usam principalmente na web
(site no Firebase Hosting, link distribuído boca a boca; o Android sai pelo
Firebase App Distribution). O público é cristão,
falante de português brasileiro, que lê a Bíblia e devocionais diariamente.

## Product Purpose

App devocional diário em português brasileiro com a Bíblia completa (tradução
autoral da King James 1611, 31.102 versículos, exatamente o canon), devocionais
de
Charles Spurgeon (Manhã e Noite, e Promessas de Deus), cronograma anual de
leitura e planos personalizados/compartilhados, introduções aos 66 livros,
escritas com IA no estilo de Spurgeon, favoritos, notas, busca, leitura em voz
alta e chat com IA (Spurgeon e Felipe). Sucesso é a leitura devocional diária
fiel: o texto certo, no ritmo certo, sem fricção.

## Positioning

A tradução autoral da King James 1611: uma tradução interna, feita do texto
inglês de 1611
para o português, com contagem de versículos idêntica ao canon (31.102) e os
66 livros completos — coisa que nenhum app vizinho pode copiar de verdade. A
isso se somam os devocionais de Spurgeon integralmente traduzidos na voz
vitoriana dele, tratando o leitor por "tu".

## Operating Context

- Ritmo diário: leitura de Manhã (0h–17h59) e Noite (18h–23h59), virada pelo
  horário fixo do aparelho, não pelo sol do lugar. Calendário permite ver o
  devocional de qualquer data.
- Cronograma anual: três planos de ler a Bíblia inteira em um ano, 365 dias
  (366 em bissexto, com versão própria de cada um), os 1.189 capítulos,
  agrupado por mês, com marcação de lido e progresso do ano. A régua de
  meses troca de mês num toque, abrindo no mês corrente, e cada dia fica
  recolhido no resumo: os capítulos aparecem ao abrir o dia, e o dia de
  hoje já nasce aberto. Em Meus Planos, um plano longo vai em blocos
  recolhidos do tamanho de um mês, com o bloco do próximo dia aberto. Quem faz login
  ganha os dois planos novos, "Bíblia Em Ordem Cronológica" (Jó entre os
  patriarcas, salmos na vida de Davi e Salomão, profetas junto aos reis,
  evangelhos em harmonia, cartas dentro de Atos) e "Gênesis a Apocalipse em
  Um Ano" (na ordem dos livros), cada capítulo com faixa e botão próprios,
  como A Vida de Jesus e A Semana que Mudou o Mundo. A escolha é só no
  primeiro login, ao criar a conta, e de novo na primeira vez que a pessoa
  entra no app em 1º de janeiro: quem escolheu fica com o plano até 31 de
  dezembro, sem troca no meio do ano. O escolhido aparece na Hoje e na aba
  Plano, e o lembrete de leitura anuncia a leitura dele. Os dois planos
  novos são exclusivos do anual e não aparecem em Meus Planos, com uma
  exceção: na conta do dono eles nascem também em Meus Planos, como planos
  fixos de 365 dias em sequência, sem edição nem exclusão, como A Semana
  que Mudou o Mundo e o Carisma. Sem conta vale o cronograma de sempre, o
  do Tabernáculo. A escolha de cada ano
  fica na conta, e o perfil mostra o plano de cada ano passado. O
  progresso é do ano (os dias lidos guardam o ano) e recomeça em 1º de janeiro;
  o histórico dos anos anteriores fica guardado. O calendário e a leitura de
  hoje aparecem sem conta, sem nenhum dia lido nem progresso do ano, mas
  com os blocos do cartão espalhados pela mesma altura; marcar um
  dia pede conta: o toque em "Marcar como lido" mostra um aviso curto
  ("Entre para marcar a leitura") com a ação "Entrar", que marca o dia se o
  login der certo. O botão de marcar tem texto ("Marcar como lido" / "Dia
  lido") em todo lugar, na Hoje e nas listas de dias, e fica embaixo das
  leituras. Enquanto a sessão volta (até 10 s no Android), a leitura de hoje
  já aparece e abre; só o botão e o progresso do ano ficam em espera, em
  blocos estáticos do mesmo tamanho.
- Marcação ao terminar de ler: quem abre a Bíblia pela faixa de um dia (do
  cronograma ou de um plano) e chega ao fim de todos os capítulos dele, mesmo
  em momentos diferentes, tem o dia marcado como lido, com aviso e
  "Desfazer". No cronograma, o aviso traz a leitura de amanhã ("Amanhã:
  Tiago 4 a 5, Gálatas 1"), sem comemoração. Sem conta, o fim da leitura de um
  dia do cronograma não grava
  nada e avisa "Entre para guardar a leitura do dia", com a ação "Entrar".
  Na Biblioteca, chegar ao fim de
  um capítulo marca o capítulo. Conta rolar até o fim ou, em capítulo que cabe
  na tela, ficar 20 s com ele aberto. O modo consulta, aberto por uma menção
  do chat, não marca nem grava posição.
- Tema claro ou escuro (padrão segue o aparelho, dá para fixar) e escala do
  texto de leitura, pelas barras do leitor e do devocional.
- Lembrete diário opcional (Android e web; fora do iOS por ora), com horários
  ajustáveis: push de uma Cloud Function agendada, mais um alarme local de
  reserva no Android para o caso de o push não chegar. Depois do primeiro dia
  marcado como lido, a Hoje convida uma vez a ligar o lembrete; "Agora não"
  esconde o convite de vez, e os lembretes continuam nos ajustes.
- Cópia de segurança de favoritos, notas, progresso e última leitura da Bíblia
  por exportar/importar (folha de compartilhar); conta Google ou Apple em todas
  as plataformas, que guarda o que é pessoal: dias lidos do cronograma, planos,
  progresso dos livros, favoritos, notas, o capítulo onde a Bíblia parou, o
  histórico das conversas e quais mensagens grátis do chat já foram usadas.
  O botão Entrar abre uma folha com as duas opções de login. Ler continua
  livre, sem conta.
- Navegação: abas Hoje, Bíblia, Devocional, Biblioteca, Plano e Conversas; a
  aba Conversas pode sair do menu depois das duas mensagens grátis usadas e
  volta pelos Ajustes ou pela própria aba; Sobre
  (créditos, canais e ajuda), Perguntas frequentes e Política de privacidade
  moram na folha de ajustes; os Termos de serviço abrem de dentro de Sobre. Na
  web cada aba tem URL própria;
  `/sobre`, `/faq`, `/privacidade`, `/termos` e cada conversa também, e links
  diretos no formato
  `?ler=joao.3.16` abrem um versículo (`?plano=<id>` abre um plano
  compartilhado). No Android, esses links do site abrem o app instalado na
  tela do link (App Links verificados, sem loja); sem o app, abrem o site.
  A Bíblia aberta por cima de outra aba (epígrafe do devocional, leitura do
  dia, busca, marcações) tem URL própria,
  `/ler/<livro>/<capítulo>`, que o F5 reabre; o "Ler tudo" da prévia na Hoje
  leva à aba Devocional.
- Consentimento da LGPD antes de subir dados à nuvem: favoritos, anotações,
  progresso, planos e conversas revelam convicção religiosa (dado sensível),
  então o primeiro login no aparelho passa por um diálogo de consentimento, e
  quem já tinha sessão aberta o recebe ao abrir o app (recusar sai da conta).
  Sem consentimento neste aparelho nenhuma sincronia começa, a dos planos
  (próprios e compartilhados) inclusive: nada sobe nem desce. Consentir liga
  as sincronias na hora, e os planos da conta descem nesse momento. O aceite
  fica registrado na conta (data e hora do servidor, versão dos textos e
  finalidade), uma vez só, como prova do consentimento; a política de
  privacidade conta esse registro na seção Base legal e consentimento.
- Conversas com IA (Gemini, plano pago por uso; só para maiores de 18 anos,
  como exigem os termos da Gemini): duas personas, Charles Spurgeon e Felipe
  Ambrozini, com histórico salvo por conversa, numa aba própria em todas as
  plataformas e larguras. Toda conta tem uma mensagem grátis para cada persona,
  mostrada nas cartas da aba e no rodapé do chat. A mensagem só é gasta quando
  a resposta da IA chega; depois disso, o campo de mensagem é trocado por "Sua
  mensagem grátis foi usada. Para continuar, fale com o Felipe" (ou "comigo",
  na persona dele), com o link "Falar no WhatsApp"
  (`WHATSAPP_NUMERO`, vazio esconde o link). O dono e os convidados do chat
  (`convidados/{email}`, os "E-mails com conversas sem limite" do painel)
  conversam sem limite. Sem conta, a aba mostra o cartão de entrar, como Meus
  planos. Com as duas mensagens grátis usadas, a aba oferece tirar Conversas do
  menu (e devolvê-la); o registro (`usoDasConversas` em `usuarios/{uid}`) é
  sincronizado entre os aparelhos e relido do servidor antes de cada pergunta,
  para não render outra mensagem grátis em outro aparelho. Mensagem com sinal
  de crise (suicídio, se ferir)
  mostra um cartão fixo com o CVV (188, cvv.org.br) e o 192, e toda persona
  recebe no sistema a orientação de indicar essa ajuda. Cada persona só trata
  do próprio tema (Spurgeon: fé, Bíblia e a vida dele; Felipe: fé, conteúdo
  cristão do ministério dele e Flutter) e responde "Não posso ajudar com
  isso." ao resto. O Felipe produz sermões, cortes, descrições de devocionais
  e prompts de imagem nas regras dele; as duas personas conhecem os livros da
  Biblioteca e leem o texto exato das leituras do dia do próprio app. O
  Spurgeon remete a um livro pelo título ("como escrevi no capítulo 4 de ..."),
  nunca pelo texto do livro: o capítulo é escolhido pelo app lendo a obra
  citada, e o toque na menção abre o capítulo em modo consulta, sem iniciar
  leitura nem mexer no progresso.
- Painel admin (`/admin`, só web e só a conta do dono): liga/desliga cada
  recurso na hora (conversas, planos personalizados, cronograma, cada leitura
  do devocional, ouvir textos, Biblioteca, comentário no capítulo e o login com
  Apple, que nasce desligado) e edita os
  convidados do chat, um e-mail por
  convite, que passam a conversar sem limite (os planos próprios não têm
  lista: basta ter conta).
  Ferramenta de operação, não parte da leitura diária — por isso é a única
  exceção à regra de "um app só em todas as plataformas".
- *O Intérprete*: a leitura bíblica em família de Spurgeon, 366 dias, manhã e
  noite, com o comentário dele entre os versículos. Aberta a todos
  (interruptor `interpreteAtivo`): Manhã e Noite têm dois
  blocos recolhíveis, *Manhã e Noite* e *O Intérprete*, a aba Hoje tem o cartão
  dele, e há um lembrete para cada período. O comentário vai
  em itálico com o fio à esquerda, o versículo em romano com o número. Tem
  Compartilhar com link próprio; favoritos, notas e busca ficam para depois.
- Leitura em voz alta (MP3 pré-gerados, voz que remete ao tom de Charles
  Spurgeon): narra capítulos da Bíblia, os dois devocionais, Promessas de
  Deus, as introduções e os capítulos dos livros da Biblioteca (publicados
  livro a livro; o botão só aparece onde o MP3 já existe); download opcional
  para ouvir offline no app, na web e no PWA (na web, guardado no navegador),
  por categoria ou por livro (nos Ajustes,
  no seletor de capítulos da Bíblia e no sumário dos livros da Biblioteca,
  nunca dentro da leitura; o botão só aparece quando o áudio do livro já
  está no Storage), menos os comentários.
  Opt-in nos Ajustes ("Ouvir capítulos em sequência", desligado por padrão):
  ao terminar um capítulo da Bíblia, o leitor avança e o próximo começa
  sozinho; devocionais, introduções, comentários e livros nunca encadeiam.
- Plano fixo "A Vida de Jesus em 30 dias": toda conta o ganha (não edita,
  não exclui, não compartilha), com boas-vindas no primeiro login. Quem
  entrou pelo link de um plano fica nele: as boas-vindas só apresentam A Vida
  de Jesus e fecham com "Entendi". Planos em andamento aparecem na Hoje;
  marcar um dia de plano (na Hoje ou na tela do plano) avisa "Dia N de
  {plano} marcado como lido" com "Desfazer", como o cronograma. O link de um
  plano aberto sem conta convida a entrar ("Você recebeu o convite para um
  plano"): o nome do plano só se lê com conta, porque só participantes abrem
  o documento.
- Plano "A Semana que Mudou o Mundo": a série de sermões com os oito dias
  escritos à mão; conteúdo fixo de oito dias, não pode ser editado nem
  excluído. Participantes podem sair sem afetar os demais. Entregue só à conta
  do dono do app, uma vez por aparelho, como plano comum. Compartilha pelo
  link, com o convite "Venha ler comigo o plano ... no Tabernáculo", e cada
  dia mostra o título e a descrição.
- Plano "Carisma": a Bíblia inteira, de Gênesis a Apocalipse, em 266 dias
  divididos em 38 semanas de 7 dias. Mesmas regras da Semana: conteúdo fixo,
  não pode ser editado nem excluído, participantes podem sair, entregue só à
  conta do dono do app e compartilhado pelo link. A tela do plano mostra os
  dias agrupados por semana; quando os sete dias de uma semana estão
  marcados, a semana ganha o check sozinha, e desmarcar um dia tira o check.
  O cabeçalho conta os dias e as semanas lidas.
- Planos personalizados: escolher livros e a duração; compartilháveis por link,
  com progresso de cada participante (exige conta Google ou Apple). O seletor
  tem atalhos para o Antigo e o Novo Testamento inteiros, e com 2+ livros dá
  para escolher a ordem de leitura. Quem criou pode excluir o plano para todos;
  quando já há outros participantes, também pode escolher sair só ele e deixar
  o plano para os outros; quem só participa pode sair, afetando só o próprio
  progresso. Ao criar o
  plano, uma caixa de marcar (desmarcada por padrão) inclui junto os devocionais
  (Manhã, Noite, Promessas de Deus e *O Intérprete*) cujo versículo citado
  cai no capítulo do dia, antes ou depois dele, à escolha de quem cria; a
  prévia do plano já mostra
  o resultado. Depois de criado, quem criou pode editar tudo isso de novo pelo
  menu de opções do plano — nome, livros, ordem de leitura, dias e a
  inclusão/posição dos devocionais; mudar livros (inclusive só a ordem) ou dias
  pede confirmação e reinicia o progresso marcado (o dia 5 de hoje pode virar
  outro trecho da Bíblia). Num plano compartilhado o reinício vale para todos: a
  edição grava uma revisão nova no plano, e o app de cada participante zera os
  próprios dias ao vê-la, com o aviso "Quem criou mudou o plano, e o seu
  progresso recomeçou"; até lá, os dias antigos dele não contam na lista de
  participantes. Só vale para planos do usuário, não para o cronograma anual
  fixo.
- Planos da Biblioteca: na aba Biblioteca, "Meus planos" cria planos de leitura
  com nome opcional, um ou mais livros da Biblioteca e duração em dias. Os
  capítulos são distribuídos em ordem, com contagens o mais parecidas possível;
  a prévia mostra os primeiros dias. As regras de progresso, conta, prévia,
  edição e reinício, compartilhamento por link, participantes e dias válidos
  são as dos planos personalizados, mas os devocionais da Bíblia não entram.
  `PlanoDoUsuario.origem` separa planos da Bíblia e da Biblioteca; slugs,
  capítulos e rótulos seguem o acervo da origem. Cada botão abre o capítulo na
  Biblioteca. Quando todos os capítulos de um dia estiverem lidos, o dia é
  marcado automaticamente, com a mesma recuperação por rede e aviso de
  reinício dos demais planos; leitura por consulta não conta.
- Fim de plano: marcar o último dia que faltava, pela tela do plano, pelo
  cartão da Hoje ou chegando ao fim da leitura, mostra "Você concluiu o
  plano {nome}", sem comemoração nem sequência de dias. O único registro
  que fica é a data de conclusão, que sobe com a conta e some se um dia for
  desmarcado ou se o plano for feito de novo.
- Avatar da conta (a foto que o provedor envia, quando houver, ou a inicial
  do nome) na saudação da aba Hoje, sem upload. O toque abre o perfil: nome
  e e-mail, o cronograma de anos anteriores só para consulta, os planos
  concluídos com a data e o
  "Fazer de novo", a contagem de favoritos e notas das três origens (com
  "Ver favoritos e notas", a única tela que junta todas) e a conta, com Sair
  (confirma na conta o que ainda não subiu e limpa o aparelho) e Apagar conta
  e dados (apaga também a cópia do aparelho).
- Compartilhar gera cartão-imagem (fundo couro, filete dourado) com o texto
  junto: versículo na Bíblia; no Devocional, a citação assinada com a leitura
  e a data; o navegador que recusa imagem recebe só o texto.
- Só em pt_BR; conteúdo vem de JSON locais em `assets/`, carregado sob demanda.

## Capabilities and Constraints

- Bíblia King James 1611 completa.
- Favoritos, notas, copiar e compartilhar por versículo (compartilhar gera
  cartão-imagem + texto com link); busca em três abas
  (Bíblia, devocionais e o texto dos livros da Biblioteca); a busca das
  marcações filtra referência e nota, não o corpo do versículo (deliberado). A
  aba de devocionais da busca tem filtro por data ("25/12", "25-12" ou "5/1") e
  por leitura (Manhã, Noite, Promessas, O Intérprete). O devocional aberto
  por um resultado oferece "Voltar para a busca" no lugar de "Voltar para
  hoje", e trocar de
  leitura ou de data ali muda só aquela tela.
- A referência da epígrafe do devocional (na Hoje e no Devocional) é um alvo
  de toque: abre a Bíblia no capítulo citado, com os versículos destacados.
- A Bíblia de Estudo Charles Haddon Spurgeon é uma obra imaginada: introduções
  e comentários escritos com IA a partir da obra pública dele, como se ele a
  tivesse preparado no fim do ministério. Isso é dito sob o título em cada
  abertura de livro e em Sobre (`avisoCurtoDaBibliaDeEstudo` e
  `avisoDaBibliaDeEstudo` em `lib/funcoes/aviso.dart`), para ninguém tomar
  essas linhas por textos de Spurgeon.
- Comentário no estilo de Spurgeon por versículo: a folha de ações do
  versículo na Bíblia
  (Copiar, Compartilhar, Anotar, Favoritar) mostra o comentário daquele versículo,
  nos 66 livros. Quem ligar "Comentário junto do texto" nos ajustes (desligado
  por padrão) o vê também direto no leitor, abaixo de cada versículo; o
  interruptor do painel admin tira a opção de todos. Copiar e Compartilhar um
  versículo com comentário perguntam a parte: só o versículo, só o comentário,
  ou os dois, com referência e link.
- Texto selecionável e copiável na Introdução; no Devocional e no capítulo da
  Biblioteca, só em celular e tablet, no app ou no navegador (no computador o
  clique que tira uma seleção abriria a folha de ações do parágrafo; *O
  Intérprete* não tem folha e é selecionável também lá). Onde há seleção, o
  menu dela (o clique forte que já abre a seleção) ganha um botão de
  Compartilhar para o trecho escolhido, que sai com a origem (a leitura e a
  data, a obra e o capítulo, a introdução do livro) e o link que a reabre. O
  texto da Bíblia não é
  selecionável: o toque longo seleciona
  versículos, e Compartilhar vem pelo toque no versículo (a mesma folha de
  Copiar, Anotar, Favoritar). No Devocional (Manhã, Noite e Promessas de
  Deus), tocar no texto abre a folha com Copiar, Compartilhar, Anotar e
  Favoritar (o Compartilhar saiu do cartão). Copiar e Compartilhar levam o
  nome da leitura ("Devocional da manhã", "Devocional da noite" ou "Promessas
  de Deus"), a data, o título do dia (só Promessas tem), a citação e o
  comentário, com um link que reabre a mesma leitura. Favoritar tem o
  mesmo nome e ícone na Bíblia, no Devocional e na Biblioteca, e as folhas
  de ações das três seguem a mesma ordem: Copiar, Compartilhar, Anotar,
  Favoritar (a da Biblioteca sem Compartilhar, que vem pela seleção).
- Favoritos e notas são separados por aba: o ícone de marcador da barra de
  cima da Bíblia, do Devocional e da Biblioteca (também dentro de um livro,
  no sumário e no capítulo) abre a tela só com o que foi
  marcado naquela aba (`/notas?aba=biblia|devocional|biblioteca`).
- Biblioteca de livros de Spurgeon em domínio público, traduzidos para o app
  (48 obras, entre elas *Somente pela Graça*): a aba Biblioteca tem "Livros" e
  "Meus planos". A estante oferece leitura por capítulo, continuar de onde
  parou, progresso por livro e favoritos com nota por parágrafo. "Terminar a
  leitura" fica no último capítulo e no sumário do livro. O capítulo aberto
  por uma menção no chat, pelo fim do capítulo da Bíblia, pela busca ou pela
  linha do tempo entra em modo consulta: não restaura nem grava
  posição, não marca leitura e não conclui o livro. Os versículos
  citados saem da King James do app, nunca de tradução nova. É uma aba da barra
  de
  baixo (no lugar de Notas, que virou um ícone na barra de cima do Devocional,
  da Bíblia e da Biblioteca); a Hoje mostra o último livro iniciado; o
  painel admin a liga e desliga. A lupa na barra
  de cima abre a busca já na aba dos livros. O ícone de filtro fica ao lado
  da busca da seção Livros e só aparece nela; filtra essa estante por tema:
  Sermões, Pregação e ministério, Vida
  cristã, Salvação, Biografia e história, Estudo bíblico e Puritanos, um tema
  por livro (`lib/dados/temas_da_biblioteca.dart`; um teste falha se um livro
  da estante ficar sem tema). O filtro por tema é limpo ao voltar para a
  Biblioteca depois de abrir outra aba. A busca no topo da estante filtra a
  lista pelo título enquanto se digita (sem acento e sem caixa), dentro do
  tema escolhido, e também é limpa ao voltar para a aba.
- No sumário de um livro de sermões, o filtro pelos 66 livros da Bíblia
  mostra só os sermões com texto-base naquele livro, com a contagem de cada
  um; "Ver todos" limpa. No sumário da revista *A Espada e a Colher de
  Pedreiro*, quando os textos entrarem, a busca pelo título e os filtros
  por tema e por ano (1865 a 1892) combinam entre si, com a contagem de
  cada opção dentro do recorte de agora e "Ver todos" limpando tema e ano.
  No sumário dos púlpitos, quando os textos entrarem, a busca pelo nome ou
  pelo número do sermão e os filtros por tema, livro da Bíblia e ano
  combinam entre si do mesmo jeito, com um "Ver todos" só limpando tudo;
  livro de sermões sem metadados fica só com o filtro pelos 66 livros.
  Revista e púlpitos, ainda sem tradução, abrem pelo original em inglês
  só na Biblioteca dividida, com número e ano derivados do próprio texto;
  tema só quando a tradução classificar. A linha do tempo da vida de
  Spurgeon mora só no sumário da *Autobiografia*, de onde os marcos
  saem, e some com a Biblioteca desligada.
- Layout responsivo: barra inferior no celular, trilho lateral a partir de
  720px; na barra inferior, deslizar o dedo para a direita passa para a próxima
  aba e para a esquerda volta para a anterior, sem dar a volta nas pontas;
  gesto de deslizar troca capítulo no celular, setas no computador.
- Barras ao rolar (26/12/2026): nas abas Bíblia, Devocional e Biblioteca, e
  no sumário e nos capítulos de cada livro, a
  barra de cima e a barra de baixo somem juntas ao rolar o conteúdo para o fim
  e voltam ao chegar ao topo ou ao fim do conteúdo ou ao trocar de
  tela; já no fim, um gesto novo para o fim as esconde de novo, e elas só
  voltam ao sair do fim e chegar outra vez, ou ao topo. O corpo ganha a
  altura que elas ocupavam. Em tela larga o trilho fica e
  só a barra de cima some. Hoje, Plano, Conversas e as rotas abertas por cima das
  abas (leitura, busca e o devocional aberto por um resultado dela) mantêm as
  barras à vista. Também ficam com leitor de tela no celular e, na Bíblia e nos
  capítulos, enquanto há leitura em voz alta nos controles da barra de cima.
- Lembrete híbrido, Android e web (6 horários: Manhã, Noite, Promessas, Leitura
  do Dia e *O Intérprete* da manhã e da noite): push de Cloud Function
  agendada, mais reserva local no Android; só a referência do dia no corpo ("em
  Gênesis 1:2"), versículo recusado de
  propósito — ver README.md. Respeita os interruptores do painel.
- PWA offline (19/11/2026): o site instalável também abre sem rede. Um service
  worker único (`web/firebase-messaging-sw.js`) pré-cacheia o shell (HTML,
  bootstrap, `main.dart` com hash, fontes, CanvasKit, ícones, capas). A Bíblia,
  as introduções e os devocionais baixam sozinhos depois da primeira abertura;
  comentários e livros da Biblioteca, conforme são lidos ou de uma vez pelo
  botão de "Textos offline" nos Ajustes (27/12/2026). Navegação e
  `flutter_bootstrap.js` tentam a rede por 2 s e caem no shell em cache, para
  a abertura depois de um deploy já rodar o build novo. Nomes de arquivo com
  hash de conteúdo tornam o cache imutável e seguro entre deploys (ver
  README.md, `--web-content-hash`).
- Portão de 18 anos no chat: a primeira visita pede uma declaração explícita
  ("Tenho 18 anos ou mais") e guarda a resposta neste aparelho
  (`Estado.maiorDeIdade`); sem ela, nem histórico nem campo de mensagem
  aparecem. É autodeclaração documentada, não prova de idade.
- Denúncia de resposta da IA: cada resposta das personas tem "Denunciar
  resposta". A pergunta, a resposta, o motivo, o detalhe opcional, a versão e a
  plataforma vão para `denuncias/{id}` no Firestore (regras create-only, uid da
  própria conta); o e-mail e o nome não entram no texto. Serve para revisar
  conteúdo doutrinário errado ou resposta inadequada.
- Relatórios de erro sem dados pessoais (19/11/2026): em build de release na
  web, falhas viram um POST para a Function `registrarErro` (mensagem, pilha,
  arquivo, caminho da página sem query, versão e plataforma), agregadas por
  hash em `erros`; nunca vão texto digitado, conversa, e-mail ou uid. Sem
  Sentry nem Analytics; o beacon do `index.html` cobre falhas antes do primeiro
  frame e o Dart cobre o resto (ver `lib/dados/monitoramento.dart`).
- Regras de texto do produto: sem travessões nos textos do Tabernáculo e
  nos do Felipe (nos de Spurgeon, o travessão do original fica, com moderação)
  e sem aspas curvas (só aspas retas); sem exclamação em texto da interface (a fala
  das personas é dela); avisos curtos, subtítulos curtos, estados vazios e
  erros de uma linha sem ponto final, e frases descritivas completas, passos
  de instrução, corpo de diálogo e parágrafos com ponto; voz vitoriana de
  Spurgeon tratando o leitor por "tu"; citações bíblicas no registro King
  James do app.
- Decisões recusadas de propósito (não reabrir sem motivo novo): streak de
  dias, cores de marcação, widget na tela inicial, lembretes em iOS (exigiria
  a chave APNs no Console — Android e web já têm), sincronização fora da
  conta. Offline de verdade na web foi recusado no início e implementado
  depois (ver Capabilities). Áudio foi recusado no início e revisto depois
  (ver Operating Context).
- Flutter no canal `stable` (`.fvmrc` e `deploy-web.yml`).

## Brand Commitments

- Nome do produto: "Tabernáculo" (25/11/2026; antes "Devocional"), que
  lembra a tenda da Bíblia e o Metropolitan Tabernacle de Spurgeon. A aba
  Devocional e as leituras mantêm o nome. Identidade neutra em todas as
  plataformas: título, manifest e Open Graph da web, ícone do app e
  `android:label` são "Tabernáculo", sem foto nem nome do Felipe. O site mora
  em `/tabernaculo/`, e o endereço antigo `/devocional/` leva para lá.
- Ícone do app: o desenho do Tabernáculo (a tenda de Êxodo 26 com as colunas,
  a cortina da porta aberta e a candeia acesa dentro), dourado sobre marrom
  `#2E1B10` (bronze sobre `#F7F1E3` nas variantes que seguem o tema); desenhado
  por `tools/icones.py` e gerado nas plataformas por `flutter_launcher_icons`,
  nunca editado à mão.
- Tela de abertura (splash): o mesmo desenho, sem texto, dourado no escuro e
  em bronze no claro; montada por
  `tools/icones.py --splash` e gerada nas plataformas por
  `flutter_native_splash`. Na web e no PWA o desenho se ergue peça por peça
  enquanto o app carrega, com o nome embaixo (`web/index.html`); no Android e
  no iOS a tela é parada. Na web, a folha de ajustes escolhe quando a
  animação fica até o fim (Sempre, Primeira do dia ou Nunca; o padrão é a
  primeira do dia, e no Nunca ela nem aparece). No PWA instalado no
  Android, a tela que o sistema mostra antes nasce vazia, só na cor do tema
  do ícone escolhido.
- Instalação do PWA: quem instala pelo app escolhe o ícone, claro ou escuro,
  com prévia dos dois, antes da janela do navegador; a escolha fica salva e
  vale também para instalar pelo menu do Chrome depois.
- Fontes empacotadas localmente: Cinzel (títulos) e Montserrat (corpo),
  variáveis, pesadas via `fontVariations` em `lib/estilo/tema.dart`.
- Duas paletas fixas: marrom e dourado no escuro, pergaminho e bronze no
  claro; o destaque do claro é o metal escurecido (bronze) porque o dourado
  sobre pergaminho dá 2,1:1. As telas leem tudo do `ColorScheme`, nunca de
  `Cores` direto.
- Assinatura de Spurgeon em dourado chapado `#E3C567`, tingida pelo tema, no
  fim do devocional e no fim dos textos de livro assinados por ele.
- A voz vitoriana de Spurgeon em todo conteúdo devocional é compromisso de
  marca (calibrada em 56,3 "!" por 10 mil palavras).

## Evidence on Hand

- Conteúdo todo carregado e verificado (README): King James 1611 com 31.102
  versículos, batendo exatamente com o canon; Manhã e Noite com 366 dias
  completos;
  Promessas de Deus 366/366; *O Intérprete* 366/366 (sem áudio ainda);
  cronograma 365/366 dias; 66 introduções completas;
  comentários de Spurgeon nos 31.102 versículos (`assets/biblia/comentarios/`).
- Suíte de testes em `test/` cobre canon, bissexto, tema (contrastes WCAG),
  fontes, lembretes e comportamento de plataforma.
- Links de canais do Felipe (YouTube e Instagram) na tela Sobre.
- Ausências que não devem ser fabricadas: sem depoimentos de usuários, sem
  listagem em lojas (distribuição é o link do site no Firebase Hosting, que
  se instala como app pelo navegador, com um cartão "Instalar como app" na
  Hoje e o item fixo em Sobre, e, no Android, o Firebase App Distribution),
  sem dados de uso ou
  público mensurado.

## Product Principles

1. O hábito diário vale mais que a métrica: nada de streak, perda visível ou
   cobrança por dia perdido; o app incentiva sem punir.
2. O texto é o produto: fidelidade de tradução, voz, tipografia, escala e
   contraste de leitura têm prioridade sobre qualquer recurso novo.
3. Um app só, fiel em todas as plataformas: a mesma experiência e o mesmo
   design no celular e na web (inclusive no navegador de desktop); a web serve o
   público, o celular serve o
   dono, sem bifurcações de produto.
4. Conteúdo verificável: números de versículos, canon e textos devocionais
   são checados contra as fontes; nada de conteúdo inventado ou atribuído.
5. Os dados são do leitor: favoritos, notas e progresso podem sempre ser
   exportados e importados. Ler é livre; guardar o que é pessoal exige a
   conta Google ou Apple, com consentimento, igual em todas as plataformas.

## Accessibility & Inclusion

- Movimento: `prefers-reduced-motion` na web força
  `MediaQuery.disableAnimations`
  na raiz, e as rolagens que animam leem isso (Android/iOS já sinalizam pelo
  próprio MediaQuery quando o usuário liga "reduzir animações"). A abertura da
  web, que roda antes do Flutter, lê a mesma preferência no CSS e mostra o
  desenho parado. Tudo para com animações reduzidas: marca de lido, faixa e
  número de progresso, pulso do versículo da referência, voltar ao topo,
  candeia da espera e também o que o Material anima por baixo (rota, folha,
  diálogo, tema,
  indicador de aba, chip e expansão), que na web precisa receber a
  preferência além do `MediaQuery` das animações autorais.

- Contraste WCAG garantido por teste (`test/tema_test.dart` falha se
  clarearem o bronze ou piorarem os pares anotados).
- Escala do texto de leitura ajustável pelo usuário (0,7× a 2×): o corpo de
  leitura acompanha a escala inteira, em cinco passos (Mínimo, Pequeno,
  Padrão, Grande e Máximo) que diferem o bastante para se notar; títulos,
  rótulos e navegação crescem só
  30% do pedido, com teto de 1,3×, para não estourar a barra de cima nem a de
  navegação.
- Tema claro e escuro completos, seguindo o aparelho por padrão.
- Palavras de Deus (Pai, Jesus e Espírito Santo) em vermelho no leitor da
  Bíblia, ligado por padrão e desligável na folha de ajustes. Os dois
  vermelhos (`TabernaculoCores.carmim` e `carmimClaro`) passam de 4,5:1 em
  todo fundo de versículo, inclusive o selecionado.
- Suporte à navegação por teclado no desktop (setas trocam capítulo, Ctrl+F
  ou Cmd+F abre a busca). Quando o plano concluído sai da Hoje junto com o
  botão que tinha o foco, o foco vai para a âncora da aba, e o próximo Tab
  recomeça pelo primeiro controle da tela.
- Apagar o áudio baixado (um livro, uma categoria ou tudo) pede confirmação, e
  o editor de nota não fecha com um toque fora dele. Nele, Esc volta às ações
  da folha e guarda o rascunho enquanto ela estiver aberta.
- Falha de carga traz "Tentar de novo" onde aconteceu, inclusive nos cartões da
  Hoje. Os textos passam por `lerAsset` (`lib/dados/ler_asset.dart`), porque o
  cache do Flutter guardaria a falha.
- Avisos com ação ("Desfazer", "Tentar de novo") fecham sozinhos em 8 s, mas
  com leitor de tela ou acesso por botão (`accessibleNavigation`) ficam até a
  pessoa fechar no X, porque achar a ação pelo leitor leva mais tempo (WCAG
  2.2.1). Esse aviso fecha ao trocar de aba ou abrir outra tela por cima;
  diálogos, folhas e voltar de uma tela não o fecham. Os avisos sem ação
  fecham sozinhos sempre. No SvelteKit, o navegador não conta se há leitor de
  tela: o aviso espera o X quando o último clique veio sem ponteiro (teclado ou
  leitor), e fecha em 8 s quando veio de toque ou mouse (`fecharDepois` em
  `sveltekit/src/lib/aviso.ts`).
- No SvelteKit, versículo, texto do devocional e parágrafo da Biblioteca são
  texto para o leitor de tela, não botão: quem usa teclado ou leitor abre as
  ações por um botão próprio ("Ações de João 3:16"), que na Bíblia é o número
  do versículo. O toque em qualquer ponto do texto continua valendo.
- No SvelteKit, todo diálogo é um `<dialog>` aberto com `showModal()` e todo
  menu fecha com toque fora ou Esc, pelos attachments de
  `sveltekit/src/lib/dialogo.ts`. Os portões da conta (consentimento,
  lembretes, boas-vindas e plano do ano) só saem pelos botões, e o do
  consentimento recolhe enquanto a política de privacidade está aberta.
- No SvelteKit, mudar os livros ou os dias de um plano com progresso pede
  confirmação antes de zerar, e no compartilhado o diálogo diz quantos
  participantes perdem o progresso.
- No SvelteKit, o erro da resposta no chat fica na tela com "Tentar de novo"
  até a pessoa tentar outra vez ou enviar outra mensagem, e o tamanho de letra
  dos ajustes vale também para as mensagens e para as Notas.
- O botão de marcar o dia anuncia o estado ("marcado" quando lido) junto do
  texto visível, num nó só.
- Leitor de tela na web: a árvore de semântica do Flutter liga na abertura
  (`SemanticsBinding.instance.ensureSemantics()` em `lib/main.dart`), sem
  depender do botão escondido "Enable accessibility". A saudação, "Leitura de
  hoje", o título do devocional e os títulos de cartão são cabeçalhos.
- Os chevrons de capítulo no rodapé do leitor existem só na web: nascem
  ligados no computador e desligados no navegador do celular, onde o deslize e
  a alça valem como no app. A folha de ajustes muda isso; ao esconder, o app
  avisa o que continua virando o capítulo.
