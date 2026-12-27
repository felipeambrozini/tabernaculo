import 'package:flutter/semantics.dart' show OrdinalSortKey;
import 'package:material_ui/material_ui.dart';

import '../dados/modelos.dart';
import '../dados/nuvem.dart';
import '../estilo/espacamento.dart';
import '../estilo/toque.dart';
import '../funcoes/itens_de_lista.dart';
import 'movimento.dart';

/// Um parágrafo do livro. Grifado, ganha o fundo de citação e o fio do metal à
/// esquerda; com nota, a nota aparece embaixo. A faixa à esquerda existe sempre
/// (transparente) para o texto não pular de lugar quando o grifo liga.
class TabernaculoParagrafoDeLivro extends StatefulWidget {
  const TabernaculoParagrafoDeLivro({
    super.key,
    required this.texto,
    required this.destaque,
    required this.aoTocar,
    this.foco,
    this.estilo,
    this.comEstrofes = false,
    this.outrasAcoes = 'anotar ou copiar',
    this.outrasAcoesSemConta = 'copiar',
  });

  final String texto;
  final DestaqueDeLivro? destaque;
  final VoidCallback aoTocar;

  /// Para quem abre o capítulo num parágrafo pôr o foco nele.
  final FocusNode? foco;

  /// Estilo do texto; o padrão é o corpo de leitura do tema.
  final TextStyle? estilo;

  /// Desenha as estrofes do [texto] (ver `Devocional.texto`) centralizadas, em
  /// bloco próprio. Só nos devocionais: nos livros a quebra de linha tem outros
  /// usos, como a assinatura de uma carta.
  final bool comEstrofes;

  /// O que a folha do toque oferece além do favorito, para a dica do leitor
  /// de tela ("anotar ou copiar"; o Devocional acrescenta compartilhar).
  final String outrasAcoes;

  /// O mesmo, sem conta: favoritos e notas são pessoais, e a folha só oferece
  /// o que não pede conta.
  final String outrasAcoesSemConta;

  @override
  State<TabernaculoParagrafoDeLivro> createState() => _ParagrafoDeLivroState();
}

class _ParagrafoDeLivroState extends State<TabernaculoParagrafoDeLivro> {
  /// Como o destaque estava no quadro anterior: grifo e nota nascem com
  /// fade só ao salvar, desfavoritar é na hora e o que já abre grifado
  /// nasce pronto (DESIGN.md, Movimento).
  bool? _tinhaDestaque;
  bool? _tinhaNota;

  String get texto => widget.texto;
  DestaqueDeLivro? get destaque => widget.destaque;
  VoidCallback get aoTocar => widget.aoTocar;
  FocusNode? get foco => widget.foco;
  TextStyle? get estilo => widget.estilo;
  bool get comEstrofes => widget.comEstrofes;
  String get outrasAcoes => widget.outrasAcoes;
  String get outrasAcoesSemConta => widget.outrasAcoesSemConta;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(listenable: Nuvem.instancia, builder: _construir);
  }

  Widget _construir(BuildContext context, Widget? _) {
    final cor = Theme.of(context).colorScheme;
    final tema = Theme.of(context).textTheme;
    final grifado = destaque != null;
    final nota = destaque?.nota ?? '';
    final notaNasceu = _tinhaNota == false && nota.isNotEmpty;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _tinhaDestaque = grifado;
      _tinhaNota = nota.isNotEmpty;
    });
    // A dica acompanha o estado, para não anunciar "Favorito... toque para
    // favoritar": com nota, a folha nem oferece desfavoritar (a nota prende
    // o favorito, ver `LeituraDeLivros.alternarDestaque`).
    final dica = !Nuvem.instancia.logado
        ? 'Toque para $outrasAcoesSemConta'
        : nota.isNotEmpty
        ? 'Toque para $outrasAcoes'
        : grifado
        ? 'Toque para remover dos favoritos, $outrasAcoes'
        : 'Toque para favoritar, $outrasAcoes';

    final blocos = [
      for (final bloco in comEstrofes ? texto.split('\n\n') : [texto])
        if (comEstrofes && bloco.contains('\n'))
          (texto: bloco, estrofe: true)
        else
          (texto: itensDeLista(bloco).join('\n'), estrofe: false),
    ];
    final itens = blocos.map((bloco) => bloco.texto).join('\n\n');

    return Padding(
      padding: const EdgeInsets.only(bottom: TabernaculoEspacamento.sp12),
      child: ConstrainedBox(
        // O alvo de uma linha curta ficava abaixo dos 48 dp: o mesmo mínimo da
        // Bíblia vale aqui, inclusive para quem lê com o texto ampliado.
        constraints: const BoxConstraints(minHeight: TabernaculoToque.minimo),
        // Para o leitor de tela o parágrafo são dois nós irmãos: o texto, lido
        // como texto, e o botão que abre a folha, com um rótulo curto. Com o
        // texto dentro do botão, o nome do botão era o devocional inteiro
        // (mais de mil caracteres) e o corpo não se navegava como texto. O
        // `explicitChildNodes` segura os dois juntos, na ordem texto e botão,
        // sem se misturar aos parágrafos vizinhos.
        child: Semantics(
          container: true,
          explicitChildNodes: true,
          child: Stack(
            // `passthrough`: o botão segue recebendo o mínimo de 48 dp.
            fit: StackFit.passthrough,
            children: [
              Semantics(
                button: true,
                label: grifado
                    ? 'Opções do parágrafo favorito'
                    : 'Opções do parágrafo',
                hint: dica,
                sortKey: const OrdinalSortKey(1),
                child: InkWell(
                  focusNode: foco,
                  onTap: aoTocar,
                  hoverColor: cor.primary.withValues(alpha: 0.04),
                  // Ink e não Container: o fundo do grifo é opaco e, pintado
                  // por cima do InkWell, escondia o splash e o foco do teclado.
                  // O tween mora no Ink pelo mesmo motivo: fundo e fio do
                  // grifo chegam com fade ao favoritar e somem na hora ao
                  // desfavoritar.
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(end: grifado ? 1 : 0),
                    duration: grifado && _tinhaDestaque != true
                        ? duracaoDoMovimento(context, 180)
                        : Duration.zero,
                    curve: Curves.easeOutCubic,
                    builder: (context, t, filho) => Ink(
                      decoration: BoxDecoration(
                        color: Color.lerp(
                          Colors.transparent,
                          cor.surfaceContainerHighest,
                          t,
                        ),
                        border: Border(
                          left: BorderSide(
                            color: Color.lerp(
                              Colors.transparent,
                              cor.secondary,
                              t,
                            )!,
                            width: 3,
                          ),
                        ),
                      ),
                      child: filho,
                    ),
                    child: Container(
                      width: double.infinity,
                      alignment: Alignment.centerLeft,
                      padding: const EdgeInsets.fromLTRB(
                        TabernaculoEspacamento.sp10,
                        TabernaculoEspacamento.sp4,
                        TabernaculoEspacamento.sp4,
                        TabernaculoEspacamento.sp4,
                      ),
                      // O texto desenhado já é lido pelo nó de texto abaixo; o
                      // `InkWell` segue falando só do toque e do foco.
                      child: ExcludeSemantics(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // A lista que vem corrida no parágrafo ganha uma
                            // linha por item, e a estrofe, um bloco próprio.
                            // O parágrafo segue um único alvo de toque e um
                            // único nó de texto para o leitor de tela, com o
                            // mesmo índice de favorito.
                            for (final (i, bloco) in blocos.indexed) ...[
                              if (i > 0)
                                const SizedBox(
                                  height: TabernaculoEspacamento.sp12,
                                ),
                              SizedBox(
                                width: bloco.estrofe ? double.infinity : null,
                                child: Text(
                                  bloco.texto,
                                  textAlign: bloco.estrofe
                                      ? TextAlign.center
                                      : null,
                                  style:
                                      estilo ??
                                      tema.bodyLarge?.copyWith(height: 1.7),
                                ),
                              ),
                            ],
                            // A nota nasce com altura e fade só ao salvar;
                            // apagar recolhe na hora.
                            AnimatedSize(
                              duration: notaNasceu
                                  ? duracaoDoMovimento(context, 220)
                                  : Duration.zero,
                              curve: Curves.easeOutCubic,
                              alignment: Alignment.topLeft,
                              child: AnimatedSwitcher(
                                duration: notaNasceu
                                    ? duracaoDoMovimento(context, 220)
                                    : Duration.zero,
                                switchInCurve: Curves.easeOutCubic,
                                switchOutCurve: Curves.easeOutCubic,
                                child: nota.isNotEmpty
                                    ? Padding(
                                        key: const ValueKey('nota'),
                                        padding: const EdgeInsets.only(
                                          top: TabernaculoEspacamento.sp8,
                                        ),
                                        child: Text(
                                          nota,
                                          style: tema.bodyMedium?.copyWith(
                                            fontStyle: FontStyle.italic,
                                            color: cor.onSurfaceVariant,
                                          ),
                                        ),
                                      )
                                    : const SizedBox.shrink(
                                        key: ValueKey('sem-nota'),
                                      ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              // O nó do texto: cobre o parágrafo sem desenhar nem pegar toque.
              Positioned.fill(
                child: IgnorePointer(
                  child: Semantics(
                    container: true,
                    sortKey: const OrdinalSortKey(0),
                    label: nota.isEmpty ? itens : '$itens\n$nota',
                    child: const SizedBox.expand(),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
