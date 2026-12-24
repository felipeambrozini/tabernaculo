import 'package:devocional/widgets/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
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
