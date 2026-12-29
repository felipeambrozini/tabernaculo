/// A seção da Biblioteca dividida onde a obra mora: Livros, Revistas ou
/// Sermões. Só aparece com a Biblioteca dividida ligada (ver
/// `Recursos.bibliotecaDividida`); a estante de sempre ignora a seção.
enum SecaoDaBiblioteca {
  livros('Livros', 'livros'),
  revistas('Revistas', 'revista'),
  sermoes('Sermões', 'sermoes');

  const SecaoDaBiblioteca(this.nome, this.pasta);

  final String nome;

  /// A pasta da seção em `assets/biblioteca/`, onde mora o JSON da obra.
  final String pasta;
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
    this.secaoAnterior,
    this.textoEmIngles = false,
  });

  /// Nome da pasta da obra na seção ([pastaDoAsset]), do JSON único da
  /// transição e trecho da URL.
  final String slug;
  final String titulo;
  final String subtitulo;

  /// Caminho da capa em `assets/imagens/` (WebP, 450x600, como as outras). Sem
  /// o arquivo ainda, a capa tipográfica ocupa o lugar.
  final String capa;

  /// Número de capítulos da obra. 0 quando não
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

  /// A seção onde a obra morava antes de mudar de seção, quando mudou
  /// (*Sermões em Velas* e *Apenas uma Reunião de Oração* saíram de Livros
  /// para Sermões em 28/12/2026). Só o cache offline do áudio a usa: quem
  /// baixou os mp3 na pasta antiga continua contando, tocando e apagando
  /// junto, sem baixar de novo.
  final SecaoDaBiblioteca? secaoAnterior;

  /// Obra ainda sem tradução, lida pelo original em inglês enquanto ela
  /// não fecha: o texto mora no `_en` local, dividido na pasta da obra
  /// (`indice_en.json` mais `1_en.json`...) ou, antes da divisão, no
  /// `<pastaDoAsset>/<slug>_en.json` inteiro, arquivo de trabalho que
  /// nunca vai para o git nem para o pacote publicado (ver `.gitignore`,
  /// com a exceção dos divididos do *Tabernáculo Metropolitano*), e só
  /// abre atrás da Biblioteca dividida. Quando a tradução fechar, o
  /// texto final sem `_en` substitui o inglês e a obra passa para o
  /// catálogo como as outras.
  final bool textoEmIngles;

  /// O formato dividido vale para toda obra (decisão de 28/12/2026): um
  /// JSON por capítulo na pasta dela dentro da seção
  /// (`<pastaDoAsset>/<slug>/`), `indice.json` leve ao lado (título,
  /// metadados, `arquivo` e o `inicio` de cada capítulo) e um arquivo por
  /// capítulo sem zero à esquerda (`1.json`, `2.json`..., na ordem; na
  /// revista, uma pasta por ano, `1865/1.json`...). O `inicio` traz os 4
  /// primeiros parágrafos nos sermões, onde o filtro pelo livro da
  /// Bíblia precisa deles (texto-base), e só o primeiro nos livros
  /// comuns e na revista, para o
  /// índice continuar leve. Em inglês os arquivos levam `_en`
  /// (`indice_en.json`, `1_en.json`...) e ficam fora do git, como o `_en`
  /// inteiro, com a exceção dos divididos do *Tabernáculo Metropolitano*.
  /// Quem divide é `tools/biblioteca/dividir_biblioteca.py`, do menor
  /// para o maior; obra ainda não dividida continua lida do JSON único
  /// (`<slug>.json` ou `<slug>_en.json`), que é a queda da transição. O
  /// sumário e os filtros leem só o índice; o capítulo inteiro vem de
  /// `Biblioteca.capitulo`, um por vez.

  /// Onde a obra aparece na Biblioteca dividida.
  SecaoDaBiblioteca get secaoEfetiva =>
      secao ??
      (deSermoes ? SecaoDaBiblioteca.sermoes : SecaoDaBiblioteca.livros);

  /// A pasta da seção da obra: `assets/biblioteca/<seção>`, pela seção
  /// efetiva. Nela moram a pasta da obra dividida (`<slug>/`) e, na
  /// transição, o `<slug>.json` final e o `<slug>_en.json` local.
  String get pastaDoAsset => 'assets/biblioteca/${secaoEfetiva.pasta}';
}

/// Um capítulo de uma obra da Biblioteca. No JSON do livro
/// (o arquivo do capítulo na obra dividida, ou a lista `capitulos` do
/// JSON único da transição), cada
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
    this.arquivo,
  });

  factory CapituloDoLivro.doJson(Map<String, dynamic> json) => CapituloDoLivro(
    titulo: json['titulo'] as String,
    // No índice da obra dividida não há `paragrafos`, só `inicio` (os
    // primeiros parágrafos): o texto inteiro mora no arquivo do capítulo.
    paragrafos: [
      for (final p in (json['paragrafos'] ?? json['inicio']) as List)
        p as String,
    ],
    numero: json['numero'] as int?,
    ano: json['ano'] as int?,
    tema: json['tema'] as String?,
    arquivo: json['arquivo'] as String?,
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

  /// Na obra dividida, o nome do arquivo deste capítulo dentro da pasta
  /// da obra, sem zero à esquerda (`1.json`, `1_en.json`; na revista,
  /// `1865/1.json`, com a pasta do ano). Divisão antiga com zero
  /// (`0001_en.json`) continua aceita na leitura. Vindo do índice,
  /// [paragrafos] traz só o início; o capítulo inteiro é o arquivo. Nulo
  /// na obra ainda de um JSON só.
  final String? arquivo;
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
