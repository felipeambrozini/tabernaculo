import 'package:material_ui/material_ui.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../estilo/espacamento.dart';
import 'movimento.dart';

/// Um mês (ou bloco equivalente) de um plano longo, recolhido por padrão.
///
/// Um plano anual tem 365 dias e quase 1.200 capítulos: montar todos os
/// cartões de uma vez pesava a navegação. A lista abre com os meses
/// fechados, só o mês corrente aberto, e os dias de um mês fechado nem
/// entram na árvore.
class TabernaculoSecaoRecolhidaDoPlano extends StatefulWidget {
  const TabernaculoSecaoRecolhidaDoPlano({
    super.key,
    required this.titulo,
    required this.subtitulo,
    required this.children,
    this.abertaPorPadrao = false,
  });

  final String titulo;
  final String subtitulo;
  final List<Widget> children;
  final bool abertaPorPadrao;

  @override
  State<TabernaculoSecaoRecolhidaDoPlano> createState() =>
      _SecaoRecolhidaDoPlanoState();
}

class _SecaoRecolhidaDoPlanoState
    extends State<TabernaculoSecaoRecolhidaDoPlano> {
  late bool _aberta = widget.abertaPorPadrao;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final cor = tema.colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: cor.outline.withValues(alpha: 0.35)),
      ),
      child: Theme(
        data: tema.copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          initiallyExpanded: widget.abertaPorPadrao,
          tilePadding: const EdgeInsets.symmetric(
            horizontal: TabernaculoEspacamento.sp14,
          ),
          childrenPadding: const EdgeInsets.fromLTRB(
            TabernaculoEspacamento.sp10,
            0,
            TabernaculoEspacamento.sp10,
            TabernaculoEspacamento.sp10,
          ),
          expansionAnimationStyle: estiloDoMovimento(
            context,
            milissegundos: 250,
            voltaMilissegundos: 220,
          ),
          trailing: AnimatedRotation(
            turns: _aberta ? 0.5 : 0,
            duration: duracaoDoMovimento(context, 220),
            curve: Curves.easeOutCubic,
            child: FaIcon(FontAwesomeIcons.chevronDown, color: cor.primary),
          ),
          onExpansionChanged: (aberta) => setState(() => _aberta = aberta),
          title: Semantics(
            header: true,
            child: Text(widget.titulo, style: tema.textTheme.titleMedium),
          ),
          subtitle: Text(
            widget.subtitulo,
            style: tema.textTheme.bodySmall?.copyWith(
              color: cor.onSurfaceVariant,
            ),
          ),
          children: [
            for (var i = 0; i < widget.children.length; i++) ...[
              if (i > 0) const SizedBox(height: TabernaculoEspacamento.sp10),
              widget.children[i],
            ],
          ],
        ),
      ),
    );
  }
}
