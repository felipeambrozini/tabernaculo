import 'package:material_ui/material_ui.dart';

import '../dados/conteudo.dart';
import '../estilo/espacamento.dart';
import 'movimento.dart';

/// A linha acima dos resultados da busca: quantos são e, enquanto a busca
/// corre, uma barra de esqueleto ao lado, sem indicador circular.
class TabernaculoContagemDeAchados extends StatelessWidget {
  const TabernaculoContagemDeAchados({
    super.key,
    required this.quantos,
    required this.buscando,
    this.comTeto = true,
  });

  final int quantos;
  final bool buscando;

  /// Se a busca para em [Conteudo.limiteDeBusca].
  final bool comTeto;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        // A busca para no teto e a lista fica cortada. Dizer só "300
        // resultados" faria parecer que são exatamente 300 na Bíblia
        // inteira, quando na verdade a contagem parou ali.
        Expanded(
          child: Semantics(
            liveRegion: true,
            // A contagem cruza com fade a cada lote que chega, em vez de o
            // número trocar seco; o que sai sai também da semântica, para o
            // leitor não ouvir os dois números.
            child: TabernaculoTroca(
              milissegundos: 180,
              deslocamento: Offset.zero,
              child: Text(
                comTeto && quantos >= Conteudo.limiteDeBusca
                    ? 'Primeiros ${Conteudo.limiteDeBusca} resultados; há mais'
                    : '$quantos ${quantos == 1 ? 'resultado' : 'resultados'}',
                key: ValueKey(quantos),
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ),
          ),
        ),
        const SizedBox(width: TabernaculoEspacamento.sp10),
        // O lugar da barra fica reservado: ela entra e sai com fade sem a
        // contagem andar para o lado.
        SizedBox(
          width: 36,
          height: 13,
          child: TabernaculoTroca(
            milissegundos: 150,
            deslocamento: Offset.zero,
            child: buscando
                ? Semantics(
                    key: ValueKey('buscando'),
                    label: 'Carregando',
                    child: TabernaculoEsqueleto(
                      linhas: 1,
                      alturaDaLinha: 8,
                      espaco: 0,
                    ),
                  )
                : const SizedBox.shrink(key: ValueKey('parado')),
          ),
        ),
      ],
    );
  }
}
