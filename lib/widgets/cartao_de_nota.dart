import 'dart:async' show scheduleMicrotask;

import 'package:material_ui/material_ui.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../estilo/espacamento.dart';
import '../funcoes/dialogos.dart';
import 'caixa_de_citacao.dart';
import 'carrega_uma_vez.dart';
import 'movimento.dart';

/// Um favorito ou anotação na tela de Notas: a referência, o texto marcado e
/// a nota, com editar e remover. Serve às três origens (Bíblia, Devocional e
/// Biblioteca), que só diferem em de onde vem o texto, para onde o toque leva
/// e onde a nota é guardada; isso tudo chega por parâmetro.
class TabernaculoCartaoDeNota extends StatefulWidget {
  const TabernaculoCartaoDeNota({
    super.key,
    required this.referencia,
    required this.chaveDoTexto,
    required this.carregarTexto,
    required this.nota,
    required this.mostrarNota,
    required this.aoAbrir,
    required this.aoSalvarNota,
    required this.aoRemover,
    this.mensagemDeFalha = 'Não foi possível carregar este texto',
    this.maxLinhas,
    this.origem,
  });

  /// "João 3:16", "Manhã, 17 de novembro" ou "Respigas, capítulo 3".
  final String referencia;

  /// Identifica o texto para o [TabernaculoCarregaUmaVez] não recarregá-lo a
  /// cada quadro.
  final String chaveDoTexto;

  /// O texto não é guardado junto da marcação: é lido sob demanda, da versão
  /// salva, e assim uma correção no asset se reflete aqui.
  final Future<String> Function() carregarTexto;

  final String nota;
  final bool mostrarNota;
  final VoidCallback aoAbrir;

  /// Grava a nota editada (vazia apaga).
  final Future<void> Function(String nota) aoSalvarNota;

  /// Tira o favorito, depois de confirmado.
  final Future<void> Function() aoRemover;

  /// O que aparece no lugar do texto quando ele não carrega: a referência e a
  /// nota continuam visíveis, então basta uma linha.
  final String mensagemDeFalha;

  /// Nulo mostra o texto inteiro (um versículo); os parágrafos de livro e de
  /// devocional são longos e param em poucas linhas.
  final int? maxLinhas;

  /// De onde veio o item ("Bíblia", "Devocional", nome do livro); só a visão
  /// que junta as três origens mostra.
  final String? origem;

  @override
  State<TabernaculoCartaoDeNota> createState() =>
      _TabernaculoCartaoDeNotaState();
}

class _TabernaculoCartaoDeNotaState extends State<TabernaculoCartaoDeNota> {
  /// Removendo: o cartão colapsa e esmaece antes de sair da lista, para a
  /// remoção confirmada não fazer os cartões de baixo pularem de uma vez.
  /// A remoção de verdade só roda no fim do colapso (ou na hora, com as
  /// animações reduzidas).
  bool _saindo = false;
  bool _removeu = false;

  String get referencia => widget.referencia;
  String get chaveDoTexto => widget.chaveDoTexto;
  Future<String> Function() get carregarTexto => widget.carregarTexto;
  String get nota => widget.nota;
  bool get mostrarNota => widget.mostrarNota;
  VoidCallback get aoAbrir => widget.aoAbrir;
  Future<void> Function(String nota) get aoSalvarNota => widget.aoSalvarNota;
  String get mensagemDeFalha => widget.mensagemDeFalha;
  int? get maxLinhas => widget.maxLinhas;
  String? get origem => widget.origem;

  @override
  void dispose() {
    // Sair da tela no meio do colapso não cancela a remoção confirmada.
    if (_saindo && !_removeu) {
      _removeu = true;
      final remover = widget.aoRemover;
      scheduleMicrotask(remover);
    }
    super.dispose();
  }

  Future<void> _remover() async {
    if (_removeu) return;
    _removeu = true;
    await widget.aoRemover();
  }

  @override
  Widget build(BuildContext context) {
    final cor = Theme.of(context).colorScheme;
    final tema = Theme.of(context).textTheme;

    final cartao = TabernaculoHoverMetal(
      child: Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: aoAbrir,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              TabernaculoEspacamento.sp16,
              TabernaculoEspacamento.sp12,
              TabernaculoEspacamento.sp8,
              TabernaculoEspacamento.sp12,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (origem != null)
                            Text(
                              origem!,
                              style: tema.labelMedium?.copyWith(
                                color: cor.onSurfaceVariant,
                              ),
                            ),
                          Text(
                            referencia,
                            style: tema.titleSmall?.copyWith(
                              color: cor.secondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Editar anotação de $referencia',
                      icon: const FaIcon(
                        FontAwesomeIcons.penToSquare,
                        size: 20,
                      ),
                      onPressed: () async {
                        final editada = await editarNota(
                          context,
                          referencia: referencia,
                          notaAtual: nota,
                        );
                        if (editada != null) await aoSalvarNota(editada);
                      },
                    ),
                    IconButton(
                      tooltip: 'Remover $referencia dos favoritos',
                      icon: const FaIcon(FontAwesomeIcons.trash, size: 20),
                      onPressed: () async {
                        final confirmou = await confirmarRemocao(
                          context,
                          referencia: referencia,
                          comNota: nota.isNotEmpty,
                        );
                        if (!confirmou || !mounted) return;
                        // O foco sai do cartão antes de ele sumir, para quem
                        // navega pelo teclado não voltar ao começo da tela.
                        final foco = FocusManager.instance.primaryFocus;
                        if (foco?.context
                                ?.findAncestorWidgetOfExactType<
                                  TabernaculoCartaoDeNota
                                >() ==
                            widget) {
                          FocusScope.of(this.context).nextFocus();
                        }
                        if (MediaQuery.disableAnimationsOf(this.context)) {
                          await _remover();
                        } else {
                          setState(() => _saindo = true);
                        }
                      },
                    ),
                  ],
                ),
                const SizedBox(height: TabernaculoEspacamento.sp4),
                TabernaculoCarregaUmaVez<String>(
                  chave: chaveDoTexto,
                  carregar: carregarTexto,
                  // O texto entra com fade curto quando chega; a chave é o
                  // estado (espera/texto/erro), não o texto, para um redesenho
                  // não repetir o fade.
                  construir: (context, snap) => TabernaculoTroca(
                    milissegundos: 180,
                    deslocamento: Offset.zero,
                    child: Text(
                      snap.hasError ? mensagemDeFalha : snap.data ?? '',
                      key: ValueKey(
                        snap.hasError
                            ? 'erro'
                            : snap.data == null
                            ? 'espera'
                            : 'texto',
                      ),
                      maxLines: maxLinhas,
                      overflow: maxLinhas == null
                          ? null
                          : TextOverflow.ellipsis,
                      style: tema.bodyMedium?.copyWith(
                        height: 1.55,
                        fontStyle: snap.hasError ? FontStyle.italic : null,
                        color: snap.hasError ? cor.onSurfaceVariant : null,
                      ),
                    ),
                  ),
                ),
                // A caixa da nota abre e fecha com a altura animada (editar,
                // apagar a nota, trocar de aba), em vez de empurrar o cartão
                // de uma vez.
                TabernaculoAltura(
                  milissegundos: 220,
                  alinhamento: Alignment.topLeft,
                  child: mostrarNota && nota.isNotEmpty
                      ? Column(
                          key: ValueKey('nota:${nota.hashCode}'),
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: TabernaculoEspacamento.sp12),
                            TabernaculoCaixaDeCitacao(
                              expandir: true,
                              child: Text(
                                nota,
                                style: tema.bodyMedium?.copyWith(
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                            ),
                          ],
                        )
                      : const SizedBox.shrink(key: ValueKey('sem-nota')),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (!_saindo) return cartao;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 1, end: 0),
      duration: duracaoDoMovimento(context, 250),
      curve: Curves.easeOutCubic,
      onEnd: _remover,
      builder: (context, t, filho) => ClipRect(
        child: Align(
          alignment: Alignment.topCenter,
          heightFactor: t,
          child: Opacity(opacity: t, child: filho),
        ),
      ),
      // Saindo, fora do toque e da semântica: o cartão já foi confirmado
      // fora, e o foco não fica preso num botão que está sumindo.
      child: IgnorePointer(child: ExcludeSemantics(child: cartao)),
    );
  }
}

/// A lista de cartões de uma aba de Notas, ou o [vazio] quando não há nenhum.
class TabernaculoListaDeNotas extends StatelessWidget {
  const TabernaculoListaDeNotas({
    super.key,
    required this.quantidade,
    required this.construir,
    required this.vazio,
  });

  final int quantidade;

  /// Constrói o cartão de índice dado, sob demanda (a lista pode ter
  /// centenas de favoritos).
  final IndexedWidgetBuilder construir;
  final Widget vazio;

  @override
  Widget build(BuildContext context) {
    if (quantidade == 0) return vazio;
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(
        TabernaculoEspacamento.sp16,
        TabernaculoEspacamento.sp16,
        TabernaculoEspacamento.sp16,
        TabernaculoEspacamento.sp32,
      ),
      itemCount: quantidade,
      separatorBuilder: (_, _) =>
          const SizedBox(height: TabernaculoEspacamento.sp10),
      itemBuilder: construir,
    );
  }
}
