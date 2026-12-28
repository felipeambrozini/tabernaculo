import 'package:tabernaculo/dados/conteudo.dart';
import 'package:tabernaculo/dados/estado.dart';
import 'package:tabernaculo/dados/recursos.dart';
import 'package:tabernaculo/estilo/tema.dart';
import 'package:tabernaculo/widgets/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// O cartão da frase no fim da introdução de um livro: com `quoteWork` e
/// `quoteChapter` válidos ele é um link para o capítulo da obra, em modo
/// consulta; com `quoteReading` e `quoteDay`, para a leitura do devocional
/// naquele dia; sem nenhum dos dois, é só texto.

const _temas = {'claro': Brightness.light, 'escuro': Brightness.dark};

final _diretrizes = <String, AccessibilityGuideline>{
  'o alvo de toque de 48 dp': androidTapTargetGuideline,
  'o rótulo em todo alvo de toque': labeledTapTargetGuideline,
  'o contraste de texto': textContrastGuideline,
};

void _telaDeCelular(WidgetTester tester) {
  tester.view.physicalSize = const Size(400, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

/// Monta a abertura do livro dentro de um roteador com a rota de consulta, e
/// guarda por onde o toque navegou.
Future<List<String>> _montar(
  WidgetTester tester,
  String slug,
  Brightness brilho,
) async {
  _telaDeCelular(tester);
  final estado = Estado(await SharedPreferences.getInstance());
  await tester.runAsync(() => Conteudo.instancia.introducao(slug));
  final abertos = <String>[];
  final roteador = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => Scaffold(
          body: SingleChildScrollView(
            child: TabernaculoAberturaDeLivro(slug: slug),
          ),
        ),
      ),
      GoRoute(
        path: '/consultar/:slug/:capitulo',
        builder: (_, state) {
          abertos.add(state.uri.toString());
          return const Scaffold(body: Text('capítulo aberto'));
        },
      ),
      GoRoute(
        path: '/devocional/:leitura',
        builder: (_, state) {
          abertos.add(state.uri.toString());
          return const Scaffold(body: Text('capítulo aberto'));
        },
      ),
    ],
  );
  addTearDown(roteador.dispose);
  await tester.pumpWidget(
    EscopoDoEstado(
      estado: estado,
      child: MaterialApp.router(
        theme: construirTema(brilho: brilho),
        routerConfig: roteador,
      ),
    ),
  );
  await tester.pumpAndSettle();
  // A introdução vem recolhida: abre pelo cabeçalho do cartão.
  await tester.tap(find.text('Bíblia de Estudo Charles Haddon Spurgeon'));
  await tester.pumpAndSettle();
  // A introdução é longa e o cartão fica no fim: rola até ele, que é onde o
  // toque e as diretrizes precisam enxergá-lo.
  await tester.ensureVisible(find.byType(TabernaculoCaixaDeCitacao));
  await tester.pumpAndSettle();
  return abertos;
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('com obra na estante, o toque no cartão abre o capítulo', (
    tester,
  ) async {
    final abertos = await _montar(tester, 'salmos', Brightness.light);
    expect(find.text('Abrir na Biblioteca'), findsOneWidget);

    await tester.tap(find.textContaining('Como se fosse dois homens'));
    await tester.pumpAndSettle();

    expect(abertos, ['/consultar/tesouro_de_davi/42']);
    expect(find.text('capítulo aberto'), findsOneWidget);
  });

  testWidgets('o cartão anuncia para onde leva', (tester) async {
    final semantica = tester.ensureSemantics();
    await _montar(tester, 'salmos', Brightness.light);
    expect(
      tester.getSemantics(find.text('Abrir na Biblioteca')).hint,
      'Abre Tesouro de Davi, capítulo 42, na Biblioteca',
    );
    semantica.dispose();
  });

  testWidgets('o cartão do devocional anuncia a leitura e o dia', (
    tester,
  ) async {
    final semantica = tester.ensureSemantics();
    await _montar(tester, 'eclesiastes', Brightness.light);
    expect(
      tester.getSemantics(find.text('Abrir no Devocional')).hint,
      'Abre a leitura de 2 de dezembro (Noite), no Devocional',
    );
    semantica.dispose();
  });

  testWidgets('com fonte do sistema bem grande, a linha do link não estoura', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _montar(tester, 'salmos', Brightness.light);
    expect(tester.takeException(), isNull);
  });

  testWidgets('o leitor de tela abre o capítulo pela ação de toque', (
    tester,
  ) async {
    final semantica = tester.ensureSemantics();
    final abertos = await _montar(tester, 'salmos', Brightness.light);
    tester.semantics.tap(find.semantics.byLabel(RegExp('Abrir na Biblioteca')));
    await tester.pumpAndSettle();
    expect(abertos, ['/consultar/tesouro_de_davi/42']);
    semantica.dispose();
  });

  testWidgets('frase de púlpito em inglês só vira link na dividida', (
    tester,
  ) async {
    // A frase de Rute mora no sermão 2680, ainda em inglês atrás da
    // Biblioteca dividida: sem ela o cartão é só texto, com ela abre o
    // capítulo do púlpito.
    Recursos.bibliotecaDivididaForcado = false;
    addTearDown(() => Recursos.bibliotecaDivididaForcado = null);
    var abertos = await _montar(tester, 'rute', Brightness.light);
    expect(find.text('Abrir na Biblioteca'), findsNothing);
    await tester.tap(find.textContaining('Charles H. Spurgeon,'));
    await tester.pumpAndSettle();
    expect(abertos, isEmpty);

    Recursos.bibliotecaDivididaForcado = true;
    abertos = await _montar(tester, 'rute', Brightness.light);
    expect(find.text('Abrir na Biblioteca'), findsOneWidget);
    await tester.tap(find.textContaining('Charles H. Spurgeon,'));
    await tester.pumpAndSettle();
    expect(abertos, hasLength(1));
    expect(
      abertos.single,
      startsWith('/consultar/o_pulpito_do_tabernaculo_metropolitano/'),
    );
  });

  for (final MapEntry(key: nomeDoTema, value: brilho) in _temas.entries) {
    for (final MapEntry(key: nomeDaDiretriz, value: diretriz)
        in _diretrizes.entries) {
      testWidgets('no tema $nomeDoTema, atende $nomeDaDiretriz', (
        tester,
      ) async {
        final semantica = tester.ensureSemantics();
        await _montar(tester, 'salmos', brilho);
        await expectLater(tester, meetsGuideline(diretriz));
        semantica.dispose();
      });
    }
  }
}
