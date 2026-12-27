import 'package:material_ui/material_ui.dart';

/// A faixa de progresso do app: fio do metal sobre o trilho do tema, cantos
/// quase retos e altura fina. Um só desenho para o ano (Hoje), para os planos
/// e para o que mais medir ritmo de leitura. A pílula de voz fica de fora de
/// propósito: o trilho dela precisa contrastar com o fundo do próprio
/// comprimido, não com a página.
class TabernaculoProgressoFino extends StatefulWidget {
  const TabernaculoProgressoFino({
    super.key,
    required this.valor,
    this.rotulo = 'Progresso',
  });

  /// Fração concluída, de 0,0 a 1,0. Valor fora da faixa é cortado.
  final double valor;

  /// O que o leitor de tela anuncia antes da porcentagem. Numa lista com
  /// várias barras, diga de qual item é ("Baixando Gênesis").
  final String rotulo;

  @override
  State<TabernaculoProgressoFino> createState() =>
      _TabernaculoProgressoFinoState();
}

class _TabernaculoProgressoFinoState extends State<TabernaculoProgressoFino> {
  /// O fio anda até o valor novo (DESIGN.md); na montagem já nasce no valor,
  /// sem varrer do zero a cada tela que abre.
  late double _anterior = widget.valor.clamp(0.0, 1.0);

  @override
  void didUpdateWidget(TabernaculoProgressoFino antigo) {
    super.didUpdateWidget(antigo);
    _anterior = antigo.valor.clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final alvo = widget.valor.clamp(0.0, 1.0);
    return ClipRRect(
      borderRadius: BorderRadius.circular(3),
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: _anterior, end: alvo),
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 250),
        curve: Curves.easeOutCubic,
        builder: (context, valor, _) => LinearProgressIndicator(
          value: valor,
          minHeight: 6,
          semanticsLabel: widget.rotulo,
          // O leitor de tela ouve o valor final, não o caminho.
          semanticsValue: '${(alvo * 100).round()}%',
        ),
      ),
    );
  }
}
