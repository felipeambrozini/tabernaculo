import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:material_ui/material_ui.dart';

/// O ícone do botão de marcar como lido: círculo vazio enquanto falta ler,
/// círculo com check depois. Ao marcar, o metal enche o círculo a partir do
/// centro e se desfaz deixando o check.
///
/// Só o gesto de marcar anima: o que já abre lido aparece pronto, e desmarcar
/// (ou reduzir animações) troca na hora.
class TabernaculoMarcaDeLido extends StatelessWidget {
  const TabernaculoMarcaDeLido({super.key, required this.lido});

  final bool lido;

  static const double _lado = 14;

  @override
  Widget build(BuildContext context) {
    final anima = lido && !MediaQuery.disableAnimationsOf(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(end: lido ? 1 : 0),
      duration: anima ? const Duration(milliseconds: 350) : Duration.zero,
      builder: (context, t, _) {
        final enche = Curves.easeOutCubic.transform((t * 2).clamp(0.0, 1.0));
        final desfaz = Curves.easeOutCubic.transform(
          (t * 2 - 1).clamp(0.0, 1.0),
        );
        return Stack(
          alignment: Alignment.center,
          children: [
            FaIcon(
              t < 0.5 ? FontAwesomeIcons.circle : FontAwesomeIcons.circleCheck,
              size: _lado,
            ),
            if (t > 0 && t < 1)
              Opacity(
                opacity: 1 - desfaz,
                child: Transform.scale(
                  scale: enche,
                  child: const FaIcon(
                    FontAwesomeIcons.solidCircle,
                    size: _lado,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
