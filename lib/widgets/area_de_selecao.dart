import 'package:flutter/rendering.dart' show SelectedContent;
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../dados/aparelho.dart';
import '../dados/canon.dart';

/// Se o texto com folha de ações no toque também é selecionável: em celular e
/// tablet, no app e no navegador. O toque longo seleciona e o curto abre a
/// folha. No computador não: arrastar com o mouse disputaria com o gesto de
/// capítulo, e o clique que tira a seleção também abriria a folha.
bool get textoSelecionavelNoToque => aparelhoDeToque;

/// Um [SelectionArea] com "Compartilhar" a mais no menu de seleção. O texto
/// vira selecionável e copiável de fábrica (o próprio SelectionArea resolve
/// isso), e o mesmo clique forte que hoje abre a seleção nativa passa a
/// mostrar, junto com Copiar, um botão que compartilha o trecho escolhido —
/// sem um gesto novo. O trecho selecionado pode ser parte de um versículo,
/// um parágrafo do devocional ou da introdução, sem uma referência única por
/// trás; por isso vai junto a origem da tela ([referencia], como "Manhã e
/// Noite, 10 de dezembro") e o [link] que a reabre, e quem recebe sabe de
/// onde veio. Usada igual nas telas de leitura (Devocional, Introdução,
/// capítulo da Biblioteca).
class TabernaculoAreaDeSelecaoComCompartilhar extends StatefulWidget {
  const TabernaculoAreaDeSelecaoComCompartilhar({
    super.key,
    required this.child,
    this.referencia,
    this.link,
  });

  final Widget child;

  /// De onde o trecho vem, numa linha própria depois dele.
  final String? referencia;

  /// O link que reabre a origem, na última linha.
  final String? link;

  @override
  State<TabernaculoAreaDeSelecaoComCompartilhar> createState() =>
      _AreaDeSelecaoComCompartilharState();
}

class _AreaDeSelecaoComCompartilharState
    extends State<TabernaculoAreaDeSelecaoComCompartilhar> {
  // SelectableRegionState não expõe o texto selecionado publicamente; captura
  // aqui pelo onSelectionChanged, e o menu lê o valor mais recente ao montar.
  String? _selecionado;

  final _blocos = _SelecaoPorBlocos();

  @override
  void dispose() {
    _blocos.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SelectionArea(
      onSelectionChanged: (conteudo) => _selecionado = conteudo?.plainText,
      contextMenuBuilder: (context, estado) {
        final botoes = List.of(estado.contextMenuButtonItems);
        final selecionado = _selecionado;
        if (selecionado != null && selecionado.isNotEmpty) {
          botoes.add(
            ContextMenuButtonItem(
              label: 'Compartilhar',
              onPressed: () {
                estado.hideToolbar();
                SharePlus.instance.share(
                  ShareParams(
                    text: textoDoTrecho(
                      trecho: selecionado,
                      referencia: widget.referencia,
                      link: widget.link,
                    ),
                  ),
                );
              },
            ),
          );
        }
        return AdaptiveTextSelectionToolbar.buttonItems(
          anchors: estado.contextMenuAnchors,
          buttonItems: botoes,
        );
      },
      child: SelectionContainer(delegate: _blocos, child: widget.child),
    );
  }
}

/// Separa com uma linha em branco os blocos de uma seleção que passa de um
/// parágrafo a outro. O Flutter junta os trechos sem nada no meio, e o copiado
/// saía "Aba, Pai.Assim podemos ir".
class _SelecaoPorBlocos extends StaticSelectionContainerDelegate {
  @override
  SelectedContent? getSelectedContent() {
    final trechos = [
      for (final bloco in selectables)
        if (bloco.getSelectedContent() case final trecho?)
          if (trecho.plainText.isNotEmpty) trecho.plainText,
    ];
    if (trechos.isEmpty) return null;
    return SelectedContent(plainText: trechos.join('\n\n'));
  }
}

/// O texto que sai ao compartilhar um trecho selecionado: o trecho entre
/// aspas, a origem e o link, cada um na sua linha, como em [textoCitado].
/// Sem origem nem link, o trecho sai sozinho, como antes.
String textoDoTrecho({
  required String trecho,
  String? referencia,
  String? link,
}) {
  if (referencia == null && link == null) return trecho;
  return ['"$trecho"', ?referencia, ?link].join('\n');
}
