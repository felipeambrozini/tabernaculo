/// Um marco da vida de Spurgeon e o capítulo da *Autobiografia* que o conta.
class MarcoDaVida {
  const MarcoDaVida(this.quando, this.titulo, this.texto, this.capitulo);

  /// A data como a *Autobiografia* a dá: o dia, o mês, o ano ou o período.
  final String quando;
  final String titulo;
  final String texto;

  /// O capítulo em `assets/biblioteca/livros/autobiografia.json`, a partir de 1.
  final int capitulo;
}

/// Os marcos em ordem de data. Data e fato saem só da *Autobiografia* do app,
/// conferidos no capítulo; o que ela não data fica sem data (a infância em
/// Stambourne) ou com o período (o primeiro sermão, no tempo de Cambridge). O
/// nascimento abre o capítulo dos antepassados, mas a data vem da lápide, no
/// capítulo 106.
const linhaDoTempo = [
  MarcoDaVida(
    '19 de junho de 1834',
    'Nascimento em Kelvedon',
    'Nasce no condado de Essex, numa família de pregadores. O capítulo conta '
        'a história dos antepassados.',
    2,
  ),
  MarcoDaVida(
    'Infância',
    'A casa do avô em Stambourne',
    'Passa alguns dos primeiros anos na casa paroquial do avô, ministro na '
        'aldeia por mais de cinquenta anos.',
    3,
  ),
  MarcoDaVida(
    '1844',
    'A profecia do Sr. Knill',
    'Um missionário hospedado em Stambourne anuncia que o menino pregará às '
        'maiores congregações do mundo.',
    5,
  ),
  MarcoDaVida(
    '6 de janeiro de 1850',
    'Conversão em Colchester',
    'Entra numa capela dos metodistas primitivos, ouve a pregação de Isaías '
        '45:22 e crê.',
    11,
  ),
  MarcoDaVida(
    '3 de maio de 1850',
    'Batismo em Isleham',
    'É batizado no rio Lark, no dia do aniversário da mãe e a poucas semanas '
        'de completar dezesseis anos.',
    14,
  ),
  MarcoDaVida(
    '1850-1851',
    'Primeiro sermão, em Teversham',
    'Vai a uma casinha de colmo para acompanhar um pregador e descobre no '
        'caminho que o pregador é ele.',
    19,
  ),
  MarcoDaVida(
    'Outubro de 1851',
    'Waterbeach',
    'Prega pela primeira vez na aldeia que seria o seu primeiro pastorado.',
    21,
  ),
  MarcoDaVida(
    '18 de dezembro de 1853',
    'Primeiro domingo em New Park Street',
    'Prega de manhã e à noite na capela de Londres que o chamaria para '
        'pastor.',
    29,
  ),
  MarcoDaVida(
    '1854',
    'Pastor em Londres',
    'Começa o pastorado que duraria até a morte. Em pouco tempo a capela já '
        'não comporta a congregação.',
    32,
  ),
  MarcoDaVida(
    'Julho de 1855',
    'O Colégio dos Pastores',
    'T. W. Medhurst sai de Londres para se preparar para o ministério. Do '
        'cuidado com esse primeiro aluno nasce o Colégio.',
    46,
  ),
  MarcoDaVida(
    '8 de janeiro de 1856',
    'Casamento com Susannah Thompson',
    'Casam-se na Capela de New Park Street, numa terça-feira.',
    36,
  ),
  MarcoDaVida(
    '19 de outubro de 1856',
    'A catástrofe dos Surrey Gardens',
    'Gritos falsos de fogo espalham o pânico no Music Hall durante o culto, e '
        'sete pessoas morrem.',
    50,
  ),
  MarcoDaVida(
    '18 de março de 1861',
    'O Tabernáculo Metropolitano',
    'Mais de mil pessoas se reúnem no Tabernáculo às sete horas da manhã. Na '
        'semana seguinte ele prega ali o primeiro sermão.',
    60,
  ),
  MarcoDaVida(
    'Janeiro de 1867',
    'O Orfanato de Stockwell',
    'Compra-se o terreno do lar para crianças órfãs de pai, fundado com 20 '
        'mil libras doadas pela Sra. Hillyard.',
    71,
  ),
  MarcoDaVida(
    '19 de junho de 1884',
    'Jubileu',
    'Completa cinquenta anos, e a igreja comemora no Tabernáculo.',
    98,
  ),
  MarcoDaVida(
    '1887',
    'A controvérsia do Declínio',
    'Protesta contra o abandono da sã doutrina e se retira da União Batista.',
    99,
  ),
  MarcoDaVida(
    '7 de junho de 1891',
    'Último sermão no Tabernáculo',
    'Prega pela última vez na plataforma que ocupou por trinta anos.',
    105,
  ),
  MarcoDaVida(
    '31 de janeiro de 1892',
    'Morte em Mentone',
    'Morre no sul da França, numa noite de domingo.',
    106,
  ),
];
