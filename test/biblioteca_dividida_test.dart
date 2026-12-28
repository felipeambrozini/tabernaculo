import 'package:tabernaculo/dados/biblioteca.dart';
import 'package:tabernaculo/dados/config_admin.dart';
import 'package:tabernaculo/dados/estado.dart';
import 'package:tabernaculo/dados/modelos.dart';
import 'package:tabernaculo/dados/nuvem.dart';
import 'package:tabernaculo/dados/recursos.dart';
import 'package:tabernaculo/estilo/tema.dart';
import 'package:tabernaculo/telas/biblioteca.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A Biblioteca dividida em Livros, Revistas e Sermões atrás do interruptor
/// `bibliotecaDivididaAtivo`: desligado, só o dono vê a dividida; ligado,
/// todos veem; sem ele e sem ser o dono, a Biblioteca é a de sempre.
void main() {
  group('interruptor', () {
    tearDown(() {
      Nuvem.instancia.emailForcado = null;
      ConfigAdmin.instancia.redefinirParaTeste();
    });

    test('desligado por padrão, e quem não é o dono não vê a dividida', () {
      ConfigAdmin.instancia.aplicarMapa({});
      expect(ConfigAdmin.instancia.bibliotecaDivididaAtivo, isFalse);
      expect(Recursos.bibliotecaDividida, isFalse);
    });

    test('desligado, o dono vê a dividida', () {
      ConfigAdmin.instancia.definirParaTeste(bibliotecaDivididaAtivo: false);
      Nuvem.instancia.emailForcado = Recursos.emailDoAdmin;
      expect(Recursos.bibliotecaDividida, isTrue);
    });

    test('ligado no painel, todos veem a dividida', () {
      ConfigAdmin.instancia.aplicarMapa({'bibliotecaDivididaAtivo': true});
      expect(ConfigAdmin.instancia.bibliotecaDivididaAtivo, isTrue);
      expect(Recursos.bibliotecaDividida, isTrue);
    });
  });

  group('classificação', () {
    test(
      'sermões vão para Sermões, a revista para Revistas, o resto Livros',
      () {
        for (final obra in obrasDaBiblioteca) {
          expect(
            obra.secaoEfetiva,
            obra.deSermoes
                ? SecaoDaBiblioteca.sermoes
                : SecaoDaBiblioteca.livros,
            reason: obra.slug,
          );
        }
        expect(obraDaRevista.secaoEfetiva, SecaoDaBiblioteca.revistas);
        // A revista ainda não tem texto: fora da estante de sempre, sem
        // capítulos inventados.
        expect(
          obrasDaBiblioteca.map((o) => o.slug),
          isNot(contains(obraDaRevista.slug)),
        );
        expect(obraDaRevista.totalDeCapitulos, 1046);
        expect(obraDaRevista.textoEmIngles, isTrue);
      },
    );
  });

  group('abas', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      Recursos.bibliotecaForcado = true;
    });
    tearDown(() {
      Recursos.bibliotecaForcado = null;
      Recursos.bibliotecaDivididaForcado = null;
      Nuvem.instancia.emailForcado = null;
      ConfigAdmin.instancia.redefinirParaTeste();
    });

    Future<void> montar(WidgetTester tester, Brightness brilho) async {
      tester.view.physicalSize = const Size(400, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final estado = Estado(await SharedPreferences.getInstance());
      await tester.pumpWidget(
        EscopoDoEstado(
          estado: estado,
          child: MaterialApp.router(
            theme: construirTema(brilho: brilho),
            routerConfig: GoRouter(
              initialLocation: '/biblioteca',
              routes: [
                GoRoute(
                  path: '/biblioteca',
                  builder: (_, _) => const TelaBiblioteca(),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('sem flag e sem ser o dono, a Biblioteca é a de sempre', (
      tester,
    ) async {
      ConfigAdmin.instancia.definirParaTeste(bibliotecaDivididaAtivo: false);
      await montar(tester, Brightness.light);
      expect(find.widgetWithText(Tab, 'Livros'), findsOneWidget);
      expect(find.widgetWithText(Tab, 'Meus planos'), findsOneWidget);
      expect(find.widgetWithText(Tab, 'Revistas'), findsNothing);
      expect(find.widgetWithText(Tab, 'Sermões'), findsNothing);
      expect(find.text(obraDaRevista.titulo), findsNothing);
    });

    testWidgets('o dono, mesmo com a flag desligada, vê a dividida', (
      tester,
    ) async {
      ConfigAdmin.instancia.definirParaTeste(bibliotecaDivididaAtivo: false);
      Nuvem.instancia.emailForcado = Recursos.emailDoAdmin;
      await montar(tester, Brightness.light);
      expect(find.widgetWithText(Tab, 'Revistas'), findsOneWidget);
      expect(find.widgetWithText(Tab, 'Sermões'), findsOneWidget);
    });

    testWidgets('flag ligada, todos veem, e cada aba mostra a sua seção', (
      tester,
    ) async {
      ConfigAdmin.instancia.definirParaTeste(bibliotecaDivididaAtivo: true);
      await montar(tester, Brightness.light);

      await tester.tap(find.widgetWithText(Tab, 'Revistas'));
      await tester.pumpAndSettle();
      // O título aparece no cartão e na capa tipográfica.
      expect(find.text(obraDaRevista.titulo), findsWidgets);

      await tester.tap(find.widgetWithText(Tab, 'Sermões'));
      await tester.pumpAndSettle();
      final sermoes = obrasDaBiblioteca
          .where((o) => o.secaoEfetiva == SecaoDaBiblioteca.sermoes)
          .toList();
      expect(sermoes, isNotEmpty);
      expect(find.text(sermoes.first.titulo), findsOneWidget);
      expect(find.text(obraDaRevista.titulo), findsNothing);
    });

    for (final MapEntry(key: nomeDoTema, value: brilho) in {
      'claro': Brightness.light,
      'escuro': Brightness.dark,
    }.entries) {
      testWidgets('abas cumprem as diretrizes no tema $nomeDoTema', (
        tester,
      ) async {
        ConfigAdmin.instancia.definirParaTeste(bibliotecaDivididaAtivo: true);
        await montar(tester, brilho);
        final handle = tester.ensureSemantics();
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        handle.dispose();
      });
    }
  });
}
