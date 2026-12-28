/// Uma leitura de *O Intérprete* (um arquivo por dia em
/// `assets/devocionais/interprete/`, manhã e noite juntas): o
/// trecho bíblico do dia com os comentários de Spurgeon entre os versículos.
class LeituraDoInterprete {
  const LeituraDoInterprete({
    required this.titulo,
    required this.referencia,
    required this.blocos,
  });

  final String titulo;

  /// As passagens da leitura, cada uma com o nome do livro e separadas por
  /// ponto e vírgula: "Gênesis 1:1-5; João 1:1-14".
  final String referencia;

  /// O texto na ordem de leitura.
  final List<BlocoDoInterprete> blocos;

  List<String> get passagens => referencia.split('; ');
}

/// Um pedaço da leitura: um versículo, a Escritura na tradução do próprio
/// Spurgeon ou um comentário dele.
class BlocoDoInterprete {
  const BlocoDoInterprete({
    required this.texto,
    this.versiculo,
    this.ehComentario = false,
  });

  final String texto;

  /// Livro (slug), capítulo e número. Nulo no comentário e na Escritura que o
  /// livro imprime em tradução própria, sem numerar.
  final (String slug, int capitulo, int numero)? versiculo;

  final bool ehComentario;
}
