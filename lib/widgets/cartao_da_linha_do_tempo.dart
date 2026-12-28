import 'package:material_ui/material_ui.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

/// A entrada da linha do tempo de Spurgeon, no sumário da Autobiografia.
class TabernaculoCartaoDaLinhaDoTempo extends StatelessWidget {
  const TabernaculoCartaoDaLinhaDoTempo({super.key, required this.aoAbrir});

  final VoidCallback aoAbrir;

  @override
  Widget build(BuildContext context) {
    final cor = Theme.of(context).colorScheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        leading: FaIcon(FontAwesomeIcons.timeline, color: cor.primary),
        title: const Text('Linha do tempo'),
        subtitle: const Text('Spurgeon, de 1834 a 1892'),
        trailing: const FaIcon(FontAwesomeIcons.chevronRight, size: 14),
        onTap: aoAbrir,
      ),
    );
  }
}
