import 'package:material_ui/material_ui.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';

import 'barras_ao_rolar.dart';

/// A [AppBar] usada em toda tela do app, com o botão de voltar em Font
/// Awesome em vez do `arrow_back` do Material.
///
/// O AppBar comum decide sozinho, a partir de `ModalRoute.canPop`, se mostra
/// esse botão — e quando mostra, usa sempre o ícone do Material, sem jeito
/// de trocar. Assumir a mesma decisão aqui é o único jeito de pôr o ícone
/// certo nela.
class TabernaculoAppBar extends StatelessWidget implements PreferredSizeWidget {
  const TabernaculoAppBar({
    super.key,
    required this.title,
    this.actions,
    this.bottom,
    this.voltarPara,
    this.esconderAoRolar = false,
  });

  final Widget title;
  final List<Widget>? actions;
  final PreferredSizeWidget? bottom;

  /// Para onde o voltar leva quando não há tela embaixo: a de uma rota que
  /// abre por cima das abas e chegou sozinha na pilha, pelo F5 ou por um link
  /// (ver `/ler` em `main.dart`). Sem ele, a tela ficaria sem voltar e sem a
  /// barra de baixo, um beco sem saída.
  final String? voltarPara;

  /// Some ao rolar o conteúdo para o fim e volta ao rolar para cima ou ao
  /// chegar ao fim, quando a tela está dentro de uma moldura com
  /// [EscopoDasBarras] (as abas Bíblia, Devocional e Biblioteca). Fora da
  /// moldura (rota `/ler`, por exemplo), a barra fica sempre à vista.
  final bool esconderAoRolar;

  @override
  Widget build(BuildContext context) {
    final podeVoltar = ModalRoute.of(context)?.canPop ?? false;
    final destino = voltarPara;
    final barra = AppBar(
      automaticallyImplyLeading: false,
      leading: podeVoltar || destino != null
          ? IconButton(
              // Sem tela embaixo, o botão não volta: vai para [voltarPara], e
              // o rótulo diz isso a quem usa leitor de tela.
              tooltip: podeVoltar || destino != '/hoje'
                  ? MaterialLocalizations.of(context).backButtonTooltip
                  : 'Ir para a Hoje',
              icon: const FaIcon(FontAwesomeIcons.arrowLeft),
              onPressed: () => podeVoltar || destino == null
                  ? Navigator.maybePop(context)
                  : context.go(destino),
            )
          : null,
      title: title,
      actions: actions,
      bottom: bottom,
    );
    final escopo = esconderAoRolar ? EscopoDasBarras.talvezDe(context) : null;
    if (escopo == null) return barra;
    // A barra sai por cima, recortada logo abaixo da área da status bar: essa
    // faixa fica sempre reservada, para o corpo não escorregar para baixo dos
    // relógios e do recorte da câmera quando a AppBar some. A barra só
    // desenhava ali o fundo, que é o mesmo da tela (ver tema.dart).
    final recorteTopo = MediaQuery.paddingOf(context).top;
    final altura = preferredSize.height;
    return MarcaDasBarras(
      child: AnimatedBuilder(
        animation: escopo.visivel,
        builder: (context, child) {
          final escondida = barrasEscondidas(escopo.visivel);
          final visivel = escopo.visivel.value.clamp(0.0, 1.0);
          return IgnorePointer(
            ignoring: escondida,
            child: ExcludeFocus(
              excluding: escondida,
              child: ExcludeSemantics(
                excluding: escondida,
                child: SizedBox(
                  height: recorteTopo + altura * visivel,
                  child: Padding(
                    padding: EdgeInsets.only(top: recorteTopo),
                    child: ClipRect(
                      child: OverflowBox(
                        alignment: Alignment.bottomCenter,
                        minHeight: altura,
                        maxHeight: altura,
                        // A SafeArea de dentro do AppBar não pode somar de
                        // novo o recorte que já está no Padding de cima.
                        child: MediaQuery.removePadding(
                          context: context,
                          removeTop: true,
                          child: child!,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
        child: barra,
      ),
    );
  }

  @override
  Size get preferredSize =>
      Size.fromHeight(kToolbarHeight + (bottom?.preferredSize.height ?? 0));
}
