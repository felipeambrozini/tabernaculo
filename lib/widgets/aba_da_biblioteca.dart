import 'package:material_ui/material_ui.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../dados/busca_na_biblioteca.dart';
import '../estilo/espacamento.dart';
import '../funcoes/abrir_na_biblioteca.dart';
import 'aviso_vazio.dart';
import 'botao.dart';
import 'contagem_de_achados.dart';
import 'item_de_achado.dart';
import 'movimento.dart';

/// A aba Biblioteca da busca. Os livros só são lidos com ela à vista: avisa ao
/// aparecer e ao sair, e quem busca na Bíblia não baixa a estante na web.
class TabernaculoAbaDaBiblioteca extends StatefulWidget {
  const TabernaculoAbaDaBiblioteca({
    super.key,
    required this.termoBuscado,
    required this.achados,
    required this.buscando,
    required this.erro,
    required this.aoTentarDeNovo,
    required this.aoAparecer,
    required this.aoSair,
  });

  final String termoBuscado;
  final List<AchadoDeLivro> achados;
  final bool buscando;

  /// Se algum livro ficou de fora; os [achados] dos outros continuam valendo.
  final bool erro;
  final VoidCallback aoTentarDeNovo;
  final VoidCallback aoAparecer;
  final VoidCallback aoSair;

  @override
  State<TabernaculoAbaDaBiblioteca> createState() =>
      _TabernaculoAbaDaBibliotecaState();
}

class _TabernaculoAbaDaBibliotecaState
    extends State<TabernaculoAbaDaBiblioteca> {
  @override
  void initState() {
    super.initState();
    // Depois do quadro: começar a busca avisa os ouvintes, e a tela que nos
    // desenha é um deles.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.aoAparecer();
    });
  }

  @override
  void dispose() {
    widget.aoSair();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final achados = widget.achados;
    // Erro, vazio e resultados trocam com fade curto; a chave é o estado,
    // não o termo, para digitar não refazer a lista a cada letra.
    final (estado, corpo) = _corpo(context, achados);
    return TabernaculoTroca(
      milissegundos: 180,
      child: KeyedSubtree(key: ValueKey(estado), child: corpo),
    );
  }

  (String, Widget) _corpo(BuildContext context, List<AchadoDeLivro> achados) {
    if (widget.erro && achados.isEmpty) {
      return (
        'erro',
        TabernaculoAvisoDeErro(
          detalhe: 'A busca falhou. Tente de novo.',
          aoTentarDeNovo: widget.aoTentarDeNovo,
        ),
      );
    }
    if (widget.termoBuscado.isEmpty) {
      return (
        'vazio',
        const TabernaculoAvisoVazio(
          icone: FontAwesomeIcons.bookBookmark,
          titulo: 'Busque nos livros',
          detalhe: 'O texto inteiro dos livros de Spurgeon',
        ),
      );
    }
    if (achados.isEmpty && widget.buscando) {
      return ('carregando', const TabernaculoEsqueletoDaBiblioteca());
    }
    if (achados.isEmpty && !widget.buscando) {
      return (
        'nada',
        TabernaculoAvisoVazio(
          icone: FontAwesomeIcons.magnifyingGlassMinus,
          titulo: 'Nada encontrado',
          detalhe: 'Nenhum livro com "${widget.termoBuscado}"',
        ),
      );
    }
    return (
      'resultados',
      Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              TabernaculoEspacamento.sp16,
              0,
              TabernaculoEspacamento.sp16,
              TabernaculoEspacamento.sp8,
            ),
            child: TabernaculoContagemDeAchados(
              quantos: achados.length,
              buscando: widget.buscando,
            ),
          ),
          if (widget.erro)
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: TabernaculoEspacamento.sp16,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Semantics(
                      liveRegion: true,
                      child: const Text('Alguns livros não carregaram'),
                    ),
                  ),
                  TabernaculoBotaoTerciario(
                    onPressed: widget.aoTentarDeNovo,
                    child: const Text('Tentar de novo'),
                  ),
                ],
              ),
            ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(
                TabernaculoEspacamento.sp16,
                0,
                TabernaculoEspacamento.sp16,
                TabernaculoEspacamento.sp32,
              ),
              itemCount: achados.length,
              separatorBuilder: (_, _) =>
                  const Divider(height: TabernaculoEspacamento.sp18),
              itemBuilder: (context, i) {
                final achado = achados[i];
                return TabernaculoEntrada(
                  chaveDeEntrada:
                      'achado-${achado.slug}-${achado.capitulo}-${achado.paragrafo}',
                  indice: i > 6 ? 0 : i,
                  child: TabernaculoItemDeAchado(
                    titulo: achado.obra,
                    subtitulo: achado.tituloDoCapitulo,
                    texto: achado.trecho,
                    termo: widget.termoBuscado,
                    aoAbrir: () => abrirNaBiblioteca(
                      context,
                      achado.slug,
                      achado.capitulo,
                      paragrafo: achado.paragrafo,
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
