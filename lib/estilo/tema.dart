import 'package:material_ui/material_ui.dart';

import 'cores.dart';

/// [escalaDeLeitura] multiplica o texto corrido de leitura (bodyLarge/Medium)
/// integralmente e os títulos/rótulos com teto de 1,3× — Regra da Escala do
/// DESIGN.md: aumentar o corpo não pode estourar AppBar/Nav.
///
/// [brilho] escolhe a paleta. As telas nunca leem de [TabernaculoCores] direto: tudo sai do
/// `ColorScheme`, senão metade da interface continuaria marrom sobre pergaminho.
ThemeData construirTema({
  Brightness brilho = Brightness.dark,
  double escalaDeLeitura = 1.0,
  bool semAnimacoes = false,
}) {
  final escuro = brilho == Brightness.dark;

  // O mapeamento para os papéis do Material 3, um por um:
  //   surface                 fundo da página
  //   surfaceContainer        cartão
  //   surfaceContainerHighest cartão dentro de cartão, citação, chip
  //   primary                 título e ícone
  //   secondary               destaque: citação, referência, aba ativa
  //   tertiary                letra vermelha das falas de Deus na Bíblia
  //   outline                 borda e filete
  //   outlineVariant          divisor (o outline a 40%, ver abaixo)
  //   onSurface               corpo do texto
  //   onSurfaceVariant        apoio: legenda, rótulo, texto secundário
  final base = escuro
      ? const ColorScheme.dark(
          primary: TabernaculoCores.dourado,
          onPrimary: TabernaculoCores.fundo,
          secondary: TabernaculoCores.douradoClaro,
          onSecondary: TabernaculoCores.fundo,
          surface: TabernaculoCores.fundo,
          onSurface: TabernaculoCores.bege,
          surfaceContainer: TabernaculoCores.superficie,
          surfaceContainerHighest: TabernaculoCores.superficieAlta,
          onSurfaceVariant: TabernaculoCores.begeSuave,
          outline: TabernaculoCores.douradoEscuro,
          tertiary: TabernaculoCores.carmimClaro,
          error: Color(0xFFE57373),
        )
      : const ColorScheme.light(
          primary: TabernaculoCores.bronze,
          onPrimary: TabernaculoCores.pergaminhoAlto,
          secondary: TabernaculoCores.bronzeEscuro,
          onSecondary: TabernaculoCores.pergaminhoAlto,
          surface: TabernaculoCores.pergaminho,
          onSurface: TabernaculoCores.tinta,
          surfaceContainer: TabernaculoCores.pergaminhoAlto,
          surfaceContainerHighest: TabernaculoCores.pergaminhoFundo,
          onSurfaceVariant: TabernaculoCores.tintaSuave,
          outline: TabernaculoCores.bronzeSuave,
          tertiary: TabernaculoCores.carmim,
          error: Color(0xFF9B2C2C),
        );
  // Sem outlineVariant o Material 3 cai no onSurface: Divider, VerticalDivider
  // e a linha sob a TabBar saíam na cor cheia do texto, contra a Regra do Fio.
  final esquema = base.copyWith(
    outlineVariant: base.outline.withValues(alpha: 0.4),
  );

  // Cinzel e Montserrat são fontes variáveis, e o campo `weight` do pubspec não
  // move o eixo `wght` de uma delas: ele só rotula o arquivo. Sem `fontVariations`
  // o peso final fica por conta do casamento e da síntese de fonte do motor, que
  // variam por plataforma. `fontWeight` continua declarado porque é o que o
  // Flutter usa para escolher a família; `fontVariations` é o que pesa a letra.
  //
  // Regra da Escala (DESIGN.md): a escala do usuário multiplica inteira só
  // bodyLarge/bodyMedium. Títulos, rótulos e o resto do texto escalam só 30%
  // do solicitado (teto 1,3×) para não estourar AppBar/Nav em 2×.
  double escalarLeitura(double tamanho) => tamanho * escalaDeLeitura;
  double escalarTitulo(double tamanho) {
    final limitada = 1.0 + (escalaDeLeitura - 1.0) * 0.3;
    return tamanho * limitada.clamp(1.0, 1.3);
  }

  TextStyle titulo(double tamanho, FontWeight peso) => TextStyle(
    fontFamily: 'Cinzel',
    fontSize: escalarTitulo(tamanho),
    fontWeight: peso,
    fontVariations: [FontVariation('wght', peso.value.toDouble())],
    color: esquema.primary,
  );
  TextStyle corpo(double tamanho, {Color? cor, FontWeight? peso}) => TextStyle(
    fontFamily: 'Montserrat',
    fontSize: escalarTitulo(tamanho),
    color: cor ?? esquema.onSurface,
    fontWeight: peso,
    fontVariations: [
      FontVariation('wght', (peso ?? FontWeight.w400).value.toDouble()),
    ],
  );

  /// Texto corrido de leitura — o único que escala integralmente (1× a 2×).
  TextStyle leitura(double tamanho, {Color? cor}) => TextStyle(
    fontFamily: 'Montserrat',
    fontSize: escalarLeitura(tamanho),
    color: cor ?? esquema.onSurface,
    fontVariations: [FontVariation('wght', FontWeight.w400.value.toDouble())],
  );

  final traco = esquema.outline;

  // Regra do 0,1 segundo: o estado pressionado acende no toque, em botão,
  // ícone, chip, aba e linha, sem esperar a tela seguinte. O metal a 12%
  // aparece nos dois temas sem virar fundo de área grande.
  WidgetStateProperty<Color?> toqueImediato({double pressionado = 0.12}) =>
      WidgetStateProperty.resolveWith(
        (estados) => estados.contains(WidgetState.pressed)
            ? esquema.primary.withValues(alpha: pressionado)
            : estados.contains(WidgetState.hovered)
            ? esquema.primary.withValues(alpha: 0.05)
            : estados.contains(WidgetState.focused)
            ? esquema.primary.withValues(alpha: 0.08)
            : null,
      );

  // O movimento dos padrões do Material na curva e no teto da casa
  // (DESIGN.md): rota, expansão e barra de rolagem iguais na web, no PWA e
  // no app, e parados quando a pessoa reduziu as animações. Folha, diálogo e
  // aviso declaram o estilo na chamada (ver estiloDoMovimento).
  final estilo = AnimationStyle(
    duration: semAnimacoes ? Duration.zero : const Duration(milliseconds: 220),
    reverseDuration: semAnimacoes
        ? Duration.zero
        : const Duration(milliseconds: 200),
    curve: Curves.easeOutCubic,
    reverseCurve: Curves.easeOutCubic,
  );

  return ThemeData(
    useMaterial3: true,
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: _TransicaoDoTabernaculo(),
        TargetPlatform.iOS: _TransicaoDoTabernaculo(),
        TargetPlatform.macOS: _TransicaoDoTabernaculo(),
        TargetPlatform.windows: _TransicaoDoTabernaculo(),
        TargetPlatform.linux: _TransicaoDoTabernaculo(),
        TargetPlatform.fuchsia: _TransicaoDoTabernaculo(),
      },
    ),
    expansionTileTheme: ExpansionTileThemeData(expansionAnimationStyle: estilo),
    scrollbarTheme: ScrollbarThemeData(
      thumbVisibility: const WidgetStatePropertyAll(false),
      trackVisibility: const WidgetStatePropertyAll(false),
      interactive: true,
      thickness: const WidgetStatePropertyAll(6),
      radius: const Radius.circular(3),
      thumbColor: WidgetStatePropertyAll(
        esquema.primary.withValues(alpha: 0.55),
      ),
    ),
    // Padrão do Flutter no desktop web é denso e sem área extra: botões e
    // chips ficavam abaixo dos 48 dp.
    materialTapTargetSize: MaterialTapTargetSize.padded,
    visualDensity: VisualDensity.standard,
    brightness: brilho,
    colorScheme: esquema,
    scaffoldBackgroundColor: esquema.surface,
    canvasColor: esquema.surface,
    dividerColor: esquema.outlineVariant,
    splashColor: esquema.primary.withValues(alpha: 0.16),
    highlightColor: esquema.primary.withValues(alpha: 0.10),
    hoverColor: esquema.primary.withValues(alpha: 0.05),
    focusColor: esquema.primary.withValues(alpha: 0.08),
    textTheme: TextTheme(
      displayLarge: titulo(34, FontWeight.w700),
      displayMedium: titulo(28, FontWeight.w700),
      headlineLarge: titulo(26, FontWeight.w600),
      headlineMedium: titulo(22, FontWeight.w600),
      headlineSmall: titulo(19, FontWeight.w600),
      titleLarge: titulo(18, FontWeight.w600),
      titleMedium: corpo(16, peso: FontWeight.w600),
      titleSmall: corpo(
        14,
        peso: FontWeight.w600,
        cor: esquema.onSurfaceVariant,
      ),
      bodyLarge: leitura(17),
      bodyMedium: leitura(15),
      bodySmall: corpo(13, cor: esquema.onSurfaceVariant),
      labelLarge: corpo(14, peso: FontWeight.w600),
      labelMedium: corpo(12, cor: esquema.onSurfaceVariant),
      // Sem isto o labelSmall caía na tipografia padrão do Material (Roboto),
      // uma terceira família contra a Regra das Duas Vozes.
      labelSmall: corpo(
        11,
        peso: FontWeight.w600,
        cor: esquema.onSurfaceVariant,
      ),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: esquema.surface,
      foregroundColor: esquema.primary,
      elevation: 0,
      centerTitle: true,
      titleTextStyle: titulo(20, FontWeight.w600),
    ),
    // Regra do Metal dos ícones: ícone com ação é pintado no metal
    // (cor.primary — dourado no escuro, bronze no claro, igual ao compartilhar
    // dos livros), nunca em onSurfaceVariant, branco ou outro acento.
    // Desabilitado apaga a 38% como no Material. `color:` explícito ainda vence;
    // não use para ícone de ação. Ícone decorativo pode sair do metal.
    iconTheme: IconThemeData(color: esquema.primary),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        foregroundColor: esquema.primary,
        animationDuration: semAnimacoes
            ? Duration.zero
            : const Duration(milliseconds: 140),
      ).copyWith(overlayColor: toqueImediato(pressionado: 0.16)),
    ),
    cardTheme: CardThemeData(
      color: esquema.surfaceContainer,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: traco.withValues(alpha: 0.35)),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: esquema.surfaceContainer,
      // O padrão M3 é 3; sem sombra visível, mas a Regra do Chapado pede 0.
      elevation: 0,
      indicatorColor: traco.withValues(alpha: 0.45),
      overlayColor: toqueImediato(),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (estados) => corpo(
          11,
          peso: FontWeight.w600,
          cor: estados.contains(WidgetState.selected)
              ? esquema.secondary
              : esquema.onSurfaceVariant,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (estados) => IconThemeData(
          color: estados.contains(WidgetState.selected)
              ? esquema.secondary
              : esquema.onSurfaceVariant,
        ),
      ),
    ),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: esquema.surfaceContainer,
      indicatorColor: traco.withValues(alpha: 0.45),
      selectedIconTheme: IconThemeData(color: esquema.secondary),
      unselectedIconTheme: IconThemeData(color: esquema.onSurfaceVariant),
      selectedLabelTextStyle: corpo(
        12,
        peso: FontWeight.w600,
        cor: esquema.secondary,
      ),
      unselectedLabelTextStyle: corpo(
        12,
        peso: FontWeight.w600,
        cor: esquema.onSurfaceVariant,
      ),
    ),
    tabBarTheme: TabBarThemeData(
      labelColor: esquema.secondary,
      unselectedLabelColor: esquema.onSurfaceVariant,
      indicatorColor: esquema.primary,
      overlayColor: toqueImediato(),
      labelStyle: corpo(14, peso: FontWeight.w600),
      unselectedLabelStyle: corpo(14, peso: FontWeight.w600),
    ),
    // Regra do Chapado: nenhum botão ganha sombra, nem no hover (o padrão do
    // Material 3 eleva o FilledButton). Cantos de 12px, não a pílula padrão.
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        animationDuration: semAnimacoes
            ? Duration.zero
            : const Duration(milliseconds: 140),
        elevation: 0,
        shadowColor: Colors.transparent,
        shape: _cantosDeBotao,
        textStyle: corpo(14, peso: FontWeight.w600),
      ).copyWith(overlayColor: toqueImediato(pressionado: 0.18)),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style:
          OutlinedButton.styleFrom(
            foregroundColor: esquema.secondary,
            shape: _cantosDeBotao,
            textStyle: corpo(14, peso: FontWeight.w600),
          ).copyWith(
            overlayColor: toqueImediato(),
            // Desabilitado, o fio apaga junto com a letra: senão o botão parecia
            // ativo e só a letra a 38% dizia o contrário.
            side: WidgetStateProperty.resolveWith(
              (estados) => BorderSide(
                color: estados.contains(WidgetState.disabled)
                    ? esquema.onSurface.withValues(alpha: 0.12)
                    : traco.withValues(alpha: 0.5),
              ),
            ),
          ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        animationDuration: semAnimacoes
            ? Duration.zero
            : const Duration(milliseconds: 140),
        foregroundColor: esquema.secondary,
        shape: _cantosDeBotao,
        textStyle: corpo(14, peso: FontWeight.w600),
      ).copyWith(overlayColor: toqueImediato()),
    ),
    // Superfícies flutuantes sem sombra se separam da página pelo tom mais alto
    // e pelo fio do metal cheio (presença, na Regra do Fio): com o fundo do
    // cartão e o fio a 35%, o menu sumia contra a página no tema claro.
    popupMenuTheme: PopupMenuThemeData(
      color: esquema.surfaceContainerHighest,
      iconColor: esquema.primary,
      elevation: 0,
      shadowColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: traco),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: esquema.surfaceContainerHighest,
      // O chip escolhido usa o metal cheio com a letra do contrário por cima,
      // igual nas duas paletas. Antes o escuro pintava o fundo de douradoEscuro
      // e deixava a letra bege: 3,7:1, abaixo do mínimo para texto, e o rótulo
      // do mês ou da leitura selecionada era justamente o mais difícil de ler
      // da régua inteira. Com o metal cheio dá 6,8:1 no escuro e 6,0:1 no claro.
      selectedColor: esquema.primary,
      showCheckmark: false,
      labelStyle: corpo(13),
      secondaryLabelStyle: corpo(13, cor: esquema.onPrimary),
      side: BorderSide(color: traco.withValues(alpha: 0.5)),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    listTileTheme: ListTileThemeData(
      textColor: esquema.onSurface,
      iconColor: esquema.primary,
      selectedTileColor: esquema.primary.withValues(alpha: 0.10),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: esquema.surfaceContainer,
      hintStyle: corpo(15, cor: esquema.onSurfaceVariant),
      // O traço do tema (outline) fica abaixo dos 3:1 que a borda de um campo
      // pede; o campo usa a cor de apoio do texto.
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: esquema.onSurfaceVariant),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: esquema.onSurfaceVariant),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: esquema.primary),
      ),
      // Sem estes o Material usava, no hover do campo com erro, uma cor que o
      // esquema não define e que sumia contra o fundo.
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: esquema.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: esquema.error, width: 2),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: esquema.surfaceContainer,
      // O padrão do Material 3 é 28px de raio e elevação 6: fora da escala de
      // 10–14px do DESIGN.md e da Regra do Chapado.
      elevation: 0,
      shape: _cantosDeDialogo,
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: esquema.surfaceContainer,
      elevation: 0,
      modalElevation: 0,
      shape: _cantosDeFolha,
      showDragHandle: true,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: esquema.surfaceContainerHighest,
      contentTextStyle: corpo(14),
      // Sem isto a ação ("Desfazer") caía no inversePrimary, que sem valor no
      // esquema vira onPrimary: couro sobre couro, 1,3:1.
      actionTextColor: esquema.secondary,
      // O X do aviso que fica (leitor de tela, ver _mostrarNo): no padrão ele
      // é claro, feito para fundo escuro, e sumia no pergaminho. Metal, como
      // a ação ao lado.
      closeIconColor: esquema.secondary,
      elevation: 0,
      // Sem sombra, o fio do metal cheio separa o aviso da página.
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: traco),
      ),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      // O anel de carregamento é o único elemento que o Material tingia com a
      // cor padrão dele; o resto do app usa o metal do tema em todo lugar.
      color: esquema.primary,
      circularTrackColor: traco.withValues(alpha: 0.4),
      linearTrackColor: esquema.surfaceContainerHighest,
    ),
    datePickerTheme: DatePickerThemeData(
      backgroundColor: esquema.surfaceContainer,
      headerBackgroundColor: esquema.surfaceContainerHighest,
      headerForegroundColor: esquema.primary,
      todayForegroundColor: WidgetStatePropertyAll(esquema.secondary),
      todayBorder: BorderSide(color: esquema.primary),
      // O seletor de data ignora o dialogTheme no Material 3 e cai no próprio
      // padrão de 28px: a forma precisa ser declarada aqui também.
      elevation: 0,
      shape: _cantosDeDialogo,
    ),
    timePickerTheme: TimePickerThemeData(
      // Mesmo caso do seletor de data: o padrão M3 é 28px, e o fundo padrão
      // (surfaceContainerHigh) cai no tom da página neste esquema.
      backgroundColor: esquema.surfaceContainer,
      elevation: 0,
      shape: _cantosDeDialogo,
      // O padrão M3 pinta o AM/PM selecionado com o tertiaryContainer, que
      // neste esquema cai no carmim — cor que o DESIGN reserva às falas de
      // Deus. O selecionado é estado: metal cheio com a letra do contrário.
      dayPeriodColor: WidgetStateColor.resolveWith(
        (estados) => estados.contains(WidgetState.selected)
            ? esquema.primary
            : Colors.transparent,
      ),
      dayPeriodTextColor: WidgetStateColor.resolveWith(
        (estados) => estados.contains(WidgetState.selected)
            ? esquema.onPrimary
            : esquema.onSurfaceVariant,
      ),
      entryModeIconColor: esquema.primary,
    ),
  );
}

const _cantosDeBotao = RoundedRectangleBorder(
  borderRadius: BorderRadius.all(Radius.circular(12)),
);

/// Diálogo e folha são superfícies de conteúdo, como o cartão: 14px, não os
/// 28px que o Material 3 traz de fábrica.
const _cantosDeDialogo = RoundedRectangleBorder(
  borderRadius: BorderRadius.all(Radius.circular(14)),
);

/// A folha cresce a partir do pé da tela: só o topo é arredondado.
const _cantosDeFolha = RoundedRectangleBorder(
  borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
);

/// Regra do Peso Variável (DESIGN.md): Cinzel e Montserrat são variáveis, e
/// trocar só o `fontWeight` de um estilo do tema deixa o eixo `wght` no peso
/// antigo, então a letra não engrossa. Use isto em vez de
/// `copyWith(fontWeight:)`.
extension PesoVariavel on TextStyle {
  TextStyle comPeso(FontWeight peso) => copyWith(
    fontWeight: peso,
    fontVariations: [FontVariation('wght', peso.value.toDouble())],
  );
}

/// A transição de rota do Tabernáculo: fade com deslize curto no sentido da
/// navegação, igual em todo sistema e no voltar do navegador. Abertura por
/// link direto nasce pronta (a primeira rota não anima), e com animações
/// reduzidas a troca é imediata.
class _TransicaoDoTabernaculo extends PageTransitionsBuilder {
  const _TransicaoDoTabernaculo();

  @override
  Duration get transitionDuration => const Duration(milliseconds: 240);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 200);

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    final entrada = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeOutCubic,
    );
    final saida = CurvedAnimation(
      parent: secondaryAnimation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeOutCubic,
    );
    return FadeTransition(
      opacity: entrada,
      child: AnimatedBuilder(
        animation: Listenable.merge([entrada, saida]),
        builder: (context, filho) => Transform.translate(
          offset: Offset(24 * (1 - entrada.value) - 12 * saida.value, 0),
          child: filho,
        ),
        child: child,
      ),
    );
  }
}
