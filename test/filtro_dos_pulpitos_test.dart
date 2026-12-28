import 'package:tabernaculo/dados/biblioteca.dart';
import 'package:tabernaculo/dados/estado.dart';
import 'package:tabernaculo/dados/modelos.dart';
import 'package:tabernaculo/dados/sermoes.dart';
import 'package:tabernaculo/estilo/tema.dart';
import 'package:tabernaculo/widgets/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A busca por nome e número e os filtros por tema, livro da Bíblia e ano
/// do sumário dos púlpitos, prontos para quando os textos entrarem. Os
/// capítulos aqui são de exemplo, só em memória.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  const capitulos = [
    CapituloDoLivro(
      titulo: 'A oração de Abraão',
      paragrafos: ['Gênesis 18:23: "Destruirás também o justo?"'],
      numero: 35,
      ano: 1855,
      tema: 'Oração',
    ),
    CapituloDoLivro(
      titulo: 'A fé que vence',
      paragrafos: ['"A fé é o firme fundamento." (Hebreus 11:1)'],
      numero: 350,
      ano: 1856,
      tema: 'Fé',
    ),
    CapituloDoLivro(
      titulo: 'Oração e fé',
      paragrafos: ['Mateus 6:6: "Entra no teu aposento."'],
      numero: 351,
      ano: 1856,
      tema: 'Oração',
    ),
    CapituloDoLivro(
      titulo: 'O sangue do cordeiro',
      paragrafos: ['Êxodo 12:13: "Quando eu vir o sangue."'],
      numero: 2,
      ano: 1855,
      tema: 'Fé',
    ),
  ];

  group('os metadados e a lógica do filtro', () {
    test('o capítulo lê número, ano e tema do JSON', () {
      final com = CapituloDoLivro.doJson({
        'titulo': 'A oração de Abraão',
        'numero': 35,
        'ano': 1855,
        'tema': 'Oração',
        'paragrafos': ['Texto.'],
      });
      expect(com.numero, 35);
      expect(com.ano, 1855);
      expect(com.tema, 'Oração');

      final sem = CapituloDoLivro.doJson({
        'titulo': 'Capítulo comum',
        'paragrafos': ['Texto.'],
      });
      expect(sem.numero, isNull);
      expect(temMetadadosDeSermoes([sem]), isFalse);
      expect(temMetadadosDeSermoes(capitulos), isTrue);
    });

    test('busca por nome sem acento e por número', () {
      bool passa(CapituloDoLivro c, String busca) =>
          sermaoPassa(c, busca: busca);

      expect(capitulos.where((c) => passa(c, 'oracao')), hasLength(2));
      // "35" acha o sermão 35 e, enquanto digita, os 350 e 351.
      expect(capitulos.where((c) => passa(c, '35')).map((c) => c.numero), [
        35,
        350,
        351,
      ]);
      expect(capitulos.where((c) => passa(c, '350')).map((c) => c.numero), [
        350,
      ]);
    });

    test('tema, ano e livro da Bíblia combinam com a busca', () {
      expect(
        capitulos.where((c) => sermaoPassa(c, tema: 'Oração', ano: 1856)),
        hasLength(1),
      );
      expect(
        capitulos.where((c) => sermaoPassa(c, livroDaBiblia: 'genesis')),
        hasLength(1),
      );
      expect(
        capitulos.where(
          (c) => sermaoPassa(
            c,
            busca: 'oracao',
            tema: 'Oração',
            ano: 1855,
            livroDaBiblia: 'genesis',
          ),
        ),
        hasLength(1),
      );
      expect(
        capitulos.where(
          (c) => sermaoPassa(c, tema: 'Oração', livroDaBiblia: 'exodo'),
        ),
        isEmpty,
      );
    });

    test('as contagens já vêm dentro dos outros filtros', () {
      expect(contagemDeSermoesPorTema(capitulos), {'Oração': 2, 'Fé': 2});
      expect(contagemDeSermoesPorTema(capitulos, ano: 1855), {
        'Oração': 1,
        'Fé': 1,
      });
      expect(contagemDeSermoesPorAno(capitulos, tema: 'Oração'), {
        1855: 1,
        1856: 1,
      });
      expect(contagemDeSermoesPorLivroDaBiblia(capitulos, tema: 'Fé'), {
        'hebreus': 1,
        'exodo': 1,
      });
      expect(temasDosSermoes(capitulos), ['Fé', 'Oração']);
      expect(anosDosSermoes(capitulos), [1855, 1856]);
    });

    test('os púlpitos ocupam Sermões sem vazar na estante', () {
      expect(obrasDosPulpitos, hasLength(2));
      for (final pulpito in obrasDosPulpitos) {
        expect(pulpito.secaoEfetiva, SecaoDaBiblioteca.sermoes);
        expect(pulpito.deSermoes, isTrue);
        expect(pulpito.totalDeCapitulos, greaterThan(0));
        expect(pulpito.textoEmIngles, isTrue);
        expect(
          obrasDaBiblioteca.map((o) => o.slug),
          isNot(contains(pulpito.slug)),
        );
      }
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
                obra: obrasDosPulpitos.first,
                capitulos: textos,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('busca por número e por nome, e limpar volta', (tester) async {
      await montar(tester, textos: capitulos);
      expect(find.text('Sermão 35 · 1855 · Oração'), findsOneWidget);

      await tester.enterText(find.byType(TextField), '350');
      await tester.pumpAndSettle();
      expect(find.text('A fé que vence'), findsOneWidget);
      expect(find.text('A oração de Abraão'), findsNothing);

      await tester.tap(find.text('Ver todos'));
      await tester.pumpAndSettle();
      expect(find.text('A oração de Abraão'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'oracao');
      await tester.pumpAndSettle();
      expect(find.text('A oração de Abraão'), findsOneWidget);
      expect(find.text('A fé que vence'), findsNothing);
    });

    testWidgets('tema, ano e livro da Bíblia combinam, e limpar volta', (
      tester,
    ) async {
      await montar(tester, textos: capitulos);

      await tester.tap(find.text('Filtrar por tema'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Oração · 2'));
      await tester.pumpAndSettle();
      expect(find.text('A fé que vence'), findsNothing);

      await tester.tap(find.text('Filtrar por ano'));
      await tester.pumpAndSettle();
      // A contagem do ano já está dentro do tema.
      expect(find.text('1855 · 1'), findsOneWidget);
      await tester.tap(find.text('1855 · 1'));
      await tester.pumpAndSettle();
      expect(find.text('A oração de Abraão'), findsOneWidget);
      expect(find.text('Oração e fé'), findsNothing);

      await tester.tap(find.text('Filtrar por livro da Bíblia'));
      await tester.pumpAndSettle();
      expect(find.text('Gênesis · 1'), findsOneWidget);
      await tester.tap(find.text('Gênesis · 1'));
      await tester.pumpAndSettle();
      expect(find.text('Texto-base em Gênesis'), findsOneWidget);
      expect(find.text('A oração de Abraão'), findsOneWidget);

      await tester.tap(find.text('Ver todos'));
      await tester.pumpAndSettle();
      expect(find.text('O sangue do cordeiro'), findsOneWidget);
      expect(find.text('Filtrar por tema'), findsOneWidget);
      expect(find.text('Filtrar por ano'), findsOneWidget);
      expect(find.text('Filtrar por livro da Bíblia'), findsOneWidget);
    });

    testWidgets('sem metadados, fica só o filtro pelos 66 livros', (
      tester,
    ) async {
      await montar(
        tester,
        textos: const [
          CapituloDoLivro(
            titulo: 'Sermão sem metadados',
            paragrafos: ['Gênesis 1:1: "No princípio."'],
          ),
        ],
      );
      expect(find.text('Filtrar por livro da Bíblia'), findsOneWidget);
      expect(find.text('Filtrar por tema'), findsNothing);
      expect(find.text('Filtrar por ano'), findsNothing);
      expect(find.byType(TextField), findsNothing);
    });

    testWidgets('sumário enorme monta só as linhas à vista', (tester) async {
      // O Metropolitano tem 3.225 sermões: montar todos de uma vez numa
      // Column travava a rolagem no PWA. A lista é virtualizada.
      await montar(
        tester,
        textos: [
          for (var i = 1; i <= 3225; i++)
            CapituloDoLivro(
              titulo: 'Sermão de exemplo $i',
              paragrafos: const ['Gênesis 1:1: "No princípio."'],
              numero: i,
              ano: 1855,
            ),
        ],
      );
      expect(find.text('Sermão de exemplo 1'), findsOneWidget);
      expect(find.text('Sermão de exemplo 3225'), findsNothing);
      expect(
        find.byType(TabernaculoLinhaDoCapitulo).evaluate().length,
        lessThan(100),
      );
    });

    testWidgets('sem textos, mostra em preparação e nenhum filtro', (
      tester,
    ) async {
      await montar(tester, textos: const []);
      expect(find.text('Em preparação'), findsOneWidget);
      expect(find.text('Filtrar por tema'), findsNothing);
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
