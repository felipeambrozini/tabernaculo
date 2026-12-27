import 'dart:async';

import 'package:material_ui/material_ui.dart';

/// O deslize que passa de capítulo: a página acompanha o dedo, sai pelo lado
/// para onde ele foi, e a próxima entra pelo outro. Solto no meio do caminho,
/// ela volta ao lugar.
///
/// [aoPassar] troca o conteúdo de [child] (1 para o próximo, -1 para o
/// anterior) e muda [pagina]: a troca pode levar alguns quadros, e a próxima só
/// entra quando chega. Sem vizinho naquele lado ([temVizinho]), a página
/// resiste e volta, e [aoPassarDaBorda] diz que a pessoa tentou. Com as animações reduzidas ela não sai do lugar, e o gesto continua
/// valendo.
class TabernaculoPaginaQueVira extends StatefulWidget {
  const TabernaculoPaginaQueVira({
    super.key,
    required this.pagina,
    required this.temVizinho,
    required this.aoPassar,
    this.aoPassarDaBorda,
    required this.child,
  });

  /// O que está na página ("genesis/1", o índice do capítulo).
  final Object pagina;
  final bool Function(int passo) temVizinho;
  final ValueChanged<int> aoPassar;
  final ValueChanged<int>? aoPassarDaBorda;
  final Widget child;

  @override
  State<TabernaculoPaginaQueVira> createState() =>
      TabernaculoPaginaQueViraState();
}

class TabernaculoPaginaQueViraState extends State<TabernaculoPaginaQueVira>
    with SingleTickerProviderStateMixin {
  /// Troca pedida por botão, chevrons, teclado ou ação semântica: a página
  /// sai e a próxima entra do mesmo jeito que no deslize, mas quem troca o
  /// conteúdo é [aoTrocar] (anúncio, Desfazer e confirmações moram lá).
  void virar(int passo, ValueChanged<int> aoTrocar) {
    if (_saindo || !widget.temVizinho(passo)) return;
    _aoTrocarPendente = aoTrocar;
    unawaited(_virar(passo));
  }

  ValueChanged<int>? _aoTrocarPendente;

  /// Quanto a página está fora do lugar, em pixels.
  late final _desvio = AnimationController.unbounded(vsync: this, value: 0);

  /// Quanto o dedo andou desde que pegou a página.
  double _arrasto = 0;

  /// De onde a próxima página entra. Preenchido enquanto a atual sai: até a
  /// próxima chegar, o dedo não pega nenhuma.
  double? _entrada;

  bool get _saindo => _entrada != null;

  bool get _semAnimacoes => MediaQuery.disableAnimationsOf(context);

  @override
  void didUpdateWidget(TabernaculoPaginaQueVira oldWidget) {
    super.didUpdateWidget(oldWidget);
    final entrada = _entrada;
    if (entrada == null || oldWidget.pagina == widget.pagina) return;
    _entrada = null;
    _desvio.value = entrada;
    _voltar();
  }

  @override
  void dispose() {
    _desvio.dispose();
    super.dispose();
  }

  void _aoPegar(DragStartDetails _) {
    if (_saindo) return;
    _desvio.stop();
    _arrasto = _desvio.value;
  }

  void _aoArrastar(DragUpdateDetails detalhe) {
    if (_saindo) return;
    _arrasto += detalhe.delta.dx;
    if (_semAnimacoes) return;
    _desvio.value = widget.temVizinho(_arrasto < 0 ? 1 : -1)
        ? _arrasto
        : _arrasto / 4;
  }

  void _aoSoltar(DragEndDetails detalhe) {
    if (_saindo) return;
    final passo = _passoPedido(detalhe);
    if (passo != null && widget.temVizinho(passo)) {
      unawaited(_virar(passo));
      return;
    }
    _voltar();
    if (passo != null) widget.aoPassarDaBorda?.call(passo);
  }

  /// O corpo inteiro é um detector de arrasto horizontal em volta de uma lista
  /// vertical. Sem dominância clara, um flick horizontal durante a rolagem
  /// trocava de capítulo em silêncio: o horizontal precisa vencer o vertical
  /// por 2,5x. Sem velocidade, vale quem levou a página por mais de 40% da
  /// largura. Puxar de volta antes de soltar desiste.
  int? _passoPedido(DragEndDetails detalhe) {
    final passo = _arrasto < 0 ? 1 : -1;
    final horizontal = detalhe.primaryVelocity ?? 0;
    if (horizontal.abs() >= 250) {
      final vertical = detalhe.velocity.pixelsPerSecond.dy;
      if (vertical.abs() * 2.5 > horizontal.abs()) return null;
      return horizontal.sign == _arrasto.sign ? passo : null;
    }
    return _arrasto.abs() > context.size!.width * 0.4 ? passo : null;
  }

  void _voltar() {
    if (_desvio.value == 0) return;
    _desvio.animateTo(
      0,
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _virar(int passo) async {
    final aoTrocar = _aoTrocarPendente ?? widget.aoPassar;
    _aoTrocarPendente = null;
    if (_semAnimacoes) return aoTrocar(passo);
    final largura = context.size!.width;
    _entrada = passo * largura;
    await _desvio.animateTo(
      -passo * largura,
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOutCubic,
    );
    if (mounted) aoTrocar(passo);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      // O leitor de tela passa de capítulo pelas ações do leitor (ver
      // `TelaBiblia`): a rolagem horizontal dele não pode virar a página.
      excludeFromSemantics: true,
      onHorizontalDragStart: _aoPegar,
      onHorizontalDragUpdate: _aoArrastar,
      onHorizontalDragEnd: _aoSoltar,
      onHorizontalDragCancel: () {
        if (!_saindo) _voltar();
      },
      child: ClipRect(
        child: AnimatedBuilder(
          animation: _desvio,
          builder: (context, child) => Transform.translate(
            offset: Offset(_desvio.value, 0),
            child: child,
          ),
          child: RepaintBoundary(child: widget.child),
        ),
      ),
    );
  }
}
