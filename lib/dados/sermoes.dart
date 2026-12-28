import 'conteudo.dart';
import 'modelos.dart';
import 'texto_base.dart';

/// A busca e os filtros do sumário de um livro de sermões com metadados
/// por capítulo, como os púlpitos: busca por nome ou por número do sermão
/// e filtros por tema, por livro da Bíblia do texto-base e por ano, todos
/// combináveis. Os metadados moram no JSON da obra, um por capítulo
/// (`numero`, `ano` e `tema`, ver [CapituloDoLivro]); livro de sermões sem
/// eles continua só com o filtro pelos 66 livros, como hoje.

/// Se algum capítulo traz metadado de sermão: é o que liga a busca e os
/// filtros por tema e ano no sumário.
bool temMetadadosDeSermoes(List<CapituloDoLivro> capitulos) => capitulos.any(
  (c) => c.numero != null || c.ano != null || (c.tema?.isNotEmpty ?? false),
);

/// Se o sermão [capitulo] passa na [busca] e nos filtros por [tema],
/// [ano] e [livroDaBiblia] (slug do livro do texto-base). Tudo combina: o
/// que sobra é a interseção. Filtro nulo e busca vazia não cortam nada.
///
/// A busca é por nome, sem acento nem caixa, como nas outras buscas do
/// app. Só dígitos, ela também procura pelo número do sermão: "35" acha o
/// sermão 35 e os 350 a 359, enquanto a pessoa digita o número inteiro.
bool sermaoPassa(
  CapituloDoLivro capitulo, {
  String busca = '',
  String? tema,
  int? ano,
  String? livroDaBiblia,
}) {
  if (tema != null && capitulo.tema != tema) return false;
  if (ano != null && capitulo.ano != ano) return false;
  if (livroDaBiblia != null &&
      livroDoTextoBase(capitulo)?.slug != livroDaBiblia) {
    return false;
  }
  final alvo = Conteudo.normalizar(busca.trim());
  if (alvo.isEmpty) return true;
  if (Conteudo.normalizar(capitulo.titulo).contains(alvo)) return true;
  final numero = capitulo.numero;
  return numero != null &&
      RegExp(r'^\d+$').hasMatch(alvo) &&
      '$numero'.startsWith(alvo);
}

/// Quantos sermões de cada tema, contando só os que passam na busca e nos
/// outros filtros: a contagem da folha já diz o que sobra ao combinar.
Map<String, int> contagemDeSermoesPorTema(
  List<CapituloDoLivro> capitulos, {
  String busca = '',
  int? ano,
  String? livroDaBiblia,
}) {
  final contagem = <String, int>{};
  for (final capitulo in capitulos) {
    final tema = capitulo.tema;
    if (tema == null || tema.isEmpty) continue;
    if (!sermaoPassa(
      capitulo,
      busca: busca,
      ano: ano,
      livroDaBiblia: livroDaBiblia,
    )) {
      continue;
    }
    contagem[tema] = (contagem[tema] ?? 0) + 1;
  }
  return contagem;
}

/// Quantos sermões de cada ano, pelo mesmo motivo de
/// [contagemDeSermoesPorTema].
Map<int, int> contagemDeSermoesPorAno(
  List<CapituloDoLivro> capitulos, {
  String busca = '',
  String? tema,
  String? livroDaBiblia,
}) {
  final contagem = <int, int>{};
  for (final capitulo in capitulos) {
    final ano = capitulo.ano;
    if (ano == null) continue;
    if (!sermaoPassa(
      capitulo,
      busca: busca,
      tema: tema,
      livroDaBiblia: livroDaBiblia,
    )) {
      continue;
    }
    contagem[ano] = (contagem[ano] ?? 0) + 1;
  }
  return contagem;
}

/// Quantos sermões com texto-base em cada livro da Bíblia, contando só os
/// que passam na busca e nos filtros por tema e ano: a folha dos 66 já
/// mostra o recorte combinado, sem prometer lista vazia.
Map<String, int> contagemDeSermoesPorLivroDaBiblia(
  List<CapituloDoLivro> capitulos, {
  String busca = '',
  String? tema,
  int? ano,
}) {
  final contagem = <String, int>{};
  for (final capitulo in capitulos) {
    if (!sermaoPassa(capitulo, busca: busca, tema: tema, ano: ano)) {
      continue;
    }
    final livro = livroDoTextoBase(capitulo);
    if (livro != null) contagem[livro.slug] = (contagem[livro.slug] ?? 0) + 1;
  }
  return contagem;
}

/// Os temas que os sermões já traduzidos trazem, em ordem alfabética sem
/// acento: a lista nasce dos metadados, sem tema inventado no código.
List<String> temasDosSermoes(List<CapituloDoLivro> capitulos) {
  final temas = <String>{
    for (final capitulo in capitulos)
      if (capitulo.tema != null && capitulo.tema!.isNotEmpty) capitulo.tema!,
  }.toList();
  temas.sort(
    (a, b) => Conteudo.normalizar(a).compareTo(Conteudo.normalizar(b)),
  );
  return temas;
}

/// Os anos que os sermões já traduzidos trazem, do primeiro ao último: o
/// intervalo nasce dos metadados, sem ano inventado no código.
List<int> anosDosSermoes(List<CapituloDoLivro> capitulos) {
  final anos = <int>{
    for (final capitulo in capitulos)
      if (capitulo.ano != null) capitulo.ano!,
  }.toList()..sort();
  return anos;
}
