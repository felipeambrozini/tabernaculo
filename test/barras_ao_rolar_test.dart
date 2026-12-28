import 'dart:async' show unawaited;

import 'package:tabernaculo/dados/audio_offline.dart';
import 'package:tabernaculo/dados/biblioteca.dart';
import 'package:tabernaculo/dados/estado.dart';
import 'package:tabernaculo/dados/recursos.dart';
import 'package:tabernaculo/estilo/tema.dart';
import 'package:tabernaculo/dados/voz.dart';
import 'package:tabernaculo/telas/devocional.dart';
import 'package:tabernaculo/telas/leitor_de_livro.dart';
import 'package:tabernaculo/telas/livro.dart';
import 'package:tabernaculo/widgets/widgets.dart';
import 'package:flutter/gestures.dart' show PointerScrollEvent;
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _rotulos = [
  'Hoje',
  'Bíblia',
  'Devocional',
  'Biblioteca',
  'Plano',
  'Conversas',
];

class _TelaSimples extends StatelessWidget {
  const _TelaSimples(this.nome);

  final String nome;

  @override
  Widget build(BuildContext context) =>
      Scaffold(body: Center(child: Text(nome)));
}

/// Tela de teste com a mesma estrutura das abas que escondem as barras: a
/// AppBar opt-in e o corpo envolvido pela escuta da rolagem.
class _TelaDeTeste extends StatelessWidget {
  const _TelaDeTeste(this.titulo, {this.itens = 80, this.alturaFixa});

  final String titulo;
  final int itens;

  /// Quando definido, a lista tem um bloco só dessa altura, para exercitar o
  /// conteúdo que passa a caber inteiro quando as barras somem.
  final double? alturaFixa;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: TabernaculoAppBar(
      esconderAoRolar: true,
      title: Text(titulo),
      actions: [
        IconButton(
          tooltip: 'Buscar',
          icon: const FaIcon(FontAwesomeIcons.magnifyingGlass),
          onPressed: () {},
        ),
      ],
    ),
    body: TabernaculoBarrasAoRolar(
      child: alturaFixa != null
          ? ListView(
              children: [
                SizedBox(
                  height: alturaFixa,
                  child: const Center(child: Text('conteúdo')),
                ),
              ],
            )
          : ListView.builder(
              itemCount: itens,
              itemExtent: 64,
              itemBuilder: (context, i) => Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text('Item $i'),
                ),
              ),
            ),
    ),
  );
}

/// Tela com o `TabBarView` horizontal da Biblioteca (duas listas verticais),
/// para exercitar a troca de aba deslizando.
class _TelaDeAbas extends StatelessWidget {
  const _TelaDeAbas();

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 2,
    child: Scaffold(
      appBar: TabernaculoAppBar(
        esconderAoRolar: true,
        title: const Text('Biblioteca'),
        bottom: const TabBar(
          tabs: [
            Tab(text: 'Livros'),
            Tab(text: 'Planos'),
          ],
        ),
      ),
      body: TabernaculoBarrasAoRolar(
        child: TabBarView(
          children: [
            for (final nome in ['Livros', 'Planos'])
              ListView.builder(
                key: ValueKey(nome),
                itemCount: 80,
                itemExtent: 64,
                itemBuilder: (context, i) => Align(
                  alignment: Alignment.centerLeft,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text('$nome $i'),
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

/// Tela de teste cuja altura do conteúdo muda sem a rolagem se mexer, como
/// um bloco do Devocional que abre ou fecha.
class _TelaQueMudaDeAltura extends StatefulWidget {
  const _TelaQueMudaDeAltura({super.key});

  @override
  State<_TelaQueMudaDeAltura> createState() => _TelaQueMudaDeAlturaState();
}

class _TelaQueMudaDeAlturaState extends State<_TelaQueMudaDeAltura> {
  double altura = 1200;

  void definirAltura(double nova) => setState(() => altura = nova);

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: TabernaculoAppBar(
      esconderAoRolar: true,
      title: const Text('Biblioteca'),
    ),
    body: TabernaculoBarrasAoRolar(
      child: ListView(
        children: [
          SizedBox(
            height: altura,
            child: const Center(child: Text('conteúdo')),
          ),
        ],
      ),
    ),
  );
}

/// Tela com um atalho de teclado dentro da âncora (como a Bíblia) e uma ação
/// na AppBar, para conferir que esconder as barras com o foco na barra devolve
/// o foco para dentro dos atalhos.
class _TelaComAtalho extends StatefulWidget {
  const _TelaComAtalho({super.key, this.focoDoBuscar});

  final FocusNode? focoDoBuscar;

  @override
  State<_TelaComAtalho> createState() => _TelaComAtalhoState();
}

class _TelaComAtalhoState extends State<_TelaComAtalho> {
  int setas = 0;
  int buscas = 0;

  @override
  Widget build(BuildContext context) => CallbackShortcuts(
    bindings: {
      const SingleActivator(LogicalKeyboardKey.arrowRight): () =>
          setState(() => setas++),
    },
    child: TabernaculoAncoraDeFoco(
      child: Scaffold(
        appBar: TabernaculoAppBar(
          esconderAoRolar: true,
          title: Text('Setas: $setas'),
          actions: [
            IconButton(
              focusNode: widget.focoDoBuscar,
              tooltip: 'Buscar',
              icon: const FaIcon(FontAwesomeIcons.magnifyingGlass),
              onPressed: () => setState(() => buscas++),
            ),
          ],
        ),
        body: TabernaculoBarrasAoRolar(
          child: ListView.builder(
            itemCount: 80,
            itemExtent: 64,
            itemBuilder: (context, i) => Text('Item $i'),
          ),
        ),
      ),
    ),
  );
}

/// Tela com um campo de texto no corpo: digitar nele não pode contar como
/// rolagem da tela.
class _TelaComBusca extends StatelessWidget {
  const _TelaComBusca();

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: TabernaculoAppBar(
      esconderAoRolar: true,
      title: const Text('Biblioteca'),
    ),
    body: TabernaculoBarrasAoRolar(
      child: Column(
        children: [
          const Padding(padding: EdgeInsets.all(8), child: TextField()),
          Expanded(
            child: ListView.builder(
              itemCount: 80,
              itemExtent: 64,
              itemBuilder: (context, i) => Text('Item $i'),
            ),
          ),
        ],
      ),
    ),
  );
}

List<DestinoDaMoldura> _destinos({
  int itens = 80,
  int? itensBiblioteca,
  double? alturaFixa,
  Widget? biblioteca,
}) => [
  DestinoDaMoldura(
    'Hoje',
    'hoje',
    FontAwesomeIcons.sun,
    FontAwesomeIcons.solidSun,
    const _TelaSimples('Hoje'),
  ),
  DestinoDaMoldura(
    'Bíblia',
    'biblia',
    FontAwesomeIcons.book,
    FontAwesomeIcons.bookOpen,
    _TelaDeTeste('Bíblia', itens: itens, alturaFixa: alturaFixa),
  ),
  DestinoDaMoldura(
    'Devocional',
    'devocional',
    FontAwesomeIcons.sun,
    FontAwesomeIcons.solidSun,
    _TelaDeTeste('Devocional', itens: itens, alturaFixa: alturaFixa),
  ),
  DestinoDaMoldura(
    'Biblioteca',
    'biblioteca',
    FontAwesomeIcons.bookOpen,
    FontAwesomeIcons.book,
    biblioteca ??
        _TelaDeTeste(
          'Biblioteca',
          itens: itensBiblioteca ?? itens,
          alturaFixa: alturaFixa,
        ),
  ),
  DestinoDaMoldura(
    'Plano',
    'plano',
    FontAwesomeIcons.listCheck,
    FontAwesomeIcons.listCheck,
    const _TelaSimples('Plano'),
  ),
  DestinoDaMoldura(
    'Conversas',
    'conversas',
    FontAwesomeIcons.comments,
    FontAwesomeIcons.solidComments,
    const _TelaSimples('Conversas'),
  ),
];

GoRouter _roteador({
  required String inicial,
  required List<FocusScopeNode> escopos,
  required int itens,
  int? itensBiblioteca,
  double? alturaFixa,
  Widget? biblioteca,
}) {
  final destinos = _destinos(
    itens: itens,
    itensBiblioteca: itensBiblioteca,
    alturaFixa: alturaFixa,
    biblioteca: biblioteca,
  );
  return GoRouter(
    initialLocation: inicial,
    observers: [ObservadorDasBarras()],
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) => TabernaculoMoldura(
          navigationShell: navigationShell,
          destinos: destinos,
          escoposDasAbas: escopos,
        ),
        branches: [
          for (final (i, d) in destinos.indexed)
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/${d.caminho}',
                  builder: (context, state) => FocusScope(
                    node: escopos[i],
                    child: TabernaculoAncoraDeFoco(child: d.tela),
                  ),
                  routes: d.caminho == 'biblioteca'
                      ? [
                          GoRoute(
                            path: 'detalhe',
                            builder: (context, state) =>
                                const TabernaculoAncoraDeFoco(
                                  child: _TelaDeTeste('Detalhe'),
                                ),
                          ),
                          GoRoute(
                            path: ':slug/:capitulo',
                            builder: (context, state) => TelaLeitorDeLivro(
                              slug: state.pathParameters['slug']!,
                              capitulo: int.parse(
                                state.pathParameters['capitulo']!,
                              ),
                            ),
                          ),
                        ]
                      : const [],
                ),
              ],
            ),
        ],
      ),
    ],
  );
}

Future<GoRouter> _montar(
  WidgetTester tester, {
  String inicial = '/biblia',
  Size tamanho = const Size(400, 800),
  Brightness brilho = Brightness.light,
  bool desligarAnimacoes = false,
  int itens = 80,
  int? itensBiblioteca,
  double? alturaFixa,
  Widget? biblioteca,
  Estado? estado,
}) async {
  tester.view.physicalSize = tamanho;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final escopos = [
    for (final rotulo in _rotulos) FocusScopeNode(debugLabel: rotulo),
  ];
  addTearDown(() {
    for (final escopo in escopos) {
      escopo.dispose();
    }
  });
  final roteador = _roteador(
    inicial: inicial,
    escopos: escopos,
    itens: itens,
    itensBiblioteca: itensBiblioteca,
    alturaFixa: alturaFixa,
    biblioteca: biblioteca,
  );
  final app = MaterialApp.router(
    theme: construirTema(brilho: brilho),
    routerConfig: roteador,
    builder: desligarAnimacoes
        ? (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: child!,
          )
        : null,
  );
  await tester.pumpWidget(
    estado == null ? app : EscopoDoEstado(estado: estado, child: app),
  );
  await tester.pumpAndSettle();
  return roteador;
}

double _alturaDaTela(WidgetTester tester) =>
    tester.view.physicalSize.height / tester.view.devicePixelRatio;

/// Quanto das barras está à vista, lido direto do escopo que a moldura provê.
double _quantoVisivel(WidgetTester tester) {
  final contexto = tester.element(find.byType(TabernaculoBarrasAoRolar).first);
  return EscopoDasBarras.talvezDe(contexto)!.visivel.value;
}

void _esperarBarrasVisiveis(WidgetTester tester) {
  expect(
    tester.getRect(find.byType(AppBar)).top,
    closeTo(0, 0.5),
    reason: 'a barra de cima fica à vista',
  );
  expect(
    tester.getRect(find.byType(NavigationBar)).bottom,
    closeTo(_alturaDaTela(tester), 0.5),
    reason: 'a barra de baixo fica à vista',
  );
  expect(_quantoVisivel(tester), 1);
}

void _esperarBarrasEscondidas(WidgetTester tester) {
  expect(
    tester.getRect(find.byType(AppBar)).bottom,
    lessThanOrEqualTo(0.5),
    reason: 'a barra de cima sai pelo topo',
  );
  expect(
    tester.getRect(find.byType(NavigationBar)).top,
    greaterThanOrEqualTo(_alturaDaTela(tester) - 0.5),
    reason: 'a barra de baixo sai por baixo',
  );
  expect(_quantoVisivel(tester), 0);
}

/// A lista vertical à vista: as abas escondidas pelo shell continuam na
/// árvore, e o `first` pegaria uma delas.
Finder _lista() => find.byType(ListView).hitTestable().first;

ScrollPosition _posicaoDaListaVisivel(WidgetTester tester) => tester
    .state<ScrollableState>(
      find.descendant(of: _lista(), matching: find.byType(Scrollable)).first,
    )
    .position;

Future<void> _arrastar(WidgetTester tester, double dy) async {
  await tester.drag(_lista(), Offset(0, dy));
  await tester.pumpAndSettle();
}

Future<void> _rolarRoda(WidgetTester tester, double dy) async {
  await tester.sendEventToBinding(
    PointerScrollEvent(
      position: tester.getCenter(_lista()),
      scrollDelta: Offset(0, dy),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('rolar para o fim esconde e só o topo ou o fim mostra de novo', (
    tester,
  ) async {
    await _montar(tester);
    _esperarBarrasVisiveis(tester);

    await _arrastar(tester, -300);
    _esperarBarrasEscondidas(tester);

    // Arrastar para cima no meio da página não traz de volta.
    await _arrastar(tester, 200);
    _esperarBarrasEscondidas(tester);

    // Chegar ao topo traz.
    await _arrastar(tester, 500);
    _esperarBarrasVisiveis(tester);
  });

  testWidgets('a roleta do mouse também esconde e mostra as barras', (
    tester,
  ) async {
    await _montar(tester);
    _esperarBarrasVisiveis(tester);

    await _rolarRoda(tester, 300);
    _esperarBarrasEscondidas(tester);

    await _rolarRoda(tester, -200);
    _esperarBarrasEscondidas(tester);

    await _rolarRoda(tester, -500);
    _esperarBarrasVisiveis(tester);
  });

  testWidgets('rolagem programática não esconde as barras', (tester) async {
    await _montar(tester);
    final posicao = tester
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position;

    posicao.jumpTo(400);
    await tester.pumpAndSettle();
    _esperarBarrasVisiveis(tester);

    unawaited(
      posicao.animateTo(
        800,
        duration: const Duration(milliseconds: 200),
        curve: Curves.linear,
      ),
    );
    await tester.pumpAndSettle();
    _esperarBarrasVisiveis(tester);
  });

  testWidgets('com leitor de tela as barras não somem', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(accessibleNavigation: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await _montar(tester);

    await _arrastar(tester, -300);
    _esperarBarrasVisiveis(tester);

    // O leitor de tela percorre a lista por rolagem programática.
    _posicaoDaListaVisivel(tester).jumpTo(900);
    await tester.pumpAndSettle();
    _esperarBarrasVisiveis(tester);
  });

  testWidgets('Tab traz as barras de volta', (tester) async {
    await _montar(tester);
    await _arrastar(tester, -300);
    _esperarBarrasEscondidas(tester);

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    _esperarBarrasVisiveis(tester);
  });

  for (final (nome, tela) in <(String, Widget)>[
    ('o sumário do livro', const TelaDoLivro(slug: 'somente_pela_graca')),
    (
      'o capítulo do livro',
      const TelaLeitorDeLivro(slug: 'somente_pela_graca', capitulo: 1),
    ),
  ]) {
    testWidgets('$nome esconde as barras ao rolar', (tester) async {
      Voz.baseUrlForTest = '';
      AudioOffline.temOfflineParaTeste = (_) => false;
      addTearDown(() {
        Voz.baseUrlForTest = null;
        AudioOffline.temOfflineParaTeste = null;
      });
      await tester.runAsync(
        () => Biblioteca.instancia.capitulos('somente_pela_graca'),
      );
      SharedPreferences.setMockInitialValues({});
      final estado = Estado(await SharedPreferences.getInstance());
      await _montar(
        tester,
        inicial: '/biblioteca',
        tamanho: const Size(400, 600),
        biblioteca: EscopoDoEstado(estado: estado, child: tela),
      );
      final rolagem = find
          .byType(Scrollable)
          .hitTestable()
          .evaluate()
          .map((e) => (e as StatefulElement).state as ScrollableState)
          .firstWhere((s) => s.position.axis == Axis.vertical);

      await tester.dragFrom(const Offset(200, 400), const Offset(0, -250));
      await tester.pumpAndSettle();
      expect(rolagem.position.pixels, greaterThan(0));
      _esperarBarrasEscondidas(tester);
      expect(
        TabernaculoBarrasAoRolar.folgaEscondida(rolagem.context),
        closeTo(136, 1),
        reason: 'AppBar de 56 mais a barra de baixo de 80',
      );

      await tester.dragFrom(const Offset(200, 300), const Offset(0, 400));
      await tester.pumpAndSettle();
      _esperarBarrasVisiveis(tester);
      expect(TabernaculoBarrasAoRolar.folgaEscondida(rolagem.context), 0);
    });
  }

  testWidgets('deslizar para outro capítulo do livro traz as barras de volta', (
    tester,
  ) async {
    Voz.baseUrlForTest = '';
    AudioOffline.temOfflineParaTeste = (_) => false;
    addTearDown(() {
      Voz.baseUrlForTest = null;
      AudioOffline.temOfflineParaTeste = null;
    });
    await tester.runAsync(
      () => Biblioteca.instancia.capitulos('somente_pela_graca'),
    );
    SharedPreferences.setMockInitialValues({});
    final roteador = await _montar(
      tester,
      inicial: '/biblioteca/somente_pela_graca/1',
      tamanho: const Size(400, 600),
      estado: Estado(await SharedPreferences.getInstance()),
    );
    await tester.dragFrom(const Offset(200, 400), const Offset(0, -250));
    await tester.pumpAndSettle();
    _esperarBarrasEscondidas(tester);

    await tester.flingFrom(const Offset(350, 300), const Offset(-300, 0), 800);
    await tester.pumpAndSettle();
    expect(roteador.state.uri.path, '/biblioteca/somente_pela_graca/2');
    _esperarBarrasVisiveis(tester);
    // Deixa o aviso fechar sozinho, senão o timer dele fica pendente.
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
  });

  testWidgets('o fim vale mesmo se o corpo encolhe antes de soltar o dedo', (
    tester,
  ) async {
    final altura = ValueNotifier<double>(500);
    addTearDown(altura.dispose);
    final rolagem = ScrollController();
    addTearDown(rolagem.dispose);
    var chegadas = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Align(
          alignment: Alignment.topCenter,
          child: ValueListenableBuilder<double>(
            valueListenable: altura,
            child: TabernaculoVigiaDoFim(
              chave: 0,
              rolagem: rolagem,
              aoChegarAoFim: () => chegadas++,
              child: SingleChildScrollView(
                controller: rolagem,
                child: const SizedBox(height: 900, width: 300),
              ),
            ),
            builder: (context, h, child) => SizedBox(height: h, child: child),
          ),
        ),
      ),
    );

    final dedo = await tester.startGesture(const Offset(400, 450));
    await dedo.moveBy(const Offset(0, -40));
    await dedo.moveBy(const Offset(0, -600));
    await tester.pump();
    altura.value = 364;
    await tester.pump();
    expect(rolagem.position.extentAfter, greaterThan(1));
    await dedo.up();
    await tester.pumpAndSettle();
    expect(chegadas, 1);
  });

  testWidgets('chegar ao fim do conteúdo mostra as barras', (tester) async {
    await _montar(tester, itens: 40);
    final posicao = tester
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position;

    await _arrastar(tester, -300);
    _esperarBarrasEscondidas(tester);

    // Para quando as barras voltam: com elas à vista sobra a folga como
    // extentAfter, e arrastar de novo já no fim esconderia outra vez.
    for (var i = 0; i < 10; i++) {
      await _arrastar(tester, -600);
      if (_quantoVisivel(tester) == 1) break;
    }
    expect(posicao.extentAfter, greaterThan(1));
    _esperarBarrasVisiveis(tester);
  });

  testWidgets('um gesto só até o fim deixa as barras à vista', (tester) async {
    await _montar(tester, itens: 40);
    final posicao = tester
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position;

    // Cenário do aparelho: rolar com as barras escondidas até o fim faz as
    // barras voltarem, e o corpo encolhendo deixa a folga delas como
    // extentAfter. É desse estado que o gesto seguinte parte.
    await _arrastar(tester, -300);
    _esperarBarrasEscondidas(tester);
    for (var i = 0; i < 10; i++) {
      await _arrastar(tester, -600);
      if (_quantoVisivel(tester) == 1) break;
    }
    _esperarBarrasVisiveis(tester);
    expect(posicao.extentAfter, greaterThan(1));

    // Um gesto novo já no fim esconde de novo, e elas não voltam sozinhas
    // enquanto a pessoa segue no fim.
    await _arrastar(tester, -200);
    _esperarBarrasEscondidas(tester);
    await tester.pump(const Duration(seconds: 1));
    _esperarBarrasEscondidas(tester);

    // Sair do fim e chegar de novo mostra as barras, como sempre. O laço
    // para quando elas voltam: arrastar de novo já no fim esconderia.
    await _arrastar(tester, 300);
    for (var i = 0; i < 10; i++) {
      await _arrastar(tester, -600);
      if (_quantoVisivel(tester) == 1) break;
    }
    _esperarBarrasVisiveis(tester);
  });

  testWidgets(
    'conteúdo que passa a caber inteiro quando as barras somem não as deixa presas',
    (tester) async {
      await _montar(tester, alturaFixa: 720);
      final posicao = tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position;
      expect(posicao.maxScrollExtent, greaterThan(1));
      _esperarBarrasVisiveis(tester);

      await _arrastar(tester, -30);
      _esperarBarrasVisiveis(tester);
      expect(posicao.maxScrollExtent, greaterThan(1));
    },
  );

  testWidgets('push e pop pelo go_router mostram as barras', (tester) async {
    final roteador = await _montar(tester, inicial: '/biblioteca');
    await _arrastar(tester, -300);
    _esperarBarrasEscondidas(tester);

    unawaited(roteador.push<void>('/biblioteca/detalhe'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: find.byType(AppBar), matching: find.text('Detalhe')),
      findsOneWidget,
    );
    _esperarBarrasVisiveis(tester);

    roteador.pop();
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.text('Biblioteca'),
      ),
      findsOneWidget,
    );
    _esperarBarrasVisiveis(tester);
  });

  testWidgets(
    'voltar de uma tela empurrada à mão, escondida, mostra as barras',
    (tester) async {
      await _montar(tester, inicial: '/biblia');
      await _arrastar(tester, -300);
      _esperarBarrasEscondidas(tester);

      unawaited(
        Navigator.of(tester.element(find.byType(_TelaDeTeste))).push<void>(
          MaterialPageRoute(builder: (_) => const _TelaDeTeste('Busca')),
        ),
      );
      await tester.pumpAndSettle();
      _esperarBarrasVisiveis(tester);

      await _arrastar(tester, -300);
      _esperarBarrasEscondidas(tester);

      Navigator.of(tester.element(find.byType(_TelaDeTeste))).pop();
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: find.byType(AppBar), matching: find.text('Bíblia')),
        findsOneWidget,
      );
      _esperarBarrasVisiveis(tester);
    },
  );

  testWidgets('trocar de aba pelo go mostra as barras', (tester) async {
    final roteador = await _montar(tester, inicial: '/biblia');
    await _arrastar(tester, -300);
    _esperarBarrasEscondidas(tester);

    roteador.go('/devocional');
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.text('Devocional'),
      ),
      findsOneWidget,
    );
    _esperarBarrasVisiveis(tester);
  });

  testWidgets('fora da moldura a barra fica sempre à vista', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          appBar: TabernaculoAppBar(
            esconderAoRolar: true,
            title: const Text('Leitura'),
          ),
          body: TabernaculoBarrasAoRolar(
            child: ListView.builder(
              itemCount: 50,
              itemExtent: 64,
              itemBuilder: (context, i) => Text('Item $i'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await _arrastar(tester, -300);
    expect(tester.getRect(find.byType(AppBar)).top, closeTo(0, 0.5));
    expect(find.text('Leitura'), findsOneWidget);
  });

  testWidgets(
    'o devocional aberto pela busca não esconde as barras; a aba, esconde',
    (tester) async {
      // O ramo de leitura desativada dispensa assets: o que importa é a
      // estrutura da tela, não o conteúdo dela.
      Recursos.devocionalManhaForcado = false;
      addTearDown(() => Recursos.devocionalManhaForcado = null);
      SharedPreferences.setMockInitialValues({});
      final estado = Estado(await SharedPreferences.getInstance());
      Widget telaDoDevocional(bool daBusca) => EscopoDoEstado(
        estado: estado,
        child: TelaDevocional(leituraInicial: Leitura.manha, daBusca: daBusca),
      );

      // Aberta por um resultado da busca, a tela é uma rota por cima das abas:
      // nada de escuta da rolagem no corpo, nada do opt-in da AppBar — que é
      // a MarcaDasBarras em volta dela quando existe.
      await _montar(
        tester,
        inicial: '/biblioteca',
        biblioteca: telaDoDevocional(true),
      );
      expect(
        find.descendant(
          of: find.byType(TelaDevocional),
          matching: find.byType(TabernaculoBarrasAoRolar),
        ),
        findsNothing,
      );
      expect(
        find.descendant(
          of: find.byType(TelaDevocional),
          matching: find.byType(MarcaDasBarras),
        ),
        findsNothing,
      );

      // A mesma tela, como aba, pede os dois.
      await _montar(
        tester,
        inicial: '/biblioteca',
        biblioteca: telaDoDevocional(false),
      );
      expect(
        find.descendant(
          of: find.byType(TelaDevocional),
          matching: find.byType(TabernaculoBarrasAoRolar),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(TelaDevocional),
          matching: find.byType(MarcaDasBarras),
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets('em tela larga o trilho fica e só a barra de cima some', (
    tester,
  ) async {
    await _montar(tester, tamanho: const Size(1600, 900));
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(tester.getRect(find.byType(AppBar)).top, closeTo(0, 0.5));

    await _arrastar(tester, -300);
    expect(tester.getRect(find.byType(AppBar)).bottom, lessThanOrEqualTo(0.5));
    final trilho = tester.getRect(find.byType(NavigationRail));
    expect(trilho.width, greaterThan(0));
    expect(trilho.left, 0);
    expect(trilho.bottom, closeTo(900, 0.5));

    await _arrastar(tester, 500);
    expect(tester.getRect(find.byType(AppBar)).top, closeTo(0, 0.5));
  });

  testWidgets('com animações desligadas a mudança é imediata', (tester) async {
    await _montar(tester, desligarAnimacoes: true);
    _esperarBarrasVisiveis(tester);

    final gesto = await tester.startGesture(
      tester.getCenter(find.byType(ListView).first),
    );
    await gesto.moveBy(const Offset(0, -100));
    await tester.pump();
    expect(_quantoVisivel(tester), 0);
    _esperarBarrasEscondidas(tester);
    await gesto.up();
    await tester.pumpAndSettle();

    final volta = await tester.startGesture(
      tester.getCenter(find.byType(ListView).first),
    );
    await volta.moveBy(const Offset(0, 100));
    await tester.pump();
    expect(_quantoVisivel(tester), 1);
    _esperarBarrasVisiveis(tester);
    await volta.up();
    await tester.pumpAndSettle();
  });

  testWidgets('barras escondidas saem da semântica, do foco e do toque', (
    tester,
  ) async {
    final semantica = tester.ensureSemantics();
    try {
      await _montar(tester);
      final buscar = find.semantics.byPredicate(
        (node) => node.tooltip == 'Buscar',
      );
      final abaHoje = find.semantics.byLabel(RegExp('^Hoje'));
      expect(buscar, findsOne);
      expect(abaHoje, findsOne);

      await _arrastar(tester, -300);
      expect(buscar, findsNothing);
      expect(abaHoje, findsNothing);
      expect(
        tester
            .widgetList<ExcludeFocus>(find.byType(ExcludeFocus))
            .where((w) => w.excluding),
        isNotEmpty,
      );
      expect(
        tester
            .widgetList<IgnorePointer>(find.byType(IgnorePointer))
            .where((w) => w.ignoring),
        isNotEmpty,
      );
    } finally {
      semantica.dispose();
    }
  });

  testWidgets('esconder as barras dá ao corpo a altura que elas ocupavam', (
    tester,
  ) async {
    await _montar(tester);
    final lista = find.byType(ListView).first;
    final visivel = tester.getRect(lista);
    expect(visivel.top, closeTo(56, 0.5));
    expect(visivel.bottom, closeTo(720, 0.5));

    await _arrastar(tester, -300);
    _esperarBarrasEscondidas(tester);
    final escondida = tester.getRect(lista);
    expect(escondida.top, closeTo(0, 0.5));
    expect(escondida.bottom, closeTo(800, 0.5));
    expect(escondida.height - visivel.height, closeTo(136, 0.5));
  });

  testWidgets(
    'em tela larga a barra de cima escondida também dá altura ao corpo',
    (tester) async {
      await _montar(tester, tamanho: const Size(1600, 900));
      final lista = find.byType(ListView).first;
      final visivel = tester.getRect(lista);
      expect(visivel.top, closeTo(56, 0.5));
      expect(visivel.height, closeTo(844, 0.5));

      await _arrastar(tester, -300);
      expect(
        tester.getRect(find.byType(AppBar)).bottom,
        lessThanOrEqualTo(0.5),
      );
      final escondida = tester.getRect(lista);
      expect(escondida.top, closeTo(0, 0.5));
      expect(escondida.height, closeTo(900, 0.5));
    },
  );

  testWidgets('primeiro gesto perto do fim não chega a esconder as barras', (
    tester,
  ) async {
    await _montar(tester, alturaFixa: 720);
    final posicao = _posicaoDaListaVisivel(tester);
    final gesto = await tester.startGesture(tester.getCenter(_lista()));
    await gesto.moveBy(const Offset(0, -30));
    await tester.pump(const Duration(milliseconds: 50));
    expect(posicao.pixels, greaterThan(0));
    expect(_quantoVisivel(tester), 1);
    expect(tester.getRect(find.byType(AppBar)).top, closeTo(0, 0.5));
    await gesto.up();
    await tester.pumpAndSettle();
    _esperarBarrasVisiveis(tester);
    expect(posicao.maxScrollExtent, greaterThan(1));
  });

  testWidgets(
    'esconder perto do fim sem chegar ao fim não traz as barras de volta',
    (tester) async {
      await _montar(tester, alturaFixa: 1000);
      final posicao = _posicaoDaListaVisivel(tester);

      await _arrastar(tester, -50);
      _esperarBarrasEscondidas(tester);
      expect(posicao.extentAfter, greaterThan(1));
      await tester.pump(const Duration(milliseconds: 300));
      _esperarBarrasEscondidas(tester);

      // Rolando até o fim de verdade, as barras voltam.
      await _arrastar(tester, -400);
      _esperarBarrasVisiveis(tester);
    },
  );

  testWidgets('trocar de aba deslizando na horizontal mostra as barras', (
    tester,
  ) async {
    await _montar(
      tester,
      inicial: '/biblioteca',
      biblioteca: const _TelaDeAbas(),
    );
    await _arrastar(tester, -300);
    _esperarBarrasEscondidas(tester);

    await tester.drag(find.byType(TabBarView), const Offset(-300, 0));
    await tester.pumpAndSettle();
    _esperarBarrasVisiveis(tester);
    expect(find.text('Planos 0'), findsOneWidget);

    await _arrastar(tester, -300);
    _esperarBarrasEscondidas(tester);
  });

  testWidgets(
    'aba escondida com conteúdo curto não traz as barras da aba à vista',
    (tester) async {
      final roteador = await _montar(
        tester,
        inicial: '/biblioteca',
        itensBiblioteca: 12,
      );
      // Rola um pouco a Biblioteca (sem esconder as barras) para ela ter uma
      // rolagem ativa; o conteúdo dela cabe inteiro quando as barras somem.
      await _arrastar(tester, -60);
      _esperarBarrasVisiveis(tester);

      roteador.go('/biblia');
      await tester.pumpAndSettle();
      await _arrastar(tester, -300);
      _esperarBarrasEscondidas(tester);
      await tester.pump(const Duration(milliseconds: 300));
      _esperarBarrasEscondidas(tester);
    },
  );

  testWidgets('teclado: PageDown esconde as barras e PageUp mostra', (
    tester,
  ) async {
    await _montar(tester);
    _esperarBarrasVisiveis(tester);

    await tester.sendKeyDownEvent(LogicalKeyboardKey.pageDown);
    await tester.pumpAndSettle();
    await tester.sendKeyUpEvent(LogicalKeyboardKey.pageDown);
    await tester.pumpAndSettle();
    _esperarBarrasEscondidas(tester);
    expect(_posicaoDaListaVisivel(tester).pixels, greaterThan(0));

    await tester.sendKeyDownEvent(LogicalKeyboardKey.pageUp);
    await tester.pumpAndSettle();
    await tester.sendKeyUpEvent(LogicalKeyboardKey.pageUp);
    await tester.pumpAndSettle();
    _esperarBarrasVisiveis(tester);
  });

  testWidgets('durante a saída as barras já saem de foco, toque e semântica', (
    tester,
  ) async {
    final semantica = tester.ensureSemantics();
    try {
      await _montar(tester);
      final buscar = find.semantics.byPredicate(
        (node) => node.tooltip == 'Buscar',
      );
      expect(buscar, findsOne);

      final gesto = await tester.startGesture(tester.getCenter(_lista()));
      await gesto.moveBy(const Offset(0, -100));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      expect(_quantoVisivel(tester), greaterThan(0));
      expect(_quantoVisivel(tester), lessThan(1));
      expect(buscar, findsNothing);
      expect(
        tester
            .widgetList<IgnorePointer>(find.byType(IgnorePointer))
            .where((w) => w.ignoring),
        isNotEmpty,
      );
      expect(
        tester
            .widgetList<ExcludeFocus>(find.byType(ExcludeFocus))
            .where((w) => w.excluding),
        isNotEmpty,
      );
      await gesto.up();
      await tester.pumpAndSettle();
      _esperarBarrasEscondidas(tester);
    } finally {
      semantica.dispose();
    }
  });

  testWidgets(
    'esconder com o foco na AppBar devolve o foco à tela e mantém os atalhos',
    (tester) async {
      final foco = FocusNode(debugLabel: 'Buscar');
      addTearDown(foco.dispose);
      final chave = GlobalKey<_TelaComAtalhoState>();
      await _montar(
        tester,
        inicial: '/biblioteca',
        biblioteca: _TelaComAtalho(key: chave, focoDoBuscar: foco),
      );
      foco.requestFocus();
      await tester.pump();
      expect(FocusManager.instance.primaryFocus, foco);

      await _arrastar(tester, -300);
      _esperarBarrasEscondidas(tester);
      expect(FocusManager.instance.primaryFocus, isNot(foco));
      expect(
        FocusManager.instance.primaryFocus?.context
            ?.findAncestorWidgetOfExactType<MarcaDasBarras>(),
        isNull,
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump();
      expect(chave.currentState!.setas, 1);
      expect(chave.currentState!.buscas, 0);
    },
  );

  testWidgets('teclado num campo de texto não conta como rolagem da tela', (
    tester,
  ) async {
    await _montar(
      tester,
      inicial: '/biblioteca',
      biblioteca: const _TelaComBusca(),
    );
    await tester.tap(find.byType(TextField));
    await tester.pumpAndSettle();
    final foco = FocusManager.instance.primaryFocus;
    expect(
      foco?.context?.findAncestorWidgetOfExactType<EditableText>(),
      isNotNull,
    );

    await tester.sendKeyDownEvent(LogicalKeyboardKey.space);
    await tester.pump();
    _posicaoDaListaVisivel(tester).jumpTo(400);
    await tester.pumpAndSettle();
    _esperarBarrasVisiveis(tester);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.space);
    await tester.pumpAndSettle();
    _esperarBarrasVisiveis(tester);
  });

  testWidgets('barras escondidas preservam a área segura da tela', (
    tester,
  ) async {
    tester.view.padding = const FakeViewPadding(top: 24, bottom: 16);
    tester.view.viewPadding = const FakeViewPadding(top: 24, bottom: 16);
    addTearDown(tester.view.resetPadding);
    addTearDown(tester.view.resetViewPadding);
    await _montar(tester);
    final lista = find.byType(ListView).first;
    final visivel = tester.getRect(lista);
    expect(visivel.top, closeTo(24 + 56, 0.5));
    expect(visivel.bottom, closeTo(800 - (80 + 16), 0.5));

    await _arrastar(tester, -300);
    expect(_quantoVisivel(tester), 0);
    // A barra sai recortada no fim da área da status bar; o corpo começa
    // logo abaixo dela, e o recorte de baixo continua reservado pela moldura.
    expect(tester.getRect(find.byType(AppBar)).bottom, lessThanOrEqualTo(24.5));
    final escondida = tester.getRect(lista);
    expect(escondida.top, closeTo(24, 0.5));
    expect(escondida.bottom, closeTo(800 - 16, 0.5));
    expect(escondida.height - visivel.height, closeTo(136, 0.5));
  });

  testWidgets(
    'trocar de aba enquanto a tecla está pressionada limpa a rolagem por teclado',
    (tester) async {
      final roteador = await _montar(tester, inicial: '/biblia');
      await tester.sendKeyDownEvent(LogicalKeyboardKey.pageDown);
      await tester.pumpAndSettle();
      _esperarBarrasEscondidas(tester);

      // Sem soltar a tecla, sai da Bíblia: a aba inativa não pode guardar o
      // estado de teclado para a próxima rolagem programática.
      roteador.go('/devocional');
      await tester.pumpAndSettle();
      _esperarBarrasVisiveis(tester);
      roteador.go('/biblia');
      await tester.pumpAndSettle();
      _esperarBarrasVisiveis(tester);

      final posicao = _posicaoDaListaVisivel(tester);
      unawaited(
        posicao.animateTo(
          posicao.pixels + 400,
          duration: const Duration(milliseconds: 200),
          curve: Curves.linear,
        ),
      );
      await tester.pumpAndSettle();
      _esperarBarrasVisiveis(tester);

      await tester.sendKeyUpEvent(LogicalKeyboardKey.pageDown);
      await tester.pumpAndSettle();
    },
  );

  testWidgets(
    'ir para o topo (capítulo novo) mostra e deixa esconder de novo',
    (tester) async {
      await _montar(tester);
      final posicao = _posicaoDaListaVisivel(tester);
      await _arrastar(tester, -300);
      _esperarBarrasEscondidas(tester);

      posicao.jumpTo(0);
      EscopoDasBarras.talvezDe(
        tester.element(find.byType(TabernaculoBarrasAoRolar).first),
      )!.mostrar();
      await tester.pumpAndSettle();
      _esperarBarrasVisiveis(tester);

      await _arrastar(tester, -300);
      _esperarBarrasEscondidas(tester);
    },
  );

  testWidgets('conteúdo que cresce ou encolhe com as barras escondidas', (
    tester,
  ) async {
    final chave = GlobalKey<_TelaQueMudaDeAlturaState>();
    await _montar(
      tester,
      inicial: '/biblioteca',
      biblioteca: _TelaQueMudaDeAltura(key: chave),
    );
    await _arrastar(tester, -50);
    _esperarBarrasEscondidas(tester);

    // Cresceu: há mais rolagem pela frente, as barras continuam escondidas.
    chave.currentState!.definirAltura(1600);
    await tester.pumpAndSettle();
    _esperarBarrasEscondidas(tester);

    // Encolheu até o fim ficar à vista: as barras voltam.
    chave.currentState!.definirAltura(820);
    await tester.pumpAndSettle();
    _esperarBarrasVisiveis(tester);
  });

  group('diretrizes de acessibilidade', () {
    const temas = {'claro': Brightness.light, 'escuro': Brightness.dark};
    final diretrizes = <String, AccessibilityGuideline>{
      'o alvo de toque de 48 dp': androidTapTargetGuideline,
      'o rótulo em todo alvo de toque': labeledTapTargetGuideline,
      'o contraste de texto': textContrastGuideline,
    };

    for (final MapEntry(key: nomeDoTema, value: brilho) in temas.entries) {
      for (final MapEntry(key: nomeDaDiretriz, value: diretriz)
          in diretrizes.entries) {
        for (final escondidas in [false, true]) {
          testWidgets(
            'no tema $nomeDoTema, com as barras '
            '${escondidas ? 'escondidas' : 'à vista'}, atende $nomeDaDiretriz',
            (tester) async {
              final semantica = tester.ensureSemantics();
              try {
                await _montar(tester, brilho: brilho);
                if (escondidas) await _arrastar(tester, -300);
                await expectLater(tester, meetsGuideline(diretriz));
              } finally {
                semantica.dispose();
              }
            },
          );
        }
      }
    }
  });
}
