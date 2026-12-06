part of 'planos.dart';

/// Cada dia: (livro, capítulo, de versículo, até versículo) — versículos nulos
/// = capítulo inteiro.
const _diasDoPlanoDeJesus = <List<(String, int, int?, int?)>>[
  [('joao', 1, 1, 18), ('lucas', 1, null, null)],
  [
    ('mateus', 1, null, null),
    ('lucas', 2, 1, 38),
    ('mateus', 2, null, null),
    ('lucas', 2, 39, 52),
  ],
  [
    ('mateus', 3, null, null),
    ('marcos', 1, 1, 11),
    ('lucas', 3, 1, 23),
    ('joao', 1, 19, 34),
  ],
  [
    ('mateus', 4, 1, 11),
    ('marcos', 1, 12, 13),
    ('lucas', 4, 1, 13),
    ('joao', 1, 35, 51),
  ],
  [('joao', 2, null, null), ('joao', 3, null, null)],
  [
    ('joao', 4, null, null),
    ('mateus', 4, 12, 25),
    ('marcos', 1, 14, 39),
    ('lucas', 4, 14, 44),
  ],
  [
    ('mateus', 8, 1, 4),
    ('marcos', 1, 40, 45),
    ('lucas', 5, 1, 16),
    ('mateus', 9, 1, 17),
    ('marcos', 2, 1, 22),
    ('lucas', 5, 17, 39),
  ],
  [
    ('joao', 5, null, null),
    ('mateus', 12, 1, 21),
    ('marcos', 2, 23, 28),
    ('marcos', 3, 1, 12),
    ('lucas', 6, 1, 11),
  ],
  [
    ('mateus', 10, 1, 4),
    ('marcos', 3, 13, 19),
    ('lucas', 6, 12, 16),
    ('mateus', 5, null, null),
    ('mateus', 6, null, null),
    ('mateus', 7, null, null),
    ('lucas', 6, 17, 49),
  ],
  [
    ('mateus', 8, 5, 13),
    ('lucas', 7, 1, 17),
    ('mateus', 11, 2, 30),
    ('lucas', 7, 18, 50),
  ],
  [
    ('mateus', 12, 22, 50),
    ('marcos', 3, 20, 35),
    ('lucas', 8, 1, 21),
    ('mateus', 13, 1, 53),
    ('marcos', 4, 1, 34),
    ('lucas', 8, 4, 18),
  ],
  [
    ('mateus', 8, 18, 34),
    ('marcos', 4, 35, 41),
    ('marcos', 5, 1, 20),
    ('lucas', 8, 22, 39),
    ('mateus', 9, 18, 34),
    ('marcos', 5, 21, 43),
    ('lucas', 8, 40, 56),
  ],
  [
    ('mateus', 13, 54, 58),
    ('marcos', 6, 1, 6),
    ('mateus', 9, 35, 38),
    ('mateus', 10, null, null),
    ('marcos', 6, 7, 29),
    ('lucas', 9, 1, 9),
    ('mateus', 14, 1, 21),
    ('marcos', 6, 30, 44),
    ('lucas', 9, 10, 17),
    ('joao', 6, 1, 15),
  ],
  [
    ('mateus', 14, 22, 36),
    ('marcos', 6, 45, 56),
    ('joao', 6, 16, 71),
    ('mateus', 15, 1, 20),
    ('marcos', 7, 1, 23),
  ],
  [
    ('mateus', 15, 21, 39),
    ('marcos', 7, 24, 37),
    ('marcos', 8, 1, 10),
    ('mateus', 16, null, null),
    ('marcos', 8, 11, 38),
    ('marcos', 9, 1, 1),
    ('lucas', 9, 18, 27),
  ],
  [
    ('mateus', 17, null, null),
    ('marcos', 9, 2, 32),
    ('lucas', 9, 28, 45),
    ('mateus', 18, null, null),
    ('marcos', 9, 33, 50),
    ('lucas', 9, 46, 50),
  ],
  [
    ('joao', 7, null, null),
    ('joao', 8, null, null),
    ('joao', 9, null, null),
    ('joao', 10, 1, 21),
  ],
  [
    ('lucas', 9, 51, 62),
    ('lucas', 10, null, null),
    ('lucas', 11, null, null),
    ('lucas', 12, null, null),
  ],
  [
    ('lucas', 13, null, null),
    ('lucas', 14, null, null),
    ('lucas', 15, null, null),
    ('lucas', 16, null, null),
  ],
  [('joao', 10, 22, 42), ('joao', 11, null, null), ('lucas', 17, 11, 37)],
  [
    ('mateus', 19, null, null),
    ('marcos', 10, 1, 31),
    ('lucas', 18, 1, 30),
    ('mateus', 20, null, null),
    ('marcos', 10, 32, 52),
    ('lucas', 18, 31, 43),
    ('lucas', 19, 1, 27),
  ],
  [
    ('mateus', 26, 6, 13),
    ('marcos', 14, 3, 9),
    ('joao', 12, 1, 11),
    ('mateus', 21, 1, 17),
    ('marcos', 11, 1, 19),
    ('lucas', 19, 29, 48),
    ('joao', 12, 12, 19),
  ],
  [
    ('mateus', 21, 18, 46),
    ('mateus', 22, null, null),
    ('marcos', 11, 20, 33),
    ('marcos', 12, null, null),
    ('lucas', 20, null, null),
    ('lucas', 21, 1, 4),
  ],
  [
    ('mateus', 23, null, null),
    ('mateus', 24, null, null),
    ('mateus', 25, null, null),
    ('marcos', 13, null, null),
    ('lucas', 21, 5, 38),
  ],
  [
    ('mateus', 26, 1, 30),
    ('marcos', 14, 1, 26),
    ('lucas', 22, 1, 30),
    ('joao', 13, null, null),
  ],
  [
    ('joao', 14, null, null),
    ('joao', 15, null, null),
    ('joao', 16, null, null),
    ('joao', 17, null, null),
  ],
  [
    ('mateus', 26, 31, 56),
    ('marcos', 14, 27, 52),
    ('lucas', 22, 31, 53),
    ('joao', 18, 1, 11),
  ],
  [
    ('mateus', 26, 57, 75),
    ('mateus', 27, 1, 31),
    ('marcos', 14, 53, 72),
    ('marcos', 15, 1, 20),
    ('lucas', 22, 54, 71),
    ('lucas', 23, 1, 25),
    ('joao', 18, 12, 40),
    ('joao', 19, 1, 16),
  ],
  [
    ('mateus', 27, 32, 66),
    ('marcos', 15, 21, 47),
    ('lucas', 23, 26, 56),
    ('joao', 19, 17, 42),
  ],
  [
    ('mateus', 28, null, null),
    ('marcos', 16, null, null),
    ('lucas', 24, null, null),
    ('joao', 20, null, null),
    ('joao', 21, null, null),
  ],
];

/// Título e descrição de cada dia, na mesma ordem de [_diasDoPlanoDeJesus].
/// Uma lista paralela para os trechos acima ficarem como estavam (é a
/// harmonia que importa); um dia sem título derrubaria a leitura da lista, e
/// o teste do plano cobre os trinta.
const _titulosDoPlanoDeJesus = <({String titulo, String descricao})>[
  (
    titulo: 'O Verbo se fez carne',
    descricao:
        'João abre o Evangelho no Verbo que era Deus e se fez carne, e Lucas '
        'conta o anúncio do Precursor, o Magnificat e o nascimento de João '
        'Batista.',
  ),
  (
    titulo: 'O nascimento em Belém',
    descricao:
        'A genealogia e o nascimento de Jesus, os pastores, os magos, a fuga '
        'para o Egito e o menino no templo aos doze anos.',
  ),
  (
    titulo: 'O batismo no Jordão',
    descricao:
        'João prepara o caminho e batiza Jesus; o Pai o declara Filho amado, '
        'e João o aponta como o Cordeiro de Deus.',
  ),
  (
    titulo: 'A tentação no deserto',
    descricao:
        'Depois de quarenta dias de tentação, Jesus vence o adversário com a '
        'Escritura e chama os primeiros discípulos.',
  ),
  (
    titulo: 'As bodas de Caná',
    descricao:
        'O primeiro sinal em Caná, a purificação do templo e o encontro com '
        'Nicodemos, que ouve do novo nascimento e do amor de Deus pelo mundo.',
  ),
  (
    titulo: 'A samaritana junto ao poço',
    descricao:
        'Jesus fala com a mulher samaritana, cura o filho do oficial, é '
        'rejeitado em Nazaré e percorre a Galileia ensinando e curando.',
  ),
  (
    titulo: 'O leproso e o paralítico',
    descricao:
        'Jesus cura o leproso e o paralítico, perdoa pecados, chama Levi e '
        'responde por que come com pecadores.',
  ),
  (
    titulo: 'O paralítico de Betesda',
    descricao:
        'Jesus cura o homem que esperava junto ao tanque e defende o sábado '
        'como dia do bem, declarando-se Senhor dele.',
  ),
  (
    titulo: 'O Sermão do Monte',
    descricao:
        'Jesus escolhe os doze e ensina as bem-aventuranças, o Pai Nosso e o '
        'caminho da casa sobre a rocha.',
  ),
  (
    titulo: 'A fé do centurião',
    descricao:
        'A fé do centurião, a viúva de Naim e a pergunta de João Batista, '
        'respondida com os sinais do Reino e o convite ao jugo suave.',
  ),
  (
    titulo: 'O Reino em parábolas',
    descricao:
        'Diante da acusação de expulsar demônios por Belzebu, Jesus ensina o '
        'Reino com o semeador e as parábolas do campo.',
  ),
  (
    titulo: 'O mar acalmado',
    descricao:
        'Jesus acalma a tempestade, liberta o gadareno, levanta a filha de '
        'Jairo e cura a mulher que o toca.',
  ),
  (
    titulo: 'A multiplicação dos pães',
    descricao:
        'Em Nazaré não é recebido; envia os doze e alimenta cinco mil com '
        'cinco pães e dois peixes.',
  ),
  (
    titulo: 'O pão da vida',
    descricao:
        'Jesus anda sobre o mar, se declara o pão da vida e denuncia a '
        'tradição dos anciãos que esvazia o mandamento de Deus.',
  ),
  (
    titulo: 'A confissão de Pedro',
    descricao:
        'A mulher cananeia, a segunda multiplicação e a confissão de Pedro: '
        'tu és o Cristo; Jesus anuncia a cruz e a ressurreição.',
  ),
  (
    titulo: 'A transfiguração',
    descricao:
        'No monte, o rosto de Jesus brilha e o Pai manda ouvi-lo; descendo, '
        'ele ensina quem é o maior no Reino.',
  ),
  (
    titulo: 'A luz do mundo',
    descricao:
        'Na Festa dos Tabernáculos, Jesus se declara a luz, perdoa a mulher '
        'adúltera, abre os olhos do cego e se chama o bom pastor.',
  ),
  (
    titulo: 'O caminho para Jerusalém',
    descricao:
        'Jesus envia os setenta, conta o bom samaritano, ensina Marta e '
        'Maria, o Pai Nosso e o temor de Deus.',
  ),
  (
    titulo: 'As parábolas da misericórdia',
    descricao:
        'Jesus cura no sábado e conta a ovelha perdida, a dracma e o filho '
        'pródigo, com o banquete e o administrador fiel.',
  ),
  (
    titulo: 'A ressurreição de Lázaro',
    descricao:
        'Jesus se declara o bom pastor, ressuscita Lázaro após quatro dias e '
        'cura dez leprosos, dos quais só um volta para agradecer.',
  ),
  (
    titulo: 'Zaqueu e o jovem rico',
    descricao:
        'Jesus ensina sobre o casamento, abençoa as crianças, chama o jovem '
        'rico, conta os trabalhadores da última hora e salva Zaqueu.',
  ),
  (
    titulo: 'A entrada em Jerusalém',
    descricao:
        'Maria unge os pés de Jesus em Betânia; ele entra em Jerusalém como '
        'Rei humilde, purifica o templo e é aclamado pela multidão.',
  ),
  (
    titulo: 'As parábolas de juízo',
    descricao:
        'A figueira seca, a autoridade questionada, os vinhateiros, as vestes '
        'nupciais, o tributo a César e a oferta da viúva pobre.',
  ),
  (
    titulo: 'O Sermão Profético',
    descricao:
        'Jesus anuncia a ruína do templo e o fim dos tempos; as parábolas das '
        'dez virgens e dos talentos ensinam a vigiar.',
  ),
  (
    titulo: 'A Última Ceia',
    descricao:
        'Jesus institui a Ceia, lava os pés dos discípulos e dá o mandamento '
        'novo: amar uns aos outros como ele amou.',
  ),
  (
    titulo: 'A Oração Sacerdotal',
    descricao:
        'Jesus consola os discípulos, se apresenta como a videira verdadeira, '
        'promete o Consolador e ora por eles e pelo mundo.',
  ),
  (
    titulo: 'O Getsêmani',
    descricao:
        'No jardim Jesus agoniza em oração; Judas o entrega com um beijo, '
        'Pedro fere o servo e Jesus se entrega.',
  ),
  (
    titulo: 'O julgamento',
    descricao:
        'Pedro nega Jesus três vezes, o Sinédrio o condena e Pilatos, '
        'achando-o inocente, o entrega para ser crucificado.',
  ),
  (
    titulo: 'A cruz e o sepulcro',
    descricao:
        'No Gólgota Jesus morre entre dois ladrões, o véu do templo se rasga '
        'e ele é sepultado no túmulo de José de Arimateia.',
  ),
  (
    titulo: 'A ressurreição',
    descricao:
        'O túmulo está vazio; Jesus aparece a Maria, aos discípulos e a Tomé, '
        'come com eles e envia a sua igreja.',
  ),
];
