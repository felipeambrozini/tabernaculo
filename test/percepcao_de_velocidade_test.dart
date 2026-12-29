import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tabernaculo/dados/estado.dart';
import 'package:tabernaculo/dados/nuvem.dart';
import 'package:tabernaculo/estilo/tema.dart';
import 'package:tabernaculo/widgets/widgets.dart';

Widget _app(Widget child, {Brightness brilho = Brightness.light}) =>
    MaterialApp(
      theme: construirTema(brilho: brilho, escalaDeLeitura: 1),
      home: Scaffold(body: child),
    );

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  for (final brilho in Brightness.values) {
    testWidgets('esqueleto de leitura e da Biblioteca no tema $brilho', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(const TabernaculoEsqueletoDeLeitura(), brilho: brilho),
      );
      expect(find.byType(TabernaculoEsqueleto), findsWidgets);
      expect(find.byType(TabernaculoCandeia), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.bySemanticsLabel('Carregando'), findsOneWidget);

      await tester.pumpWidget(
        _app(const TabernaculoEsqueletoDaBiblioteca(), brilho: brilho),
      );
      expect(find.byType(TabernaculoEsqueleto), findsWidgets);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.bySemanticsLabel('Carregando'), findsOneWidget);
    });
  }

  testWidgets('cartão acende no toque, antes de soltar', (tester) async {
    await tester.pumpWidget(
      _app(
        Center(
          child: TabernaculoHoverMetal(
            child: InkWell(
              onTap: () {},
              child: const SizedBox(width: 200, height: 80),
            ),
          ),
        ),
      ),
    );
    AnimatedContainer caixa() => tester.widget<AnimatedContainer>(
      find.descendant(
        of: find.byType(TabernaculoHoverMetal),
        matching: find.byType(AnimatedContainer),
      ),
    );
    final antes = (caixa().decoration! as BoxDecoration).color;
    final gesto = await tester.startGesture(
      tester.getCenter(find.byType(TabernaculoHoverMetal)),
    );
    await tester.pump();
    final pressionado = (caixa().decoration! as BoxDecoration).color;
    expect(pressionado, isNot(antes));
    expect(pressionado!.a, greaterThan(0.1));
    await gesto.up();
    await tester.pump();
  });

  test('tema declara overlay pressionado para botões', () {
    for (final brilho in Brightness.values) {
      final tema = construirTema(brilho: brilho, escalaDeLeitura: 1);
      final cor = tema.filledButtonTheme.style!.overlayColor!.resolve({
        WidgetState.pressed,
      });
      expect(cor, isNotNull);
      expect(cor!.a, greaterThan(0.1));
    }
  });

  test('falha de sincronização avisa e mantém o dado local', () async {
    final estado = await Estado.abrir();
    var falhas = 0;
    final sincronia = Sincronia(
      estado: estado,
      puxar: () async => null,
      empurrar: (_) async => throw StateError('sem rede'),
      aoFalharEnvio: () => falhas++,
      atraso: Duration.zero,
    );
    await sincronia.comecar();
    await estado.alternarFavorito('joao', 3, 16);
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);

    expect(falhas, 1);
    expect(estado.ehFavorito('joao', 3, 16), isTrue);
    sincronia.parar();
  });
}
