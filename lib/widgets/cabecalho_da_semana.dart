import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../estilo/espacamento.dart';

/// O título de uma semana na lista de dias de um plano lido por semanas (ver
/// `PlanoDoUsuario.porSemanas`): "Semana 2" e, à direita, quantos dias dela
/// estão lidos. O check se marca sozinho quando todos os dias da semana estão
/// lidos; não é um botão, sai dos dias marcados.
class TabernaculoCabecalhoDaSemana extends StatelessWidget {
  const TabernaculoCabecalhoDaSemana({
    super.key,
    required this.semana,
    required this.diasLidos,
    required this.diasNaSemana,
  });

  final int semana;
  final int diasLidos;
  final int diasNaSemana;

  bool get completa => diasLidos >= diasNaSemana;

  @override
  Widget build(BuildContext context) {
    final cor = Theme.of(context).colorScheme;
    final tema = Theme.of(context).textTheme;
    final estado = completa
        ? 'Semana lida'
        : '$diasLidos de $diasNaSemana dias';
    return Semantics(
      header: true,
      label:
          'Semana $semana, ${completa ? 'lida' : '$diasLidos de $diasNaSemana dias lidos'}',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          TabernaculoEspacamento.sp4,
          TabernaculoEspacamento.sp14,
          TabernaculoEspacamento.sp4,
          TabernaculoEspacamento.sp2,
        ),
        // Wrap, não Row: com a fonte do sistema grande o estado desce para a
        // linha de baixo em vez de partir "Semana" ao meio ou estourar.
        child: Wrap(
          spacing: TabernaculoEspacamento.sp8,
          runSpacing: TabernaculoEspacamento.sp2,
          crossAxisAlignment: WrapCrossAlignment.center,
          alignment: WrapAlignment.spaceBetween,
          children: [
            Text(
              'Semana $semana',
              style: tema.titleMedium?.copyWith(
                color: completa ? cor.secondary : cor.primary,
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                FaIcon(
                  completa
                      ? FontAwesomeIcons.circleCheck
                      : FontAwesomeIcons.circle,
                  size: 14,
                  color: completa ? cor.secondary : cor.onSurfaceVariant,
                ),
                const SizedBox(width: TabernaculoEspacamento.sp8),
                Flexible(
                  child: Text(
                    estado,
                    style: tema.labelLarge?.copyWith(
                      color: completa ? cor.secondary : cor.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
