import 'package:material_ui/material_ui.dart';

import '../dados/planos.dart';
import '../estilo/espacamento.dart';
import 'movimento.dart';
import 'progresso_fino.dart';

class TabernaculoCabecalhoDoPlano extends StatelessWidget {
  const TabernaculoCabecalhoDoPlano({
    super.key,
    required this.plano,
    required this.lidos,
    required this.totalDeDias,
    this.semanasLidas,
  });

  final PlanoDoUsuario plano;
  final int lidos;
  final int totalDeDias;

  /// Quantas semanas estão completas, num plano lido por semanas (ver
  /// `PlanoDoUsuario.porSemanas`); nulo nos demais.
  final int? semanasLidas;

  @override
  Widget build(BuildContext context) {
    final cor = Theme.of(context).colorScheme;
    final tema = Theme.of(context).textTheme;
    final semanas = (plano.dias + diasPorSemana - 1) ~/ diasPorSemana;
    final semanasLidas = this.semanasLidas;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(TabernaculoEspacamento.sp16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              listaDosLivrosDoPlano(plano.livros, origem: plano.origem),
              style: tema.titleMedium,
            ),
            const SizedBox(height: TabernaculoEspacamento.sp4),
            Text(
              [
                if (semanasLidas != null) '$semanas semanas',
                '${plano.dias} dias',
                '${plano.totalDeCapitulos} capítulos',
              ].join(' · '),
              style: tema.bodySmall?.copyWith(color: cor.onSurfaceVariant),
            ),
            const SizedBox(height: TabernaculoEspacamento.sp12),
            Wrap(
              spacing: TabernaculoEspacamento.sp6,
              children: [
                TabernaculoNumeroQueConta(
                  valor: lidos,
                  formato: (v) => '$v de $totalDeDias dias lidos',
                  estilo: tema.labelMedium,
                ),
                if (semanasLidas != null) ...[
                  Text('·', style: tema.labelMedium),
                  TabernaculoNumeroQueConta(
                    valor: semanasLidas,
                    formato: (v) => '$v de $semanas semanas lidas',
                    estilo: tema.labelMedium,
                  ),
                ],
              ],
            ),
            const SizedBox(height: TabernaculoEspacamento.sp6),
            TabernaculoProgressoFino(
              valor: totalDeDias == 0 ? 0 : lidos / totalDeDias,
            ),
          ],
        ),
      ),
    );
  }
}
