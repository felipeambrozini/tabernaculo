import 'package:material_ui/material_ui.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import 'movimento.dart';

/// A alça de arraste na borda esquerda do leitor (mobile): o gradiente e o
/// ícone indicam que deslizar horizontalmente troca de capítulo. O tooltip de
/// primeiro uso só some quando o gesto acontece de verdade (ver
/// `_passarCapituloComDesfazer`). Um toque nela não faz nada: quem desliza
/// usa a tela inteira como alvo, muito maior que os 48px mínimos.
class TabernaculoAlcaDeDeslize extends StatelessWidget {
  const TabernaculoAlcaDeDeslize({super.key, required this.primeiraVez});

  final bool primeiraVez;

  @override
  Widget build(BuildContext context) {
    final cor = Theme.of(context).colorScheme;
    // Depois de dispensado o gesto, a alça fica sutil (0.22) mas nunca some:
    // é o único lembrete persistente de que o gesto existe. Sem ela, o
    // deslize vira gesto invisível em aparelho sem chevrons.
    final alphaFundo = primeiraVez ? 0.12 : 0.06;
    return Positioned(
      left: 0,
      top: 0,
      bottom: 0,
      width: 24,
      // Só indício visual: leitor de tela troca de capítulo por outros caminhos
      // (ver `TelaBiblia`), e anunciar um deslize que ele não faz é ruído.
      child: ExcludeSemantics(
        child: Tooltip(
          message: 'Deslize para trocar capítulo',
          // Dispensado o gesto, a alça esmaece e encolhe em vez de trocar
          // de uma vez: o olho acompanha o indício ficando sutil.
          child: AnimatedContainer(
            duration: duracaoDoMovimento(context, 200),
            curve: Curves.easeOutCubic,
            width: 24,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [
                  cor.primary.withValues(alpha: alphaFundo),
                  Colors.transparent,
                ],
              ),
            ),
            child: Center(
              child: TweenAnimationBuilder<double>(
                tween: Tween(end: primeiraVez ? 1 : 0),
                duration: duracaoDoMovimento(context, 200),
                curve: Curves.easeOutCubic,
                builder: (context, t, _) => FaIcon(
                  FontAwesomeIcons.gripVertical,
                  size: 14 + 6 * t,
                  color: cor.primary.withValues(alpha: 0.22 + 0.28 * t),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
