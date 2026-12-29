import 'dart:async';

import 'package:flutter/foundation.dart';

import 'armazem_de_textos.dart';
import 'registro.dart';

/// Guarda no navegador os textos do app, para a web ler sem internet como o
/// app instalado.
///
/// A Bíblia, as introduções, os devocionais e o cronograma (cerca de 3 MB de
/// rede) baixam sozinhos depois da abertura. Os comentários e os livros da
/// Biblioteca, bem maiores, só quando a pessoa pede. O que falta é conferido a
/// cada abertura: uma versão nova do app troca os arquivos que mudaram, e eles
/// voltam a baixar.
class TextosOffline extends ChangeNotifier {
  TextosOffline(this._armazem);

  static final instancia = TextosOffline(criarArmazemDeTextos());

  /// Espera antes de baixar, para não disputar a rede com a primeira tela.
  static const _folgaDaAbertura = Duration(seconds: 5);

  // Os comentários moram dentro de `biblia/` (biblia/comentarios), mas
  // seguem a pedido: a pasta da Bíblia baixa sempre menos eles.
  static const _pastasDeSempre = ['biblia', 'devocionais', 'planos'];
  static const _pastasAPedido = ['biblia/comentarios', 'biblioteca'];

  final ArmazemDeTextos _armazem;

  Map<String, int> _deSempre = const {};
  Map<String, int> _aPedido = const {};
  final Set<String> _guardados = {};
  Future<void> Function(bool)? _aoMudarQuerTudo;
  bool _querTudo = false;
  bool _rodando = false;
  bool _falhou = false;

  /// Se há textos a guardar: só na web, com o service worker instalado.
  bool get suportado => _aPedido.isNotEmpty;

  bool get baseGuardada => _guardados.containsAll(_deSempre.keys);
  bool get tudoGuardado => _guardados.containsAll(_aPedido.keys);
  bool get temAPedido => _aPedido.keys.any(_guardados.contains);

  /// Se os comentários e livros estão baixando agora.
  bool get baixando => _rodando && _querTudo;

  /// O último pedido da pessoa parou por falta de rede ou de espaço.
  bool get falhou => _falhou && _querTudo;

  double get progresso =>
      _aPedido.keys.where(_guardados.contains).length / _aPedido.length;

  /// Quanto os comentários e livros que faltam ocupam depois de guardados.
  int get bytesQueFaltam => _aPedido.entries
      .where((texto) => !_guardados.contains(texto.key))
      .fold(0, (soma, texto) => soma + texto.value);

  /// [querTudo] é a escolha guardada da pessoa, e [aoMudarQuerTudo] a grava.
  Future<void> iniciar({
    required bool querTudo,
    required Future<void> Function(bool) aoMudarQuerTudo,
    Duration folga = _folgaDaAbertura,
  }) async {
    _querTudo = querTudo;
    _aoMudarQuerTudo = aoMudarQuerTudo;
    await Future<void>.delayed(folga);
    try {
      final build = await _armazem.listarDoBuild();
      _aPedido = _dasPastas(build, _pastasAPedido);
      _deSempre = _dasPastas(build, _pastasDeSempre)
        ..removeWhere((endereco, _) => _aPedido.containsKey(endereco));
      _guardados.addAll(
        await _armazem.guardados([..._deSempre.keys, ..._aPedido.keys]),
      );
    } catch (erro) {
      // Sem rede não há o que baixar; a próxima abertura confere de novo.
      Registro.traco('TextosOffline', 'sem a lista do build: $erro');
      return;
    }
    notifyListeners();
    await _baixarOQueFalta();
  }

  static Map<String, int> _dasPastas(
    Map<String, int> build,
    List<String> pastas,
  ) => {
    for (final MapEntry(key: endereco, value: bytes) in build.entries)
      if (pastas.any((p) => endereco.startsWith('assets/assets/$p/')))
        endereco: bytes,
  };

  /// Baixa também os comentários e os livros, agora e a cada versão nova.
  Future<void> baixarTudo() async {
    await _definirQuerTudo(true);
    // Sem esperar: no Firefox é uma pergunta à pessoa.
    unawaited(_armazem.pedirParaGuardar());
    await _baixarOQueFalta();
  }

  /// Para no próximo arquivo. O que já baixou fica.
  Future<void> parar() => _definirQuerTudo(false);

  /// Tira do navegador os comentários e os livros. O que a pessoa abrir depois
  /// volta a ser guardado, como sempre.
  Future<void> apagar() async {
    await _definirQuerTudo(false);
    await _armazem.apagar(_aPedido.keys);
    _guardados.removeAll(_aPedido.keys);
    notifyListeners();
  }

  Future<void> _definirQuerTudo(bool novo) async {
    _querTudo = novo;
    _falhou = false;
    notifyListeners();
    await _aoMudarQuerTudo?.call(novo);
  }

  /// Quantos arquivos baixam ao mesmo tempo. Com a Bíblia dividida por
  /// capítulo são mais de 1.200 arquivos pequenos: um de cada vez, cada
  /// um esperando a ida e volta da rede, o download de fundo levaria
  /// minutos a mais sem baixar um byte a mais.
  static const _aoMesmoTempo = 6;

  /// Em lotes de [_aoMesmoTempo], relendo [_querTudo] a cada arquivo que
  /// começa: quem pede os livros com a Bíblia ainda baixando entra na
  /// mesma fila, e [parar] não começa arquivo novo (os que já começaram
  /// terminam). A primeira falha também não começa arquivo novo.
  Future<void> _baixarOQueFalta() async {
    if (_rodando) return;
    _rodando = true;
    _falhou = false;
    notifyListeners();
    Object? falha;
    final emAndamento = <String>{};
    // São mais de 2.400 arquivos pequenos: avisar a cada um reconstrói quem
    // escuta (a folha de ajustes, com o progresso) milhares de vezes durante
    // o download de fundo. O progresso anda igual avisando duas vezes por
    // segundo; o fim avisa sempre, abaixo.
    var ultimoAviso = DateTime.now();
    Future<void> trabalhador() async {
      while (falha == null) {
        final endereco = _proximo(emAndamento);
        if (endereco == null) return;
        emAndamento.add(endereco);
        try {
          await _armazem.baixar(endereco);
          _guardados.add(endereco);
          final agora = DateTime.now();
          if (agora.difference(ultimoAviso) >=
              const Duration(milliseconds: 500)) {
            ultimoAviso = agora;
            notifyListeners();
          }
        } catch (erro) {
          falha ??= erro;
        } finally {
          emAndamento.remove(endereco);
        }
      }
    }

    await Future.wait([for (var i = 0; i < _aoMesmoTempo; i++) trabalhador()]);
    if (falha != null) {
      _falhou = true;
      Registro.traco('TextosOffline', 'parou: $falha');
    }
    _rodando = false;
    notifyListeners();
  }

  String? _proximo(Set<String> emAndamento) =>
      [..._deSempre.keys, if (_querTudo) ..._aPedido.keys]
          .where(
            (endereco) =>
                !_guardados.contains(endereco) &&
                !emAndamento.contains(endereco),
          )
          .firstOrNull;
}
