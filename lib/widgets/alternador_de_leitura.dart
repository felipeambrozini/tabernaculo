import 'package:material_ui/material_ui.dart';

import '../dados/config_admin.dart';
import '../estilo/espacamento.dart';
import '../telas/devocional.dart';
import 'movimento.dart';

/// Chips e não SegmentedButton: o SegmentedButton iguala a largura de todos os
/// segmentos à do maior, então três vezes "Promessas de Deus" nunca cabe num
/// celular e o rótulo aparecia cortado. Cada chip se dimensiona pelo próprio
/// texto, e o Wrap passa para uma segunda linha em telas muito estreitas em
/// vez de cortar.
class TabernaculoAlternadorDeLeitura extends StatelessWidget {
  const TabernaculoAlternadorDeLeitura({
    super.key,
    required this.atual,
    required this.ao,
  });

  final Leitura atual;
  final ValueChanged<Leitura> ao;

  @override
  Widget build(BuildContext context) {
    // Só as leituras ligadas no painel admin viram chip: sem ouvir a
    // configuração, desligar uma leitura deixava o chip à vista. Com uma só
    // (ou nenhuma) ligada, o alternador não tem o que alternar e some.
    return ListenableBuilder(
      listenable: ConfigAdmin.instancia,
      builder: (context, _) {
        final ativas = [
          for (final l in Leitura.values)
            if (leituraAtiva(l)) l,
        ];
        // Ligar ou desligar uma leitura no painel cresce e recolhe o
        // alternador com altura animada, sem empurrar o texto de uma vez.
        return TabernaculoAltura(
          milissegundos: 200,
          child: ativas.length <= 1
              ? const SizedBox.shrink(key: ValueKey('sem-alternador'))
              : Wrap(
                  key: ValueKey(
                    'alternador-${ativas.map((l) => l.name).join('-')}',
                  ),
                  alignment: WrapAlignment.center,
                  spacing: TabernaculoEspacamento.sp8,
                  runSpacing: TabernaculoEspacamento.sp8,
                  children: [
                    for (final l in ativas)
                      ChoiceChip(
                        label: Text(l.rotulo, maxLines: 1),
                        selected: l == atual,
                        onSelected: (_) => ao(l),
                      ),
                  ],
                ),
        );
      },
    );
  }
}
