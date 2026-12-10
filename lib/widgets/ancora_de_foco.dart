import 'package:material_ui/material_ui.dart';

/// O ponto de foco invisível de uma aba: é para ele que a troca de aba manda
/// o foco do teclado (ver `TabernaculoMoldura._irParaAba` em `lib/widgets/moldura.dart`). Antes o foco
/// caía no primeiro botão da tela, que ganhava o realce de foco sem ninguém
/// ter tocado nele (a lupa do Devocional, o título do capítulo na Bíblia).
///
/// Fora da ordem do Tab: quem navega pelo teclado começa no primeiro
/// controle de verdade. Uma tela com atalhos de teclado põe a sua dentro
/// deles (a Bíblia e o leitor de livro), para a tecla subir a partir daqui e passar por eles.
class TabernaculoAncoraDeFoco extends StatefulWidget {
  const TabernaculoAncoraDeFoco({super.key, required this.child});

  final Widget child;

  /// O nó da âncora em volta de [context], se houver. Para quem tira da tela
  /// o controle que tinha o foco (o cartão do plano concluído na Hoje) mandar
  /// o foco para cá, em vez de deixá-lo cair fora da tela.
  static FocusNode? noDe(BuildContext context) =>
      context.findAncestorStateOfType<_TabernaculoAncoraDeFocoState>()?._no;

  @override
  State<TabernaculoAncoraDeFoco> createState() =>
      _TabernaculoAncoraDeFocoState();
}

/// Tipo próprio para a troca de aba achar a âncora entre os nós de foco da
/// aba sem depender de rótulo de depuração.
class NoDeAncoraDeFoco extends FocusNode {
  NoDeAncoraDeFoco() : super(debugLabel: 'Âncora de foco', skipTraversal: true);
}

class _TabernaculoAncoraDeFocoState extends State<TabernaculoAncoraDeFoco> {
  final _no = NoDeAncoraDeFoco();

  @override
  void dispose() {
    _no.dispose();
    super.dispose();
  }

  // Sem semântica: a âncora não é um controle, e o leitor de tela anunciaria
  // um grupo vazio (ou a tela inteira) a cada troca de aba.
  @override
  Widget build(BuildContext context) =>
      Focus(focusNode: _no, includeSemantics: false, child: widget.child);
}
