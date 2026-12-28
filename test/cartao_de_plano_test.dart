import 'package:tabernaculo/dados/estado.dart';
import 'package:tabernaculo/dados/nuvem.dart';
import 'package:tabernaculo/dados/planos.dart';
import 'package:tabernaculo/estilo/tema.dart';
import 'package:tabernaculo/widgets/cartao_de_plano.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<Estado> _estado() async {
  SharedPreferences.setMockInitialValues({});
  return Estado(await SharedPreferences.getInstance());
}

PlanoDoUsuario _planoProprio() => PlanoDoUsuario(
  id: 'meu-plano',
  titulo: 'Meu plano de leitura',
  livros: const ['genesis'],
  dias: 5,
  criadoEm: DateTime(2026, 1, 1),
);

PlanoDoUsuario _planoCompartilhado() => PlanoDoUsuario(
  id: 'plano-compartilhado',
  titulo: 'Plano compartilhado',
  livros: const ['genesis'],
  dias: 5,
  criadoEm: DateTime(2026, 1, 1),
  compartilhado: true,
  criadoPor: 'outro',
  outrosParticipantes: 1,
);

Future<void> _montar(
  WidgetTester tester,
  Estado estado, {
  required Brightness brilho,
  double escalaDeLeitura = 1.0,
  required List<PlanoDoUsuario> planos,
}) async {
  await tester.pumpWidget(
    EscopoDoEstado(
      estado: estado,
      child: MaterialApp(
        theme: construirTema(brilho: brilho, escalaDeLeitura: escalaDeLeitura),
        home: Scaffold(
          body: ListView(
            children: [
              for (final plano in planos)
                TabernaculoCartaoDePlano(plano: plano),
            ],
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  const temas = {'claro': Brightness.light, 'escuro': Brightness.dark};

  for (final MapEntry(key: nomeDoTema, value: brilho) in temas.entries) {
    testWidgets(
      'no tema $nomeDoTema, o plano fixo tem o mesmo vão do título à lista '
      'que os demais',
      (tester) async {
        final estado = await _estado();
        await _montar(
          tester,
          estado,
          brilho: brilho,
          planos: [planoDeJesus, _planoProprio()],
        );

        double vaoDoTituloALista(String titulo, String livros) =>
            tester.getTopLeft(find.text(livros)).dy -
            tester.getTopLeft(find.text(titulo)).dy;

        expect(
          vaoDoTituloALista(
            'A Vida de Jesus em 30 dias',
            'Mateus, Marcos, Lucas e João',
          ),
          vaoDoTituloALista('Meu plano de leitura', 'Gênesis'),
        );
      },
    );

    testWidgets(
      'no tema $nomeDoTema, o cartão do plano fixo e os demais atendem às '
      'diretrizes de acessibilidade',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        Nuvem.instancia.uidForcado = 'eu';
        addTearDown(() => Nuvem.instancia.uidForcado = null);

        final estado = await _estado();
        final semantica = tester.ensureSemantics();
        try {
          await _montar(
            tester,
            estado,
            brilho: brilho,
            planos: [planoDeJesus, _planoProprio(), _planoCompartilhado()],
          );
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          await expectLater(tester, meetsGuideline(textContrastGuideline));
        } finally {
          semantica.dispose();
        }
      },
    );

    testWidgets(
      'no tema $nomeDoTema, em 360 px e fonte em 200%, o cartão do plano fixo '
      'não estoura',
      (tester) async {
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final estado = await _estado();
        await _montar(
          tester,
          estado,
          brilho: brilho,
          escalaDeLeitura: 2,
          planos: [planoDeJesus, _planoProprio()],
        );
        expect(tester.takeException(), isNull);
      },
    );
  }
}
