import 'package:tabernaculo/dados/biblioteca.dart';
import 'package:tabernaculo/dados/estado.dart';
import 'package:tabernaculo/dados/modelos.dart';
import 'package:tabernaculo/dados/nuvem.dart';
import 'package:tabernaculo/dados/planos.dart';
import 'package:tabernaculo/estilo/tema.dart';
import 'package:tabernaculo/funcoes/marcar_dia_da_leitura.dart';
import 'package:tabernaculo/telas/biblioteca.dart';
import 'package:tabernaculo/telas/novo_plano.dart';
import 'package:tabernaculo/widgets/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _temas = {'claro': Brightness.light, 'escuro': Brightness.dark};

Future<Estado> _estado() async {
  SharedPreferences.setMockInitialValues({});
  return Estado(await SharedPreferences.getInstance());
}

Widget _app(Brightness brilho, Estado estado, Widget home) => EscopoDoEstado(
  estado: estado,
  child: MaterialApp(
    theme: construirTema(brilho: brilho),
    home: home,
  ),
);

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    Nuvem.instancia.logadoForcado = true;
  });

  tearDown(() => Nuvem.instancia.logadoForcado = null);

  test('o catálogo informa o total real de capítulos', () {
    final obra = obraPorSlug('somente_pela_graca')!;
    expect(obra.totalDeCapitulos, 20);
    for (final obra in obrasDaBiblioteca) {
      expect(obra.totalDeCapitulos, greaterThan(0), reason: obra.slug);
    }
  });

  test('montarPlanoDeLeituraDaBiblioteca distribui capítulos em ordem', () {
    final dias = montarPlanoDeLeitura(
      livros: const ['somente_pela_graca'],
      dias: 4,
      origem: OrigemDoPlano.biblioteca,
    );

    expect(dias, hasLength(4));
    expect(dias.map((dia) => dia.capitulosDaBiblioteca.length).toList(), const [
      5,
      5,
      5,
      5,
    ]);
    expect(dias.first.capitulosDaBiblioteca.first, isA<ItemDaBiblioteca>());
    expect(dias.first.capitulosDaBiblioteca.first.slug, 'somente_pela_graca');
    expect(dias.first.capitulosDaBiblioteca.map((item) => item.capitulo), [
      1,
      2,
      3,
      4,
      5,
    ]);
    expect(dias[1].capitulosDaBiblioteca.first.capitulo, 6);
    expect(dias.last.capitulosDaBiblioteca.last.capitulo, 20);
  });

  test('montarPlanoDeLeituraDaBiblioteca preserva ordem e balanceia', () {
    final dias = montarPlanoDeLeituraDaBiblioteca(
      livros: const ['um_catecismo_puritano', 'somente_pela_graca'],
      dias: 10,
    );
    final vistos = [
      for (final dia in dias)
        for (final item in dia.capitulosDaBiblioteca)
          (item.slug, item.capitulo),
    ];
    expect(vistos, hasLength(102));
    expect(vistos.first, ('um_catecismo_puritano', 1));
    expect(vistos[81], ('um_catecismo_puritano', 82));
    expect(vistos[82], ('somente_pela_graca', 1));
    expect(vistos.last, ('somente_pela_graca', 20));
    final tamanhos = [for (final dia in dias) dia.capitulosDaBiblioteca.length];
    expect(tamanhos.reduce((a, b) => a + b), 102);
    expect(tamanhos.reduce((a, b) => a < b ? a : b), 10);
    expect(tamanhos.reduce((a, b) => a > b ? a : b), 11);
  });

  test('dias inválidos e livros desconhecidos não criam dias vazios', () {
    expect(
      montarPlanoDeLeituraDaBiblioteca(livros: ['somente_pela_graca'], dias: 0),
      isEmpty,
    );
    expect(
      montarPlanoDeLeituraDaBiblioteca(livros: ['nao_existe'], dias: 3),
      isEmpty,
    );
    expect(
      montarPlanoDeLeituraDaBiblioteca(
        livros: ['somente_pela_graca'],
        dias: 21,
      ),
      hasLength(20),
    );
  });

  test('JSON preserva origem e capítulos da Biblioteca', () {
    final plano = PlanoDoUsuario(
      id: 'x',
      titulo: 'Leitura',
      livros: const ['somente_pela_graca'],
      dias: 4,
      criadoEm: DateTime.fromMillisecondsSinceEpoch(0),
      origem: OrigemDoPlano.biblioteca,
    );

    final lido = PlanoDoUsuario.doJson(plano.paraJson());
    expect(lido.origem, OrigemDoPlano.biblioteca);
    expect(lido.livros, ['somente_pela_graca']);
    expect(lido.diasDoPlano, hasLength(4));
    expect(lido.diasDoPlano.first.capitulosDaBiblioteca.first.capitulo, 1);
  });

  test(
    'Estado.criarPlano cria plano da Biblioteca e marca progresso',
    () async {
      final estado = await _estado();
      final plano = await estado.criarPlano(
        titulo: '',
        livros: const ['somente_pela_graca'],
        dias: 4,
        origem: OrigemDoPlano.biblioteca,
      );

      expect(plano.origem, OrigemDoPlano.biblioteca);
      expect(plano.titulo, 'Somente pela Graça em 4 dias');
      expect(plano.diasDoPlano, hasLength(4));
      expect(plano.totalDeCapitulos, 20);

      await estado.alternarLidoNoPlano(plano.id, 1);
      expect(estado.foiLidoNoPlano(plano.id, 1), isTrue);

      final reaberto = await _estadoNoMesmoArmazenamento(estado);
      expect(
        reaberto.planoDoUsuario(plano.id)?.origem,
        OrigemDoPlano.biblioteca,
      );
    },
  );

  testWidgets(
    'dia da Biblioteca é marcado quando todos os capítulos foram lidos',
    (tester) async {
      final estado = await _estado();
      late BuildContext contexto;
      await tester.pumpWidget(
        _app(
          Brightness.light,
          estado,
          Builder(
            builder: (context) {
              contexto = context;
              return const Scaffold();
            },
          ),
        ),
      );

      final plano = await estado.criarPlano(
        titulo: 'Leitura',
        livros: const ['somente_pela_graca'],
        dias: 4,
        origem: OrigemDoPlano.biblioteca,
      );
      final dia = plano.diasDoPlano.first;
      for (final item in dia.capitulosDaBiblioteca) {
        await estado.leituraDeLivros.alternarLido(item.slug, item.capitulo - 1);
      }
      await tester.pump();

      expect(estado.foiLidoNoPlano(plano.id, dia.numero), isFalse);
      if (!contexto.mounted) fail('contexto desmontado');
      await marcarDiasDaBibliotecaConcluidos(
        contexto,
        estado,
        slug: dia.capitulosDaBiblioteca.last.slug,
        capitulo: dia.capitulosDaBiblioteca.last.capitulo - 1,
      );
      expect(estado.foiLidoNoPlano(plano.id, dia.numero), isTrue);
      await tester.pump(const Duration(seconds: 9));
    },
  );

  testWidgets('Biblioteca tem aba de planos e preserva a estante', (
    tester,
  ) async {
    final estado = await _estado();
    await tester.pumpWidget(
      _app(Brightness.light, estado, const TelaBiblioteca()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Livros'), findsOneWidget);
    expect(find.text('Meus planos'), findsOneWidget);
    expect(find.text('Um Catecismo Puritano'), findsWidgets);

    await tester.tap(find.text('Meus planos'));
    await tester.pumpAndSettle();
    expect(find.text('Criar plano'), findsOneWidget);
  });

  testWidgets('novo plano da Biblioteca mostra livros, dias e prévia', (
    tester,
  ) async {
    final estado = await _estado();
    final router = GoRouter(
      initialLocation: '/biblioteca/novo',
      routes: [
        GoRoute(
          path: '/biblioteca/novo',
          builder: (context, state) =>
              TelaNovoPlano(estado: estado, origem: OrigemDoPlano.biblioteca),
        ),
      ],
    );
    await tester.pumpWidget(
      EscopoDoEstado(
        estado: estado,
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Novo plano da Biblioteca'), findsOneWidget);
    expect(find.text('Nome do plano (opcional)'), findsOneWidget);
    expect(find.text('Quais livros?'), findsOneWidget);
    expect(find.text('Em quantos dias?'), findsOneWidget);
    expect(find.text('Incluir devocionais dos livros'), findsNothing);
  });

  testWidgets('botão de capítulo abre a rota da Biblioteca', (tester) async {
    final estado = await _estado();
    String? destino;
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => const Scaffold(
            body: TabernaculoBotaoDeCapituloDaBiblioteca(
              slug: 'somente_pela_graca',
              capitulo: 3,
            ),
          ),
        ),
        GoRoute(
          path: '/biblioteca/:slug/:capitulo',
          builder: (context, state) {
            destino = state.uri.path;
            return const Scaffold();
          },
        ),
      ],
    );
    await tester.pumpWidget(
      EscopoDoEstado(
        estado: estado,
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Somente pela Graça 3'));
    await tester.pumpAndSettle();
    expect(destino, '/biblioteca/somente_pela_graca/3');
  });


  testWidgets('plano da Bíblia nunca na Biblioteca e vice-versa', (
    tester,
  ) async {
    final estado = await _estado();
    await estado.criarPlano(
      titulo: 'Plano só da Bíblia',
      livros: const ['joao'],
      dias: 7,
    );
    await estado.criarPlano(
      titulo: 'Plano só da Biblioteca',
      livros: const ['somente_pela_graca'],
      dias: 4,
      origem: OrigemDoPlano.biblioteca,
    );

    await tester.pumpWidget(
      _app(
        Brightness.light,
        estado,
        const Scaffold(
          body: TabernaculoAbaDosMeusPlanos(
            origem: OrigemDoPlano.biblioteca,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Plano só da Biblioteca'), findsOneWidget);
    expect(find.text('Plano só da Bíblia'), findsNothing);

    await tester.pumpWidget(
      _app(
        Brightness.light,
        estado,
        const Scaffold(body: TabernaculoAbaDosMeusPlanos()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Plano só da Bíblia'), findsOneWidget);
    expect(find.text('Plano só da Biblioteca'), findsNothing);
  });

  for (final entrada in _temas.entries) {
    testWidgets('Biblioteca atende acessibilidade no tema ${entrada.key}', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(400, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final semantica = tester.ensureSemantics();
      final estado = await _estado();
      await tester.pumpWidget(
        _app(entrada.value, estado, const TelaBiblioteca()),
      );
      await tester.pumpAndSettle();

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      semantica.dispose();
    });

    testWidgets(
      'novo plano da Biblioteca atende acessibilidade no tema ${entrada.key}',
      (tester) async {
        tester.view.physicalSize = const Size(400, 1400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final semantica = tester.ensureSemantics();
        final estado = await _estado();
        await tester.pumpWidget(
          _app(
            entrada.value,
            estado,
            TelaNovoPlano(estado: estado, origem: OrigemDoPlano.biblioteca),
          ),
        );
        await tester.pumpAndSettle();

        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        semantica.dispose();
      },
    );
  }
}

Future<Estado> _estadoNoMesmoArmazenamento(Estado _) async {
  return Estado(await SharedPreferences.getInstance());
}
