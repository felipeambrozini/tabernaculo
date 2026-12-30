import 'package:material_ui/material_ui.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../dados/estado.dart';
import '../dados/modelos.dart';
import '../dados/nuvem.dart';
import '../estilo/espacamento.dart';
import 'capa_de_obra.dart';
import 'movimento.dart';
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
    this.capaQueVoa = false,
    this.emBlocos = false,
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

  /// A capa voa da estante para o sumário (e volta). Só nesses dois lugares:
  /// fora deles a mesma obra pode aparecer duas vezes na árvore.
  final bool capaQueVoa;

  /// Na grade da estante: capa grande no centro, título em até duas
  /// linhas e a contagem, sem o subtítulo.
  final bool emBlocos;

  @override
  Widget build(BuildContext context) {
    final cor = Theme.of(context).colorScheme;
    final tema = Theme.of(context).textTheme;
    final leitura = EscopoDoEstado.de(context).leituraDeLivros;
    final lidos = leitura.quantosLidos(obra.slug);

    if (emBlocos) {
      return TabernaculoHoverMetal(
        child: Card(
          child: Stack(
            children: [
              Positioned.fill(
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: aoAbrir,
                  child: Padding(
                    padding: const EdgeInsets.all(
                      TabernaculoEspacamento.sp16,
                    ),
                    child: Column(
                      children: [
                        ExcludeSemantics(
                          child: TabernaculoCapaDeObra(
                            titulo: obra.titulo,
                            capa: obra.capa,
                            alturaBase: 140,
                            tagHero: capaQueVoa ? 'capa-${obra.slug}' : null,
                          ),
                        ),
                        const SizedBox(height: TabernaculoEspacamento.sp12),
                        Text(
                          obra.titulo,
                          style: tema.titleMedium,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: TabernaculoEspacamento.sp4),
                        if (obra.totalDeCapitulos > 0)
                          ListenableBuilder(
                            listenable: Nuvem.instancia,
                            builder: (context, _) {
                              final logado = Nuvem.instancia.logado;
                              return _Progresso(
                                lidos: logado ? lidos : 0,
                                total: obra.totalDeCapitulos,
                                comecou:
                                    logado &&
                                    leitura.posicaoDe(obra.slug) != null,
                                centrado: true,
                              );
                            },
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              if (aoCompartilhar != null)
                Positioned(
                  top: TabernaculoEspacamento.sp4,
                  right: TabernaculoEspacamento.sp4,
                  child: IconButton(
                    tooltip: 'Compartilhar ${obra.titulo}',
                    icon: FaIcon(
                      FontAwesomeIcons.shareNodes,
                      color: cor.primary,
                    ),
                    onPressed: aoCompartilhar,
                  ),
                ),
            ],
          ),
        ),
      );
    }

    // Hover sóbrio no computador: fio do metal e leve clareada, sem sombra
    // nem elevação.
    return TabernaculoHoverMetal(
      child: Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: aoAbrir,
          child: Padding(
            padding: const EdgeInsets.all(TabernaculoEspacamento.sp16),
            child: Row(
              // O botão entra na linha como irmão do texto, então a largura é
              // reservada e o título quebra antes dele no celular. O `start` só
              // o mantém no topo; sem botão, o cartão fica como era.
              crossAxisAlignment: aoCompartilhar != null
                  ? CrossAxisAlignment.start
                  : CrossAxisAlignment.center,
              children: [
                // O título ao lado já nomeia a obra: a capa falada duplicaria.
                ExcludeSemantics(
                  child: TabernaculoCapaDeObra(
                    titulo: obra.titulo,
                    capa: obra.capa,
                    tagHero: capaQueVoa ? 'capa-${obra.slug}' : null,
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
                      // O total vem do catálogo, e não do livro: carregar o texto
                      // só para contar capítulos baixava a estante inteira na
                      // web, uns 200 KB por cartão que passava na tela.
                      if (obra.totalDeCapitulos > 0)
                        // O progresso só existe com conta: sem ela, o cartão
                        // fica na contagem de capítulos.
                        ListenableBuilder(
                          listenable: Nuvem.instancia,
                          builder: (context, _) {
                            final logado = Nuvem.instancia.logado;
                            return _Progresso(
                              lidos: logado ? lidos : 0,
                              total: obra.totalDeCapitulos,
                              comecou:
                                  logado &&
                                  leitura.posicaoDe(obra.slug) != null,
                            );
                          },
                        ),
                    ],
                  ),
                ),
                if (aoCompartilhar != null)
                  IconButton(
                    tooltip: 'Compartilhar ${obra.titulo}',
                    icon: FaIcon(
                      FontAwesomeIcons.shareNodes,
                      color: cor.primary,
                    ),
                    onPressed: aoCompartilhar,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Progresso extends StatelessWidget {
  const _Progresso({
    required this.lidos,
    required this.total,
    required this.comecou,
    this.centrado = false,
  });

  final int lidos;
  final int total;
  final bool comecou;
  final bool centrado;

  @override
  Widget build(BuildContext context) {
    final legenda = lidos > 0
        ? '$lidos de $total capítulos lidos'
        : comecou
        ? 'Leitura começada'
        : '$total capítulos';
    return Column(
      crossAxisAlignment: centrado
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        // Trilho vazio num livro não aberto lia como "0% feito": só aparece
        // quando há o que medir.
        if (lidos > 0) ...[
          TabernaculoProgressoFino(valor: lidos / total),
          const SizedBox(height: TabernaculoEspacamento.sp6),
        ],
        Text(
          legenda,
          style: Theme.of(context).textTheme.labelMedium,
          textAlign: centrado ? TextAlign.center : null,
        ),
      ],
    );
  }
}
