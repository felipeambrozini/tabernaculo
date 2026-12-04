import 'package:material_ui/material_ui.dart';

import '../dados/temas_da_biblioteca.dart';
import '../estilo/espacamento.dart';
import 'botao.dart';

/// A linha no topo da estante filtrada: o tema, quantos livros ele tem e o
/// caminho de volta para a estante inteira.
class TabernaculoTemaEscolhido extends StatelessWidget {
  const TabernaculoTemaEscolhido({
    super.key,
    required this.tema,
    required this.quantos,
    required this.aoVerTodos,
  });

  final TemaDaBiblioteca tema;
  final int quantos;
  final VoidCallback aoVerTodos;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Semantics(
            liveRegion: true,
            child: Text(
              '${tema.nome}, $quantos ${quantos == 1 ? 'livro' : 'livros'}',
              style: Theme.of(context).textTheme.titleSmall,
            ),
          ),
        ),
        const SizedBox(width: TabernaculoEspacamento.sp8),
        TabernaculoBotaoTerciario(
          onPressed: aoVerTodos,
          child: const Text('Ver todos'),
        ),
      ],
    );
  }
}
