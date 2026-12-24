import 'package:material_ui/material_ui.dart';

import '../dados/linha_do_tempo.dart';
import '../estilo/espacamento.dart';

/// Um marco da linha do tempo: a data, o título e o que houve, com o fio que
/// liga um marco ao outro à esquerda. O toque abre o capítulo que o conta.
class TabernaculoMarcoDaLinhaDoTempo extends StatelessWidget {
  const TabernaculoMarcoDaLinhaDoTempo({
    super.key,
    required this.marco,
    required this.aoAbrir,
    this.primeiro = false,
    this.ultimo = false,
  });

  final MarcoDaVida marco;
  final VoidCallback aoAbrir;

  /// O fio começa no primeiro ponto e termina no último.
  final bool primeiro;
  final bool ultimo;

  /// O centro do ponto, na altura da linha da data.
  static const _alturaDoPonto = 22.0;

  @override
  Widget build(BuildContext context) {
    final cor = Theme.of(context).colorScheme;
    final tema = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      child: InkWell(
        onTap: aoAbrir,
        borderRadius: BorderRadius.circular(12),
        child: Stack(
          children: [
            Positioned(
              left: 11,
              top: primeiro ? _alturaDoPonto : 0,
              bottom: ultimo ? null : 0,
              height: ultimo ? _alturaDoPonto : null,
              width: 2,
              child: ColoredBox(color: cor.outline),
            ),
            Positioned(
              left: 7,
              top: _alturaDoPonto - 5,
              child: Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: cor.primary,
                  shape: BoxShape.circle,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                TabernaculoEspacamento.sp32,
                TabernaculoEspacamento.sp12,
                TabernaculoEspacamento.sp8,
                TabernaculoEspacamento.sp12,
              ),
              child: SizedBox(
                width: double.infinity,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(marco.quando, style: tema.labelMedium),
                    const SizedBox(height: TabernaculoEspacamento.sp2),
                    Text(marco.titulo, style: tema.titleMedium),
                    const SizedBox(height: TabernaculoEspacamento.sp4),
                    Text(marco.texto, style: tema.bodyMedium),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
