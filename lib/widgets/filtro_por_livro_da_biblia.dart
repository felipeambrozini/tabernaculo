import 'package:material_ui/material_ui.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../dados/canon.dart';
import '../estilo/espacamento.dart';
import 'botao.dart';
import 'filete.dart';
import 'movimento.dart';

/// O filtro do sumário de um livro de sermões pelos 66 livros da Bíblia:
/// um botão que diz o filtro de agora e abre a folha com os 66, cada um
/// com quantos sermões do livro têm texto-base nele. Livro sem nenhum fica
/// apagado na folha, para a pessoa ver o cânone inteiro sem tocar num
/// filtro que zera a lista. "Todos" limpa e volta a lista inteira.
class TabernaculoFiltroPorLivroDaBiblia extends StatelessWidget {
  const TabernaculoFiltroPorLivroDaBiblia({
    super.key,
    required this.contagem,
    required this.escolhido,
    required this.aoEscolher,
    this.mostrarLimpar = true,
  });

  /// Sermões por slug de livro da Bíblia (ver `contagemPorLivroDaBiblia`).
  final Map<String, int> contagem;

  /// Slug do livro filtrado, ou `null` para todos.
  final String? escolhido;

  final ValueChanged<String?> aoEscolher;

  /// Falso quando outro "Ver todos" ao lado já limpa tudo, como no
  /// sumário dos púlpitos, para não haver dois botões iguais.
  final bool mostrarLimpar;

  @override
  Widget build(BuildContext context) {
    final livro = escolhido == null ? null : livroPorSlug(escolhido!);
    return Wrap(
      spacing: TabernaculoEspacamento.sp8,
      runSpacing: TabernaculoEspacamento.sp8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        TabernaculoBotaoSecundario.icon(
          onPressed: () => _abrirFolha(context),
          icon: const FaIcon(FontAwesomeIcons.filter, size: 14),
          label: Text(
            livro == null
                ? 'Filtrar por livro da Bíblia'
                : 'Texto-base em ${livro.nome}',
          ),
        ),
        // Limpar mora ao lado do botão, e não só dentro da folha: quem
        // filtrou precisa do caminho de volta sem reabrir a folha.
        if (livro != null && mostrarLimpar)
          TabernaculoBotaoTerciario.icon(
            onPressed: () => aoEscolher(null),
            icon: const FaIcon(FontAwesomeIcons.xmark, size: 14),
            label: const Text('Ver todos'),
          ),
      ],
    );
  }

  Future<void> _abrirFolha(BuildContext context) async {
    final escolhidoNaFolha = await showModalBottomSheet<String?>(
      context: context,
      sheetAnimationStyle: estiloDoMovimento(context),
      isScrollControlled: true,
      builder: (folha) =>
          _FolhaDosLivros(contagem: contagem, escolhido: escolhido),
    );
    // Fechar a folha sem escolher não muda o filtro; "Todos" devolve a
    // string vazia, que aqui vira limpar.
    if (escolhidoNaFolha != null) {
      aoEscolher(escolhidoNaFolha.isEmpty ? null : escolhidoNaFolha);
    }
  }
}

class _FolhaDosLivros extends StatelessWidget {
  const _FolhaDosLivros({required this.contagem, required this.escolhido});

  final Map<String, int> contagem;
  final String? escolhido;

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
              child: Text(
                'Filtrar por livro da Bíblia',
                style: tema.headlineSmall,
              ),
            ),
            const SizedBox(height: TabernaculoEspacamento.sp8),
            const TabernaculoFilete(),
            const SizedBox(height: TabernaculoEspacamento.sp14),
            Align(
              alignment: Alignment.centerLeft,
              child: ChoiceChip(
                label: const Text('Todos'),
                selected: escolhido == null,
                onSelected: (_) => Navigator.pop(context, ''),
              ),
            ),
            _titulo(context, 'Antigo Testamento'),
            _grade(context, Testamento.antigo),
            _titulo(context, 'Novo Testamento'),
            _grade(context, Testamento.novo),
          ],
        ),
      ),
    );
  }

  Widget _titulo(BuildContext context, String texto) => Padding(
    padding: const EdgeInsets.fromLTRB(
      TabernaculoEspacamento.sp4,
      TabernaculoEspacamento.sp16,
      TabernaculoEspacamento.sp4,
      TabernaculoEspacamento.sp8,
    ),
    child: Text(texto, style: Theme.of(context).textTheme.titleSmall),
  );

  Widget _grade(BuildContext context, Testamento testamento) => Wrap(
    spacing: TabernaculoEspacamento.sp8,
    runSpacing: TabernaculoEspacamento.sp8,
    children: [
      for (final livro in canon.where((l) => l.testamento == testamento))
        ChoiceChip(
          label: Text(
            (contagem[livro.slug] ?? 0) == 0
                ? livro.nome
                : '${livro.nome} · ${contagem[livro.slug]}',
          ),
          selected: livro.slug == escolhido,
          // Sem sermão naquele livro, o chip não escolhe: filtrar para uma
          // lista vazia não ajuda ninguém.
          onSelected: (contagem[livro.slug] ?? 0) == 0
              ? null
              : (_) => Navigator.pop(context, livro.slug),
        ),
    ],
  );
}
