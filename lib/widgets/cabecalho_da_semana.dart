import 'package:material_ui/material_ui.dart';

import '../estilo/espacamento.dart';
import 'cartao.dart';
import 'marca_de_lido.dart';
import 'movimento.dart';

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
    // Completar a semana celebra uma vez, no gesto de marcar o último dia;
    // abrir o plano com a semana já lida não celebra.
    return TabernaculoCelebracaoAoConcluir(
      identidade: semana,
      concluido: completa,
      child: Semantics(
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
              AnimatedDefaultTextStyle(
                duration: duracaoDoMovimento(context, 250),
                curve: Curves.easeOutCubic,
                style:
                    tema.titleMedium?.copyWith(
                      color: completa ? cor.secondary : cor.primary,
                    ) ??
                    const TextStyle(),
                child: Text('Semana $semana'),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // A marca enche do metal ao completar, como no botão de
                  // marcar o dia; já completa ao abrir, aparece pronta.
                  IconTheme.merge(
                    data: IconThemeData(
                      color: completa ? cor.secondary : cor.onSurfaceVariant,
                    ),
                    child: TabernaculoMarcaDeLido(lido: completa),
                  ),
                  const SizedBox(width: TabernaculoEspacamento.sp8),
                  Flexible(
                    child: AnimatedDefaultTextStyle(
                      duration: duracaoDoMovimento(context, 250),
                      curve: Curves.easeOutCubic,
                      style:
                          tema.labelLarge?.copyWith(
                            color: completa
                                ? cor.secondary
                                : cor.onSurfaceVariant,
                          ) ??
                          const TextStyle(),
                      child: completa
                          ? const Text('Semana lida')
                          : TabernaculoNumeroQueConta(
                              valor: diasLidos,
                              formato: (v) => '$v de $diasNaSemana dias',
                            ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
