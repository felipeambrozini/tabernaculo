import 'package:devocional/dados/estado.dart';
import 'package:devocional/estilo/tema.dart';
import 'package:devocional/telas/faq.dart';
import 'package:devocional/telas/privacidade.dart';
import 'package:devocional/telas/sobre.dart';
import 'package:devocional/telas/termos.dart';
import 'package:devocional/widgets/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Sobre, FAQ, Privacidade e Termos têm URL própria, fora das abas: quem chega
/// por buscador ou link compartilhado cai nelas sem tela embaixo e sem a barra
/// de baixo. O voltar tem de existir mesmo assim, e levar à Hoje.
void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  final telas = <String, Widget Function()>{
    '/sobre': () => const TelaSobre(),
    '/faq': () => const TelaFAQ(),
    '/privacidade': () => const TelaPrivacidade(),
    '/termos': () => const TelaTermos(),
  };

  Future<GoRouter> abrir(
    WidgetTester tester,
    String inicial, {
    Brightness brilho = Brightness.light,
  }) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final estado = Estado(await SharedPreferences.getInstance());
    final roteador = GoRouter(
      initialLocation: inicial,
      routes: [
        GoRoute(
          path: '/hoje',
          builder: (context, state) =>
              const Scaffold(body: Text('Tela da Hoje')),
        ),
        for (final e in telas.entries)
          GoRoute(path: e.key, builder: (context, state) => e.value()),
      ],
    );
    addTearDown(roteador.dispose);
    await tester.pumpWidget(
      EscopoDoEstado(
        estado: estado,
        child: MaterialApp.router(
          routerConfig: roteador,
          theme: construirTema(brilho: brilho),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return roteador;
  }

  for (final rota in telas.keys) {
    testWidgets('$rota aberta direto mostra o voltar e leva à Hoje', (
      tester,
    ) async {
      final roteador = await abrir(tester, rota);
      expect(roteador.state.uri.path, rota);

      final voltar = find.byTooltip('Ir para a Hoje');
      expect(voltar, findsOneWidget);
      await tester.tap(voltar);
      await tester.pumpAndSettle();

      expect(roteador.state.uri.path, '/hoje');
      expect(find.text('Tela da Hoje'), findsOneWidget);
    });

    testWidgets('$rota empurrada por cima de outra tela volta para ela', (
      tester,
    ) async {
      final roteador = await abrir(tester, '/hoje');
      roteador.push(rota);
      await tester.pumpAndSettle();
      expect(roteador.state.uri.path, rota);

      // Há para onde voltar: o botão é o voltar de verdade, não o atalho.
      expect(find.byTooltip('Ir para a Hoje'), findsNothing);
      await tester.tap(
        find.byTooltip(
          MaterialLocalizations.of(
            tester.element(find.byType(Scaffold).last),
          ).backButtonTooltip,
        ),
      );
      await tester.pumpAndSettle();

      expect(roteador.state.uri.path, '/hoje');
    });

    for (final entrada in {
      'claro': Brightness.light,
      'escuro': Brightness.dark,
    }.entries) {
      testWidgets('$rota no tema ${entrada.key}: voltar com rótulo e alvo', (
        tester,
      ) async {
        final semantica = tester.ensureSemantics();
        await abrir(tester, rota, brilho: entrada.value);
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        semantica.dispose();
      });
    }
  }
}
