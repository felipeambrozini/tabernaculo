import 'package:tabernaculo/dados/biblioteca.dart';
import 'package:tabernaculo/dados/estado.dart';
import 'package:tabernaculo/dados/modelos.dart';
import 'package:tabernaculo/dados/revista.dart';
import 'package:tabernaculo/estilo/tema.dart';
import 'package:tabernaculo/widgets/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A busca e os filtros por tema e por ano do sumário da revista
/// *A Espada e a Colher de Pedreiro*, prontos para quando os textos
/// entrarem. Os capítulos aqui são de exemplo, só em memória.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  const capitulos = [
    CapituloDoLivro(
      titulo: 'A oração em família',
      paragrafos: ['Texto.'],
      ano: 1865,
      tema: 'Oração',
    ),
    CapituloDoLivro(
      titulo: 'Oração e trabalho',
      paragrafos: ['Texto.'],
      ano: 1866,
      tema: 'Oração',
    ),
    CapituloDoLivro(
      titulo: 'A espada do Espírito',
      paragrafos: ['Texto.'],
      ano: 1865,
      tema: 'Batalha espiritual',
    ),
    CapituloDoLivro(
      titulo: 'O descanso do povo de Deus',
      paragrafos: ['Texto.'],
      ano: 1892,
      tema: 'Descanso',
    ),
  ];

  group('os metadados e a lógica do filtro', () {
    test('o capítulo lê ano e tema do JSON, e sem eles fica nulo', () {
      final com = CapituloDoLivro.doJson({
        'titulo': 'A oração em família',
        'ano': 1865,
        'tema': 'Oração',
        'paragrafos': ['Texto.'],
      });
      expect(com.ano, 1865);
      expect(com.tema, 'Oração');

      final sem = CapituloDoLivro.doJson({
        'titulo': 'Capítulo comum',
        'paragrafos': ['Texto.'],
      });
      expect(sem.ano, isNull);
      expect(sem.tema, isNull);
    });

    test('tema e ano combinam, e a busca entra na interseção', () {
      bool passa(
        CapituloDoLivro c, {
        String busca = '',
        String? tema,
        int? ano,
      }) => textoDaRevistaPassa(c, busca: busca, tema: tema, ano: ano);

      expect(capitulos.where((c) => passa(c, tema: 'Oração')), hasLength(2));
      expect(capitulos.where((c) => passa(c, ano: 1865)), hasLength(2));
      expect(
        capitulos.where((c) => passa(c, tema: 'Oração', ano: 1865)),
        hasLength(1),
      );
      // Busca sem acento nem caixa, como nas outras buscas do app.
      expect(capitulos.where((c) => passa(c, busca: 'oracao')), hasLength(2));
      expect(
        capitulos.where((c) => passa(c, busca: 'espada', ano: 1866)),
        isEmpty,
      );
    });

    test('as contagens já vêm dentro do outro filtro', () {
      expect(contagemDaRevistaPorAno(capitulos), {1865: 2, 1866: 1, 1892: 1});
      expect(contagemDaRevistaPorAno(capitulos, tema: 'Oração'), {
        1865: 1,
        1866: 1,
      });
      expect(contagemDaRevistaPorTema(capitulos, ano: 1865), {
        'Oração': 1,
        'Batalha espiritual': 1,
      });
      expect(temasDaRevista(capitulos), [
        'Batalha espiritual',
        'Descanso',
        'Oração',
      ]);
      expect(anosDaRevista.first, 1865);
      expect(anosDaRevista.last, 1892);
    });
  });

  group('o filtro no sumário', () {
    Future<void> montar(
      WidgetTester tester, {
      required List<CapituloDoLivro> textos,
      Brightness brilho = Brightness.light,
    }) async {
      tester.view.physicalSize = const Size(400, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final estado = Estado(await SharedPreferences.getInstance());
      await tester.pumpWidget(
        EscopoDoEstado(
          estado: estado,
          child: MaterialApp(
            theme: construirTema(brilho: brilho),
            home: Scaffold(
              body: TabernaculoSumarioDoLivro(
                obra: obraDaRevista,
                capitulos: textos,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('filtra por tema e por ano, combinados, e limpar volta', (
      tester,
    ) async {
      await montar(tester, textos: capitulos);
      expect(find.text('A oração em família'), findsOneWidget);
      expect(find.text('1865 · Oração'), findsOneWidget);
      expect(find.text('O descanso do povo de Deus'), findsOneWidget);

      await tester.tap(find.text('Filtrar por tema'));
      await tester.pumpAndSettle();
      expect(find.text('Oração · 2'), findsOneWidget);
      expect(find.text('Descanso · 1'), findsOneWidget);

      await tester.tap(find.text('Oração · 2'));
      await tester.pumpAndSettle();
      expect(find.text('Tema: Oração'), findsOneWidget);
      expect(find.text('A espada do Espírito'), findsNothing);
      expect(find.text('Oração e trabalho'), findsOneWidget);

      await tester.tap(find.text('Filtrar por ano'));
      await tester.pumpAndSettle();
      // A contagem do ano já está dentro do tema: 1892 não tem Oração.
      expect(find.text('1865 · 1'), findsOneWidget);
      expect(find.text('1892'), findsOneWidget);

      await tester.tap(find.text('1865 · 1'));
      await tester.pumpAndSettle();
      expect(find.text('Ano: 1865'), findsOneWidget);
      expect(find.text('A oração em família'), findsOneWidget);
      expect(find.text('Oração e trabalho'), findsNothing);

      await tester.tap(find.text('Ver todos'));
      await tester.pumpAndSettle();
      expect(find.text('O descanso do povo de Deus'), findsOneWidget);
      expect(find.text('Filtrar por tema'), findsOneWidget);
      expect(find.text('Filtrar por ano'), findsOneWidget);
    });

    testWidgets('a busca pelo título combina com os filtros', (tester) async {
      await montar(tester, textos: capitulos);
      await tester.enterText(find.byType(TextField), 'oracao');
      await tester.pumpAndSettle();
      expect(find.text('A oração em família'), findsOneWidget);
      expect(find.text('A espada do Espírito'), findsNothing);
    });

    testWidgets('sem textos, mostra em preparação e nenhum filtro', (
      tester,
    ) async {
      await montar(tester, textos: const []);
      expect(find.text('Em preparação'), findsOneWidget);
      expect(find.text('Filtrar por tema'), findsNothing);
      expect(find.text('Filtrar por ano'), findsNothing);
      expect(find.byType(TextField), findsNothing);
    });

    for (final brilho in Brightness.values) {
      testWidgets('atende às diretrizes de acessibilidade ($brilho)', (
        tester,
      ) async {
        final semantica = tester.ensureSemantics();
        await montar(tester, textos: capitulos, brilho: brilho);
        await tester.tap(find.text('Filtrar por ano'));
        await tester.pumpAndSettle();
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        semantica.dispose();
      });
    }
  });
}
