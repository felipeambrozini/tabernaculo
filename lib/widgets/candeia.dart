import 'dart:math' as math;

import 'package:flutter/semantics.dart' show SemanticsRole;
import 'package:material_ui/material_ui.dart';

/// A espera de uma página inteira: a candeia do ícone do app, com a chama
/// tremulando. Com as animações reduzidas a chama fica parada.
///
/// Dentro de botão, campo ou linha de texto continua o anel do Material: em 20
/// px o desenho não se lê.
class TabernaculoCandeia extends StatefulWidget {
  const TabernaculoCandeia({super.key});

  @override
  State<TabernaculoCandeia> createState() => _TabernaculoCandeiaState();
}

class _TabernaculoCandeiaState extends State<TabernaculoCandeia>
    with SingleTickerProviderStateMixin {
  late final _tremor = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _tremor
        ..stop()
        ..value = 0;
    } else if (!_tremor.isAnimating) {
      _tremor.repeat();
    }
  }

  @override
  void dispose() {
    _tremor.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Carregando',
      role: SemanticsRole.loadingSpinner,
      child: RepaintBoundary(
        child: CustomPaint(
          size: const Size(34, 48),
          painter: _PintorDaCandeia(
            tremor: _tremor,
            cor: Theme.of(context).colorScheme.primary,
          ),
        ),
      ),
    );
  }
}

/// A chama e a lamparina de `_formas` (`tools/icones.py`), nas coordenadas do
/// ícone: mudou o desenho lá, mude aqui e no `web/index.html`.
class _PintorDaCandeia extends CustomPainter {
  _PintorDaCandeia({required this.tremor, required this.cor})
    : super(repaint: tremor);

  final Animation<double> tremor;
  final Color cor;

  static const _caixa = Rect.fromLTRB(466, 612, 558, 742);
  static const _pavio = Offset(512, 694);

  static final _chama = Path()
    ..moveTo(512, 612)
    ..quadraticBezierTo(476, 666, 512, 694)
    ..quadraticBezierTo(548, 666, 512, 612)
    ..close();

  static final _lamparina = Path()
    ..moveTo(466, 706)
    ..lineTo(558, 706)
    ..quadraticBezierTo(548, 740, 512, 742)
    ..quadraticBezierTo(476, 740, 466, 706)
    ..close();

  @override
  void paint(Canvas canvas, Size size) {
    final tinta = Paint()..color = cor;
    final onda = math.sin(tremor.value * 2 * math.pi);
    canvas
      ..scale(size.width / _caixa.width, size.height / _caixa.height)
      ..translate(-_caixa.left, -_caixa.top)
      ..drawPath(_lamparina, tinta)
      ..translate(_pavio.dx, _pavio.dy)
      ..scale(1 - onda * 0.05, 1 + onda * 0.06)
      ..translate(-_pavio.dx, -_pavio.dy)
      ..drawPath(_chama, tinta);
  }

  @override
  bool shouldRepaint(_PintorDaCandeia antigo) => antigo.cor != cor;
}
