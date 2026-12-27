import 'package:material_ui/material_ui.dart';

import '../dados/estado.dart';
import '../dados/linha_do_tempo.dart';
import '../estilo/espacamento.dart';
import '../funcoes/abrir_na_biblioteca.dart';
import '../widgets/widgets.dart';

/// A vida de Spurgeon em marcos, cada um com o capítulo da *Autobiografia* que
/// o conta.
class TelaLinhaDoTempo extends StatelessWidget {
  const TelaLinhaDoTempo({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: TabernaculoAppBar(
        title: const Text('Linha do tempo'),
        actions: [
          TabernaculoBotaoDeAjustes(estado: EscopoDoEstado.de(context)),
        ],
      ),
      body: TabernaculoLarguraDeLeitura(
        child: ListView.builder(
          padding: const EdgeInsets.fromLTRB(
            TabernaculoEspacamento.sp16,
            TabernaculoEspacamento.sp8,
            TabernaculoEspacamento.sp16,
            TabernaculoEspacamento.sp32,
          ),
          itemCount: linhaDoTempo.length + 1,
          itemBuilder: (context, i) {
            if (i == 0) {
              return Padding(
                padding: const EdgeInsets.only(
                  bottom: TabernaculoEspacamento.sp12,
                ),
                child: Text.rich(
                  const TextSpan(
                    text: 'Toque num marco para ler o capítulo da ',
                    children: [
                      TextSpan(
                        text: 'Autobiografia',
                        style: TextStyle(fontStyle: FontStyle.italic),
                      ),
                    ],
                  ),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              );
            }
            final marco = linhaDoTempo[i - 1];
            final item = TabernaculoMarcoDaLinhaDoTempo(
              marco: marco,
              primeiro: i == 1,
              ultimo: i == linhaDoTempo.length,
              aoAbrir: () =>
                  abrirNaBiblioteca(context, 'autobiografia', marco.capitulo),
            );
            return i <= 8
                ? TabernaculoEntrada(
                    chaveDeEntrada: 'linha-do-tempo-${marco.capitulo}',
                    indice: i - 1,
                    child: item,
                  )
                : item;
          },
        ),
      ),
    );
  }
}
