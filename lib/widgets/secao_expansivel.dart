import 'package:material_ui/material_ui.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import 'movimento.dart';

/// Envolve uma seção de referência (lida uma vez, raramente revisitada) num
/// `ExpansionTile` colapsado por padrão — mesma técnica de
/// `_SecaoDeLembretesExpansivel` em `folha_de_ajustes.dart`, para não exigir
/// rolar por texto estático até chegar em Ajuda e Conta e privacidade.
class TabernaculoSecaoExpansivel extends StatefulWidget {
  const TabernaculoSecaoExpansivel({
    super.key,
    required this.icone,
    required this.titulo,
    required this.children,
    this.abertaPorPadrao = false,
    this.controlador,
    this.aoMudar,
  });

  final FaIconData icone;
  final String titulo;
  final List<Widget> children;

  /// Só a seção com um CTA interativo (a demonstração de voz) deveria abrir
  /// já expandida — as outras três são texto de crédito, sem ação, e ficam
  /// fechadas como o resto do padrão.
  final bool abertaPorPadrao;

  /// Para abrir ou recolher a seção de fora (os blocos do Devocional).
  final ExpansibleController? controlador;
  final ValueChanged<bool>? aoMudar;

  @override
  State<TabernaculoSecaoExpansivel> createState() => _SecaoExpansivelState();
}

class _SecaoExpansivelState extends State<TabernaculoSecaoExpansivel> {
  /// Para o chevron girar junto, inclusive quando quem abre é o
  /// controlador de fora (os blocos do Devocional).
  late bool _aberta = widget.controlador?.isExpanded ?? widget.abertaPorPadrao;

  FaIconData get icone => widget.icone;
  String get titulo => widget.titulo;
  List<Widget> get children => widget.children;
  bool get abertaPorPadrao => widget.abertaPorPadrao;
  ExpansibleController? get controlador => widget.controlador;
  ValueChanged<bool>? get aoMudar => widget.aoMudar;

  @override
  void initState() {
    super.initState();
    controlador?.addListener(_aoMudarControlador);
  }

  @override
  void didUpdateWidget(TabernaculoSecaoExpansivel antiga) {
    super.didUpdateWidget(antiga);
    if (antiga.controlador != controlador) {
      antiga.controlador?.removeListener(_aoMudarControlador);
      controlador?.addListener(_aoMudarControlador);
      _aberta = controlador?.isExpanded ?? abertaPorPadrao;
    }
  }

  @override
  void dispose() {
    controlador?.removeListener(_aoMudarControlador);
    super.dispose();
  }

  void _aoMudarControlador() {
    final aberta = controlador?.isExpanded ?? _aberta;
    if (aberta != _aberta && mounted) setState(() => _aberta = aberta);
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context).textTheme;
    final cor = Theme.of(context).colorScheme;
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: EdgeInsets.zero,
        childrenPadding: EdgeInsets.zero,
        // Mesmo tamanho dos ícones de Ajuda/Conta e privacidade nesta tela
        // (FaIcon sem `size:` explícito) — um `size: 18` menor aqui destoava
        // do resto da tela.
        // Largura fixa: cada desenho tem a sua, e os títulos de seções vizinhas
        // começavam em colunas diferentes.
        leading: SizedBox(
          width: 28,
          child: Center(
            widthFactor: 1,
            child: FaIcon(icone, color: cor.primary),
          ),
        ),
        initiallyExpanded: abertaPorPadrao,
        controller: controlador,
        // Altura e fade da expansão na gramática do app, e parada com as
        // animações reduzidas.
        expansionAnimationStyle: estiloDoMovimento(
          context,
          milissegundos: 250,
          voltaMilissegundos: 220,
        ),
        trailing: AnimatedRotation(
          turns: _aberta ? 0.5 : 0,
          duration: duracaoDoMovimento(context, 220),
          curve: Curves.easeOutCubic,
          child: FaIcon(FontAwesomeIcons.chevronDown, color: cor.primary),
        ),
        onExpansionChanged: (aberta) {
          setState(() => _aberta = aberta);
          aoMudar?.call(aberta);
        },
        // Cabeçalho semântico: sem isto, quem navega por leitor de tela só
        // consegue rolar linearmente, sem pular de seção em seção.
        title: Semantics(
          header: true,
          child: Text(titulo, style: tema.headlineSmall),
        ),
        children: children,
      ),
    );
  }
}
