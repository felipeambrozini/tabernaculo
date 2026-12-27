import 'package:material_ui/material_ui.dart';

import '../estilo/espacamento.dart';

/// Um trecho tocável dentro de uma fala: o "capítulo 4" das remissões aos
/// livros e o "Falar no WhatsApp" do fim da mensagem grátis. Sublinhado para
/// não depender só da cor para parecer clicável, e com padding vertical que
/// leva o alvo aos 48 dp mínimos, como a referência da epígrafe em
/// `citacao.dart`.
class TabernaculoLinkNoTexto extends StatelessWidget {
  const TabernaculoLinkNoTexto({
    super.key,
    required this.texto,
    required this.rotulo,
    required this.estilo,
    required this.aoAbrir,
  });

  final String texto;

  /// O que o leitor de tela anuncia no lugar de [texto].
  final String rotulo;
  final TextStyle? estilo;
  final VoidCallback aoAbrir;

  @override
  Widget build(BuildContext context) {
    // Nó próprio (`container`): dentro do WidgetSpan, sem ele o botão fundia
    // no texto do parágrafo e o leitor de tela anunciava a resposta inteira
    // como um botão só.
    return Semantics(
      container: true,
      button: true,
      label: rotulo,
      child: Material(
        // A caixa de citação desenha um fundo opaco por cima do Material do
        // Scaffold: sem este, o ripple e o realce de foco da web ficavam
        // escondidos atrás do pergaminho.
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(4),
          onTap: aoAbrir,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              vertical: TabernaculoEspacamento.sp14,
            ),
            child: ExcludeSemantics(
              child: Text(
                texto,
                style: estilo?.copyWith(decoration: TextDecoration.underline),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
