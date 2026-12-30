import 'package:material_ui/material_ui.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';

import '../dados/modelos.dart';
import '../dados/planos.dart';
import '../dados/dia_da_leitura.dart';
import '../estilo/espacamento.dart';
import 'botao.dart';
import 'cartao.dart';
import 'faixa.dart';
import 'marca_de_lido.dart';
import 'movimento.dart';

class TabernaculoBotaoDeCapituloDaBiblioteca extends StatelessWidget {
  const TabernaculoBotaoDeCapituloDaBiblioteca({
    super.key,
    required this.slug,
    required this.capitulo,
  });

  final String slug;
  final int capitulo;

  @override
  Widget build(BuildContext context) {
    final rotulo = '${nomeDaObraDaBiblioteca(slug)} $capitulo';
    return TabernaculoBotaoSecundario.icon(
      icon: const FaIcon(FontAwesomeIcons.bookBookmark, size: 17),
      label: Text(rotulo),
      onPressed: () => context.push('/biblioteca/$slug/$capitulo'),
    );
  }
}

/// Um dia de leitura: número, o que se lê e o botão de marcar como lido.
///
/// O botão de marcar é o [TabernaculoBotaoDeLido], com texto ("Marcar como
/// lido" / "Dia lido"), o mesmo dos cartões da Hoje.
///
/// Serve o cronograma anual (com data e borda dourada no dia de hoje) e os
/// dias dos planos do usuário (uma sequência de 1 a N), porque são a mesma
/// peça de UI.
class TabernaculoCartaoDeDia extends StatefulWidget {
  const TabernaculoCartaoDeDia({
    super.key,
    required this.numero,
    required this.rotulo,
    required this.itens,
    required this.lido,
    required this.aoAlternar,
    this.destacar = false,
    this.dia,
    this.somenteLeitura = false,
    this.pedeConta = false,
    this.titulo,
    this.descricao,
    this.expansivel = false,
    this.abertoPorPadrao = false,
  });

  final int numero;
  final String rotulo;
  final List<ItemDoDia> itens;
  final bool lido;

  /// Título e descrição do dia, quando o plano os traz escritos à mão (os
  /// planos montados a partir de livros e dias não têm). Ficam acima dos
  /// trechos, como o tema do dia num plano de sermões.
  final String? titulo;
  final String? descricao;

  /// Borda dourada plena, para o dia de hoje se achar de relance dentro de
  /// uma lista de trinta e um cartões parecidos.
  final bool destacar;
  final VoidCallback aoAlternar;

  /// O dia a marcar quando a leitura chega ao fim dele, repassado às faixas
  /// (ver [DiaDaLeitura]).
  final DiaDaLeitura? dia;

  /// Registro de um ano que já passou: o botão de marcar some e o estado de
  /// lido fica só no número e no rótulo. Abrir a leitura continua valendo.
  final bool somenteLeitura;

  /// Sem conta, marcar só pede para entrar (ver [rotuloDoBotaoDeLido]).
  final bool pedeConta;

  /// Num plano longo o cartão nasce recolhido: número e resumo à vista, e
  /// os capítulos com faixa e botão só ao abrir o dia. Montar os capítulos
  /// de 365 dias de uma vez pesava a navegação.
  final bool expansivel;

  /// O dia de hoje (ou o próximo não lido) já nasce aberto.
  final bool abertoPorPadrao;

  @override
  State<TabernaculoCartaoDeDia> createState() => _CartaoDeDiaState();
}

class _CartaoDeDiaState extends State<TabernaculoCartaoDeDia> {
  late bool _aberto = !widget.expansivel || widget.abertoPorPadrao;

  int get numero => widget.numero;
  String get rotulo => widget.rotulo;
  List<ItemDoDia> get itens => widget.itens;
  bool get lido => widget.lido;
  String? get titulo => widget.titulo;
  String? get descricao => widget.descricao;
  bool get destacar => widget.destacar;
  VoidCallback get aoAlternar => widget.aoAlternar;
  DiaDaLeitura? get dia => widget.dia;
  bool get somenteLeitura => widget.somenteLeitura;
  bool get pedeConta => widget.pedeConta;

  @override
  Widget build(BuildContext context) {
    final cor = Theme.of(context).colorScheme;
    final tema = Theme.of(context).textTheme;
    // Marcar o dia celebra uma vez; abrir já lido, não. A borda do destaque
    // e as cores do número, do título e do rótulo andam até o estado novo
    // em vez de trocarem secas.
    return TabernaculoCelebracaoAoConcluir(
      identidade: (numero, rotulo),
      concluido: lido && !somenteLeitura,
      child: TabernaculoHoverMetal(
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: destacar ? 1 : 0),
          duration: duracaoDoMovimento(context, 250),
          curve: Curves.easeOutCubic,
          builder: (context, t, filho) => Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(
                color: Color.lerp(
                  cor.outline.withValues(alpha: 0.35),
                  cor.primary,
                  t,
                )!,
                width: 1 + 0.6 * t,
              ),
            ),
            child: filho,
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              TabernaculoEspacamento.sp14,
              TabernaculoEspacamento.sp12,
              TabernaculoEspacamento.sp14,
              TabernaculoEspacamento.sp4,
            ),
            child: _tocavel(
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Só leitura: o dia vira um nó só ("Dia 3, 3 de janeiro, lido") em
                  // vez de número, rótulo e "Dia lido" soltos; as faixas, que são
                  // botões, continuam separadas.
                  Semantics(
                    container: true,
                    label: somenteLeitura
                        ? 'Dia $numero, $rotulo, ${lido ? 'lido' : 'não lido'}'
                        : null,
                    excludeSemantics: somenteLeitura,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minWidth: 34),
                      child: AnimatedDefaultTextStyle(
                        duration: duracaoDoMovimento(context, 250),
                        curve: Curves.easeOutCubic,
                        style:
                            tema.headlineSmall?.copyWith(
                              color: lido ? cor.secondary : cor.primary,
                            ) ??
                            const TextStyle(),
                        child: Text('$numero'),
                      ),
                    ),
                  ),
                  const SizedBox(width: TabernaculoEspacamento.sp8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (titulo != null) ...[
                          // `container`: o título é um nó só dele, não o cartão do dia
                          // inteiro como cabeçalho.
                          Semantics(
                            container: true,
                            header: true,
                            child: AnimatedDefaultTextStyle(
                              duration: duracaoDoMovimento(context, 250),
                              curve: Curves.easeOutCubic,
                              style:
                                  tema.titleSmall?.copyWith(
                                    color: lido
                                        ? cor.onSurfaceVariant
                                        : cor.primary,
                                  ) ??
                                  const TextStyle(),
                              child: Text(titulo!),
                            ),
                          ),
                          const SizedBox(height: TabernaculoEspacamento.sp2),
                        ],
                        // Um nó por bloco de texto: os que sobram no nó do cartão são
                        // lidos antes do título.
                        Semantics(
                          container: !somenteLeitura,
                          child: ExcludeSemantics(
                            excluding: somenteLeitura,
                            child: AnimatedDefaultTextStyle(
                              duration: duracaoDoMovimento(context, 250),
                              curve: Curves.easeOutCubic,
                              style:
                                  tema.bodyMedium?.copyWith(
                                    decoration: lido
                                        ? TextDecoration.lineThrough
                                        : null,
                                    color: lido
                                        ? cor.onSurfaceVariant
                                        : cor.onSurface,
                                  ) ??
                                  const TextStyle(),
                              child: Text(rotulo),
                            ),
                          ),
                        ),
                        if (_aberto) ...[
                          if (descricao != null) ...[
                            const SizedBox(height: TabernaculoEspacamento.sp4),
                            // bodyMedium, não bodySmall: é texto de leitura, e
                            // bodySmall cresce só 30% da escala (teto de 1,3×) para
                            // quem aumenta a fonte do sistema.
                            Semantics(
                              container: true,
                              child: Text(
                                descricao!,
                                style: tema.bodyMedium?.copyWith(
                                  color: cor.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: TabernaculoEspacamento.sp10),
                          Wrap(
                            spacing: TabernaculoEspacamento.sp8,
                            runSpacing: TabernaculoEspacamento.sp8,
                            children: [
                              for (final item in itens)
                                switch (item) {
                                  ItemDeCapitulo(:final faixa) =>
                                    TabernaculoBotaoDeFaixa(
                                      faixa: faixa,
                                      dia: dia,
                                    ),
                                  ItemDeDevocional(
                                    :final tipo,
                                    :final chaveDoDia,
                                  ) =>
                                    TabernaculoBotaoDeDevocional(
                                      tipo: tipo,
                                      chaveDoDia: chaveDoDia,
                                    ),
                                  ItemDaBiblioteca(
                                    :final slug,
                                    :final capitulo,
                                  ) =>
                                    TabernaculoBotaoDeCapituloDaBiblioteca(
                                      slug: slug,
                                      capitulo: capitulo,
                                    ),
                                },
                            ],
                          ),
                          const SizedBox(height: TabernaculoEspacamento.sp4),
                          if (somenteLeitura)
                            // A mesma altura lido ou não, para a lista do ano não
                            // ondular conforme os dias lidos.
                            Padding(
                              padding: const EdgeInsets.only(
                                bottom: TabernaculoEspacamento.sp8,
                              ),
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  minHeight: 20,
                                ),
                                child: lido
                                    ? ExcludeSemantics(
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            ExcludeSemantics(
                                              child: IconTheme.merge(
                                                data: IconThemeData(
                                                  color: cor.secondary,
                                                ),
                                                child:
                                                    const TabernaculoMarcaDeLido(
                                                      lido: true,
                                                    ),
                                              ),
                                            ),
                                            const SizedBox(
                                              width: TabernaculoEspacamento.sp8,
                                            ),
                                            Text(
                                              'Dia lido',
                                              style: tema.labelLarge?.copyWith(
                                                color: cor.secondary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      )
                                    : null,
                              ),
                            )
                          else
                            TabernaculoBotaoDeLido(
                              lido: lido,
                              rotulo: rotulo,
                              pedeConta: pedeConta,
                              aoAlternar: aoAlternar,
                            ),
                        ],
                      ],
                    ),
                  ),
                  if (widget.expansivel)
                    Padding(
                      padding: const EdgeInsets.only(
                        left: TabernaculoEspacamento.sp8,
                        top: TabernaculoEspacamento.sp6,
                      ),
                      child: AnimatedRotation(
                        turns: _aberto ? 0.5 : 0,
                        duration: duracaoDoMovimento(context, 220),
                        curve: Curves.easeOutCubic,
                        child: FaIcon(
                          FontAwesomeIcons.chevronDown,
                          size: 16,
                          color: cor.primary,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Recolhido, o cartão inteiro é o botão que abre o dia; aberto, os
  /// botões de capítulo e de marcar continuam vencendo o toque.
  Widget _tocavel(Widget filho) {
    if (!widget.expansivel) return filho;
    return Semantics(
      button: true,
      expanded: _aberto,
      label: 'Dia $numero, $rotulo',
      hint: _aberto ? 'Recolher o dia' : 'Mostrar os capítulos do dia',
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => setState(() => _aberto = !_aberto),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: filho,
        ),
      ),
    );
  }
}
