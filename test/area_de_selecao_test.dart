import 'package:tabernaculo/dados/audio_offline.dart';
import 'package:tabernaculo/dados/biblioteca.dart';
import 'package:tabernaculo/dados/estado.dart';
import 'package:tabernaculo/dados/voz.dart';
import 'package:tabernaculo/telas/leitor_de_livro.dart';
import 'package:tabernaculo/widgets/widgets.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('o texto com folha no toque só se seleciona em celular e tablet', () {
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    final selecionaveis = [
      for (final plataforma in TargetPlatform.values)
        if ((debugDefaultTargetPlatformOverride = plataforma) == plataforma &&
            textoSelecionavelNoToque)
          plataforma,
    ];
    expect(selecionaveis, [TargetPlatform.android, TargetPlatform.iOS]);
  });

  testWidgets(
    'com o texto selecionável, deslizar ainda troca de capítulo',
    (tester) async {
      Voz.baseUrlForTest = '';
      AudioOffline.temOfflineParaTeste = (_) => false;
      addTearDown(() {
        Voz.baseUrlForTest = null;
        AudioOffline.temOfflineParaTeste = null;
      });
      SharedPreferences.setMockInitialValues({});
      await tester.runAsync(
        () => Biblioteca.instancia.capitulos('somente_pela_graca'),
      );
      final estado = Estado(await SharedPreferences.getInstance());
      final rotas = GoRouter(
        initialLocation: '/biblioteca/somente_pela_graca/2',
        routes: [
          GoRoute(
            path: '/biblioteca/:slug/:capitulo',
            builder: (context, state) => TelaLeitorDeLivro(
              slug: state.pathParameters['slug']!,
              capitulo: int.parse(state.pathParameters['capitulo']!),
            ),
          ),
        ],
      );
      addTearDown(rotas.dispose);
      await tester.pumpWidget(
        EscopoDoEstado(
          estado: estado,
          child: MaterialApp.router(routerConfig: rotas),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(SelectionArea), findsOneWidget);
      await tester.fling(
        find.byType(SingleChildScrollView),
        const Offset(-300, 0),
        800,
      );
      await tester.pumpAndSettle();
      expect(find.text('Capítulo 3 de 20'), findsOneWidget);
      // Deixa o aviso fechar sozinho, senão o timer dele fica pendente.
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets('a seleção separa os parágrafos com uma linha em branco', (
    tester,
  ) async {
    String? copiado;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (chamada) async {
        if (chamada.method == 'Clipboard.setData') {
          copiado = (chamada.arguments as Map)['text'] as String?;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: TabernaculoAreaDeSelecaoComCompartilhar(
            child: Column(
              children: [Text('Aba, Pai.'), Text('De força\nem força.')],
            ),
          ),
        ),
      ),
    );
    // Os textos entram na área de seleção no quadro seguinte ao da montagem.
    await tester.pumpAndSettle();
    final regiao = tester.state<SelectableRegionState>(
      find.byType(SelectableRegion),
    );
    regiao.selectAll(SelectionChangedCause.toolbar);
    await tester.pumpAndSettle();
    regiao.contextMenuButtonItems
        .firstWhere((b) => b.type == ContextMenuButtonType.copy)
        .onPressed!();
    await tester.pumpAndSettle();
    expect(copiado, 'Aba, Pai.\n\nDe força\nem força.');
  });
}
