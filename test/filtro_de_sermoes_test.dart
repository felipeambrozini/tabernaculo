import 'package:tabernaculo/dados/biblioteca.dart';
import 'package:tabernaculo/dados/estado.dart';
import 'package:tabernaculo/dados/modelos.dart';
import 'package:tabernaculo/dados/texto_base.dart';
import 'package:tabernaculo/estilo/tema.dart';
import 'package:tabernaculo/telas/leitor_de_livro.dart';
import 'package:tabernaculo/widgets/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// O filtro do sumário dos livros de sermões pelos 66 livros da Bíblia, no
/// lugar da antiga seção "Spurgeon sobre" no fim do capítulo da Bíblia.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('o texto-base', () {
    CapituloDoLivro capitulo(List<String> paragrafos) =>
        CapituloDoLivro(titulo: 'Sermão', paragrafos: paragrafos);

    test('abrindo o parágrafo, como nos Esboços de Sermões', () {
      expect(
        livroDoTextoBase(
          capitulo(['Gênesis 19:15: "E ao raiar da manhã, os anjos..."']),
        )?.slug,
        'genesis',
      );
    });

    test('fechando a citação, como nos sermões pregados', () {
      expect(
        livroDoTextoBase(
          capitulo([
            'Pregado na manhã do dia do Senhor, por C. H. Spurgeon.',
            '"Uma Estrela procederá de Jacó." (Números 24:17)',
          ]),
        )?.slug,
        'numeros',
      );
      expect(
        livroDoTextoBase(
          capitulo([
            '"Mas é bom para mim aproximar-me de Deus." (Salmo 73:28)',
          ]),
        )?.slug,
        'salmos',
      );
    });

    test('livro de capítulo único, citado só pelo versículo', () {
      expect(
        livroDoTextoBase(capitulo(['3 João 2: "Amado, desejo..."']))?.slug,
        '3joao',
      );
      expect(
        livroDoTextoBase(capitulo(['Judas 24, 25: "Ora, àquele..."']))?.slug,
        'judas',
      );
    });

    test('sem texto-base, como prefácio, não identifica livro', () {
      expect(
        livroDoTextoBase(capitulo(['Quando foi publicado este volume...'])),
        isNull,
      );
    });

    test('todo capítulo de Esboços de Sermões tem livro', () async {
      final capitulos = await Biblioteca.instancia.capitulos(
        'esbocos_de_sermoes',
      );
      final contagem = contagemPorLivroDaBiblia(capitulos!);
      expect(
        contagem.values.fold(0, (a, b) => a + b),
        capitulos.length,
        reason: 'esboço sem livro some do filtro',
      );
      expect(contagem['genesis'], greaterThan(0));
    });

    test(
      'livro de sermões declarado tem texto-base em quase todo capítulo',
      () async {
        for (final obra in obrasDaBiblioteca.where((o) => o.deSermoes)) {
          final capitulos = await Biblioteca.instancia.capitulos(obra.slug);
          final comLivro = capitulos!
              .where((c) => livroDoTextoBase(c) != null)
              .length;
          // Prefácio e nota dos editores ficam de fora; o resto é sermão.
          expect(
            comLivro,
            greaterThanOrEqualTo(capitulos.length - 2),
            reason: obra.slug,
          );
        }
      },
    );
  });

  group('o filtro no sumário', () {
    final capitulos = [
      const CapituloDoLivro(
        titulo: 'Apressem Ló',
        paragrafos: ['Gênesis 19:15: "E ao raiar da manhã..."'],
      ),
      const CapituloDoLivro(
        titulo: 'Poder com Deus',
        paragrafos: ['Gênesis 32:28: "E disse: Não se chamará..."'],
      ),
      const CapituloDoLivro(
        titulo: 'O muro largo',
        paragrafos: ['"O muro largo." (Neemias 3:8)'],
      ),
    ];

    Future<void> montar(
      WidgetTester tester, {
      required bool deSermoes,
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
                obra: ObraDaBiblioteca(
                  slug: 'esbocos_de_sermoes',
                  titulo: 'Esboços de Sermões',
                  subtitulo: '264 esboços sobre textos bíblicos',
                  capa: 'assets/imagens/capa_esbocos_de_sermoes.webp',
                  totalDeCapitulos: capitulos.length,
                  deSermoes: deSermoes,
                ),
                capitulos: capitulos,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('filtra pelos 66 e limpar volta todos', (tester) async {
      await montar(tester, deSermoes: true);
      expect(find.text('Apressem Ló'), findsOneWidget);
      expect(find.text('O muro largo'), findsOneWidget);

      await tester.tap(find.text('Filtrar por livro da Bíblia'));
      await tester.pumpAndSettle();
      // Os 66 estão na folha, com a contagem de quem tem sermão.
      expect(find.text('Gênesis · 2'), findsOneWidget);
      expect(find.text('Neemias · 1'), findsOneWidget);
      expect(find.text('Apocalipse'), findsOneWidget);

      await tester.tap(find.text('Gênesis · 2'));
      await tester.pumpAndSettle();
      expect(find.text('Texto-base em Gênesis'), findsOneWidget);
      expect(find.text('Apressem Ló'), findsOneWidget);
      expect(find.text('Poder com Deus'), findsOneWidget);
      expect(find.text('O muro largo'), findsNothing);

      await tester.tap(find.text('Ver todos'));
      await tester.pumpAndSettle();
      expect(find.text('O muro largo'), findsOneWidget);
      expect(find.text('Filtrar por livro da Bíblia'), findsOneWidget);
    });

    testWidgets('livro sem filtro não mostra o botão', (tester) async {
      await montar(tester, deSermoes: false);
      expect(find.text('Filtrar por livro da Bíblia'), findsNothing);
      expect(find.text('Apressem Ló'), findsOneWidget);
    });

    for (final brilho in Brightness.values) {
      testWidgets('atende às diretrizes de acessibilidade ($brilho)', (
        tester,
      ) async {
        final semantica = tester.ensureSemantics();
        await montar(tester, deSermoes: true, brilho: brilho);
        await tester.tap(find.text('Filtrar por livro da Bíblia'));
        await tester.pumpAndSettle();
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
