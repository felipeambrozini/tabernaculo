import 'package:flutter/scheduler.dart' show SchedulerBinding, SchedulerPhase;
import 'package:material_ui/material_ui.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';

import '../funcoes/aviso.dart';
import '../dados/voz.dart';
import 'ancora_de_foco.dart';
import 'barras_ao_rolar.dart';
import 'layout_leitura.dart';

/// Uma aba da [TabernaculoMoldura]: o que a barra de navegação mostra, o
/// caminho da rota e a tela que a rota abre (as rotas ficam em `main.dart`).
class DestinoDaMoldura {
  const DestinoDaMoldura(
    this.rotulo,
    this.caminho,
    this.icone,
    this.iconeAtivo,
    this.tela,
  );

  final String rotulo;

  /// Sem acento de propósito, ainda que o rótulo tenha ("Bíblia"): é o que
  /// vira caminho na URL, e o resto do app (canon.dart, chaves de Leitura)
  /// também evita acento em identificador para não depender de como cada
  /// camada decide escapar.
  final String caminho;
  final FaIconData icone;
  final FaIconData iconeAtivo;
  final Widget tela;
}

/// Leva o foco do teclado para a tela à vista na aba [indice], depois do
/// frame (antes dele a aba de destino ainda não está na frente). Sem isso, a
/// aba que saiu fica em `Offstage` mas continua com o foco: Tab e Enter agiam
/// num botão invisível e os atalhos da aba nova não respondiam. Serve à barra
/// de baixo ([TabernaculoMoldura]) e a quem troca de aba por um `go` de dentro
/// de uma tela, como o "Ler tudo" das prévias da Hoje.
///
/// Pedir foco ao escopo deixava o foco no nó do próprio escopo, que fica
/// acima da tela: a tecla subia por fora dos atalhos dela e nada acontecia. O
/// foco precisa cair num nó de dentro, e invisível: no primeiro botão da tela
/// ele ganhava o realce de foco sem ninguém ter tocado nele. Os descendentes
/// vêm dos mais fundos para os de fora, então a âncora que uma tela põe dentro
/// dos próprios atalhos (Bíblia, leitor de livro) ganha da que a rota põe em
/// volta de toda tela.
///
/// A busca é no Navigator da aba, não só no escopo da rota raiz: um capítulo
/// da Biblioteca ou um plano aberto são rotas próprias por cima dela, e o foco
/// caía no sumário escondido por baixo (as setas do leitor paravam de
/// responder). Só vale a âncora da rota à vista; sem ela, [reserva].
void focarAba(StatefulNavigationShell shell, int indice, {FocusNode? reserva}) {
  WidgetsBinding.instance.addPostFrameCallback((_) {
    (_ancoraDaAba(shell, indice) ?? reserva)?.requestFocus();
  });
}

/// A âncora de foco da rota à vista na aba [indice], se houver. Os
/// descendentes vêm dos mais fundos para os de fora, então a âncora que a tela
/// põe dentro dos próprios atalhos ganha da que a rota põe em volta dela.
FocusNode? _ancoraDaAba(StatefulNavigationShell shell, int indice) {
  final navegador = shell.route.branches[indice].navigatorKey.currentState;
  return navegador?.focusNode.descendants.whereType<NoDeAncoraDeFoco>().where((
    no,
  ) {
    final contexto = no.context;
    return contexto != null && (ModalRoute.of(contexto)?.isCurrent ?? false);
  }).firstOrNull;
}

/// Casca de navegação. Barra inferior no celular, trilho lateral em tela larga.
/// O corte em 720 px é onde seis rótulos deixam de caber com folga na horizontal.
///
/// Quem sabe a aba atual é o [navigationShell], do GoRouter — duplicar isso num
/// `_indice` local só criaria duas fontes de verdade para a mesma coisa. O
/// estado que mora aqui é só a visibilidade das barras: ao rolar a Bíblia, o
/// Devocional ou a Biblioteca para o fim, a AppBar da tela e a barra de baixo
/// somem; voltam ao rolar para cima, ao chegar ao fim ou ao trocar de tela. Em
/// tela larga o trilho fica, e só a AppBar some.
class TabernaculoMoldura extends StatefulWidget {
  const TabernaculoMoldura({
    super.key,
    required this.navigationShell,
    required this.destinos,
    required this.escoposDasAbas,
  });

  final StatefulNavigationShell navigationShell;

  /// As abas, na ordem dos ramos do [navigationShell].
  final List<DestinoDaMoldura> destinos;

  /// O nó de foco de cada aba, na mesma ordem de [destinos]: os mesmos nós
  /// que as rotas de `main.dart` põem em volta de cada tela.
  final List<FocusScopeNode> escoposDasAbas;

  @override
  State<TabernaculoMoldura> createState() => _TabernaculoMolduraState();
}

class _TabernaculoMolduraState extends State<TabernaculoMoldura>
    with TickerProviderStateMixin {
  /// Quanto das barras está à vista: 1 inteira, 0 escondida. A AppBar e a
  /// barra de baixo escutam esta animação pelo [EscopoDasBarras]; a tela não
  /// reconstrói a cada quadro, só o recorte das barras.
  late final AnimationController _visivel = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 200),
    value: 1,
  );

  /// Se o alvo agora é mostrar as barras. Guardar o alvo evita reiniciar a
  /// animação a cada notificação de rolagem enquanto o dedo continua no mesmo
  /// sentido.
  bool _mostrando = true;

  /// Troca de aba: fade com deslize direcional de 180 ms sobre o shell único
  /// (duplicar o shell para um AnimatedSwitcher duplicaria as chaves dos
  /// Navigators das abas). A aba nova entra do lado para onde se foi.
  late final AnimationController _trocaDeAba = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 180),
    value: 1,
  );
  late int _abaAnterior = widget.navigationShell.currentIndex;
  int _sentidoDaTroca = 1;

  @override
  void didUpdateWidget(TabernaculoMoldura antiga) {
    super.didUpdateWidget(antiga);
    final atual = widget.navigationShell.currentIndex;
    if (atual == _abaAnterior) return;
    _sentidoDaTroca = atual > _abaAnterior ? 1 : -1;
    _abaAnterior = atual;
    if (_semAnimacoes) {
      _trocaDeAba.value = 1;
    } else {
      _trocaDeAba.forward(from: 0);
    }
  }

  Widget _comTrocaDeAba(Widget shell) {
    return AnimatedBuilder(
      animation: _trocaDeAba,
      child: shell,
      builder: (context, child) {
        final t = Curves.easeOutCubic.transform(_trocaDeAba.value);
        if (t >= 1) return child!;
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(16 * _sentidoDaTroca * (1 - t), 0),
            child: child,
          ),
        );
      },
    );
  }

  /// O roteador atual, para escutar a mudança de URL (`go`, `push`, `pop`).
  GoRouter? _roteador;

  /// O observador de telas do roteador, para reconhecer também os `push` e
  /// `pop` feitos direto no Navigator (a busca de cada aba, por exemplo).
  ObservadorDasBarras? _observadorDasTelas;

  /// Último endereço visto no provedor de rota, para só mostrar as barras
  /// quando a URL mudou de verdade (um refresh de configuração não é navegar).
  Uri? _ultimaRota;

  /// Guardado em [didChangeDependencies]: [_mudarVisivel] é chamado de
  /// callbacks de rolagem e de navegação, onde não se consulta o Inherited.
  bool _semAnimacoes = false;

  void _mostrar() => _mudarVisivel(true);

  void _esconder() {
    if (!mounted || !_mostrando) return;
    _devolverFocoDasBarras();
    _mudarVisivel(false);
  }

  /// Se o foco do teclado está na AppBar ou na barra de baixo, devolve-o à
  /// âncora da tela antes de esconder: o ExcludeFocus das barras o derrubaria
  /// no escopo da rota, acima dos atalhos da aba (as setas de capítulo da
  /// Bíblia parariam de responder até a próxima tabulação).
  void _devolverFocoDasBarras() {
    final contextoDoFoco = FocusManager.instance.primaryFocus?.context;
    if (contextoDoFoco == null ||
        contextoDoFoco.findAncestorWidgetOfExactType<MarcaDasBarras>() ==
            null) {
      return;
    }
    final indice = widget.navigationShell.currentIndex;
    final reserva = indice < widget.escoposDasAbas.length
        ? widget.escoposDasAbas[indice]
        : null;
    (_ancoraDaAba(widget.navigationShell, indice) ?? reserva)?.requestFocus();
  }

  void _mudarVisivel(bool visivel) {
    if (!mounted || visivel == _mostrando) return;
    _mostrando = visivel;
    if (_semAnimacoes) {
      _visivel.value = visivel ? 1.0 : 0.0;
    } else if (visivel) {
      _visivel.animateTo(1, curve: Curves.easeOutCubic);
    } else {
      // animateBack, e não animateTo(0): o status precisa dizer que está
      // escondendo (reverse) ou escondida (dismissed), e não que concluiu.
      _visivel.animateBack(0, curve: Curves.easeOutCubic);
    }
  }

  /// Outra tela (aba, livro, plano, busca, calendário) começa com as barras à
  /// vista: sem isto, a que estava escondida continuaria escondida por cima da
  /// tela nova, que não tem a escuta da rolagem.
  void _aoMudarRota() {
    // O observador do Navigator pode avisar no meio do build ou do layout.
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _mostrar();
      });
      return;
    }
    _mostrar();
  }

  void _aoMudarEndereco() {
    final endereco = _roteador?.routeInformationProvider.value.uri;
    if (endereco == _ultimaRota) return;
    _ultimaRota = endereco;
    _aoMudarRota();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _semAnimacoes = MediaQuery.disableAnimationsOf(context);
    final roteador = GoRouter.maybeOf(context);
    if (roteador != _roteador) {
      _roteador?.routeInformationProvider.removeListener(_aoMudarEndereco);
      _roteador = roteador;
      _ultimaRota = roteador?.routeInformationProvider.value.uri;
      _roteador?.routeInformationProvider.addListener(_aoMudarEndereco);
    }
    final observador = roteador?.observers
        ?.whereType<ObservadorDasBarras>()
        .firstOrNull;
    if (observador != _observadorDasTelas) {
      _observadorDasTelas?.removeListener(_aoMudarRota);
      _observadorDasTelas = observador;
      _observadorDasTelas?.addListener(_aoMudarRota);
    }
  }

  @override
  void dispose() {
    _roteador?.routeInformationProvider.removeListener(_aoMudarEndereco);
    _observadorDasTelas?.removeListener(_aoMudarRota);
    _visivel.dispose();
    _trocaDeAba.dispose();
    super.dispose();
  }

  /// Encolhe o rótulo da barra de baixo só o bastante para o mais longo caber
  /// numa linha. Com seis destinos cada um tem 65px a 390px, e "Devocional" a
  /// 11px já mede 64px antes da escala de fonte do sistema: o Flutter quebrava a
  /// palavra em "Devociona/l". Nulo mantém o estilo do tema quando já cabe.
  WidgetStateProperty<TextStyle?>? _rotuloQueCabeNaBarra(BuildContext context) {
    final doTema = NavigationBarTheme.of(context).labelTextStyle?.resolve({});
    final tamanho = doTema?.fontSize;
    if (doTema == null || tamanho == null) return null;
    // O rótulo herda o DefaultTextStyle do Material (bodyMedium), que traz o
    // letterSpacing da tipografia do Flutter: medir sem ele erra por ~2,5px.
    final estilo =
        Theme.of(context).textTheme.bodyMedium?.merge(doTema) ?? doTema;
    // Mesmo teto de escala que o NavigationBar aplica ao rótulo.
    final escala = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3);
    // A barra fica dentro de uma SafeArea: o recorte lateral da tela come espaço.
    final larguraPorDestino =
        (MediaQuery.sizeOf(context).width -
            MediaQuery.paddingOf(context).horizontal) /
        widget.destinos.length;
    double maisLongoCom(double tamanhoDaFonte) {
      var maisLongo = 0.0;
      for (final d in widget.destinos) {
        final pintor = TextPainter(
          text: TextSpan(
            text: d.rotulo,
            style: estilo.copyWith(fontSize: tamanhoDaFonte),
          ),
          textScaler: escala,
          textDirection: TextDirection.ltr,
          maxLines: 1,
        )..layout();
        if (pintor.width > maisLongo) maisLongo = pintor.width;
        pintor.dispose();
      }
      return maisLongo;
    }

    final maisLongo = maisLongoCom(tamanho);
    if (maisLongo <= larguraPorDestino) return null;
    // A largura não cai na proporção do corpo (o letterSpacing não encolhe
    // junto): a proporção é só o ponto de partida, e a medida desce de 0,25 em
    // 0,25 até caber. Assim fica o maior tamanho possível, e quem usa a fonte
    // do sistema maior não perde mais do que o espaço obriga.
    var ajustado = tamanho * larguraPorDestino / maisLongo;
    while (ajustado > 6 && maisLongoCom(ajustado) > larguraPorDestino) {
      ajustado -= 0.25;
    }
    return WidgetStatePropertyAll(estilo.copyWith(fontSize: ajustado));
  }

  /// Troca de aba arrastando o dedo na horizontal sobre a barra de baixo: para
  /// a direita vai para a próxima, para a esquerda volta para a anterior. As
  /// pontas não dão a volta (Hoje não tem anterior; Conversas não tem próxima).
  /// O toque nos destinos continua funcionando: quando o dedo sai do lugar, o
  /// arrasto vence o toque; parado, o toque vence o arrasto.
  void _aoArrastarNaBarra(DragEndDetails detalhe) {
    // Abaixo do limiar, ou num gesto mais vertical que horizontal, não troca:
    // é o mesmo critério do arrasto de capítulo no leitor.
    final horizontal = detalhe.primaryVelocity ?? 0;
    final vertical = detalhe.velocity.pixelsPerSecond.dy;
    if (horizontal.abs() < 250) return;
    if (vertical.abs() * 2.5 > horizontal.abs()) return;
    final destino =
        widget.navigationShell.currentIndex + (horizontal > 0 ? 1 : -1);
    if (destino < 0 || destino >= widget.destinos.length) return;
    _irParaAba(destino);
  }

  void _irParaAba(int i) {
    _mostrar();
    final shell = widget.navigationShell;
    // A leitura para ao sair da Bíblia: o shell mantém as abas vivas em
    // Offstage, e o botão de parar sai da tela junto com o leitor. A mesma
    // regra do _ObservadorDaVoz (em `main.dart`) para as rotas empurradas por
    // cima.
    //
    // Pausada de fora (chamada, perda de foco de áudio), a sessão sobrevive
    // à troca de aba: nada está tocando, a regra do botão à vista não se
    // aplica, e quem volta encontra o "Pausado. Toque para retomar." no
    // lugar exato em que a interrupção o deixou.
    if (i != shell.currentIndex && !Voz.instancia.pausado) {
      Voz.instancia.parar();
    }
    // O "Desfazer" que ficou para o leitor de tela é da aba de onde se sai.
    if (i != shell.currentIndex) fecharAvisoQueFica();
    // Folhas e diálogos abertos moram no Navigator da aba (não no raiz), então
    // sobreviveriam à troca e reapareceriam ao voltar para ela.
    shell.route.branches[shell.currentIndex].navigatorKey.currentState
        ?.popUntil((rota) => rota is! PopupRoute);
    shell.goBranch(
      i,
      // A aba Plano sempre reabre em Meus Planos: diferente da Bíblia (que
      // preserva capítulo e rolagem de propósito), não faz sentido continuar
      // vendo um plano específico depois de ir para outra aba e voltar —
      // ver a lixeira e o resto da navegação de planos em telas/plano.dart.
      initialLocation:
          i == shell.currentIndex || widget.destinos[i].caminho == 'plano',
    );
    focarAba(shell, i, reserva: widget.escoposDasAbas[i]);
  }

  @override
  Widget build(BuildContext context) => EscopoDasBarras(
    visivel: _visivel,
    mostrar: _mostrar,
    esconder: _esconder,
    child: _conteudo(context),
  );

  Widget _conteudo(BuildContext context) {
    final largo = telaLarga(context);
    final shell = widget.navigationShell;
    final destinos = widget.destinos;

    // A TabernaculoLarguraDeLeitura não fica aqui. Envolvendo o shell inteiro, ela prendia
    // também a AppBar e a régua de meses do Plano numa faixa de 720 px no meio da
    // janela, e deixava de fora as telas abertas por push (como "Sobre" e o
    // "Continuar leitura"), que nascem no Navigator raiz: o mesmo leitor ficava
    // com 720 px pela aba e com a janela inteira quando aberto por fora. Agora
    // cada tela limita o próprio corpo, e a moldura ocupa a janela como um app
    // da web deve.
    if (!largo) {
      // Em tela estreita as conversas moram na aba Conversas, e o texto de
      // leitura não disputa viewport com ninguém.
      //
      // O recorte de baixo do sistema (barra de gestos) fica sempre fora do
      // corpo: com a barra de abas à vista quem o reserva é a SafeArea de
      // dentro do NavigationBar; quando ela some, este Padding devolve a faixa
      // ao lugar dele em vez de deixar a rolagem escorregar para baixo da
      // barra de gestos.
      final recorteBase = MediaQuery.paddingOf(context).bottom;
      return Scaffold(
        body: recorteBase == 0
            ? _comTrocaDeAba(shell)
            : AnimatedBuilder(
                animation: _visivel,
                child: _comTrocaDeAba(shell),
                builder: (context, child) => Padding(
                  padding: EdgeInsets.only(
                    bottom: recorteBase * (1 - _visivel.value.clamp(0.0, 1.0)),
                  ),
                  child: child,
                ),
              ),
        bottomNavigationBar: MarcaDasBarras(
          child: AnimatedBuilder(
            animation: _visivel,
            builder: (context, child) {
              final escondida = barrasEscondidas(_visivel);
              return IgnorePointer(
                ignoring: escondida,
                child: ExcludeFocus(
                  excluding: escondida,
                  child: ExcludeSemantics(
                    excluding: escondida,
                    child: SizeTransition(
                      sizeFactor: _visivel,
                      // A barra sai por baixo: o recorte sobe mostrando a
                      // parte de cima enquanto o corpo ganha a altura.
                      alignment: Alignment.topCenter,
                      child: child,
                    ),
                  ),
                ),
              );
            },
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              // O gesto é um atalho; o leitor de tela alcança cada aba pelo
              // botão dela na barra, e anunciar um arrasto que ele não faz
              // seria ruído.
              excludeFromSemantics: true,
              onHorizontalDragEnd: _aoArrastarNaBarra,
              child: NavigationBar(
                animationDuration: _semAnimacoes
                    ? Duration.zero
                    : const Duration(milliseconds: 200),
                selectedIndex: shell.currentIndex.clamp(0, destinos.length - 1),
                onDestinationSelected: _irParaAba,
                labelTextStyle: _rotuloQueCabeNaBarra(context),
                destinations: [
                  for (final d in destinos)
                    NavigationDestination(
                      icon: FaIcon(d.icone),
                      selectedIcon: FaIcon(d.iconeAtivo),
                      label: d.rotulo,
                    ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    // Em telas largas a aba Conversas continua no trilho: uma entrada só
    // para o chat, sem atalho flutuante duplicado. O trilho fica sempre; só a
    // AppBar da tela some ao rolar.
    return Scaffold(
      body: Row(
        children: [
          NavigationRail(
            selectedIndex: shell.currentIndex,
            onDestinationSelected: _irParaAba,
            labelType: NavigationRailLabelType.all,
            destinations: [
              for (final d in destinos)
                NavigationRailDestination(
                  icon: FaIcon(d.icone),
                  selectedIcon: FaIcon(d.iconeAtivo),
                  label: Text(d.rotulo),
                ),
            ],
          ),
          const VerticalDivider(width: 1),
          Expanded(child: _comTrocaDeAba(shell)),
        ],
      ),
    );
  }
}
