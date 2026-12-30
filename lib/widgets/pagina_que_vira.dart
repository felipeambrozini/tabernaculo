import 'package:material_ui/material_ui.dart';

/// O deslize que passa de capítulo: só deslizar, sem mexer na página.
/// Ela fica parada sob o dedo, como na Biblioteca, e o capítulo troca
/// ao soltar.
///
/// [aoPassar] troca o conteúdo de [child] (1 para o próximo, -1 para o
/// anterior). Sem vizinho naquele lado ([temVizinho]), nada troca, e
/// [aoPassarDaBorda] diz que a pessoa tentou sair pela borda.
class TabernaculoPaginaQueVira extends StatefulWidget {
  const TabernaculoPaginaQueVira({
    super.key,
    required this.temVizinho,
    required this.aoPassar,
    this.aoPassarDaBorda,
    required this.child,
  });

  final bool Function(int passo) temVizinho;
  final ValueChanged<int> aoPassar;
  final ValueChanged<int>? aoPassarDaBorda;
  final Widget child;

  @override
  State<TabernaculoPaginaQueVira> createState() =>
      TabernaculoPaginaQueViraState();
}

class TabernaculoPaginaQueViraState extends State<TabernaculoPaginaQueVira> {
  /// Troca pedida por botão, chevrons, teclado ou ação semântica: troca
  /// na hora, como no deslize, mas quem troca o conteúdo é [aoTrocar]
  /// (anúncio, Desfazer e confirmações moram lá).
  void virar(int passo, ValueChanged<int> aoTrocar) {
    if (!widget.temVizinho(passo)) return;
    aoTrocar(passo);
  }

  /// Quanto o dedo andou desde que pegou a página. A página não sai do
  /// lugar: o arrasto só é medido para decidir a troca ao soltar.
  double _arrasto = 0;

  void _aoPegar(DragStartDetails _) => _arrasto = 0;

  void _aoArrastar(DragUpdateDetails detalhe) => _arrasto += detalhe.delta.dx;

  void _aoSoltar(DragEndDetails detalhe) {
    final passo = _passoPedido(detalhe);
    _arrasto = 0;
    if (passo == null) return;
    if (widget.temVizinho(passo)) {
      widget.aoPassar(passo);
    } else {
      widget.aoPassarDaBorda?.call(passo);
    }
  }

  /// O corpo inteiro é um detector de arrasto horizontal em volta de uma
  /// lista vertical. Sem dominância clara, um flick horizontal durante a
  /// rolagem trocava de capítulo em silêncio: o horizontal precisa vencer
  /// o vertical por 2,5x. Sem velocidade, vale quem deslizou por mais de
  /// 40% da largura. Puxar de volta antes de soltar desiste.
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

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      // O leitor de tela passa de capítulo pelas ações do leitor (ver
      // `TelaBiblia`): a rolagem horizontal dele não pode virar a página.
      excludeFromSemantics: true,
      onHorizontalDragStart: _aoPegar,
      onHorizontalDragUpdate: _aoArrastar,
      onHorizontalDragEnd: _aoSoltar,
      onHorizontalDragCancel: () => _arrasto = 0,
      child: widget.child,
    );
  }
}
