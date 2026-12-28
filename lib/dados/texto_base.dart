import 'canon.dart';
import 'modelos.dart';

/// O livro da Bíblia do texto-base de um capítulo de sermões, ou `null`
/// quando o capítulo não traz texto-base identificável (prefácio, nota dos
/// editores).
///
/// Serve ao filtro do sumário dos livros de sermões
/// (`ObraDaBiblioteca.deSermoes`): Esboços de Sermões hoje, o Púlpito de New
/// Park Street e o Púlpito do Tabernáculo Metropolitano quando entrarem. O
/// texto-base mora nos primeiros parágrafos, nos formatos que os livros da
/// estante usam:
///
/// - abrindo o parágrafo: `Gênesis 19:15: "E ao raiar da manhã..."`;
/// - fechando a citação: `"Uma Estrela procederá de Jacó." (Números 24:17)`;
/// - livro de capítulo único, sem capítulo na referência: `3 João 2: ...`
///   e `Judas 24, 25: ...`.
///
/// Só os primeiros parágrafos contam: referência no meio do sermão é
/// citação, não texto-base.
Livro? livroDoTextoBase(CapituloDoLivro capitulo) {
  for (final paragrafo in capitulo.paragrafos.take(4)) {
    final livro = _noParagrafo(paragrafo);
    if (livro != null) return livro;
  }
  return null;
}

/// Quantos capítulos de [capitulos] têm texto-base em cada livro da Bíblia,
/// por slug. Livro sem nenhum não entra no mapa.
Map<String, int> contagemPorLivroDaBiblia(List<CapituloDoLivro> capitulos) {
  final contagem = <String, int>{};
  for (final capitulo in capitulos) {
    final livro = livroDoTextoBase(capitulo);
    if (livro != null) contagem[livro.slug] = (contagem[livro.slug] ?? 0) + 1;
  }
  return contagem;
}

/// Nome por extenso para o livro, com as grafias que os textos-base usam
/// fora do cânone: "Salmo 73:28" no singular, "Cantares" e "Oséias".
final _porNome = <String, Livro>{
  for (final livro in canon) livro.nome: livro,
  'Salmo': livroPorSlug('salmos')!,
  'Cantares': livroPorSlug('cantares')!,
  'Oséias': livroPorSlug('oseias')!,
  // Os nomes em inglês, na ordem do cânone: o texto-base dos púlpitos
  // ainda em inglês ("(Malachi 3:6)") filtra pelos mesmos 66 livros.
  for (var i = 0; i < canon.length; i++) _nomesEmIngles[i]: canon[i],
  'Psalm': livroPorSlug('salmos')!,
  'Song of Solomon': livroPorSlug('cantares')!,
  'Canticles': livroPorSlug('cantares')!,
  'Revelations': livroPorSlug('apocalipse')!,
};

/// Os 66 livros em inglês, na ordem de [canon].
const _nomesEmIngles = [
  'Genesis',
  'Exodus',
  'Leviticus',
  'Numbers',
  'Deuteronomy',
  'Joshua',
  'Judges',
  'Ruth',
  '1 Samuel',
  '2 Samuel',
  '1 Kings',
  '2 Kings',
  '1 Chronicles',
  '2 Chronicles',
  'Ezra',
  'Nehemiah',
  'Esther',
  'Job',
  'Psalms',
  'Proverbs',
  'Ecclesiastes',
  'Song of Songs',
  'Isaiah',
  'Jeremiah',
  'Lamentations',
  'Ezekiel',
  'Daniel',
  'Hosea',
  'Joel',
  'Amos',
  'Obadiah',
  'Jonah',
  'Micah',
  'Nahum',
  'Habakkuk',
  'Zephaniah',
  'Haggai',
  'Zechariah',
  'Malachi',
  'Matthew',
  'Mark',
  'Luke',
  'John',
  'Acts',
  'Romans',
  '1 Corinthians',
  '2 Corinthians',
  'Galatians',
  'Ephesians',
  'Philippians',
  'Colossians',
  '1 Thessalonians',
  '2 Thessalonians',
  '1 Timothy',
  '2 Timothy',
  'Titus',
  'Philemon',
  'Hebrews',
  'James',
  '1 Peter',
  '2 Peter',
  '1 John',
  '2 John',
  '3 John',
  'Jude',
  'Revelation',
];

/// A alternância dos nomes, do mais longo para o mais curto: "1 João" antes
/// de "João", para a referência não casar pela metade.
final _nomes = () {
  final ordenados = _porNome.keys.toList()
    ..sort((a, b) => b.length.compareTo(a.length));
  return ordenados.map(RegExp.escape).join('|');
}();

/// `Gênesis 19:15` em qualquer posição do trecho examinado.
final _referencia = RegExp('($_nomes) (\\d+):(\\d+)');

/// Livro de capítulo único citado só pelo versículo: `3 João 2:`, `Judas 24,`.
final _referenciaDeCapituloUnico = RegExp('($_nomes) (\\d+)[,:]');

Livro? _noParagrafo(String paragrafo) {
  // Abrindo o parágrafo, como nos Esboços de Sermões.
  final abertura = _referencia.matchAsPrefix(paragrafo);
  if (abertura != null) return _porNome[abertura[1]];
  final aberturaUnica = _referenciaDeCapituloUnico.matchAsPrefix(paragrafo);
  if (aberturaUnica != null) {
    final livro = _porNome[aberturaUnica[1]];
    if (livro != null && livro.capitulos == 1) return livro;
  }
  // Fechando a citação, entre parênteses ou colado ao fecho das aspas, no
  // fim do parágrafo: é onde o texto-base mora nos sermões pregados, que
  // abrem com a linha "Pregado..." e citam o texto logo abaixo.
  for (final trecho in _fechos(paragrafo)) {
    final achado = _referencia.firstMatch(trecho);
    if (achado != null) return _porNome[achado[1]];
  }
  return null;
}

/// Os trechos do fim do parágrafo onde uma referência pode fechar a
/// citação: dentro de parênteses no fim, ou depois do fecho das aspas.
Iterable<String> _fechos(String paragrafo) sync* {
  final parenteses = RegExp(r'\(([^()]*)\)\.?\s*$').firstMatch(paragrafo);
  if (parenteses != null) yield parenteses[1]!;
  final aspas = paragrafo.lastIndexOf('"');
  if (aspas >= 0 && aspas < paragrafo.length - 1) {
    yield paragrafo.substring(aspas + 1);
  }
}
