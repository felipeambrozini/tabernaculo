import 'package:material_ui/material_ui.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../dados/biblioteca.dart';
import '../dados/estado.dart';
import '../dados/modelos.dart';
import '../dados/nuvem.dart';
import '../estilo/espacamento.dart';
import 'capa_de_obra.dart';
import 'carrega_uma_vez.dart';
import 'progresso_fino.dart';

/// Cartão de um livro da biblioteca: capa, título, subtítulo e quanto já foi
/// lido. Serve à estante e ao destaque "continuar lendo" da Hoje.
class TabernaculoCartaoDaObra extends StatelessWidget {
  const TabernaculoCartaoDaObra({
    super.key,
    required this.obra,
    required this.aoAbrir,
    this.aoCompartilhar,
    this.compacto = false,
  });

  final ObraDaBiblioteca obra;
  final VoidCallback? aoAbrir;

  /// Quando passado, põe no canto do cartão o botão que compartilha o link do
  /// sumário. Quem reusa o cartão fora da Biblioteca (a Hoje) pode deixar de
  /// fora sem mudar o layout.
  final VoidCallback? aoCompartilhar;

  /// Sem o subtítulo e com o título em até duas linhas: cabe numa lista
  /// horizontal de altura fixa.
  final bool compacto;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context).textTheme;
    final leitura = EscopoDoEstado.de(context).leituraDeLivros;
    final lidos = leitura.quantosLidos(obra.slug);

    return Card(
      child: Stack(
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: aoAbrir,
            child: Padding(
              padding: const EdgeInsets.all(TabernaculoEspacamento.sp16),
              child: Row(
                children: [
                  // O título ao lado já nomeia a obra: a capa falada duplicaria.
                  ExcludeSemantics(
                    child: TabernaculoCapaDeObra(
                      titulo: obra.titulo,
                      capa: obra.capa,
                    ),
                  ),
                  const SizedBox(width: TabernaculoEspacamento.sp14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          obra.titulo,
                          style: compacto ? tema.titleMedium : tema.titleLarge,
                          maxLines: compacto ? 2 : null,
                          overflow: compacto ? TextOverflow.ellipsis : null,
                        ),
                        const SizedBox(height: TabernaculoEspacamento.sp4),
                        if (!compacto) ...[
                          Text(obra.subtitulo, style: tema.bodySmall),
                          const SizedBox(height: TabernaculoEspacamento.sp12),
                        ],
                        TabernaculoCarregaUmaVez<List<CapituloDoLivro>?>(
                          chave: obra.slug,
                          carregar: () =>
                              Biblioteca.instancia.capitulos(obra.slug),
                          construir: (context, snap) {
                            final total = snap.data?.length ?? 0;
                            if (total == 0) return const SizedBox.shrink();
                            // O progresso só existe com conta: sem ela, o cartão
                            // fica na contagem de capítulos.
                            return ListenableBuilder(
                              listenable: Nuvem.instancia,
                              builder: (context, _) {
                                final logado = Nuvem.instancia.logado;
                                return _Progresso(
                                  lidos: logado ? lidos : 0,
                                  total: total,
                                  comecou:
                                      logado &&
                                      leitura.posicaoDe(obra.slug) != null,
                                );
                              },
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Fora do InkWell que abre o livro, no canto de cima: o botão só
          // aparece onde a tela passa a ação (biblioteca e sumário), não no
          // cartão da Hoje.
          if (aoCompartilhar != null)
            Positioned(
              top: TabernaculoEspacamento.sp8,
              right: TabernaculoEspacamento.sp8,
              child: IconButton(
                tooltip: 'Compartilhar ${obra.titulo}',
                icon: const FaIcon(FontAwesomeIcons.shareNodes),
                onPressed: aoCompartilhar,
              ),
            ),
        ],
      ),
    );
  }
}

class _Progresso extends StatelessWidget {
  const _Progresso({
    required this.lidos,
    required this.total,
    required this.comecou,
  });

  final int lidos;
  final int total;
  final bool comecou;

  @override
  Widget build(BuildContext context) {
    final legenda = lidos > 0
        ? '$lidos de $total capítulos lidos'
        : comecou
        ? 'Leitura começada'
        : '$total capítulos';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Trilho vazio num livro não aberto lia como "0% feito": só aparece
        // quando há o que medir.
        if (lidos > 0) ...[
          TabernaculoProgressoFino(valor: lidos / total),
          const SizedBox(height: TabernaculoEspacamento.sp6),
        ],
        Text(legenda, style: Theme.of(context).textTheme.labelMedium),
      ],
    );
  }
}
