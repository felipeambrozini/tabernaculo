import 'package:tabernaculo/dados/biblioteca.dart';
import 'package:tabernaculo/dados/estado.dart';
import 'package:tabernaculo/dados/modelos.dart';
import 'package:tabernaculo/dados/linha_do_tempo.dart';
import 'package:tabernaculo/estilo/tema.dart';
import 'package:tabernaculo/telas/biblioteca.dart';
import 'package:tabernaculo/telas/linha_do_tempo.dart';
import 'package:tabernaculo/widgets/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('cada data está no capítulo que o marco abre', () async {
    // O capítulo inteiro, não o índice: na obra dividida o índice traz
    // só o início de cada capítulo, e a data pode morar no meio dele.
    Future<String> texto(int n) async {
      final c = await Biblioteca.instancia.capitulo('autobiografia', n - 1);
      return '${c!.titulo}\n${c.paragrafos.join('\n')}'.toLowerCase();
    }

    // As que o texto dá de outro jeito, ou noutro capítulo.
    const provas = {
      'Nascimento em Kelvedon': (106, '19 de junho de 1834'),
      'Primeiro sermão, em Teversham': (18, 'cambridge, 1850-1851'),
      'O Orfanato de Stockwell': (71, 'em janeiro seguinte, comprou-se'),
    };
    for (final marco in linhaDoTempo) {
      if (marco.quando == 'Infância') continue;
      final (n, prova) =
          provas[marco.titulo] ?? (marco.capitulo, marco.quando.toLowerCase());
      expect(await texto(n), contains(prova), reason: marco.titulo);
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
            GoRoute(
              path: ':slug',
              builder: (_, state) {
                final slug = state.pathParameters['slug']!;
                final obra = obrasDaBiblioteca.firstWhere(
                  (o) => o.slug == slug,
                );
                return Scaffold(
                  body: TabernaculoSumarioDoLivro(
                    obra: obra,
                    capitulos: const [
                      CapituloDoLivro(titulo: 'Capítulo', paragrafos: ['x']),
                    ],
                  ),
                );
              },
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

  testWidgets('a estante não tem mais a linha do tempo', (tester) async {
    await montar(tester, inicio: '/biblioteca');
    expect(find.byType(TabernaculoCartaoDaLinhaDoTempo), findsNothing);
    expect(find.text('Linha do tempo'), findsNothing);
  });

  testWidgets('só a Autobiografia leva à linha do tempo', (tester) async {
    await montar(tester, inicio: '/biblioteca/autobiografia');
    expect(find.byType(TabernaculoCartaoDaLinhaDoTempo), findsOneWidget);
    await tester.tap(find.text('Linha do tempo'));
    await tester.pumpAndSettle();
    expect(find.byType(TelaLinhaDoTempo), findsOneWidget);
  });

  testWidgets('outro livro não tem a linha do tempo', (tester) async {
    await montar(tester, inicio: '/biblioteca/tesouro_de_davi');
    expect(find.byType(TabernaculoCartaoDaLinhaDoTempo), findsNothing);
  });

  for (final brilho in Brightness.values) {
    for (final tela in [
      '/biblioteca/autobiografia',
      '/biblioteca/linha-do-tempo',
    ]) {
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
