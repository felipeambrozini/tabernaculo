/// A seção da Biblioteca dividida onde a obra mora: Livros, Revistas ou
/// Sermões. Só aparece com a Biblioteca dividida ligada (ver
/// `Recursos.bibliotecaDividida`); a estante de sempre ignora a seção.
enum SecaoDaBiblioteca {
  livros('Livros'),
  revistas('Revistas'),
  sermoes('Sermões');

  const SecaoDaBiblioteca(this.nome);

  final String nome;
}

/// Um livro de Spurgeon da biblioteca. Distinto do `Livro` do canon (os 66
/// livros da Bíblia): aqui é uma obra traduzida, lida por capítulo.
class ObraDaBiblioteca {
  const ObraDaBiblioteca({
    required this.slug,
    required this.titulo,
    required this.subtitulo,
    required this.capa,
    this.totalDeCapitulos = 0,
    this.deSermoes = false,
    this.secao,
    this.textoEmIngles = false,
  });

  /// Nome do arquivo em `assets/livros/` e trecho da URL.
  final String slug;
  final String titulo;
  final String subtitulo;

  /// Caminho da capa em `assets/imagens/` (WebP, 450x600, como as outras). Sem
  /// o arquivo ainda, a capa tipográfica ocupa o lugar.
  final String capa;

  /// Número de capítulos no asset `assets/livros/<slug>.json`. 0 quando não
  /// declarado; quem precisa do total carrega os capítulos por `Biblioteca`.
  final int totalDeCapitulos;

  /// Livro de sermões com texto-base identificável em cada capítulo: o
  /// sumário ganha o filtro pelos 66 livros da Bíblia (ver
  /// `livroDoTextoBase`). Declarar aqui é o que basta para um livro novo de
  /// sermões, como os Púlpitos, nascer com o filtro.
  final bool deSermoes;

  /// A seção declarada na Biblioteca dividida. Nula vale o padrão de
  /// [secaoEfetiva]: sermões para [deSermoes], livros para o resto. A
  /// revista declara [SecaoDaBiblioteca.revistas] aqui.
  final SecaoDaBiblioteca? secao;

  /// Obra ainda sem tradução, lida pelo original em inglês enquanto ela
  /// não fecha: o texto mora em `assets/livros/<slug>_en.json`, arquivo
  /// local de trabalho que nunca vai para o git nem para o pacote
  /// publicado (ver `.gitignore`), e só abre atrás da Biblioteca dividida.
  /// Quando a tradução fechar, o `<slug>.json` final substitui o `_en` e
  /// a obra passa para o catálogo como as outras.
  final bool textoEmIngles;

  /// Onde a obra aparece na Biblioteca dividida.
  SecaoDaBiblioteca get secaoEfetiva =>
      secao ??
      (deSermoes ? SecaoDaBiblioteca.sermoes : SecaoDaBiblioteca.livros);
}

/// Um capítulo de uma obra da Biblioteca. No JSON do livro
/// (`assets/livros/<slug>.json`, lista `capitulos`), cada capítulo traz
/// `titulo` e `paragrafos`. A revista *A Espada e a Colher de Pedreiro*
/// traz também os metadados do texto, um por capítulo:
///
/// ```json
/// {"titulo": "...", "ano": 1865, "tema": "Oração", "paragrafos": ["..."]}
/// ```
///
/// `ano` é o ano da revista em que o texto saiu (1865 a 1892) e `tema` é
/// o tema do texto, um só por texto, como nomeia quem traduz. São eles que
/// alimentam os filtros por ano e por tema do sumário da revista (ver
/// `filtro_da_revista.dart`). Nos outros livros os dois ficam nulos e nada
/// muda.
class CapituloDoLivro {
  const CapituloDoLivro({
    required this.titulo,
    required this.paragrafos,
    this.numero,
    this.ano,
    this.tema,
  });

  factory CapituloDoLivro.doJson(Map<String, dynamic> json) => CapituloDoLivro(
    titulo: json['titulo'] as String,
    paragrafos: [for (final p in json['paragrafos'] as List) p as String],
    numero: json['numero'] as int?,
    ano: json['ano'] as int?,
    tema: json['tema'] as String?,
  );

  final String titulo;
  final List<String> paragrafos;

  /// Número do sermão na coleção, nos púlpitos. Nulo nos outros livros.
  final int? numero;

  /// Ano de publicação do texto, na revista e nos púlpitos. Nulo nos
  /// outros livros.
  final int? ano;

  /// Tema do texto, na revista e nos púlpitos. Nulo nos outros livros.
  final String? tema;
}

/// Onde a leitura de um livro parou: o capítulo (a partir de 0) e quanto dele
/// já foi rolado, de 0 a 1. Fração e não parágrafo porque o tamanho da letra
/// muda a altura do texto, e a fração continua apontando para o mesmo ponto.
///
/// [em] é o momento do registro (milissegundos desde 1970): ordena os livros em
/// leitura e decide, na fusão com a nuvem, qual aparelho leu por último.
class PosicaoNoLivro {
  const PosicaoNoLivro({
    required this.capitulo,
    required this.fracao,
    this.em = 0,
  });

  factory PosicaoNoLivro.doJson(Map<String, dynamic> json) => PosicaoNoLivro(
    capitulo: json['capitulo'] as int,
    fracao: (json['fracao'] as num).toDouble().clamp(0.0, 1.0),
    em: json['em'] as int? ?? 0,
  );

  final int capitulo;
  final double fracao;
  final int em;

  Map<String, dynamic> paraJson() => {
    'capitulo': capitulo,
    'fracao': fracao,
    'em': em,
  };
}

/// Parágrafo grifado pelo usuário, com nota opcional. Por parágrafo inteiro:
/// grifar um trecho exato pediria posições dentro do texto, que o tamanho da
/// letra e as correções de tradução deslocariam.
class DestaqueDeLivro {
  const DestaqueDeLivro({
    required this.slug,
    required this.capitulo,
    required this.paragrafo,
    this.nota = '',
    this.em = 0,
  });

  factory DestaqueDeLivro.doJson(Map<String, dynamic> json) => DestaqueDeLivro(
    slug: json['slug'] as String,
    capitulo: json['capitulo'] as int,
    paragrafo: json['paragrafo'] as int,
    nota: json['nota'] as String? ?? '',
    em: json['em'] as int? ?? 0,
  );

  final String slug;
  final int capitulo;
  final int paragrafo;
  final String nota;

  /// Momento da última mudança, para a fusão com a nuvem ficar com o mais novo.
  final int em;

  /// Identidade estável usada como chave de armazenamento.
  String get chave => '$slug/$capitulo/$paragrafo';

  Map<String, dynamic> paraJson() => {
    'slug': slug,
    'capitulo': capitulo,
    'paragrafo': paragrafo,
    'nota': nota,
    'em': em,
  };

  DestaqueDeLivro comNota(String novaNota, int novoEm) => DestaqueDeLivro(
    slug: slug,
    capitulo: capitulo,
    paragrafo: paragrafo,
    nota: novaNota,
    em: novoEm,
  );
}
