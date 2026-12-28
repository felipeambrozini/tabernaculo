import 'conteudo.dart';
import 'modelos.dart';

/// A revista *A Espada e a Colher de Pedreiro* saiu de 1865 a 1892, e é
/// esse o intervalo do filtro por ano do sumário dela, mesmo enquanto só
/// os primeiros anos estiverem traduzidos: ano sem texto fica apagado na
/// folha, como livro da Bíblia sem sermão no filtro dos sermões.
const primeiroAnoDaRevista = 1865;
const ultimoAnoDaRevista = 1892;

/// Os anos da revista, do primeiro ao último.
List<int> get anosDaRevista => [
  for (var ano = primeiroAnoDaRevista; ano <= ultimoAnoDaRevista; ano++) ano,
];

/// Se o texto [capitulo] passa na busca por título e nos filtros por
/// [tema] e por [ano] do sumário da revista. Os três combinam: o que
/// sobra é a interseção. Filtro nulo e busca vazia não cortam nada.
bool textoDaRevistaPassa(
  CapituloDoLivro capitulo, {
  String busca = '',
  String? tema,
  int? ano,
}) {
  if (tema != null && capitulo.tema != tema) return false;
  if (ano != null && capitulo.ano != ano) return false;
  final alvo = Conteudo.normalizar(busca.trim());
  return alvo.isEmpty || Conteudo.normalizar(capitulo.titulo).contains(alvo);
}

/// Quantos textos de cada ano, contando só os que passam na busca e no
/// tema escolhido: a contagem da folha de anos já diz o que sobra ao
/// combinar os filtros, sem prometer lista vazia.
Map<int, int> contagemDaRevistaPorAno(
  List<CapituloDoLivro> capitulos, {
  String busca = '',
  String? tema,
}) {
  final contagem = <int, int>{};
  for (final capitulo in capitulos) {
    final ano = capitulo.ano;
    if (ano == null) continue;
    if (!textoDaRevistaPassa(capitulo, busca: busca, tema: tema)) continue;
    contagem[ano] = (contagem[ano] ?? 0) + 1;
  }
  return contagem;
}

/// Quantos textos de cada tema, contando só os que passam na busca e no
/// ano escolhido, pelo mesmo motivo de [contagemDaRevistaPorAno].
Map<String, int> contagemDaRevistaPorTema(
  List<CapituloDoLivro> capitulos, {
  String busca = '',
  int? ano,
}) {
  final contagem = <String, int>{};
  for (final capitulo in capitulos) {
    final tema = capitulo.tema;
    if (tema == null || tema.isEmpty) continue;
    if (!textoDaRevistaPassa(capitulo, busca: busca, ano: ano)) continue;
    contagem[tema] = (contagem[tema] ?? 0) + 1;
  }
  return contagem;
}

/// Os temas que os textos já traduzidos trazem, em ordem alfabética sem
/// acento: a lista nasce dos metadados, sem tema inventado no código.
List<String> temasDaRevista(List<CapituloDoLivro> capitulos) {
  final temas = <String>{
    for (final capitulo in capitulos)
      if (capitulo.tema != null && capitulo.tema!.isNotEmpty) capitulo.tema!,
  }.toList();
  temas.sort(
    (a, b) => Conteudo.normalizar(a).compareTo(Conteudo.normalizar(b)),
  );
  return temas;
}
