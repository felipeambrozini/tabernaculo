import 'package:tabernaculo/dados/estado.dart';
import 'package:tabernaculo/dados/nuvem.dart';
import 'package:tabernaculo/dados/planos.dart';
import 'package:tabernaculo/estilo/tema.dart';
import 'package:tabernaculo/widgets/cartao_de_plano.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _montar(
  WidgetTester tester,
  Brightness brilho, {
  required String criadoPor,
}) async {
  SharedPreferences.setMockInitialValues({});
  final estado = Estado(await SharedPreferences.getInstance());
  Nuvem.instancia.uidForcado = 'eu';
  final plano = novoPlanoDaSemana().copyWith(
    compartilhado: true,
    criadoPor: criadoPor,
    outrosParticipantes: 1,
  );
  await tester.pumpWidget(
    EscopoDoEstado(
      estado: estado,
      child: MaterialApp(
        theme: construirTema(brilho: brilho),
        home: Scaffold(
          body: ListView(children: [TabernaculoCartaoDePlano(plano: plano)]),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  tearDown(() => Nuvem.instancia.uidForcado = null);

  for (final MapEntry(key: nomeDoTema, value: brilho) in {
    'claro': Brightness.light,
    'escuro': Brightness.dark,
  }.entries) {
    testWidgets(
      'A Semana que Mudou o Mundo no tema $nomeDoTema: criadora não exclui, '
      'participante sai, acessibilidade',
      (tester) async {
        await _montar(tester, brilho, criadoPor: 'eu');
        expect(find.byTooltip('Compartilhar plano'), findsOneWidget);
        expect(find.byTooltip('Excluir plano'), findsNothing);
        expect(find.byTooltip('Sair do plano'), findsNothing);
        await _conferir(tester);
      },
    );

    testWidgets(
      'A Semana que Mudou o Mundo no tema $nomeDoTema: participante sai, '
      'acessibilidade',
      (tester) async {
        await _montar(tester, brilho, criadoPor: 'outro');
        expect(find.byTooltip('Sair do plano'), findsOneWidget);
        expect(find.byTooltip('Excluir plano'), findsNothing);
        await _conferir(tester);
      },
    );
  }
}

Future<void> _conferir(WidgetTester tester) async {
  final semantica = tester.ensureSemantics();
  try {
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
  } finally {
    semantica.dispose();
  }
}
