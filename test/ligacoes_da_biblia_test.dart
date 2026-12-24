import 'package:devocional/dados/biblioteca.dart';
import 'package:devocional/dados/canon.dart';
import 'package:devocional/dados/estado.dart';
import 'package:devocional/dados/ligacoes_da_biblia.dart';
import 'package:devocional/dados/modelos.dart';
import 'package:devocional/dados/recursos.dart';
import 'package:devocional/estilo/tema.dart';
import 'package:devocional/telas/leitor_de_livro.dart';
import 'package:devocional/widgets/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Do capítulo da Bíblia para a Biblioteca: o índice gerado, a seção no fim do
/// capítulo e o capítulo do livro aberto num parágrafo.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));
  tearDown(() => Recursos.bibliotecaForcado = null);

  group('o índice', () {
    test('cada destino existe na Biblioteca, com o mesmo título', () async {
      for (final MapEntry(key: chave, value: textos)
          in ligacoesDaBiblia.entries) {
        final [slug, numero] = chave.split('.');
        final livro = livroPorSlug(slug);
        expect(livro, isNotNull, reason: chave);
        expect(int.parse(numero), inInclusiveRange(1, livro!.capitulos));
        for (final texto in textos) {
          final capitulos = await Biblioteca.instancia.capitulos(texto.slug);
          expect(
            capitulos![texto.capitulo - 1].titulo,
            texto.titulo,
            reason:
                '$chave: rode tools/biblioteca/ligacoes_da_biblia.py de novo',
          );
        }
      }
    });

    test('todo salmo e todo capítulo de Mateus têm texto', () {
      for (var n = 1; n <= 150; n++) {
        expect(ligacoesDaBiblia['salmos.$n'], isNotNull, reason: 'Salmo $n');
      }
      for (var n = 1; n <= 28; n++) {
        expect(ligacoesDaBiblia['mateus.$n'], isNotNull, reason: 'Mateus $n');
      }
      expect(
        ligacoesDaBiblia['salmos.119']!.where(
          (t) => t.slug == 'alfabeto_de_ouro',
        ),
        hasLength(22),
      );
    });
  });

  Capitulo capitulo(String livro, int numero) => Capitulo(
    livro: livro,
    numero: numero,
    titulo: '',
    versiculos: const [(1, 'Texto do versículo.')],
  );

  Future<void> montar(
    WidgetTester tester,
    Capitulo capitulo, {
    Brightness brilho = Brightness.light,
    List<String>? abertos,
  }) async {
    tester.view.physicalSize = const Size(400, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final roteador = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => Scaffold(
            body: SingleChildScrollView(
              child: TabernaculoTextosDaBiblioteca(capitulo: capitulo),
            ),
          ),
        ),
        GoRoute(
          path: '/consultar/:slug/:n',
          builder: (_, state) {
            abertos?.add(state.uri.toString());
            return const Scaffold();
          },
        ),
      ],
    );
    addTearDown(roteador.dispose);
    await tester.pumpWidget(
      MaterialApp.router(
        theme: construirTema(brilho: brilho),
        routerConfig: roteador,
      ),
    );
    await tester.pumpAndSettle();
  }

  group('a seção no fim do capítulo', () {
    testWidgets('o toque abre o capítulo do livro como consulta', (
      tester,
    ) async {
      final abertos = <String>[];
      // O Tesouro de Davi não tem o 119: do 120 em diante o número do
      // capítulo fica um atrás do número do salmo.
      await montar(tester, capitulo('salmos', 120), abertos: abertos);
      expect(find.text('Spurgeon sobre Salmo 120'), findsOneWidget);
      await tester.tap(find.text('Tesouro de Davi'));
      await tester.pumpAndSettle();
      expect(abertos, ['/consultar/tesouro_de_davi/119']);
    });

    testWidgets('a lista longa nasce recolhida', (tester) async {
      await montar(tester, capitulo('salmos', 119));
      expect(find.byType(ListTile).hitTestable(), findsOneWidget);
      await tester.tap(find.text('Spurgeon sobre Salmo 119'));
      await tester.pumpAndSettle();
      expect(find.text('Álefe (versículos 1 a 8)'), findsOneWidget);
    });

    testWidgets('capítulo sem texto não mostra nada', (tester) async {
      await montar(tester, capitulo('genesis', 5));
      expect(find.textContaining('Spurgeon sobre'), findsNothing);
    });

    testWidgets('some com a Biblioteca desligada', (tester) async {
      Recursos.bibliotecaForcado = false;
      await montar(tester, capitulo('salmos', 23));
      expect(find.textContaining('Spurgeon sobre'), findsNothing);
    });

    for (final brilho in Brightness.values) {
      testWidgets('atende às diretrizes de acessibilidade ($brilho)', (
        tester,
      ) async {
        final semantica = tester.ensureSemantics();
        await montar(tester, capitulo('salmos', 40), brilho: brilho);
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        semantica.dispose();
      });
    }
  });

  group('o capítulo aberto num parágrafo', () {
    Future<void> abrir(WidgetTester tester, int? paragrafo) async {
      await tester.runAsync(
        () => Biblioteca.instancia.capitulos('somente_pela_graca'),
      );
      final estado = Estado(await SharedPreferences.getInstance());
      await tester.pumpWidget(
        EscopoDoEstado(
          estado: estado,
          child: MaterialApp(
            theme: construirTema(brilho: Brightness.light),
            home: TelaLeitorDeLivro(
              slug: 'somente_pela_graca',
              capitulo: 3,
              consulta: true,
              paragrafo: paragrafo,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('o parágrafo pedido fica no alto da tela', (tester) async {
      await abrir(tester, 6);
      final paragrafo = find.byType(TabernaculoParagrafoDeLivro).at(5);
      final topo = tester.getTopLeft(paragrafo).dy;
      expect(topo, inInclusiveRange(0, 150));
      expect(
        tester.widget<TabernaculoParagrafoDeLivro>(paragrafo).foco!.hasFocus,
        isTrue,
      );
    });

    testWidgets('um número fora do capítulo abre no começo', (tester) async {
      await abrir(tester, 9999);
      expect(tester.takeException(), isNull);
      final rolagem = tester.state<ScrollableState>(
        find.byType(Scrollable).first,
      );
      expect(rolagem.position.pixels, 0);
    });
  });
}
