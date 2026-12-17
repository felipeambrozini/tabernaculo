/// Divide [texto] nos itens de uma lista que vem corrida dentro dele, para a
/// tela mostrar cada item na própria linha: "Ele concede quatro privilégios.
/// 1. Será salvo. ... 2. Entrará. ..." vira a introdução e um trecho por
/// item. Sem lista, devolve só o [texto].
///
/// A divisão é só da exibição: o parágrafo continua um só nos dados, então o
/// índice que guarda favorito, nota e progresso não muda.
///
/// Valem os marcadores `1.`, `1)`, `(1)` e `(1.)`, com o zero à esquerda das
/// Pedras Lisas (`03.`); os romanos `I.`, `I)` e `(I.)`; e as letras `a)` e
/// `(a)`. Para não pegar o que não é lista, o marcador só conta quando:
/// - abre o texto ou vem depois de um fim de frase (`.`, `!`, `?`, `:` ou
///   `;` e espaço), e esse fim de frase não é de abreviatura como "Vol.";
/// - é seguido de espaço e de uma palavra;
/// - forma, com outros do mesmo tipo, uma sequência de pelo menos dois
///   números seguidos que começa em 1 (ou no início do texto, quando o
///   parágrafo continua uma lista do anterior).
///
/// Assim "1 Coríntios 13:1." (sem fim de frase antes), "Salmo 23. O Senhor"
/// (nem fim de frase, nem sequência), o "I" de um texto em inglês e datas
/// ficam inteiros. Também fica inteira a enumeração em prosa, "(1) o arsenal;
/// (2) o exército; e (3) a força": o último item colado ao "e" mostra que a
/// lista é parte da frase, e dividi-la deixaria o fim pendurado.
List<String> itensDeLista(String texto) {
  final candidatos = <String, List<_Marcador>>{};
  for (final achado in _marcador.allMatches(texto)) {
    final marcador = _Marcador.de(achado, texto);
    if (marcador != null) {
      candidatos.putIfAbsent(marcador.tipo, () => []).add(marcador);
    }
  }

  final cortes = <int>{};
  for (final marcadores in candidatos.values) {
    final emFronteira = [
      for (final m in marcadores)
        if (m.emFronteira) m,
    ];
    final usados = <_Marcador>{};
    for (final inicio in emFronteira) {
      if (usados.contains(inicio)) continue;
      if (inicio.valor != 1 && inicio.posicao != 0) continue;
      final cadeia = [inicio];
      for (final m in emFronteira) {
        if (m.posicao > cadeia.last.posicao &&
            !usados.contains(m) &&
            m.valor == cadeia.last.valor + 1) {
          cadeia.add(m);
        }
      }
      if (cadeia.length < 2) continue;
      final ultimo = cadeia.last;
      final emProsa = marcadores.any(
        (m) =>
            m.posicao > ultimo.posicao &&
            m.valor == ultimo.valor + 1 &&
            _conjuncaoAntes.hasMatch(texto.substring(0, m.posicao)),
      );
      if (emProsa) continue;
      usados.addAll(cadeia);
      cortes.addAll(cadeia.map((m) => m.posicao));
    }
  }
  cortes.remove(0);
  if (cortes.isEmpty) return [texto];

  final itens = <String>[];
  var anterior = 0;
  for (final corte in cortes.toList()..sort()) {
    itens.add(texto.substring(anterior, corte).trimRight());
    anterior = corte;
  }
  itens.add(texto.substring(anterior));
  return itens;
}

/// O marcador com o que vem depois dele: grupo 1, entre parênteses (`(1)`,
/// `(1.)`, `(I.)`, `(a)`); grupo 2, número ou romano com `.` ou `)`; grupo 3,
/// letra com `)`. A letra com ponto fica de fora: "a." é artigo no meio da
/// frase.
final _marcador = RegExp(
  r'(?<=^|\s)'
  r'(?:\((\d{1,2}|[IVX]{1,5}|[a-z])\.?\)|(\d{1,2}|[IVX]{1,5})[.)]|([a-z])\))'
  r'''(?=\s+["\u{201C}«\u{2018}'(]?\p{L})''',
  unicode: true,
);

/// O "e"/"ou" logo antes de um marcador: o fim de uma enumeração em prosa.
final _conjuncaoAntes = RegExp(r'(?:^|\s)(?:e|ou)\s+$');

/// A palavra antes do fim de frase, para reconhecer abreviaturas. Número
/// conta como palavra: em "(v. 6.) 2." o que acaba a frase é o "6", não o "v".
final _palavraFinal = RegExp(r'([\p{L}\p{N}]+)[^\p{L}\p{N}]*$', unicode: true);

/// Abreviaturas que terminam em ponto e vêm antes de um número sem que a frase
/// tenha acabado: "Vol. I.", "cap. 2.", "nº 3.".
const _abreviaturas = {
  'vol', 'cap', 'art', 'liv', 'pt', 'p', 'pp', 'n', 'no', 'nº', 'cf', 'ed', //
  'sl', 'v', 'vv', 'fig', 'tomo', 'sec', 'séc',
};

const _romanos = {
  'I': 1, 'II': 2, 'III': 3, 'IV': 4, 'V': 5, 'VI': 6, 'VII': 7, 'VIII': 8, //
  'IX': 9, 'X': 10, 'XI': 11, 'XII': 12, 'XIII': 13, 'XIV': 14, 'XV': 15, //
  'XVI': 16, 'XVII': 17, 'XVIII': 18, 'XIX': 19, 'XX': 20,
};

class _Marcador {
  const _Marcador(this.posicao, this.tipo, this.valor, this.emFronteira);

  final int posicao;

  /// Forma e numeração juntas ("1." e "1)" são listas diferentes; "(1)" e
  /// "(1.)", a mesma): só marcadores do mesmo tipo formam uma sequência.
  final String tipo;
  final int valor;
  final bool emFronteira;

  static _Marcador? de(RegExpMatch achado, String texto) {
    final String forma;
    final String rotulo;
    if (achado.group(1) case final g?) {
      forma = '()';
      rotulo = g;
    } else if (achado.group(2) case final g?) {
      forma = achado.group(0)!.substring(g.length);
      rotulo = g;
    } else {
      forma = ')';
      rotulo = achado.group(3)!;
    }
    final (numeracao, valor) = switch (rotulo) {
      _ when int.tryParse(rotulo) != null => ('n', int.parse(rotulo)),
      _ when _romanos.containsKey(rotulo) => ('r', _romanos[rotulo]!),
      _ when rotulo.length == 1 && achado.group(2) == null => (
        'l',
        rotulo.codeUnitAt(0) - 'a'.codeUnitAt(0) + 1,
      ),
      _ => (null, 0),
    };
    if (numeracao == null) return null;
    return _Marcador(
      achado.start,
      '$forma$numeracao',
      valor,
      _emFronteira(texto, achado.start),
    );
  }

  /// Abre o texto ou vem depois de um fim de frase que não é abreviatura.
  static bool _emFronteira(String texto, int posicao) {
    if (posicao == 0) return true;
    var antes = texto.substring(0, posicao).trimRight();
    while (antes.isNotEmpty &&
        '"\u201D»\u2019\')'.contains(antes[antes.length - 1])) {
      antes = antes.substring(0, antes.length - 1);
    }
    if (antes.isEmpty || !'.!?:;'.contains(antes[antes.length - 1])) {
      return false;
    }
    final palavra = _palavraFinal.firstMatch(antes)?.group(1)?.toLowerCase();
    return !_abreviaturas.contains(palavra);
  }
}
