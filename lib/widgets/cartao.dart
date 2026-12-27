import 'package:material_ui/material_ui.dart';

import '../estilo/espacamento.dart';
import 'movimento.dart';

/// Cartão com título em Cinzel na cor do tema. Repete em quase toda tela.
class TabernaculoCartao extends StatelessWidget {
  const TabernaculoCartao({
    super.key,
    this.titulo,
    this.acessorio,
    required this.child,
    this.padding = const EdgeInsets.all(TabernaculoEspacamento.sp16),
  });

  final String? titulo;
  final Widget? acessorio;
  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: padding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (titulo != null) ...[
              Row(
                children: [
                  Expanded(
                    // `container`: sem ele o cabeçalho se funde ao nó do cartão
                    // (o Card é o contêiner) e leva junto todo o texto de
                    // dentro, que o leitor de tela passa a ouvir como o nome
                    // do título. Com ele, o título é um nó só dele.
                    child: Semantics(
                      header: true,
                      container: true,
                      child: Text(
                        titulo!,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                  ),
                  ?acessorio,
                ],
              ),
              const SizedBox(height: TabernaculoEspacamento.sp12),
            ],
            child,
          ],
        ),
      ),
    );
  }
}

/// Celebração do metal só no gesto de concluir: dispara quando [concluido]
/// vira verdadeiro para a mesma [identidade]. Abrir a tela já concluída não
/// celebra, desmarcar não celebra, e um item de lista reciclado para outro
/// dia/semana/plano (identidade nova, já concluído) também não.
class TabernaculoCelebracaoAoConcluir extends StatefulWidget {
  const TabernaculoCelebracaoAoConcluir({
    super.key,
    required this.identidade,
    required this.concluido,
    required this.child,
  });

  /// O que está sendo concluído (o dia, a semana, o plano): mudou a
  /// identidade, a conclusão que já vem pronta não é gesto de ninguém.
  final Object identidade;
  final bool concluido;
  final Widget child;

  @override
  State<TabernaculoCelebracaoAoConcluir> createState() =>
      _CelebracaoAoConcluirState();
}

class _CelebracaoAoConcluirState
    extends State<TabernaculoCelebracaoAoConcluir> {
  int _disparos = 0;

  @override
  void didUpdateWidget(TabernaculoCelebracaoAoConcluir antigo) {
    super.didUpdateWidget(antigo);
    if (antigo.identidade == widget.identidade &&
        !antigo.concluido &&
        widget.concluido) {
      _disparos++;
    }
  }

  @override
  Widget build(BuildContext context) => TabernaculoCelebracao(
    disparo: _disparos == 0 ? null : _disparos,
    child: widget.child,
  );
}
