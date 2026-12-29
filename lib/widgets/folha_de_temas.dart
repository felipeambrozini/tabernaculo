import 'package:material_ui/material_ui.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../dados/recursos.dart';
import '../dados/temas_da_biblioteca.dart';
import '../estilo/espacamento.dart';
import 'filete.dart';
import 'movimento.dart';

/// O filtro por tema da barra de cima da Biblioteca: abre uma folha com um
/// chip por tema e devolve a escolha por [aoEscolher] (`null` é Todos).
///
/// Com um tema escolhido, o ícone vai para o metal e o rótulo diz o tema;
/// a linha no topo da estante repete isso por escrito, porque a cor sozinha
/// não basta (o Ajustes ao lado já é desenhado no metal).
class TabernaculoBotaoDeTema extends StatelessWidget {
  const TabernaculoBotaoDeTema({
    super.key,
    required this.tema,
    required this.aoEscolher,
  });

  final TemaDaBiblioteca? tema;
  final ValueChanged<TemaDaBiblioteca?> aoEscolher;

  @override
  Widget build(BuildContext context) {
    final tema = this.tema;
    return IconButton(
      tooltip: tema == null ? 'Filtrar por tema' : 'Tema: ${tema.nome}',
      icon: FaIcon(
        FontAwesomeIcons.filter,
        color: tema == null ? null : Theme.of(context).colorScheme.primary,
      ),
      onPressed: () async {
        final escolha = await _escolherTema(context, tema);
        // A folha fechada sem escolha (toque fora, voltar) não mexe no filtro.
        if (escolha != null) aoEscolher(escolha.$1);
      },
    );
  }
}

/// Um registro de um campo para separar "escolheu Todos" (`(null,)`) de
/// "fechou a folha sem escolher" (`null`).
Future<(TemaDaBiblioteca?,)?> _escolherTema(
  BuildContext context,
  TemaDaBiblioteca? atual,
) {
  return showModalBottomSheet<(TemaDaBiblioteca?,)>(
    context: context,
    sheetAnimationStyle: estiloDoMovimento(context),
    builder: (folha) => SafeArea(
      // Só os chips rolam: com letra a 2×, o título fica à vista em cima e
      // diz a quem chega o que a folha filtra.
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: TabernaculoEspacamento.sp12),
          Semantics(
            header: true,
            liveRegion: true,
            child: Text(
              'Filtrar por tema',
              style: Theme.of(folha).textTheme.headlineSmall,
            ),
          ),
          const SizedBox(height: TabernaculoEspacamento.sp8),
          const TabernaculoFilete(),
          Flexible(
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  TabernaculoEspacamento.sp16,
                  TabernaculoEspacamento.sp16,
                  TabernaculoEspacamento.sp16,
                  TabernaculoEspacamento.sp24,
                ),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Wrap(
                    spacing: TabernaculoEspacamento.sp8,
                    runSpacing: TabernaculoEspacamento.sp8,
                    children: [
                      ChoiceChip(
                        label: const Text('Todos'),
                        selected: atual == null,
                        onSelected: (_) => Navigator.pop(folha, (null,)),
                      ),
                      for (final tema in temasDaFolha(
                        dividida: Recursos.bibliotecaDividida,
                      ))
                        ChoiceChip(
                          label: Text(tema.nome, softWrap: true, maxLines: 2),
                          selected: tema == atual,
                          onSelected: (_) => Navigator.pop(folha, (tema,)),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
