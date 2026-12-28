import 'package:tabernaculo/estilo/tema.dart';
import 'package:tabernaculo/widgets/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:material_ui/material_ui.dart';

/// Os três movimentos que respondem a quem lê: marcar como lido, virar o
/// capítulo e a candeia da espera. Todos param quando o aparelho pede menos
/// movimento.
Widget _app(
  Widget child, {
  Brightness brilho = Brightness.light,
  bool semAnimacoes = false,
}) => MaterialApp(
  theme: construirTema(brilho: brilho, escalaDeLeitura: 1),
  home: Builder(
    builder: (context) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: semAnimacoes),
      child: Scaffold(body: Center(child: child)),
    ),
  ),
);

Finder _icone(FaIconData icone) => find.byIcon(icone.data);

void main() {
  group('TabernaculoMarcaDeLido', () {
    final cheio = _icone(FontAwesomeIcons.solidCircle);
    final check = _icone(FontAwesomeIcons.circleCheck);

    testWidgets('marcar enche o círculo e termina no check', (tester) async {
      await tester.pumpWidget(_app(const TabernaculoMarcaDeLido(lido: false)));
      expect(check, findsNothing);

      await tester.pumpWidget(_app(const TabernaculoMarcaDeLido(lido: true)));
      await tester.pump(const Duration(milliseconds: 100));
      expect(cheio, findsOneWidget);
      await tester.pumpAndSettle();
      expect(cheio, findsNothing);
      expect(check, findsOneWidget);
    });

    testWidgets('o que abre lido aparece pronto, e desmarcar é na hora', (
      tester,
    ) async {
      await tester.pumpWidget(_app(const TabernaculoMarcaDeLido(lido: true)));
      expect(check, findsOneWidget);
      expect(tester.hasRunningAnimations, isFalse);

      await tester.pumpWidget(_app(const TabernaculoMarcaDeLido(lido: false)));
      await tester.pump();
      expect(check, findsNothing);
      expect(cheio, findsNothing);
    });

    testWidgets('trocar o dia do botão por um já lido não anima', (
      tester,
    ) async {
      Widget botao(String rotulo, {required bool lido}) => _app(
        TabernaculoBotaoDeLido(lido: lido, rotulo: rotulo, aoAlternar: () {}),
      );
      await tester.pumpWidget(botao('Gênesis 1', lido: false));
      await tester.pumpWidget(botao('Êxodo 1', lido: true));
      await tester.pump(const Duration(milliseconds: 100));
      expect(cheio, findsNothing);
      expect(check, findsOneWidget);
    });

    testWidgets('com animações reduzidas, marcar troca na hora', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(const TabernaculoMarcaDeLido(lido: false), semAnimacoes: true),
      );
      await tester.pumpWidget(
        _app(const TabernaculoMarcaDeLido(lido: true), semAnimacoes: true),
      );
      await tester.pump();
      expect(check, findsOneWidget);
      expect(cheio, findsNothing);
    });
  });

  group('TabernaculoProgressoFino', () {
    double valor(WidgetTester tester) => tester
        .widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator))
        .value!;

    testWidgets('anda até o valor novo e anuncia só o final', (tester) async {
      final semantica = tester.ensureSemantics();
      await tester.pumpWidget(_app(const TabernaculoProgressoFino(valor: 0.2)));
      expect(valor(tester), 0.2);

      await tester.pumpWidget(_app(const TabernaculoProgressoFino(valor: 0.6)));
      await tester.pump(const Duration(milliseconds: 60));
      expect(valor(tester), allOf(greaterThan(0.2), lessThan(0.6)));
      expect(
        tester.getSemantics(find.byType(LinearProgressIndicator)).value,
        '60%',
      );
      await tester.pumpAndSettle();
      expect(valor(tester), 0.6);
      semantica.dispose();
    });

    testWidgets('com animações reduzidas, pula para o valor', (tester) async {
      await tester.pumpWidget(
        _app(const TabernaculoProgressoFino(valor: 0.2), semAnimacoes: true),
      );
      await tester.pumpWidget(
        _app(const TabernaculoProgressoFino(valor: 0.6), semAnimacoes: true),
      );
      await tester.pump();
      expect(valor(tester), 0.6);
    });
  });

  group('TabernaculoPaginaQueVira', () {
    late List<int> passos;
    setUp(() => passos = []);

    /// Capítulos 1 a 3, abrindo no [inicio]. A tela do teste tem 800 px.
    Future<void> montar(
      WidgetTester tester, {
      int inicio = 2,
      bool semAnimacoes = false,
    }) async {
      var capitulo = inicio;
      await tester.pumpWidget(
        _app(
          StatefulBuilder(
            builder: (context, atualizar) => TabernaculoPaginaQueVira(
              pagina: capitulo,
              temVizinho: (passo) =>
                  capitulo + passo >= 1 && capitulo + passo <= 3,
              aoPassar: (passo) {
                passos.add(passo);
                atualizar(() => capitulo += passo);
              },
              child: ListView(
                children: [
                  Text('Capítulo $capitulo'),
                  const SizedBox(height: 2000),
                ],
              ),
            ),
          ),
          semAnimacoes: semAnimacoes,
        ),
      );
    }

    double esquerda(WidgetTester tester) =>
        tester.getTopLeft(find.byType(ListView)).dx;

    /// Arrasta devagar e para antes de soltar, para o gesto sair sem
    /// velocidade.
    Future<TestGesture> arrastar(WidgetTester tester, double dx) async {
      final dedo = await tester.startGesture(const Offset(400, 300));
      for (var i = 0; i < 10; i++) {
        await dedo.moveBy(Offset(dx / 10, 0));
        await tester.pump(const Duration(milliseconds: 50));
      }
      await tester.pump(const Duration(milliseconds: 300));
      return dedo;
    }

    testWidgets('acompanha o dedo e volta quando solta no começo', (
      tester,
    ) async {
      await montar(tester);
      final dedo = await arrastar(tester, -200);
      expect(esquerda(tester), lessThan(-100));
      await dedo.up();
      await tester.pumpAndSettle();
      expect(esquerda(tester), 0);
      expect(passos, isEmpty);
    });

    testWidgets('levada além de 40% da largura, vira mesmo devagar', (
      tester,
    ) async {
      await montar(tester);
      final dedo = await arrastar(tester, -380);
      await dedo.up();
      await tester.pumpAndSettle();
      expect(passos, [1]);
      expect(find.text('Capítulo 3'), findsOneWidget);
      expect(esquerda(tester), 0);
    });

    testWidgets('a próxima página entra pelo outro lado', (tester) async {
      await montar(tester);
      await tester.fling(find.byType(ListView), const Offset(300, 0), 800);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 130));
      await tester.pump(const Duration(milliseconds: 30));
      expect(passos, [-1]);
      expect(find.text('Capítulo 1'), findsOneWidget);
      expect(esquerda(tester), lessThan(0));
      await tester.pumpAndSettle();
      expect(esquerda(tester), 0);
    });

    testWidgets('puxar de volta com força antes de soltar desiste', (
      tester,
    ) async {
      await montar(tester);
      final dedo = await tester.startGesture(const Offset(400, 300));
      var tempo = Duration.zero;
      for (final dx in [
        for (var i = 0; i < 10; i++) -30.0,
        for (var i = 0; i < 5; i++) 20.0,
      ]) {
        tempo += const Duration(milliseconds: 16);
        await dedo.moveBy(Offset(dx, 0), timeStamp: tempo);
        await tester.pump(const Duration(milliseconds: 16));
      }
      await dedo.up(timeStamp: tempo);
      await tester.pumpAndSettle();
      expect(passos, isEmpty);
      expect(esquerda(tester), 0);
    });

    testWidgets('sem vizinho, resiste e volta', (tester) async {
      await montar(tester, inicio: 3);
      final dedo = await arrastar(tester, -380);
      expect(esquerda(tester), inInclusiveRange(-100, -50));
      await dedo.up();
      await tester.pumpAndSettle();
      await tester.fling(find.byType(ListView), const Offset(-300, 0), 800);
      await tester.pumpAndSettle();
      expect(passos, isEmpty);
      expect(esquerda(tester), 0);
    });

    testWidgets('com animações reduzidas, a página fica parada e o gesto '
        'vale', (tester) async {
      await montar(tester, semAnimacoes: true);
      final dedo = await arrastar(tester, -380);
      expect(esquerda(tester), 0);
      await dedo.up();
      await tester.pump();
      expect(passos, [1]);
      expect(esquerda(tester), 0);
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('sair da tela com a página no meio do caminho não quebra', (
      tester,
    ) async {
      await montar(tester);
      await tester.fling(find.byType(ListView), const Offset(-300, 0), 800);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 30));
      await tester.pumpWidget(_app(const SizedBox()));
      await tester.pumpAndSettle();
      expect(passos, isEmpty);
      expect(tester.takeException(), isNull);
    });
  });

  group('TabernaculoCandeia', () {
    for (final brilho in Brightness.values) {
      testWidgets('no tema ${brilho.name}, diz "Carregando" e atende as '
          'diretrizes', (tester) async {
        final semantica = tester.ensureSemantics();
        await tester.pumpWidget(
          _app(const TabernaculoCandeia(), brilho: brilho),
        );
        expect(find.bySemanticsLabel('Carregando'), findsOneWidget);
        expect(tester.hasRunningAnimations, isTrue);
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        semantica.dispose();
      });
    }

    testWidgets('com animações reduzidas, a chama fica parada', (tester) async {
      await tester.pumpWidget(
        _app(const TabernaculoCandeia(), semAnimacoes: true),
      );
      expect(tester.hasRunningAnimations, isFalse);
    });
  });

  group('gramática do movimento', () {
    setUp(TabernaculoEntrada.limparEntradasVistas);

    testWidgets('progresso anda até o valor novo e anuncia o final', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(const TabernaculoProgressoFino(valor: 0.2, rotulo: 'Ano')),
      );
      var indicador = tester.widget<LinearProgressIndicator>(
        find.byType(LinearProgressIndicator),
      );
      // Na montagem nasce no valor, sem varrer do zero.
      expect(indicador.value, 0.2);

      await tester.pumpWidget(
        _app(const TabernaculoProgressoFino(valor: 0.8, rotulo: 'Ano')),
      );
      await tester.pump(const Duration(milliseconds: 100));
      indicador = tester.widget<LinearProgressIndicator>(
        find.byType(LinearProgressIndicator),
      );
      expect(indicador.value, greaterThan(0.2));
      expect(indicador.value, lessThan(0.8));
      expect(indicador.semanticsValue, '80%');

      await tester.pumpAndSettle();
      indicador = tester.widget<LinearProgressIndicator>(
        find.byType(LinearProgressIndicator),
      );
      expect(indicador.value, 0.8);
    });

    testWidgets('progresso troca na hora com animações reduzidas', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(const TabernaculoProgressoFino(valor: 0.2), semAnimacoes: true),
      );
      await tester.pumpWidget(
        _app(const TabernaculoProgressoFino(valor: 0.9), semAnimacoes: true),
      );
      await tester.pump();
      final indicador = tester.widget<LinearProgressIndicator>(
        find.byType(LinearProgressIndicator),
      );
      expect(indicador.value, 0.9);
    });

    testWidgets('cascata não repete para a mesma chave', (tester) async {
      Widget tela() => _app(
        const TabernaculoEntrada(
          chaveDeEntrada: 'cartao-teste',
          child: Text('Cartão'),
        ),
      );
      await tester.pumpWidget(tela());
      final fadeDaEntrada = find.descendant(
        of: find.byType(TabernaculoEntrada),
        matching: find.byType(FadeTransition),
      );
      var opacidade = tester.widget<FadeTransition>(fadeDaEntrada);
      expect(opacidade.opacity.value, lessThan(1));
      await tester.pumpAndSettle();

      // Voltar para a tela: a mesma chave nasce pronta, sem FadeTransition.
      await tester.pumpWidget(_app(const SizedBox()));
      await tester.pumpWidget(tela());
      expect(fadeDaEntrada, findsNothing);
      expect(find.text('Cartão'), findsOneWidget);
    });

    testWidgets('typewriter revela, tocar completa, histórico pronto', (
      tester,
    ) async {
      Widget tela({required bool ativo}) => _app(
        TabernaculoTypewriter(
          texto: 'Uma resposta inteira para revelar aos poucos.',
          ativo: ativo,
          construir: (context, visivel, completo) => Text(visivel),
        ),
      );
      await tester.pumpWidget(tela(ativo: true));
      await tester.pump(const Duration(milliseconds: 120));
      final parcial = tester.widget<Text>(find.byType(Text)).data!;
      expect(parcial.length, lessThan(45));

      await tester.tap(find.byType(TabernaculoTypewriter));
      await tester.pump();
      expect(
        tester.widget<Text>(find.byType(Text)).data,
        'Uma resposta inteira para revelar aos poucos.',
      );

      await tester.pumpWidget(tela(ativo: false));
      await tester.pump();
      expect(
        tester.widget<Text>(find.byType(Text)).data,
        'Uma resposta inteira para revelar aos poucos.',
      );
    });

    testWidgets('pontinhos e esqueleto param com animações reduzidas', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          const Column(
            children: [TabernaculoPontinhos(), TabernaculoEsqueleto()],
          ),
          semAnimacoes: true,
        ),
      );
      // Sem animação repetindo, a tela assenta.
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Pensando'), findsOneWidget);
    });

    testWidgets('celebração só dispara na mudança do disparo', (tester) async {
      Widget tela(Object? disparo) => _app(
        TabernaculoCelebracao(
          disparo: disparo,
          child: const Text('Semana concluída'),
        ),
      );
      // Abrir já concluído não celebra: nada de pintura do clarão.
      await tester.pumpWidget(tela('semana-1'));
      await tester.pump(const Duration(milliseconds: 100));
      final pintura = find.descendant(
        of: find.byType(TabernaculoCelebracao),
        matching: find.byType(CustomPaint),
      );
      expect(pintura, findsNothing);

      await tester.pumpWidget(tela('semana-2'));
      await tester.pump(const Duration(milliseconds: 100));
      expect(pintura, findsOneWidget);
      await tester.pumpAndSettle();
    });
  });
  group('número que conta e voltar ao topo', () {
    testWidgets('número abre no valor final e conta até o novo', (
      tester,
    ) async {
      Widget tela(int valor, {bool semAnimacoes = false}) => _app(
        TabernaculoNumeroQueConta(
          valor: valor,
          formato: (v) => '$v de 365 dias lidos',
        ),
        semAnimacoes: semAnimacoes,
      );
      await tester.pumpWidget(tela(40));
      expect(find.text('40 de 365 dias lidos'), findsOneWidget);
      expect(tester.hasRunningAnimations, isFalse);

      await tester.pumpWidget(tela(90));
      await tester.pump(const Duration(milliseconds: 100));
      final parcial = tester.widget<Text>(find.byType(Text)).data!;
      expect(parcial, isNot('40 de 365 dias lidos'));
      expect(parcial, isNot('90 de 365 dias lidos'));
      // O leitor de tela ouve só o final.
      expect(find.bySemanticsLabel('90 de 365 dias lidos'), findsOneWidget);

      await tester.pumpAndSettle();
      expect(find.text('90 de 365 dias lidos'), findsOneWidget);

      await tester.pumpWidget(tela(120, semAnimacoes: true));
      await tester.pump();
      expect(find.text('120 de 365 dias lidos'), findsOneWidget);
    });

    for (final brilho in Brightness.values) {
      testWidgets('voltar ao topo surge ao descer, some no topo e atende às '
          'diretrizes (${brilho.name})', (tester) async {
        final semantica = tester.ensureSemantics();
        final rolagem = ScrollController();
        addTearDown(rolagem.dispose);
        await tester.pumpWidget(
          _app(
            TabernaculoVoltarAoTopo(
              child: ListView.builder(
                controller: rolagem,
                itemExtent: 60,
                itemCount: 60,
                itemBuilder: (_, i) => const SizedBox(),
              ),
            ),
            brilho: brilho,
          ),
        );
        final botao = _icone(FontAwesomeIcons.arrowUp);
        expect(
          tester
              .widget<AnimatedOpacity>(
                find.ancestor(
                  of: botao,
                  matching: find.byType(AnimatedOpacity),
                ),
              )
              .opacity,
          0,
        );

        rolagem.jumpTo(1500);
        await tester.pumpAndSettle();
        expect(
          tester
              .widget<AnimatedOpacity>(
                find.ancestor(
                  of: botao,
                  matching: find.byType(AnimatedOpacity),
                ),
              )
              .opacity,
          1,
        );
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));

        await tester.tap(botao);
        await tester.pumpAndSettle();
        expect(rolagem.offset, 0);
        expect(
          tester
              .widget<AnimatedOpacity>(
                find.ancestor(
                  of: botao,
                  matching: find.byType(AnimatedOpacity),
                ),
              )
              .opacity,
          0,
        );
        semantica.dispose();
      });
    }
  });
}
