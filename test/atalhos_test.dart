import 'package:tabernaculo/dados/aparelho.dart';
import 'package:tabernaculo/dados/conteudo.dart';
import 'package:tabernaculo/dados/estado.dart';
import 'package:tabernaculo/dados/modelos.dart';
import 'package:tabernaculo/main.dart';
import 'package:tabernaculo/telas/biblia.dart';
import 'package:tabernaculo/telas/busca.dart';
import 'package:tabernaculo/widgets/widgets.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Atalhos de teclado do leitor, para a web.
///
/// O caso difícil não é o atalho em si: é o foco. O shell da moldura mantém
/// as seis telas vivas, e o evento de tecla sobe a partir de quem tem o
/// foco. Duas coisas quebravam isso, e as duas estão cobertas aqui: o atalho
/// declarado só no corpo da tela, que a tecla contornava quando o foco caía num
/// botão da AppBar, e o foco parado no nó do escopo da aba, que fica acima da
/// tela e portanto acima dos atalhos dela.
void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<void> aquecer(WidgetTester tester) => tester.runAsync(() async {
    final c = Conteudo.instancia;
    await c.plano();
    for (final p in Periodo.values) {
      await c.devocional(DateTime.now(), p);
    }
    await c.promessa(DateTime.now());
    await c.capitulo('genesis', 1);
    await c.capitulo('genesis', 2);
    await c.introducao('genesis');
  });

  testWidgets('no leitor, as setas passam de capítulo', (tester) async {
    await aquecer(tester);
    final estado = Estado(await SharedPreferences.getInstance());
    await tester.pumpWidget(
      EscopoDoEstado(
        estado: estado,
        child: const MaterialApp(home: TelaBiblia()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    expect(estado.ultimaLeitura, ('genesis', 2));
    expect(find.text('Gênesis 2'), findsWidgets);

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pumpAndSettle();
    expect(estado.ultimaLeitura, ('genesis', 1));
  });

  group('chevrons de capítulo no rodapé', () {
    // No celular deslizar já passa a página, e a barra custava uma faixa do fim
    // de toda tela logo acima da barra de navegação. Ela só existe na web
    // (`kIsWeb`), e no computador nasce ligada: arrastar com o mouse funciona,
    // mas ninguém descobre sem um dedo na tela. O teste abaixo cobre o app,
    // único lugar onde dá para simular a ausência.
    Future<void> abrirLeitor(WidgetTester tester) async {
      await aquecer(tester);
      await tester.pumpWidget(
        EscopoDoEstado(
          estado: Estado(await SharedPreferences.getInstance()),
          child: const MaterialApp(home: TelaBiblia()),
        ),
      );
      await tester.pumpAndSettle();
    }

    /// Roda o corpo fingindo outra plataforma, e desfaz antes de sair.
    ///
    /// O `addTearDown` nao serve: o framework confere que as variaveis de
    /// depuracao voltaram ao normal **antes** de rodar os tear downs, e acusa
    /// "a foundation debug variable was changed by the test". O `finally`
    /// garante que desfaz mesmo se a expectativa falhar.
    Future<void> comoSe(
      TargetPlatform plataforma,
      Future<void> Function() corpo,
    ) async {
      debugDefaultTargetPlatformOverride = plataforma;
      try {
        await corpo();
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    }

    testWidgets('não aparecem no Android', (tester) async {
      await comoSe(TargetPlatform.android, () async {
        await abrirLeitor(tester);
        expect(find.byIcon(FontAwesomeIcons.chevronRight.data), findsNothing);
        expect(find.byIcon(FontAwesomeIcons.chevronLeft.data), findsNothing);
      });
    });
  });

  testWidgets('sem as setas do rodapé, o teclado continua virando', (
    tester,
  ) async {
    await aquecer(tester);
    SharedPreferences.setMockInitialValues({'setas_do_rodape': false});
    final estado = Estado(await SharedPreferences.getInstance());
    expect(estado.setasDoRodape, isFalse);
    await tester.pumpWidget(
      EscopoDoEstado(
        estado: estado,
        child: const MaterialApp(home: TelaBiblia()),
      ),
    );
    await tester.pumpAndSettle();

    // O escondimento dos chevrons é web-only e o teste roda fora da web, onde
    // eles já não existem; a asserção cobre o Android, que é o lugar onde dá
    // para simular a ausência. O que importa aqui é o teclado: esconder os
    // botões nunca pode esconder o atalho.
    expect(find.byIcon(FontAwesomeIcons.chevronRight.data), findsNothing);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    expect(estado.ultimaLeitura, ('genesis', 2));
  });

  testWidgets('a seção Navegação só existe na web', (tester) async {
    await aquecer(tester);
    final estado = Estado(await SharedPreferences.getInstance());
    await tester.pumpWidget(
      EscopoDoEstado(
        estado: estado,
        child: MaterialApp(
          home: Scaffold(
            body: Center(child: TabernaculoBotaoDeAjustes(estado: estado)),
          ),
        ),
      ),
    );
    await tester.tap(find.byType(TabernaculoBotaoDeAjustes));
    await tester.pumpAndSettle();

    // No ambiente de teste `kIsWeb` é falso — o mesmo Android do teste acima.
    // Se um dia a seção vazar para fora do `if (kIsWeb)`, é aqui que falha.
    expect(find.text('Navegação'), findsNothing);
    expect(find.text('Setas para virar o capítulo'), findsNothing);
  });

  for (final (plataforma, ligadas) in [
    (TargetPlatform.windows, true),
    (TargetPlatform.macOS, true),
    (TargetPlatform.android, false),
    (TargetPlatform.iOS, false),
  ]) {
    test('as setas nascem ${ligadas ? 'ligadas' : 'desligadas'} no '
        '${plataforma.name}, e a escolha da pessoa vale', () async {
      debugDefaultTargetPlatformOverride = plataforma;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      final estado = Estado(await SharedPreferences.getInstance());
      expect(estado.setasDoRodape, ligadas);

      await estado.definirSetasDoRodape(!ligadas);

      final reaberto = Estado(await SharedPreferences.getInstance());
      expect(reaberto.setasDoRodape, !ligadas);
    });
  }

  testWidgets('a alça de deslize aparece só em aparelho de toque', (
    tester,
  ) async {
    await aquecer(tester);
    await tester.pumpWidget(
      EscopoDoEstado(
        estado: Estado(await SharedPreferences.getInstance()),
        child: const MaterialApp(home: TelaBiblia()),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.byType(TabernaculoAlcaDeDeslize),
      aparelhoDeToque ? findsOneWidget : findsNothing,
    );
  }, variant: TargetPlatformVariant.all());

  // Cmd+F é o mesmo atalho no Mac.
  for (final modificador in [
    LogicalKeyboardKey.control,
    LogicalKeyboardKey.meta,
  ]) {
    testWidgets('${modificador.keyLabel}+F abre a busca com foco no campo', (
      tester,
    ) async {
      await aquecer(tester);
      // O escopo fica acima do MaterialApp, como em main.dart: uma rota
      // empurrada nasce no Navigator raiz e não enxergaria um escopo posto
      // dentro do home.
      await tester.pumpWidget(
        EscopoDoEstado(
          estado: Estado(await SharedPreferences.getInstance()),
          child: const MaterialApp(home: TelaBiblia()),
        ),
      );
      await tester.pumpAndSettle();

      await tester.sendKeyDownEvent(modificador);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyF);
      await tester.sendKeyUpEvent(modificador);
      await tester.pumpAndSettle();

      expect(find.byType(TelaBusca), findsOneWidget);
      final campo = tester.widget<EditableText>(
        find.descendant(
          of: find.byType(TelaBusca),
          matching: find.byType(EditableText),
        ),
      );
      expect(campo.focusNode.hasFocus, isTrue);
    });
  }

  group('focarABusca', () {
    test('fora da web, o campo sempre nasce com foco', () {
      expect(
        focarABusca(
          web: false,
          peloTeclado: false,
          modo: FocusHighlightMode.touch,
        ),
        isTrue,
      );
    });

    test('na web, o toque não foca: o teclado do celular cobriria a lista', () {
      expect(
        focarABusca(
          web: true,
          peloTeclado: false,
          modo: FocusHighlightMode.touch,
        ),
        isFalse,
      );
    });

    test('na web, teclado ou mouse focam', () {
      expect(
        focarABusca(
          web: true,
          peloTeclado: false,
          modo: FocusHighlightMode.traditional,
        ),
        isTrue,
      );
    });

    test('na web, o atalho foca mesmo antes de o modo mudar', () {
      expect(
        focarABusca(
          web: true,
          peloTeclado: true,
          modo: FocusHighlightMode.touch,
        ),
        isTrue,
      );
    });
  });

  testWidgets('dentro da moldura, a seta só vale depois de abrir a aba Bíblia', (
    tester,
  ) async {
    await aquecer(tester);
    final estado = Estado(await SharedPreferences.getInstance());
    await tester.pumpWidget(AppTabernaculo(estado: estado));
    await tester.pumpAndSettle();

    // Abre em Hoje. A aba Bíblia está viva no IndexedStack, mas não na frente:
    // a tecla não pode virar capítulo por trás de outra tela.
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    expect(
      estado.ultimaLeitura,
      isNull,
      reason: 'a aba escondida não pode responder ao teclado',
    );

    await tester.tap(find.text('Bíblia').last);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();

    expect(
      estado.ultimaLeitura,
      ('genesis', 2),
      reason:
          'trocar de aba precisa entregar o foco ao conteúdo, senão o '
          'atalho só funcionaria depois de clicar no texto, que abre a folha '
          'de ações do versículo',
    );
  });
}
