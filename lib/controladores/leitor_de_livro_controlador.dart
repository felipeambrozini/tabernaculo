import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../dados/estado.dart';
import '../dados/nuvem.dart';

/// A rolagem de um capítulo de livro: devolve o leitor ao ponto em que parou e
/// guarda o ponto novo quando o dedo para. Um controlador por capítulo aberto.
class LeitorDeLivroControlador {
  LeitorDeLivroControlador({
    required this.estado,
    required this.slug,
    required this.capitulo,
    this.consulta = false,
  });

  final Estado estado;
  final String slug;

  /// Índice do capítulo, a partir de 0.
  final int capitulo;

  /// O capítulo aberto como consulta (a rota `/consultar`): não
  /// grava posição, não volta à fração salva e não marca o capítulo como lido
  /// ao chegar ao fim. O livro continua com o progresso que já tinha.
  final bool consulta;

  final rolagem = ScrollController();

  bool _encerrado = false;

  /// Depois de terminar o livro este capítulo ainda existe por alguns quadros
  /// (a transição de tela), e uma rolagem que acabe nesse intervalo refaria a
  /// posição que `concluir` acabou de apagar. Encerrado, o controlador para de
  /// escrever.
  void encerrar() => _encerrado = true;

  /// Se [iniciar] espera a conta chegar (ver [_aoMudarConta]).
  bool _esperandoConta = false;

  /// Chamar depois do primeiro desenho: só então o texto tem altura. Volta ao
  /// ponto em que o capítulo foi deixado, e marca o capítulo como o atual do
  /// livro (é o que o "continuar" da estante lê). Sem conta nada é gravado, e
  /// o capítulo abre no começo.
  ///
  /// Aberto com a sessão ainda restaurando (o link direto para um capítulo),
  /// a conta chega depois do primeiro desenho: [iniciar] roda de novo nessa
  /// hora, em vez de deixar o capítulo sem posição até a próxima abertura.
  void iniciar() {
    if (_encerrado || consulta) return;
    if (!Nuvem.instancia.logado) {
      if (!_esperandoConta) {
        _esperandoConta = true;
        Nuvem.instancia.addListener(_aoMudarConta);
      }
      return;
    }
    _pararDeEsperar();
    final posicao = estado.leituraDeLivros.posicaoDe(slug);
    if (posicao?.capitulo == capitulo) {
      _rolarPara(posicao!.fracao);
    } else {
      estado.leituraDeLivros.registrarPosicao(slug, capitulo, 0);
    }
  }

  /// Guarda quanto do capítulo já foi rolado. Chamar quando a rolagem para.
  /// [folga] é a altura que o texto ganhou com as barras escondidas: a fração
  /// vale sempre em relação às barras à vista, que é como o capítulo reabre.
  void guardarPosicao({double folga = 0}) {
    if (_encerrado || consulta || !Nuvem.instancia.logado) return;
    estado.leituraDeLivros.registrarPosicao(
      slug,
      capitulo,
      _fracaoAtual(folga),
    );
  }

  double _fracaoAtual(double folga) {
    if (!rolagem.hasClients) return 0;
    final fim = rolagem.position.maxScrollExtent + folga;
    return fim <= 0 ? 0 : rolagem.offset / fim;
  }

  void _rolarPara(double fracao) {
    if (!rolagem.hasClients) return;
    final fim = rolagem.position.maxScrollExtent;
    rolagem.jumpTo(math.min(fracao * fim, fim));
  }

  void _aoMudarConta() {
    if (Nuvem.instancia.logado) iniciar();
  }

  void _pararDeEsperar() {
    if (!_esperandoConta) return;
    _esperandoConta = false;
    Nuvem.instancia.removeListener(_aoMudarConta);
  }

  void dispose() {
    _pararDeEsperar();
    rolagem.dispose();
  }
}
