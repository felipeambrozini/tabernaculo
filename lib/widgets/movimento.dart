import 'dart:async';
import 'dart:math' as math;

import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../estilo/espacamento.dart';
import 'candeia.dart';

/// A gramática comum do movimento do Tabernáculo (ver DESIGN.md, Movimento):
/// curto, `easeOutCubic`, sem quique, e tudo parado com animações reduzidas.
/// As telas compõem estes blocos em vez de inventar duração e curva próprias.

/// Duração pedida, ou zero quando a pessoa reduziu as animações.
Duration duracaoDoMovimento(BuildContext context, int milissegundos) =>
    MediaQuery.disableAnimationsOf(context)
    ? Duration.zero
    : Duration(milliseconds: milissegundos);

/// O estilo para o que o Material anima por baixo (folha, diálogo, aviso):
/// na web o `prefers-reduced-motion` não chega a esses padrões sozinho, então
/// cada chamada declara a duração já resolvida com a preferência.
AnimationStyle estiloDoMovimento(
  BuildContext context, {
  int milissegundos = 200,
  int voltaMilissegundos = 180,
}) => AnimationStyle(
  duration: duracaoDoMovimento(context, milissegundos),
  reverseDuration: duracaoDoMovimento(context, voltaMilissegundos),
  curve: Curves.easeOutCubic,
  reverseCurve: Curves.easeOutCubic,
);

/// Entrada de um cartão ou item: fade com subida curta, uma vez só por
/// [chaveDeEntrada] na sessão. Voltar para a tela, rolar, filtrar e buscar
/// não repetem a cascata porque a chave já foi vista. Sem chave, anima na
/// primeira montagem deste widget (mensagem nova, lote novo da busca).
///
/// [indice] escalona a cascata: cada item espera um pouco mais que o
/// anterior, com teto para a tela inteira não passar de meio segundo.
class TabernaculoEntrada extends StatefulWidget {
  const TabernaculoEntrada({
    super.key,
    required this.child,
    this.chaveDeEntrada,
    this.indice = 0,
    this.deslocamento = 8,
    this.milissegundos = 220,
  });

  final Widget child;
  final Object? chaveDeEntrada;
  final int indice;
  final double deslocamento;
  final int milissegundos;

  static final Set<Object> _vistas = {};

  @visibleForTesting
  static void limparEntradasVistas() => _vistas.clear();

  @override
  State<TabernaculoEntrada> createState() => _TabernaculoEntradaState();
}

class _TabernaculoEntradaState extends State<TabernaculoEntrada>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controle;
  Timer? _atraso;
  bool _comecou = false;
  bool _pronto = false;

  @override
  void initState() {
    super.initState();
    final chave = widget.chaveDeEntrada;
    _pronto = chave != null && TabernaculoEntrada._vistas.contains(chave);
    if (chave != null) TabernaculoEntrada._vistas.add(chave);
    _controle = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: widget.milissegundos),
      value: _pronto ? 1 : 0,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_comecou || _pronto) return;
    // Aba fora de cena (IndexedStack) não gasta a entrada escondida: ela
    // espera a aba vir à frente, quando o TickerMode liga.
    if (!TickerMode.valuesOf(context).enabled) return;
    _comecou = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _controle.value = 1;
      return;
    }
    final atraso = math.min(widget.indice * 35, 210);
    if (atraso == 0) {
      _controle.forward();
    } else {
      _atraso = Timer(Duration(milliseconds: atraso), () {
        if (mounted) _controle.forward();
      });
    }
  }

  @override
  void dispose() {
    _atraso?.cancel();
    _controle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_pronto) return widget.child;
    final curva = CurvedAnimation(
      parent: _controle,
      curve: Curves.easeOutCubic,
    );
    return FadeTransition(
      // O conteúdo existe para o leitor de tela desde o primeiro quadro,
      // mesmo com a opacidade ainda em zero.
      alwaysIncludeSemantics: true,
      opacity: curva,
      child: AnimatedBuilder(
        animation: curva,
        builder: (context, child) => Transform.translate(
          offset: Offset(0, widget.deslocamento * (1 - curva.value)),
          child: child,
        ),
        child: widget.child,
      ),
    );
  }
}

/// Troca de conteúdo no mesmo lugar: o que sai esmaece e o que entra sobe
/// um pouco, na direção pedida. O filho precisa de chave própria por estado.
class TabernaculoTroca extends StatelessWidget {
  const TabernaculoTroca({
    super.key,
    required this.child,
    this.milissegundos = 200,
    this.deslocamento = const Offset(0, 8),
  });

  final Widget child;
  final int milissegundos;
  final Offset deslocamento;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: duracaoDoMovimento(context, milissegundos),
      reverseDuration: duracaoDoMovimento(context, milissegundos),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeOutCubic,
      // Só o conteúdo novo fica na árvore: o antigo saindo junto duplicava
      // texto, foco e semântica durante a troca.
      layoutBuilder: (currentChild, previousChildren) =>
          currentChild ?? const SizedBox.shrink(),
      transitionBuilder: (child, animation) => FadeTransition(
        alwaysIncludeSemantics: true,
        opacity: animation,
        child: AnimatedBuilder(
          animation: animation,
          builder: (context, filho) => Transform.translate(
            offset: deslocamento * (1 - animation.value),
            child: filho,
          ),
          child: child,
        ),
      ),
      child: child,
    );
  }
}

/// Altura que muda sem empurrar o texto de uma vez: tamanho animado com o
/// conteúdo novo esmaecendo por cima do antigo. Filho com chave por estado;
/// para só aparecer/sumir, alterne entre o conteúdo e `SizedBox.shrink`.
class TabernaculoAltura extends StatelessWidget {
  const TabernaculoAltura({
    super.key,
    required this.child,
    this.milissegundos = 200,
    this.alinhamento = Alignment.topCenter,
  });

  final Widget child;
  final int milissegundos;
  final Alignment alinhamento;

  @override
  Widget build(BuildContext context) {
    return AnimatedSize(
      duration: duracaoDoMovimento(context, milissegundos),
      curve: Curves.easeOutCubic,
      alignment: alinhamento,
      child: TabernaculoTroca(milissegundos: milissegundos, child: child),
    );
  }
}

/// Esqueleto com shimmer enquanto o conteúdo baixa. Conteúdo em cache não
/// passa por aqui: nasce pronto. Parado com animações reduzidas.
class TabernaculoEsqueleto extends StatefulWidget {
  const TabernaculoEsqueleto({
    super.key,
    this.linhas = 4,
    this.alturaDaLinha = 16,
    this.espaco = 12,
  });

  final int linhas;
  final double alturaDaLinha;
  final double espaco;

  @override
  State<TabernaculoEsqueleto> createState() => _TabernaculoEsqueletoState();
}

class _TabernaculoEsqueletoState extends State<TabernaculoEsqueleto>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controle = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controle.stop();
    } else if (!_controle.isAnimating && _controle.value == 0) {
      // Ciclos finitos: o brilho corre enquanto baixa e depois assenta,
      // sem deixar quadro agendado para sempre numa espera longa.
      _controle.repeat(count: 6);
    }
  }

  @override
  void dispose() {
    _controle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cor = Theme.of(context).colorScheme;
    return ExcludeSemantics(
      child: AnimatedBuilder(
        animation: _controle,
        builder: (context, _) {
          final parado = MediaQuery.disableAnimationsOf(context);
          final brilho = parado ? 0.5 : _controle.value;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < widget.linhas; i++) ...[
                if (i > 0) SizedBox(height: widget.espaco),
                FractionallySizedBox(
                  widthFactor: i == widget.linhas - 1 ? 0.55 : 1,
                  child: Container(
                    height: widget.alturaDaLinha,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(3),
                      gradient: LinearGradient(
                        begin: Alignment(-1 + 2 * brilho, 0),
                        end: Alignment(1 + 2 * brilho, 0),
                        colors: [
                          cor.surfaceContainerHighest,
                          cor.primary.withValues(alpha: 0.28),
                          cor.surfaceContainerHighest,
                        ],
                        stops: const [0.25, 0.5, 0.75],
                      ),
                    ),
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

/// Esqueleto de uma tela de leitura (Bíblia e Devocional): título, referência
/// e parágrafos no formato aproximado do texto que vai entrar, com a candeia
/// da espera por cima. As cores saem do tema, claro ou escuro; com animações
/// reduzidas o shimmer fica parado, como no [TabernaculoEsqueleto].
class TabernaculoEsqueletoDeLeitura extends StatelessWidget {
  const TabernaculoEsqueletoDeLeitura({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Carregando',
      child: ExcludeSemantics(
        child: Stack(
          alignment: Alignment.center,
          children: [
            const _EsqueletoCortado(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  TabernaculoEspacamento.sp32,
                  TabernaculoEspacamento.sp24,
                  TabernaculoEspacamento.sp32,
                  TabernaculoEspacamento.sp32,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    FractionallySizedBox(
                      widthFactor: 0.62,
                      alignment: Alignment.centerLeft,
                      child: TabernaculoEsqueleto(
                        linhas: 1,
                        alturaDaLinha: 24,
                        espaco: 0,
                      ),
                    ),
                    SizedBox(height: TabernaculoEspacamento.sp12),
                    FractionallySizedBox(
                      widthFactor: 0.38,
                      alignment: Alignment.centerLeft,
                      child: TabernaculoEsqueleto(
                        linhas: 1,
                        alturaDaLinha: 14,
                        espaco: 0,
                      ),
                    ),
                    SizedBox(height: TabernaculoEspacamento.sp24),
                    TabernaculoEsqueleto(linhas: 5, alturaDaLinha: 15),
                    SizedBox(height: TabernaculoEspacamento.sp24),
                    TabernaculoEsqueleto(linhas: 4, alturaDaLinha: 15),
                    SizedBox(height: TabernaculoEspacamento.sp24),
                    TabernaculoEsqueleto(linhas: 5, alturaDaLinha: 15),
                  ],
                ),
              ),
            ),
            const TabernaculoCandeia(),
          ],
        ),
      ),
    );
  }
}

/// Esqueleto da estante da Biblioteca: busca e cartões com capa e linhas,
/// no formato aproximado dos cartões de obra.
class TabernaculoEsqueletoDaBiblioteca extends StatelessWidget {
  const TabernaculoEsqueletoDaBiblioteca({super.key});

  @override
  Widget build(BuildContext context) {
    final cor = Theme.of(context).colorScheme;
    return Semantics(
      label: 'Carregando',
      child: ExcludeSemantics(
        child: Stack(
          alignment: Alignment.center,
          children: [
            _EsqueletoCortado(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  TabernaculoEspacamento.sp16,
                  TabernaculoEspacamento.sp12,
                  TabernaculoEspacamento.sp16,
                  TabernaculoEspacamento.sp32,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var indice = 0; indice < 4; indice++) ...[
                      if (indice > 0)
                        const SizedBox(height: TabernaculoEspacamento.sp12),
                      Builder(
                        builder: (context) {
                          if (indice == 0) {
                            return const TabernaculoEsqueleto(
                              linhas: 1,
                              alturaDaLinha: 48,
                              espaco: 0,
                            );
                          }
                          return Container(
                            padding: const EdgeInsets.all(
                              TabernaculoEspacamento.sp16,
                            ),
                            decoration: BoxDecoration(
                              color: cor.surfaceContainer,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: cor.outline.withValues(alpha: 0.35),
                              ),
                            ),
                            child: const Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                SizedBox(
                                  width: 56,
                                  child: TabernaculoEsqueleto(
                                    linhas: 1,
                                    alturaDaLinha: 84,
                                    espaco: 0,
                                  ),
                                ),
                                SizedBox(width: TabernaculoEspacamento.sp14),
                                Expanded(
                                  child: TabernaculoEsqueleto(linhas: 3),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Corta o esqueleto na altura disponível sem estourar em telas baixas; em
/// altura livre (rolagem) ele nasce no tamanho natural.
class _EsqueletoCortado extends StatelessWidget {
  const _EsqueletoCortado({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, limites) {
        if (!limites.hasBoundedHeight) return child;
        return SizedBox(
          height: limites.maxHeight,
          child: ClipRect(
            child: OverflowBox(
              alignment: Alignment.topCenter,
              maxHeight: double.infinity,
              child: child,
            ),
          ),
        );
      },
    );
  }
}

/// Celebração curta do metal ao concluir dia, semana, livro ou plano: um
/// clarão de filetes dourados uma vez só, sem bloquear o próximo toque e
/// fora da árvore de semântica. Dispara quando [disparo] muda para um valor
/// novo não nulo; abrir a tela já concluída não celebra.
class TabernaculoCelebracao extends StatefulWidget {
  const TabernaculoCelebracao({
    super.key,
    required this.disparo,
    required this.child,
  });

  final Object? disparo;
  final Widget child;

  @override
  State<TabernaculoCelebracao> createState() => _TabernaculoCelebracaoState();
}

class _TabernaculoCelebracaoState extends State<TabernaculoCelebracao>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controle = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 650),
  );

  @override
  void didUpdateWidget(TabernaculoCelebracao antigo) {
    super.didUpdateWidget(antigo);
    if (widget.disparo != null &&
        widget.disparo != antigo.disparo &&
        !MediaQuery.disableAnimationsOf(context)) {
      _controle.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final metal = Theme.of(context).colorScheme.primary;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        widget.child,
        Positioned.fill(
          child: IgnorePointer(
            child: ExcludeSemantics(
              child: AnimatedBuilder(
                animation: _controle,
                builder: (context, _) {
                  final t = _controle.value;
                  if (t == 0 || t == 1) return const SizedBox.shrink();
                  final curva = Curves.easeOutCubic.transform(t);
                  return CustomPaint(
                    painter: _ClarimDoMetal(metal: metal, progresso: curva),
                  );
                },
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ClarimDoMetal extends CustomPainter {
  const _ClarimDoMetal({required this.metal, required this.progresso});

  final Color metal;
  final double progresso;

  @override
  void paint(Canvas canvas, Size size) {
    final centro = Offset(size.width / 2, size.height / 2);
    final raio = math.min(size.width, size.height) / 2;
    final tinta = Paint()
      ..color = metal.withValues(alpha: (1 - progresso) * 0.9)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 14; i++) {
      final angulo = i / 14 * math.pi * 2;
      final direcao = Offset(math.cos(angulo), math.sin(angulo));
      final dentro = centro + direcao * raio * (0.25 + 0.55 * progresso);
      final fora = centro + direcao * raio * (0.45 + 0.55 * progresso);
      canvas.drawLine(dentro, fora, tinta);
    }
    canvas.drawCircle(
      centro,
      raio * (0.3 + 0.7 * progresso),
      Paint()
        ..color = metal.withValues(alpha: (1 - progresso) * 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }

  @override
  bool shouldRepaint(_ClarimDoMetal antigo) =>
      antigo.progresso != progresso || antigo.metal != metal;
}

/// Os pontinhos de digitando do chat: três pontos do metal subindo em
/// sequência enquanto a resposta vem. Parados com animações reduzidas.
class TabernaculoPontinhos extends StatefulWidget {
  const TabernaculoPontinhos({super.key, this.rotulo = 'Pensando'});

  final String rotulo;

  @override
  State<TabernaculoPontinhos> createState() => _TabernaculoPontinhosState();
}

class _TabernaculoPontinhosState extends State<TabernaculoPontinhos>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controle = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controle.stop();
      _controle.value = 0;
    } else if (!_controle.isAnimating && _controle.value == 0) {
      _controle.repeat(count: 24);
    }
  }

  @override
  void dispose() {
    _controle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final metal = Theme.of(context).colorScheme.primary;
    return Semantics(
      label: widget.rotulo,
      child: ExcludeSemantics(
        child: AnimatedBuilder(
          animation: _controle,
          builder: (context, _) => Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < 3; i++) ...[
                if (i > 0) const SizedBox(width: 5),
                Transform.translate(
                  offset: Offset(
                    0,
                    -4 *
                        math.max(
                          0,
                          math.sin((_controle.value * 2 * math.pi) - i * 0.9),
                        ),
                  ),
                  child: Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: metal,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Typewriter da resposta nova do chat: revela o texto em poucos segundos,
/// tocar completa na hora, histórico ([ativo] falso) nasce pronto. O leitor
/// de tela recebe o texto inteiro de uma vez, sem anúncio duplicado.
class TabernaculoTypewriter extends StatefulWidget {
  const TabernaculoTypewriter({
    super.key,
    required this.texto,
    required this.construir,
    this.ativo = true,
  });

  final String texto;
  final bool ativo;

  /// Desenha o trecho visível; [completo] diz se já é o texto inteiro
  /// (ações como copiar e denunciar só fazem sentido completo).
  final Widget Function(BuildContext context, String visivel, bool completo)
  construir;

  @override
  State<TabernaculoTypewriter> createState() => _TabernaculoTypewriterState();
}

class _TabernaculoTypewriterState extends State<TabernaculoTypewriter>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controle;
  bool _completouNoToque = false;

  Duration get _duracao {
    final caracteres = widget.texto.runes.length;
    // Resposta curta revela rápido; longa tem teto para não virar espera.
    final ms = (caracteres * 14).clamp(600, 3500);
    return Duration(milliseconds: ms);
  }

  @override
  void initState() {
    super.initState();
    _controle = AnimationController(vsync: this, duration: _duracao);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _talvezComecar();
  }

  @override
  void didUpdateWidget(TabernaculoTypewriter antigo) {
    super.didUpdateWidget(antigo);
    if (antigo.texto != widget.texto) {
      _completouNoToque = false;
      _controle
        ..duration = _duracao
        ..value = 0;
      _talvezComecar();
    }
  }

  void _talvezComecar() {
    if (!widget.ativo || MediaQuery.disableAnimationsOf(context)) {
      _controle.value = 1;
    } else if (_controle.value == 0 && !_controle.isAnimating) {
      _controle.forward();
    }
  }

  void _completar() {
    if (_controle.value >= 1) return;
    setState(() => _completouNoToque = true);
    _controle.value = 1;
  }

  @override
  void dispose() {
    _controle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: widget.texto,
      child: ExcludeSemantics(
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: _completar,
          child: AnimatedBuilder(
            animation: _controle,
            builder: (context, _) {
              final completo = _controle.value >= 1 || _completouNoToque;
              final visivel = completo
                  ? widget.texto
                  : String.fromCharCodes(
                      widget.texto.runes.take(
                        (widget.texto.runes.length * _controle.value).ceil(),
                      ),
                    );
              return widget.construir(context, visivel, completo);
            },
          ),
        ),
      ),
    );
  }
}

/// Hover sóbrio do computador e resposta imediata ao toque: fio do metal e
/// leve clareada por cima do filho, sem sombra, elevação ou zoom. O toque
/// acende no mesmo quadro em que o dedo encosta (regra do 0,1 segundo), sem
/// esperar a tela seguinte abrir.
class TabernaculoHoverMetal extends StatefulWidget {
  const TabernaculoHoverMetal({super.key, required this.child, this.raio = 14});

  final Widget child;
  final double raio;

  @override
  State<TabernaculoHoverMetal> createState() => _TabernaculoHoverMetalState();
}

class _TabernaculoHoverMetalState extends State<TabernaculoHoverMetal> {
  bool _sobre = false;
  bool _pressionado = false;

  @override
  Widget build(BuildContext context) {
    final cor = Theme.of(context).colorScheme;
    return MouseRegion(
      onEnter: (_) => setState(() => _sobre = true),
      onExit: (_) => setState(() => _sobre = false),
      child: Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (_) => setState(() => _pressionado = true),
        onPointerUp: (_) => setState(() => _pressionado = false),
        onPointerCancel: (_) => setState(() => _pressionado = false),
        child: Stack(
          children: [
            widget.child,
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedContainer(
                  duration: duracaoDoMovimento(context, 140),
                  curve: Curves.easeOutCubic,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(widget.raio),
                    color: cor.primary.withValues(
                      alpha: _pressionado ? 0.12 : (_sobre ? 0.05 : 0),
                    ),
                    border: Border.all(
                      color: cor.primary.withValues(
                        alpha: _pressionado ? 0.9 : (_sobre ? 0.65 : 0),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Inclinação leve da capa no hover do computador, seguindo o mouse.
/// Fora do hover volta ao plano; no toque e com animações reduzidas, plano.
class TabernaculoInclinaNoHover extends StatefulWidget {
  const TabernaculoInclinaNoHover({super.key, required this.child});

  final Widget child;

  @override
  State<TabernaculoInclinaNoHover> createState() =>
      _TabernaculoInclinaNoHoverState();
}

class _TabernaculoInclinaNoHoverState extends State<TabernaculoInclinaNoHover> {
  Offset _posicao = Offset.zero;

  @override
  Widget build(BuildContext context) {
    final parado = MediaQuery.disableAnimationsOf(context);
    return MouseRegion(
      onHover: parado
          ? null
          : (evento) {
              final tamanho = context.size;
              if (tamanho == null || tamanho.isEmpty) return;
              setState(() {
                _posicao = Offset(
                  (evento.localPosition.dx / tamanho.width - 0.5) * 2,
                  (evento.localPosition.dy / tamanho.height - 0.5) * 2,
                );
              });
            },
      onExit: (_) => setState(() => _posicao = Offset.zero),
      child: AnimatedContainer(
        duration: duracaoDoMovimento(context, 150),
        curve: Curves.easeOutCubic,
        transformAlignment: Alignment.center,
        transform: Matrix4.identity()
          ..setEntry(3, 2, 0.0012)
          ..rotateY(_posicao.dx * 0.05)
          ..rotateX(-_posicao.dy * 0.05),
        child: widget.child,
      ),
    );
  }
}

/// Parallax leve: o filho anda uma fração da rolagem do ancestral, como um
/// cabeçalho ou capa que fica um pouco para trás. Nunca dentro do capítulo.
class TabernaculoParallax extends StatefulWidget {
  const TabernaculoParallax({
    super.key,
    required this.child,
    this.fator = 0.18,
    this.teto = 36,
  });

  final Widget child;
  final double fator;
  final double teto;

  @override
  State<TabernaculoParallax> createState() => _TabernaculoParallaxState();
}

class _TabernaculoParallaxState extends State<TabernaculoParallax> {
  ScrollPosition? _posicao;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final nova = Scrollable.maybeOf(context)?.position;
    if (nova != _posicao) {
      _posicao?.removeListener(_aoRolar);
      _posicao = nova;
      _posicao?.addListener(_aoRolar);
    }
  }

  void _aoRolar() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _posicao?.removeListener(_aoRolar);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final parado = MediaQuery.disableAnimationsOf(context);
    final pixels = _posicao?.pixels ?? 0;
    final desvio = parado
        ? 0.0
        : (pixels * widget.fator).clamp(-widget.teto, widget.teto);
    return Transform.translate(offset: Offset(0, desvio), child: widget.child);
  }
}

/// Número de progresso que conta até o valor novo quando ele muda (dia
/// marcado, semana completada): a abertura já mostra o valor final, sem
/// contar desde zero, e com animações reduzidas a troca é na hora. O leitor
/// de tela ouve só o valor final, nunca os passos da contagem.
class TabernaculoNumeroQueConta extends StatefulWidget {
  const TabernaculoNumeroQueConta({
    super.key,
    required this.valor,
    this.formato,
    this.estilo,
  });

  final int valor;

  /// Como o número entra no texto ("42 de 365 dias lidos"); sem formato, só
  /// o número.
  final String Function(int valor)? formato;
  final TextStyle? estilo;

  @override
  State<TabernaculoNumeroQueConta> createState() =>
      _TabernaculoNumeroQueContaState();
}

class _TabernaculoNumeroQueContaState extends State<TabernaculoNumeroQueConta>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controle = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 300),
    value: 1,
  );
  late int _de = widget.valor;

  @override
  void didUpdateWidget(TabernaculoNumeroQueConta antigo) {
    super.didUpdateWidget(antigo);
    if (antigo.valor == widget.valor) return;
    _de = antigo.valor;
    if (MediaQuery.disableAnimationsOf(context)) {
      _controle.value = 1;
    } else {
      _controle.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controle.dispose();
    super.dispose();
  }

  String _texto(int valor) => widget.formato?.call(valor) ?? '$valor';

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: _texto(widget.valor),
      child: ExcludeSemantics(
        child: AnimatedBuilder(
          animation: _controle,
          builder: (context, _) {
            final t = Curves.easeOutCubic.transform(_controle.value);
            final atual = (_de + (widget.valor - _de) * t).round();
            return Text(_texto(atual), style: widget.estilo);
          },
        ),
      ),
    );
  }
}

/// Botão de voltar ao topo de uma lista longa: surge com fade e deslize
/// curto depois de descer bastante, some perto do topo e leva a rolagem de
/// volta num gesto só. Envolve o conteúdo rolável; escuta só a rolagem
/// vertical principal dele (listas menores dentro da tela não o chamam) e
/// fica acima da barra de baixo, que mora fora do corpo.
class TabernaculoVoltarAoTopo extends StatefulWidget {
  const TabernaculoVoltarAoTopo({super.key, required this.child});

  final Widget child;

  /// Quanto descer antes de o botão aparecer: mais de uma tela de leitura,
  /// para ele não disputar com o conteúdo de quem só rolou um pouco.
  static const limiar = 900.0;

  @override
  State<TabernaculoVoltarAoTopo> createState() =>
      _TabernaculoVoltarAoTopoState();
}

class _TabernaculoVoltarAoTopoState extends State<TabernaculoVoltarAoTopo> {
  bool _visivel = false;

  /// A rolagem que desceu: é ela que volta ao topo no toque.
  ScrollableState? _rolagem;

  bool _aoRolar(ScrollNotification aviso) {
    if (aviso.metrics.axis != Axis.vertical) return false;
    // Só a rolagem principal: a de dentro de um cartão ou folha tem
    // profundidade maior e não manda no botão da tela.
    if (aviso.depth != 0) return false;
    final visivel = aviso.metrics.pixels > TabernaculoVoltarAoTopo.limiar;
    if (visivel != _visivel) {
      setState(() {
        _visivel = visivel;
        if (visivel && aviso.context != null) {
          _rolagem = Scrollable.maybeOf(aviso.context!);
        }
      });
    }
    return false;
  }

  void _voltar() {
    final posicao = _rolagem?.position;
    if (posicao == null || !posicao.hasPixels) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      posicao.jumpTo(0);
    } else {
      posicao.animateTo(
        0,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final cor = Theme.of(context).colorScheme;
    final duracao = duracaoDoMovimento(context, 200);
    return NotificationListener<ScrollNotification>(
      onNotification: _aoRolar,
      child: Stack(
        children: [
          widget.child,
          Positioned(
            right: TabernaculoEspacamento.sp16,
            bottom: TabernaculoEspacamento.sp16,
            child: IgnorePointer(
              ignoring: !_visivel,
              child: ExcludeFocus(
                excluding: !_visivel,
                child: AnimatedSlide(
                  duration: duracao,
                  curve: Curves.easeOutCubic,
                  offset: _visivel ? Offset.zero : const Offset(0, 0.35),
                  child: AnimatedOpacity(
                    duration: duracao,
                    curve: Curves.easeOutCubic,
                    opacity: _visivel ? 1 : 0,
                    child: Semantics(
                      button: true,
                      label: 'Voltar ao topo',
                      child: Tooltip(
                        message: 'Voltar ao topo',
                        child: Material(
                          color: cor.surfaceContainerHighest,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                            side: BorderSide(
                              color: cor.primary.withValues(alpha: 0.5),
                            ),
                          ),
                          child: InkWell(
                            onTap: _voltar,
                            borderRadius: BorderRadius.circular(14),
                            child: SizedBox.square(
                              dimension: 48,
                              child: Center(
                                child: FaIcon(
                                  FontAwesomeIcons.arrowUp,
                                  size: 18,
                                  color: cor.primary,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
