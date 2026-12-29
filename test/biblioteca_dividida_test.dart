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

/// A Biblioteca dividida em Livros e Sermões, aberta a todos em 28/12/2026:
/// o padrão de `bibliotecaDivididaAtivo` é ligado. A aba Revistas e os dois
/// púlpitos continuam nos recursos extras, só para o dono; desligado no
/// painel, quem não é o dono volta à Biblioteca de sempre.
void main() {
  group('interruptor', () {
    tearDown(() {
      Nuvem.instancia.emailForcado = null;
      ConfigAdmin.instancia.redefinirParaTeste();
    });

    test('ligado por padrão, e todos veem a dividida', () {
      ConfigAdmin.instancia.aplicarMapa({});
      expect(ConfigAdmin.instancia.bibliotecaDivididaAtivo, isTrue);
      expect(Recursos.bibliotecaDividida, isTrue);
      // Os extras continuam fechados: sem Revistas nem púlpitos.
      expect(Recursos.recursosExtras, isFalse);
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
            obra.secao ??
                (obra.deSermoes
                    ? SecaoDaBiblioteca.sermoes
                    : SecaoDaBiblioteca.livros),
            reason: obra.slug,
          );
        }
        // Sermões em Velas e Apenas uma Reunião de Oração são sermão ao
        // povo sem texto-base único: seção Sermões declarada, sem o filtro
        // por livro da Bíblia de deSermoes. Livros fica com 38 obras e
        // Sermões com 10.
        for (final slug in [
          'sermoes_em_velas',
          'apenas_uma_reuniao_de_oracao',
        ]) {
          final obra = obraPorSlug(slug)!;
          expect(obra.secaoEfetiva, SecaoDaBiblioteca.sermoes, reason: slug);
          expect(obra.deSermoes, isFalse, reason: slug);
          expect(obra.secaoAnterior, SecaoDaBiblioteca.livros, reason: slug);
        }
        expect(
          obrasDaBiblioteca
              .where((o) => o.secaoEfetiva == SecaoDaBiblioteca.livros)
              .length,
          38,
        );
        expect(
          obrasDaBiblioteca
              .where((o) => o.secaoEfetiva == SecaoDaBiblioteca.sermoes)
              .length,
          10,
        );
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
      Recursos.recursosExtrasForcado = null;
      Nuvem.instancia.emailForcado = null;
      ConfigAdmin.instancia.redefinirParaTeste();
    });

    Future<void> montar(
      WidgetTester tester,
      Brightness brilho, {
      double largura = 400,
    }) async {
      tester.view.physicalSize = Size(largura, 1400);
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

    testWidgets('público vê Livros e Sermões, sem Revistas nem púlpitos', (
      tester,
    ) async {
      ConfigAdmin.instancia.definirParaTeste(bibliotecaDivididaAtivo: true);
      await montar(tester, Brightness.light);
      expect(find.widgetWithText(Tab, 'Livros'), findsOneWidget);
      expect(find.widgetWithText(Tab, 'Sermões'), findsOneWidget);
      expect(find.widgetWithText(Tab, 'Revistas'), findsNothing);
      expect(find.text(obraDaRevista.titulo), findsNothing);

      await tester.tap(find.widgetWithText(Tab, 'Sermões'));
      await tester.pumpAndSettle();
      final sermoes = obrasDaBiblioteca
          .where((o) => o.secaoEfetiva == SecaoDaBiblioteca.sermoes)
          .toList();
      expect(sermoes, isNotEmpty);
      expect(find.text(sermoes.first.titulo), findsOneWidget);
      for (final pulpito in obrasDosPulpitos) {
        expect(find.text(pulpito.titulo), findsNothing);
      }
      expect(find.text(obraDaRevista.titulo), findsNothing);
    });

    testWidgets('o dono vê também Revistas e os púlpitos', (tester) async {
      ConfigAdmin.instancia.definirParaTeste(bibliotecaDivididaAtivo: true);
      Nuvem.instancia.emailForcado = Recursos.emailDoAdmin;
      await montar(tester, Brightness.light);

      await tester.tap(find.widgetWithText(Tab, 'Revistas'));
      await tester.pumpAndSettle();
      // O título aparece no cartão e na capa tipográfica.
      expect(find.text(obraDaRevista.titulo), findsWidgets);

      await tester.tap(find.widgetWithText(Tab, 'Sermões'));
      await tester.pumpAndSettle();
      expect(find.text(obraDaRevista.titulo), findsNothing);
    });

    testWidgets(
      'as quatro abas têm o mesmo espaço entre si e rolam se não couberem',
      (tester) async {
        ConfigAdmin.instancia.definirParaTeste(bibliotecaDivididaAtivo: true);
        Nuvem.instancia.emailForcado = Recursos.emailDoAdmin;
        await montar(tester, Brightness.light, largura: 320);
        const rotulos = ['Livros', 'Revistas', 'Sermões', 'Meus planos'];
        final textos = [
          for (final rotulo in rotulos) tester.getRect(find.text(rotulo)),
        ];
        // O respiro é o mesmo dos dois lados de cada rótulo, então o vão
        // entre uma seção e outra não muda com o tamanho do nome.
        for (var i = 1; i < textos.length; i++) {
          expect(
            textos[i].left - textos[i - 1].right,
            closeTo(32, 0.1),
            reason: '${rotulos[i - 1]} para ${rotulos[i]}',
          );
        }
        // Num celular estreito o conjunto passa da tela: rola na horizontal
        // e "Meus planos" aparece inteiro, sem cortar nem encolher.
        await tester.drag(find.byType(TabBar), const Offset(-600, 0));
        await tester.pumpAndSettle();
        final ultima = tester.getRect(find.text('Meus planos'));
        expect(ultima.left, greaterThanOrEqualTo(0));
        expect(ultima.right, lessThanOrEqualTo(320));
      },
    );

    testWidgets('as três abas do público têm o mesmo espaço entre si', (
      tester,
    ) async {
      ConfigAdmin.instancia.definirParaTeste(bibliotecaDivididaAtivo: true);
      await montar(tester, Brightness.light, largura: 320);
      const rotulos = ['Livros', 'Sermões', 'Meus planos'];
      final textos = [
        for (final rotulo in rotulos) tester.getRect(find.text(rotulo)),
      ];
      for (var i = 1; i < textos.length; i++) {
        expect(
          textos[i].left - textos[i - 1].right,
          closeTo(32, 0.1),
          reason: '${rotulos[i - 1]} para ${rotulos[i]}',
        );
      }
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
