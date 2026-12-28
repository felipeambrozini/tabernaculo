import 'package:material_ui/material_ui.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../estilo/espacamento.dart';
import 'botao.dart';
import 'filete.dart';
import 'movimento.dart';

/// Os filtros por tema e por ano de um sumário com metadados por capítulo:
/// a revista *A Espada e a Colher de Pedreiro* (1865 a 1892) e os púlpitos.
/// Combináveis com a busca e, nos sermões, com o filtro pelos 66 livros.
/// Cada botão diz o filtro de agora e abre a folha com as opções e a
/// contagem de textos; opção sem texto no recorte de agora fica apagada,
/// como no filtro dos sermões pelos 66 livros. "Ver todos" limpa.
class TabernaculoFiltroPorTemaEAno extends StatelessWidget {
  const TabernaculoFiltroPorTemaEAno({
    super.key,
    required this.temas,
    required this.anos,
    required this.contagemPorTema,
    required this.contagemPorAno,
    required this.temaEscolhido,
    required this.anoEscolhido,
    required this.aoEscolherTema,
    required this.aoEscolherAno,
    required this.aoLimpar,
    this.limparVisivel = false,
  });

  /// Os temas dos textos já traduzidos, em ordem alfabética.
  final List<String> temas;

  /// Os anos da folha, do primeiro ao último: na revista o intervalo
  /// inteiro da publicação, nos púlpitos os anos já traduzidos.
  final List<int> anos;

  /// Textos por tema e por ano, já dentro do outro filtro e da busca.
  final Map<String, int> contagemPorTema;
  final Map<int, int> contagemPorAno;

  final String? temaEscolhido;
  final int? anoEscolhido;

  final ValueChanged<String?> aoEscolherTema;
  final ValueChanged<int?> aoEscolherAno;

  /// Limpa os filtros de uma vez.
  final VoidCallback aoLimpar;

  /// Se o "Ver todos" aparece mesmo sem tema nem ano escolhidos: nos
  /// sermões ele limpa também a busca e o livro da Bíblia, então aparece
  /// quando qualquer um deles está filtrando.
  final bool limparVisivel;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: TabernaculoEspacamento.sp8,
      runSpacing: TabernaculoEspacamento.sp8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        TabernaculoBotaoSecundario.icon(
          onPressed: () => _abrirFolhaDeTemas(context),
          icon: const FaIcon(FontAwesomeIcons.filter, size: 14),
          label: Text(
            temaEscolhido == null ? 'Filtrar por tema' : 'Tema: $temaEscolhido',
          ),
        ),
        TabernaculoBotaoSecundario.icon(
          onPressed: () => _abrirFolhaDeAnos(context),
          icon: const FaIcon(FontAwesomeIcons.calendarDays, size: 14),
          label: Text(
            anoEscolhido == null ? 'Filtrar por ano' : 'Ano: $anoEscolhido',
          ),
        ),
        if (limparVisivel || temaEscolhido != null || anoEscolhido != null)
          TabernaculoBotaoTerciario.icon(
            onPressed: aoLimpar,
            icon: const FaIcon(FontAwesomeIcons.xmark, size: 14),
            label: const Text('Ver todos'),
          ),
      ],
    );
  }

  Future<void> _abrirFolhaDeTemas(BuildContext context) async {
    final escolhido = await showModalBottomSheet<String?>(
      context: context,
      sheetAnimationStyle: estiloDoMovimento(context),
      isScrollControlled: true,
      builder: (folha) => _FolhaDeTemaEAno(
        titulo: 'Filtrar por tema',
        opcoes: [
          for (final tema in temas)
            (
              rotulo: tema,
              contagem: contagemPorTema[tema] ?? 0,
              escolhido: tema == temaEscolhido,
              valor: tema,
            ),
        ],
        semFiltroEscolhido: temaEscolhido == null,
      ),
    );
    // Fechar sem escolher não muda o filtro; "Todos" devolve a string
    // vazia, que aqui vira limpar o tema.
    if (escolhido != null) {
      aoEscolherTema(escolhido.isEmpty ? null : escolhido);
    }
  }

  Future<void> _abrirFolhaDeAnos(BuildContext context) async {
    final escolhido = await showModalBottomSheet<String?>(
      context: context,
      sheetAnimationStyle: estiloDoMovimento(context),
      isScrollControlled: true,
      builder: (folha) => _FolhaDeTemaEAno(
        titulo: 'Filtrar por ano',
        opcoes: [
          for (final ano in anos)
            (
              rotulo: '$ano',
              contagem: contagemPorAno[ano] ?? 0,
              escolhido: ano == anoEscolhido,
              valor: '$ano',
            ),
        ],
        semFiltroEscolhido: anoEscolhido == null,
      ),
    );
    if (escolhido != null) {
      aoEscolherAno(escolhido.isEmpty ? null : int.parse(escolhido));
    }
  }
}

typedef _OpcaoDaFolha = ({
  String rotulo,
  int contagem,
  bool escolhido,
  String valor,
});

class _FolhaDeTemaEAno extends StatelessWidget {
  const _FolhaDeTemaEAno({
    required this.titulo,
    required this.opcoes,
    required this.semFiltroEscolhido,
  });

  final String titulo;
  final List<_OpcaoDaFolha> opcoes;
  final bool semFiltroEscolhido;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context).textTheme;
    final altura = MediaQuery.sizeOf(context).height * 0.75;
    return SafeArea(
      child: SizedBox(
        height: altura,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            TabernaculoEspacamento.sp20,
            TabernaculoEspacamento.sp8,
            TabernaculoEspacamento.sp20,
            TabernaculoEspacamento.sp24,
          ),
          children: [
            Semantics(
              header: true,
              child: Text(titulo, style: tema.headlineSmall),
            ),
            const SizedBox(height: TabernaculoEspacamento.sp8),
            const TabernaculoFilete(),
            const SizedBox(height: TabernaculoEspacamento.sp14),
            Wrap(
              spacing: TabernaculoEspacamento.sp8,
              runSpacing: TabernaculoEspacamento.sp8,
              children: [
                ChoiceChip(
                  label: const Text('Todos'),
                  selected: semFiltroEscolhido,
                  onSelected: (_) => Navigator.pop(context, ''),
                ),
                for (final opcao in opcoes)
                  ChoiceChip(
                    label: Text(
                      opcao.contagem == 0
                          ? opcao.rotulo
                          : '${opcao.rotulo} · ${opcao.contagem}',
                    ),
                    selected: opcao.escolhido,
                    // Sem texto neste recorte, o chip não escolhe: filtrar
                    // para uma lista vazia não ajuda ninguém.
                    onSelected: opcao.contagem == 0
                        ? null
                        : (_) => Navigator.pop(context, opcao.valor),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// O nome de quando o filtro era só da revista.
typedef TabernaculoFiltroDaRevista = TabernaculoFiltroPorTemaEAno;
