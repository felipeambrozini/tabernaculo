import 'package:devocional/dados/biblioteca.dart';
import 'package:devocional/dados/estado.dart';
import 'package:devocional/dados/linha_do_tempo.dart';
import 'package:devocional/estilo/tema.dart';
import 'package:devocional/telas/biblioteca.dart';
import 'package:devocional/telas/linha_do_tempo.dart';
import 'package:devocional/widgets/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('cada data está no capítulo que o marco abre', () async {
    final capitulos = await Biblioteca.instancia.capitulos('autobiografia');
    String texto(int n) {
      final c = capitulos![n - 1];
      return '${c.titulo}\n${c.paragrafos.join('\n')}'.toLowerCase();
    }

    // As que o texto dá de outro jeito, ou noutro capítulo.
    const provas = {
      'Nascimento em Kelvedon': (106, 'nascido em kelvedon, 19 de junho'),
      'Primeiro sermão, em Teversham': (18, 'cambridge, 1850-1851'),
      'O Orfanato de Stockwell': (71, 'em janeiro seguinte, comprou-se'),
    };
    for (final marco in linhaDoTempo) {
      if (marco.quando == 'Infância') continue;
      final (n, prova) =
          provas[marco.titulo] ?? (marco.capitulo, marco.quando.toLowerCase());
      expect(texto(n), contains(prova), reason: marco.titulo);
    }
  });

  Future<List<String>> montar(
    WidgetTester tester, {
    String inicio = '/biblioteca/linha-do-tempo',
    Brightness brilho = Brightness.light,
  }) async {
    tester.view.physicalSize = const Size(400, 4600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final abertos = <String>[];
    final roteador = GoRouter(
      initialLocation: inicio,
      routes: [
        GoRoute(
          path: '/biblioteca',
          builder: (_, _) => const TelaBiblioteca(),
          routes: [
            GoRoute(
              path: 'linha-do-tempo',
              builder: (_, _) => const TelaLinhaDoTempo(),
            ),
          ],
        ),
        GoRoute(
          path: '/consultar/:slug/:n',
          builder: (_, state) {
            abertos.add(state.uri.toString());
            return const Scaffold();
          },
        ),
      ],
    );
    addTearDown(roteador.dispose);
    await tester.pumpWidget(
      EscopoDoEstado(
        estado: Estado(await SharedPreferences.getInstance()),
        child: MaterialApp.router(
          theme: construirTema(brilho: brilho),
          routerConfig: roteador,
        ),
      ),
    );
    await tester.pumpAndSettle();
    return abertos;
  }

  testWidgets('o marco abre o capítulo da Autobiografia', (tester) async {
    final abertos = await montar(tester);
    expect(
      find.byType(TabernaculoMarcoDaLinhaDoTempo),
      findsNWidgets(linhaDoTempo.length),
    );
    await tester.tap(find.text('Conversão em Colchester'));
    await tester.pumpAndSettle();
    expect(abertos, ['/consultar/autobiografia/11']);
  });

  testWidgets('a estante leva à linha do tempo, que some com a busca', (
    tester,
  ) async {
    await montar(tester, inicio: '/biblioteca');
    await tester.enterText(find.byType(TextField), 'tesouro');
    await tester.pumpAndSettle();
    expect(find.text('Linha do tempo'), findsNothing);
    await tester.enterText(find.byType(TextField), '');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Linha do tempo'));
    await tester.pumpAndSettle();
    expect(find.byType(TelaLinhaDoTempo), findsOneWidget);
  });

  for (final brilho in Brightness.values) {
    for (final tela in ['/biblioteca', '/biblioteca/linha-do-tempo']) {
      testWidgets('$tela atende às diretrizes ($brilho)', (tester) async {
        final semantica = tester.ensureSemantics();
        await montar(tester, inicio: tela, brilho: brilho);
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        semantica.dispose();
      });
    }
  }
}
