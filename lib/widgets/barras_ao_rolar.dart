import 'package:flutter/foundation.dart' show ValueListenable, kIsWeb;
import 'package:flutter/rendering.dart' show ScrollDirection;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'movimento.dart';

/// Se as barras já estão saindo ou escondidas. A saída leva 200 ms, e nesse
/// tempo elas já não podem receber toque, foco nem leitor de tela: quem está
/// tabulando não cairia num controle que some no meio do caminho. Também vale
/// enquanto ainda têm altura zero mas já estão voltando.
bool barrasEscondidas(Animation<double> visivel) =>
    visivel.value <= 0 ||
    visivel.status == AnimationStatus.reverse ||
    visivel.status == AnimationStatus.dismissed;

/// Marca as barras que somem juntas (a AppBar de cima e a barra de baixo da
/// moldura). Serve para saber se o foco do teclado está dentro delas na hora
/// de esconder: sem devolvê-lo à tela, ele cairia no escopo da rota, acima
/// dos atalhos da aba.
class MarcaDasBarras extends StatelessWidget {
  const MarcaDasBarras({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}

/// Acesso ao controle das barras da moldura de navegação (a AppBar da tela e a
/// barra de abas de baixo): elas somem ao rolar o conteúdo para o fim e só
/// voltam ao chegar ao topo ou ao fim da página.
///
/// Quem vive fora da moldura (uma rota `/ler`, por exemplo) não encontra o
/// escopo; a barra e a escuta da rolagem seguem o comportamento de sempre.
class EscopoDasBarras extends InheritedWidget {
  const EscopoDasBarras({
    super.key,
    required this.visivel,
    required this.mostrar,
    required this.esconder,
    required super.child,
  });

  /// Quanto das barras está à vista: 1 inteira, 0 escondida.
  final Animation<double> visivel;

  final VoidCallback mostrar;
  final VoidCallback esconder;

  static EscopoDasBarras? talvezDe(BuildContext context) =>
      context.getInheritedWidgetOfExactType<EscopoDasBarras>();

  @override
  bool updateShouldNotify(EscopoDasBarras antigo) =>
      visivel != antigo.visivel ||
      mostrar != antigo.mostrar ||
      esconder != antigo.esconder;
}

/// Avisa a [TabernaculoMoldura] quando uma tela inteira (`PageRoute`) entra
/// ou sai da pilha de qualquer Navigator: um `push` do go_router, uma tela
/// empurrada à mão (a busca) ou o voltar para a tela de baixo. Assim as barras
/// escondidas não continuam escondidas por cima da tela nova, nem quando se
/// volta para a anterior. Folhas e diálogos (`PopupRoute`) não contam: a tela
/// de baixo continua à vista, e a rolagem dela não mudou.
///
/// Vai na lista `observers` do GoRouter; o go_router repassa os observadores
/// da raiz para o Navigator de cada aba.
class ObservadorDasBarras extends NavigatorObserver with ChangeNotifier {
  void _avisar(Route<dynamic> rota) {
    if (rota is PageRoute) notifyListeners();
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _avisar(route);

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _avisar(route);

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _avisar(route);

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    if (newRoute is PageRoute || oldRoute is PageRoute) notifyListeners();
  }
}

/// Escuta a rolagem vertical do conteúdo [child] e esconde ou mostra as
/// barras do [EscopoDasBarras] conforme o gesto.
///
/// Rolar para o fim esconde; só chegar ao topo ou ao fim mostra de novo,
/// arrastar para cima no meio da página não. Já no fim, um gesto novo para
/// o fim esconde outra vez, e elas só voltam ao sair do fim e chegar de
/// novo, ou ao topo. Dedo,
/// roleta do mouse e teclado contam como rolagem da pessoa; saltos feitos pelo
/// próprio app (`jumpTo`, como o capítulo novo da Bíblia) não mexem nas barras.
/// Com leitor de tela no celular (`accessibleNavigation`) elas não somem, e
/// Tab as traz de volta.
class TabernaculoBarrasAoRolar extends StatefulWidget {
  const TabernaculoBarrasAoRolar({
    super.key,
    this.podeEsconder,
    required this.child,
  });

  final Widget child;

  /// Consultado na hora de esconder: falso mantém as barras à vista (a Bíblia
  /// com os controles de voz na AppBar).
  final bool Function()? podeEsconder;

  /// Quanto a rolagem em [rolagem] ganhou de altura com as barras escondidas,
  /// para quem guarda a posição como fração da rolagem.
  static double folgaEscondida(BuildContext? rolagem) {
    final estado = rolagem
        ?.findAncestorStateOfType<_TabernaculoBarrasAoRolarState>();
    if (estado == null) return 0;
    final escopo = EscopoDasBarras.talvezDe(estado.context);
    if (escopo == null) return 0;
    return estado._folga * (1 - escopo.visivel.value.clamp(0.0, 1.0));
  }

  @override
  State<TabernaculoBarrasAoRolar> createState() =>
      _TabernaculoBarrasAoRolarState();
}

class _TabernaculoBarrasAoRolarState extends State<TabernaculoBarrasAoRolar> {
  ScrollDirection _direcaoDoUsuario = ScrollDirection.idle;
  bool _rolagemPorTeclado = false;

  /// Há uma rolagem vertical começada e ainda não terminada: uma tecla solta
  /// no meio dela ainda pertence à rolagem que ela disparou.
  bool _rolagemEmCurso = false;

  /// A pessoa, já no fim, gesticulou de novo para o fim e escondeu as
  /// barras ali. Enquanto seguir no fim, nem a métrica que muda com a
  /// altura das barras nem a chegada ao fim as trazem de volta; sair do
  /// fim (ou chegar ao topo) desliga a trava e o comportamento normal volta.
  bool _escondidasNoFim = false;

  /// A rolagem que a pessoa está tocando (dedo, roda, teclado ou leitor de
  /// tela). As notificações de métricas só contam para ela: listas menores
  /// dentro da tela também avisam quando as barras mudam de altura.
  BuildContext? _rolagemAtiva;

  /// A rolagem em que [_comBarras] e [_semBarras] foram medidos: outro livro,
  /// outra aba ou outra lista recomeçam a medição.
  BuildContext? _rolagemMedida;

  /// Altura do corpo com as barras à vista e com elas escondidas: a diferença
  /// é [_folga], o espaço que as barras ocupam.
  double? _comBarras;
  double? _semBarras;
  double _folga = 0;

  /// Tamanho da janela na última medição: mudar de orientação ou de tela
  /// estreita para larga muda a altura das barras e invalida [_folga].
  Size? _tela;

  /// Aba escondida (Offstage + TickerMode do shell) não decide nada: a barra
  /// é uma só para todas as abas, e o corpo dela cresce junto quando as
  /// barras somem. O notificador de TickerMode é escutado à parte para zerar
  /// as teclas e a rolagem quando a aba sai de cena.
  ValueListenable<TickerModeData>? _modoTicker;
  bool _ativa = true;

  /// Quanto de rolagem as barras dão a mais quando somem. Sem esta conta,
  /// esconder as barras perto do fim faz o próprio fim chegar mais cedo e as
  /// barras voltam, e o mesmo gesto ficaria alternando entre esconder e
  /// mostrar; por isso a barra só some quando ainda sobra mais que isso para
  /// rolar. O pequeno respiro cobre o arredondamento do layout e impede que
  /// parar a um pixel do fim já esconda as barras.
  static const _respiroNoFim = 2.0;

  // `LogicalKeyboardKey` sobrescreve `==`, então não pode ser um conjunto const.
  static final _teclasDeRolagem = <LogicalKeyboardKey>{
    LogicalKeyboardKey.arrowUp,
    LogicalKeyboardKey.arrowDown,
    LogicalKeyboardKey.pageUp,
    LogicalKeyboardKey.pageDown,
    LogicalKeyboardKey.home,
    LogicalKeyboardKey.end,
    LogicalKeyboardKey.space,
  };

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_aoTeclar);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final tela = MediaQuery.sizeOf(context);
    if (tela != _tela) {
      _tela = tela;
      _comBarras = null;
      _semBarras = null;
      _folga = 0;
    }
    final modo = TickerMode.getValuesNotifier(context);
    if (modo != _modoTicker) {
      _modoTicker?.removeListener(_aoMudarTickerMode);
      _modoTicker = modo;
      modo.addListener(_aoMudarTickerMode);
      _aoMudarTickerMode();
    }
  }

  @override
  void dispose() {
    _modoTicker?.removeListener(_aoMudarTickerMode);
    HardwareKeyboard.instance.removeHandler(_aoTeclar);
    super.dispose();
  }

  void _aoMudarTickerMode() {
    final ativa = _modoTicker?.value.enabled ?? true;
    if (ativa == _ativa) return;
    _ativa = ativa;
    if (!ativa) {
      _rolagemPorTeclado = false;
      _rolagemEmCurso = false;
      _direcaoDoUsuario = ScrollDirection.idle;
      _rolagemAtiva = null;
      _escondidasNoFim = false;
    }
  }

  /// Guarda o corpo com e sem as barras na rolagem atual. No meio da animação
  /// o corpo fica entre os dois tamanhos, e dá para tirar a folga assim mesmo:
  /// fator da animação (1 à vista, 0 escondida) e corpo andam juntos.
  void _medir(
    BuildContext rolagem,
    ScrollMetrics metricas,
    EscopoDasBarras escopo,
  ) {
    if (rolagem != _rolagemMedida) {
      _rolagemMedida = rolagem;
      // A rolagem nova pode ter outro corpo (uma aba da Biblioteca tem a
      // busca em cima da lista, a outra não), mas as barras são as mesmas:
      // as alturas recomeçam, [_folga] fica.
      _comBarras = null;
      _semBarras = null;
    }
    final corpo = metricas.viewportDimension;
    final visivel = escopo.visivel.value;
    if (visivel >= 1) {
      _comBarras = corpo;
    } else if (visivel <= 0) {
      _semBarras = corpo;
    }
    final com = _comBarras;
    final sem = _semBarras;
    if (com != null && sem != null) {
      final diferenca = sem - com;
      if (diferenca > 0) _folga = diferenca;
    }
    if (visivel > 0 && visivel < 1) {
      if (com != null && visivel < 0.95) {
        final estimada = (corpo - com) / (1 - visivel);
        if (estimada > 0) _folga = estimada;
      } else if (sem != null && visivel > 0.05) {
        final estimada = (sem - corpo) / visivel;
        if (estimada > 0) _folga = estimada;
      }
    }
  }

  /// Altura que as barras ocupam no corpo. Antes da primeira vez que elas
  /// somem, [_folga] ainda não foi medida: o que sobra da tela além do corpo
  /// rolável é um teto dessa altura (rodapé ou busca fora da lista entram na
  /// conta) e evita esconder as barras a menos de uma folga do fim, onde
  /// voltariam logo em seguida.
  double _folgaParaEsconder(ScrollMetrics metricas) {
    if (_folga > 0) return _folga;
    final sobra = (_tela?.height ?? 0) - metricas.viewportDimension;
    return sobra > 0 ? sobra : 0;
  }

  /// Se a rolagem já está no fim da altura que teria com as barras escondidas
  /// (ou a caminho de estar): chegar ao fim mostra as barras. Com [visivel] em
  /// 0, é o próprio `extentAfter`; no meio da animação, o corpo ainda vai
  /// crescer (ou encolher) a folga que falta.
  bool _chegouAoFim(ScrollMetrics metricas, double visivel) =>
      metricas.extentAfter - _folga * visivel <= 1;

  bool _aoRolar(ScrollNotification aviso) {
    final escopo = EscopoDasBarras.talvezDe(context);
    if (escopo == null || !_ativa) return false;
    // O TabBarView da Biblioteca é horizontal e tem listas verticais dentro:
    // o eixo, e não a profundidade, separa uma coisa da outra.
    if (aviso.metrics.axis == Axis.horizontal) {
      // Trocar de aba deslizando na Biblioteca (o PageView do TabBarView) pode
      // cair numa aba que nem rola; as barras voltam à vista como ao trocar
      // de aba pela barra de baixo.
      if (aviso is ScrollEndNotification) {
        _escondidasNoFim = false;
        escopo.mostrar();
      }
      return false;
    }
    if (aviso.metrics.axis != Axis.vertical) return false;
    final rolagem = aviso.context;
    if (rolagem == null) return false;
    final metricas = aviso.metrics;
    _rolagemAtiva = rolagem;
    _medir(rolagem, metricas, escopo);
    final visivel = escopo.visivel.value;
    final aVista = escopo.visivel.status == AnimationStatus.completed;
    if (aviso is UserScrollNotification) {
      _direcaoDoUsuario = aviso.direction;
      // Já no fim não há delta para esconder as barras: o gesto novo para
      // o fim (direção reverse, dedo para cima) é o sinal. O gesto que
      // chegou ao fim não conta, porque a direção dele nasceu no meio da
      // página; só o que começa com o fim já à vista esconde. O fim aqui é
      // o de [_chegouAoFim], não `extentAfter` cru: quando as barras voltam
      // ao chegar ao fim, o corpo encolhe e sobra a folga delas para rolar,
      // então o gesto seguinte começa com `extentAfter` igual à folga.
      if (aviso.direction == ScrollDirection.reverse &&
          aVista &&
          metricas.maxScrollExtent > 0 &&
          _chegouAoFim(metricas, visivel) &&
          !_leitorDeTela() &&
          (widget.podeEsconder?.call() ?? true)) {
        _escondidasNoFim = true;
        escopo.esconder();
      }
      return false;
    }
    if (aviso is ScrollStartNotification) {
      _rolagemEmCurso = true;
      return false;
    }
    if (aviso is ScrollEndNotification) {
      _rolagemEmCurso = false;
      _rolagemPorTeclado = false;
      return false;
    }
    // Física que não gera direção do usuário no fim (o arrasto bate no
    // limite e só avisa o excesso): o overscroll de arrasto para o fim,
    // já no fim e com as barras à vista, é o mesmo gesto novo. O de
    // inércia (sem arrasto) é o gesto que chegou ao fim, e não esconde.
    if (aviso is OverscrollNotification) {
      if (aviso.overscroll > 0 &&
          aviso.dragDetails != null &&
          aVista &&
          metricas.maxScrollExtent > 0 &&
          _chegouAoFim(metricas, visivel) &&
          !_leitorDeTela() &&
          (widget.podeEsconder?.call() ?? true)) {
        _escondidasNoFim = true;
        escopo.esconder();
      }
      return false;
    }
    if (aviso is! ScrollUpdateNotification) return false;
    if (metricas.maxScrollExtent <= 0) return false;
    // Saiu do fim: a trava do gesto no fim cai e chegar ao fim de novo
    // volta a mostrar as barras.
    if (_escondidasNoFim &&
        metricas.extentAfter - _folga * visivel > _respiroNoFim) {
      _escondidasNoFim = false;
    }
    // Chegou ao fim: as barras voltam, mesmo que o último gesto tenha sido
    // para baixo. Olhar o status, e não só o valor, importa quando o mesmo
    // gesto esconde e já chega ao fim antes do primeiro quadro: o valor ainda
    // é 1, mas a animação já está indo embora. Escondidas pelo gesto já no
    // fim, não: seguir no fim não as traz de volta, só o topo traz.
    if (!aVista &&
        (metricas.extentBefore <= 1 ||
            (!_escondidasNoFim && _chegouAoFim(metricas, visivel)))) {
      _escondidasNoFim = false;
      escopo.mostrar();
      return false;
    }
    final delta = aviso.scrollDelta ?? 0;
    if (delta == 0) return false;
    final daPessoa =
        _direcaoDoUsuario != ScrollDirection.idle || _rolagemPorTeclado;
    if (!daPessoa) return false;
    if (delta > 0 &&
        aVista &&
        !_leitorDeTela() &&
        (widget.podeEsconder?.call() ?? true) &&
        metricas.extentAfter > _folgaParaEsconder(metricas) + _respiroNoFim) {
      escopo.esconder();
    }
    return false;
  }

  /// Leitor de tela ou acesso por botão: barra que some ao percorrer a lista
  /// sai da árvore de semântica sem aviso. Na web a marca não serve de sinal,
  /// porque o engine a liga junto com a semântica, que o app força na abertura
  /// (ver main.dart).
  bool _leitorDeTela() => !kIsWeb && MediaQuery.accessibleNavigationOf(context);

  /// O corpo cresce quando as barras somem, e o conteúdo pode passar a caber
  /// inteiro no lugar que sobrou, ou a rolagem pode chegar ao fim: sem isto,
  /// as barras ficariam escondidas sem haver para onde rolar até mostrá-las.
  bool _aoMudarMetricas(ScrollMetricsNotification aviso) {
    final escopo = EscopoDasBarras.talvezDe(context);
    if (escopo == null || !_ativa) return false;
    if (aviso.metrics.axis != Axis.vertical) return false;
    final rolagem = aviso.context;
    // Capítulo novo troca a rolagem e nasce no topo: sem esta exceção, as
    // barras ficariam escondidas numa página que já está no começo.
    if (rolagem != _rolagemAtiva && aviso.metrics.extentBefore > 1) {
      return false;
    }
    final metricas = aviso.metrics;
    _medir(rolagem, metricas, escopo);
    if (escopo.visivel.status == AnimationStatus.completed) return false;
    final visivel = escopo.visivel.value;
    // Escondidas pelo gesto já no fim, o corpo crescer não as traz de
    // volta: é a própria saída delas que muda a métrica. Só sair do fim,
    // chegar ao topo ou o conteúdo passar a caber inteiro mostra de novo.
    if (_escondidasNoFim &&
        metricas.extentAfter - _folga * visivel > _respiroNoFim) {
      _escondidasNoFim = false;
    }
    if (metricas.maxScrollExtent <= 0 ||
        metricas.extentBefore <= 1 ||
        (!_escondidasNoFim && _chegouAoFim(metricas, visivel))) {
      _escondidasNoFim = false;
      escopo.mostrar();
    }
    return false;
  }

  /// Se o foco do teclado está num campo de texto: espaço, setas e Home/End
  /// ali editam o texto (ou movem o cursor), não rolam a tela.
  bool _focoEmEdicaoDeTexto() {
    final contexto = FocusManager.instance.primaryFocus?.context;
    return contexto != null &&
        contexto.findAncestorWidgetOfExactType<EditableText>() != null;
  }

  /// Teclado: PageDown, setas e espaço rolam por animação, sem avisar a
  /// direção do usuário, então a tecla é o que marca a rolagem como da
  /// pessoa. Escuta direto o [HardwareKeyboard] porque o foco pode estar na
  /// âncora da tela ou na barra de cima, fora do corpo.
  bool _aoTeclar(KeyEvent evento) {
    if (evento is KeyUpEvent) {
      if (!_rolagemEmCurso || !_ativa) _rolagemPorTeclado = false;
    } else if (evento is KeyDownEvent &&
        _ativa &&
        evento.logicalKey == LogicalKeyboardKey.tab) {
      // Escondidas, as barras estão fora da ordem de tabulação.
      EscopoDasBarras.talvezDe(context)?.mostrar();
    } else if (evento is KeyDownEvent &&
        _ativa &&
        !_focoEmEdicaoDeTexto() &&
        _teclasDeRolagem.contains(evento.logicalKey)) {
      _rolagemPorTeclado = true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    // O voltar ao topo mora aqui porque estas são as telas longas de
    // leitura; ele fica no corpo, acima da barra de baixo.
    final corpo = TabernaculoVoltarAoTopo(child: widget.child);
    if (EscopoDasBarras.talvezDe(context) == null) return corpo;
    return NotificationListener<ScrollMetricsNotification>(
      onNotification: _aoMudarMetricas,
      child: NotificationListener<ScrollNotification>(
        onNotification: _aoRolar,
        child: corpo,
      ),
    );
  }
}
