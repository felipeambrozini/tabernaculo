import 'package:tabernaculo/estilo/tema.dart';
import 'package:tabernaculo/widgets/moldura.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Deslizar o dedo na horizontal sobre a barra de baixo troca a aba: para a
/// direita vai para a próxima, para a esquerda volta para a anterior, sem dar
/// a volta nas pontas. O toque nos destinos continua valendo.
const _rotulos = [
  'Hoje',
  'Bíblia',
  'Devocional',
  'Biblioteca',
  'Plano',
  'Conversas',
];

const _caminhos = [
  'hoje',
  'biblia',
  'devocional',
  'biblioteca',
  'plano',
  'conversas',
];

List<DestinoDaMoldura> _destinos() => [
  for (final (i, rotulo) in _rotulos.indexed)
    DestinoDaMoldura(
      rotulo,
      _caminhos[i],
      FontAwesomeIcons.sun,
      FontAwesomeIcons.solidSun,
      const SizedBox.shrink(),
    ),
];

GoRouter _roteador(List<FocusScopeNode> escopos) => GoRouter(
  initialLocation: '/hoje',
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) => TabernaculoMoldura(
        navigationShell: navigationShell,
        destinos: _destinos(),
        escoposDasAbas: escopos,
      ),
      branches: [
        for (final (i, caminho) in _caminhos.indexed)
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/$caminho',
                builder: (context, state) => FocusScope(
                  node: escopos[i],
                  child: Center(child: Text('Tela $i')),
                ),
              ),
            ],
          ),
      ],
    ),
  ],
);

Future<void> _montar(
  WidgetTester tester, {
  Brightness brilho = Brightness.light,
  Size tamanho = const Size(400, 900),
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

  await tester.pumpWidget(
    MaterialApp.router(
      theme: construirTema(brilho: brilho),
      routerConfig: _roteador(escopos),
    ),
  );
  await tester.pumpAndSettle();
}

int _abaAtual(WidgetTester tester) =>
    tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex;

Future<void> _deslizar(WidgetTester tester, double dx) async {
  await tester.fling(find.byType(NavigationBar), Offset(dx, 0), 800);
  await tester.pumpAndSettle();
}

/// O `SemanticsHandle` precisa ser descartado antes do fim do teste; o
/// `finally` evita que uma falha no meio deixe o handle aberto e esconda o
/// erro real.
Future<void> _comSemantica(
  WidgetTester tester,
  Future<void> Function() corpo,
) async {
  final semantica = tester.ensureSemantics();
  try {
    await corpo();
  } finally {
    semantica.dispose();
  }
}

void main() {
  testWidgets('para a direita avança uma aba e para a esquerda volta', (
    tester,
  ) async {
    await _montar(tester);
    expect(_abaAtual(tester), 0);
    expect(find.text('Tela 0'), findsOneWidget);

    await _deslizar(tester, 120);
    expect(_abaAtual(tester), 1);
    expect(find.text('Tela 1'), findsOneWidget);
    expect(find.text('Tela 0'), findsNothing);
    expect(
      GoRouter.of(tester.element(find.byType(NavigationBar))).state.uri.path,
      '/biblia',
    );

    await _deslizar(tester, 120);
    expect(_abaAtual(tester), 2);

    await _deslizar(tester, -120);
    expect(_abaAtual(tester), 1);
  });

  testWidgets('nas pontas não dá a volta, e o toque continua trocando', (
    tester,
  ) async {
    await _montar(tester);

    // Hoje é a primeira: não há aba anterior para a esquerda.
    await _deslizar(tester, -120);
    expect(_abaAtual(tester), 0);
    expect(find.text('Tela 0'), findsOneWidget);

    // O toque num destino segue funcionando com o arrasto na volta da barra.
    await tester.tap(find.text('Conversas'));
    await tester.pumpAndSettle();
    expect(_abaAtual(tester), 5);
    expect(find.text('Tela 5'), findsOneWidget);

    // Conversas é a última: não há próxima para a direita.
    await _deslizar(tester, 120);
    expect(_abaAtual(tester), 5);
    expect(find.text('Tela 5'), findsOneWidget);

    // Para a esquerda volta normalmente.
    await _deslizar(tester, -120);
    expect(_abaAtual(tester), 4);
    expect(find.text('Tela 4'), findsOneWidget);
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
        testWidgets('no tema $nomeDoTema, atende $nomeDaDiretriz', (
          tester,
        ) async {
          await _comSemantica(tester, () async {
            await _montar(tester, brilho: brilho);
            await expectLater(tester, meetsGuideline(diretriz));
          });
        });
      }

      testWidgets('no tema $nomeDoTema, os seis destinos seguem expostos', (
        tester,
      ) async {
        await _comSemantica(tester, () async {
          await _montar(tester, brilho: brilho);

          for (final (i, rotulo) in _rotulos.indexed) {
            final destino = find.bySemanticsLabel(
              RegExp('^${RegExp.escape(rotulo)}'),
            );
            expect(destino, findsOneWidget, reason: rotulo);
            final no = tester.getSemantics(destino);
            expect(no.label, contains(rotulo));
            expect(
              no,
              isSemantics(
                isButton: true,
                isSelected: i == 0,
                hasTapAction: true,
              ),
              reason: rotulo,
            );
          }
        });
      });

      testWidgets('no tema $nomeDoTema, com fonte em 200% segue tudo legível', (
        tester,
      ) async {
        tester.platformDispatcher.textScaleFactorTestValue = 2.0;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await _comSemantica(tester, () async {
          await _montar(tester, brilho: brilho, tamanho: const Size(360, 800));

          expect(tester.takeException(), isNull);
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          await expectLater(tester, meetsGuideline(textContrastGuideline));
        });
      });
    }
  });
}
