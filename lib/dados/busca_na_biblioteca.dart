import 'biblioteca.dart';
import 'conteudo.dart';

/// Um parágrafo de um livro da Biblioteca em que o termo buscado aparece.
class AchadoDeLivro {
  const AchadoDeLivro({
    required this.slug,
    required this.obra,
    required this.capitulo,
    required this.tituloDoCapitulo,
    required this.paragrafo,
    required this.trecho,
  });

  final String slug;

  /// O título do livro.
  final String obra;

  /// O capítulo e o parágrafo contam a partir de 1, como na rota.
  final int capitulo;
  final String tituloDoCapitulo;
  final int paragrafo;

  /// O pedaço do parágrafo em volta do termo: há parágrafo de página inteira,
  /// e mostrado do começo o termo ficaria fora das linhas à vista.
  final String trecho;
}

/// Um livro ou mais não carregou (na web, quase sempre a rede): os achados que
/// já chegaram valem, mas a busca não passou pela estante inteira.
class BuscaIncompleta implements Exception {
  const BuscaIncompleta();
}

/// Busca [termo] no texto dos livros da Biblioteca, com as regras da busca na
/// Bíblia (`Conteudo.buscar`): três letras no mínimo, sem acento nem caixa, só
/// palavra inteira, e o teto de [Conteudo.limiteDeBusca].
///
/// Os livros somam dezenas de MB, então nada é baixado por antecipação: o
/// índice leve de cada obra diz os capítulos, e o texto de cada um só é
/// lido quando chega a vez dele, um capítulo por vez e sem ficar guardado
/// em memória (na obra ainda de um JSON só, o capítulo já vem inteiro no
/// índice da transição). A stream entrega um lote por livro, mesmo vazio:
/// é no lote que o cancelamento de uma busca velha faz efeito. No fim,
/// falha com [BuscaIncompleta] se algum livro ou capítulo não carregou.
Stream<List<AchadoDeLivro>> buscarNaBiblioteca(String termo) async* {
  final alvo = Conteudo.normalizar(termo.trim());
  if (alvo.length < 3) return;
  final expressao = _expressaoSemAcento(alvo);
  final folego = Stopwatch()..start();
  var total = 0;
  var incompleta = false;
  for (final obra in obrasDaBiblioteca) {
    final capitulos = await Biblioteca.instancia.capitulos(obra.slug);
    if (capitulos == null) {
      incompleta = true;
      // Sem isto a falha ficaria guardada: buscar de novo não tentaria ler, e
      // o livro abriria com erro mesmo depois de a rede voltar.
      Biblioteca.instancia.esquecer(obra.slug);
      yield const [];
      continue;
    }
    final lote = <AchadoDeLivro>[];
    livro:
    for (final (c, doIndice) in capitulos.indexed) {
      // No dividido o índice só traz o início: o capítulo inteiro vem do
      // arquivo dele, sem guardar, para a busca não ficar com a estante
      // inteira em memória.
      final capitulo = doIndice.arquivo == null
          ? doIndice
          : await Biblioteca.instancia.capitulo(
              obra.slug,
              c,
              guardarEmMemoria: false,
            );
      if (capitulo == null) {
        incompleta = true;
        continue;
      }
      for (final (p, paragrafo) in capitulo.paragrafos.indexed) {
        // Devolve a vez à interface por tempo gasto, e não por capítulo: o
        // navegador atrasa cada pausa em alguns milissegundos.
        if (folego.elapsedMilliseconds > 10) {
          await Future<void>.delayed(Duration.zero);
          folego.reset();
        }
        final acerto = expressao.firstMatch(paragrafo);
        if (acerto == null) continue;
        lote.add(
          AchadoDeLivro(
            slug: obra.slug,
            obra: obra.titulo,
            capitulo: c + 1,
            tituloDoCapitulo: capitulo.titulo,
            paragrafo: p + 1,
            trecho: _trechoEmVolta(paragrafo, acerto.end - acerto[1]!.length),
          ),
        );
        if (++total >= Conteudo.limiteDeBusca) break livro;
      }
    }
    yield lote;
    if (total >= Conteudo.limiteDeBusca) return;
  }
  if (incompleta) throw const BuscaIncompleta();
}

const _comAcento = {
  'a': 'aáàâãä',
  'e': 'eéèêë',
  'i': 'iíìîï',
  'o': 'oóòôõö',
  'u': 'uúùûü',
  'c': 'cç',
  'n': 'nñ',
};

/// Casa [alvo] (já normalizado) direto no texto com acento, no grupo 1. O
/// resultado é o de `Conteudo.regexDePalavra` no texto normalizado, sem pagar
/// a normalização dos 25 MB a cada busca nem guardar uma segunda cópia deles.
/// O limite antes da palavra é um grupo comum porque nem todo navegador aceita
/// olhar para trás numa expressão regular.
RegExp _expressaoSemAcento(String alvo) {
  final letra = '[\\w${_comAcento.values.join()}]';
  final naoLetra = '[^\\w${_comAcento.values.join()}]';
  final corpo = [
    for (final c in alvo.replaceAll(RegExp(r'\s+'), ' ').split(''))
      if (c == ' ')
        r'\s+'
      else if (_comAcento[c] case final variantes?)
        '[$variantes]'
      else
        RegExp.escape(c),
  ].join();
  return RegExp('(?:^|$naoLetra)($corpo)(?!$letra)', caseSensitive: false);
}

/// Umas cinco linhas de texto a partir de pouco antes de [inicio], cortadas
/// entre palavras.
String _trechoEmVolta(String paragrafo, int inicio) {
  // Pouco texto antes: com a letra no máximo cabem umas 65 letras no resultado.
  const antes = 40, tamanho = 400;
  var de = 0;
  if (inicio > antes) {
    final espaco = paragrafo.indexOf(RegExp(r'\s'), inicio - antes);
    if (espaco >= 0 && espaco < inicio) de = espaco + 1;
  }
  final ate = de + tamanho < paragrafo.length ? de + tamanho : null;
  return '${de > 0 ? '... ' : ''}'
      '${paragrafo.substring(de, ate).replaceAll('\n', ' ')}';
}
