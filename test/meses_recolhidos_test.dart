import 'package:tabernaculo/dados/conteudo.dart';
import 'package:tabernaculo/dados/estado.dart';
import 'package:tabernaculo/dados/modelos.dart';
import 'package:tabernaculo/dados/nuvem.dart';
import 'package:tabernaculo/dados/planos.dart';
import 'package:tabernaculo/estilo/tema.dart';
import 'package:tabernaculo/telas/meu_plano.dart';
import 'package:tabernaculo/widgets/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Meses recolhidos nos planos longos: a lista abre com os meses fechados,
/// só o mês corrente aberto, e cada dia recolhido no resumo. Os capítulos
/// com faixa e botão só entram ao abrir o dia.
void main() {
  setUpAll(() => TestWidgetsFlutterBinding.ensureInitialized());
  setUp(() => SharedPreferences.setMockInitialValues({}));
  tearDown(() => Nuvem.instancia.logadoForcado = null);

  Future<Estado> abrir() async => Estado(await SharedPreferences.getInstance());

  void telaEstreita(WidgetTester tester, {double escala = 1}) {
    tester.view.physicalSize = const Size(360, 1400);
    tester.view.devicePixelRatio = 1.0;
    tester.platformDispatcher.textScaleFactorTestValue = escala;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }

  Future<void> montarCronograma(
    WidgetTester tester, {
    Brightness brilho = Brightness.light,
    double escala = 1,
  }) async {
    telaEstreita(tester, escala: escala);
    Nuvem.instancia.logadoForcado = true;
    await tester.runAsync(() => Conteudo.instancia.plano(bissexto: false));
    final estado = await abrir();
    await tester.pumpWidget(
      EscopoDoEstado(
        estado: estado,
        child: MaterialApp(
          theme: construirTema(brilho: brilho),
          home: Scaffold(
            body: TabernaculoAbaDoCronograma(hoje: DateTime(2026, 1, 15)),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('anual abre só o mês corrente, dias recolhidos no resumo', (
    tester,
  ) async {
    await montarCronograma(tester);

    // Janeiro aberto: 31 resumos. Fevereiro fechado: nenhum dia dele.
    expect(find.text('Janeiro'), findsOneWidget);
    expect(find.byType(TabernaculoCartaoDeDia), findsNWidgets(31));

    // Só o dia de hoje nasce aberto, com os capítulos dele.
    expect(find.text('Marcar como lido'), findsOneWidget);
    final capitulosDeHoje = find.byType(TabernaculoBotaoDeFaixa);
    expect(capitulosDeHoje, findsWidgets);
    final quantos = tester.widgetList(capitulosDeHoje).length;

    // Abrir outro dia traz os capítulos dele.
    final resumo = find.byType(TabernaculoCartaoDeDia).at(15);
    await tester.ensureVisible(resumo);
    await tester.pumpAndSettle();
    await tester.tap(resumo);
    await tester.pumpAndSettle();
    expect(find.text('Marcar como lido'), findsNWidgets(2));
    expect(
      tester.widgetList(find.byType(TabernaculoBotaoDeFaixa)).length,
      greaterThan(quantos),
    );
  });

  testWidgets('anual abre um mês fechado ao tocar nele', (tester) async {
    await montarCronograma(tester);

    final fevereiro = find.text('Fevereiro');
    await tester.scrollUntilVisible(
      fevereiro,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(fevereiro);
    await tester.pumpAndSettle();

    expect(find.text('0 de 28 dias concluídos em Fevereiro'), findsOneWidget);
    expect(
      tester.widgetList(find.byType(TabernaculoCartaoDeDia)).length,
      greaterThan(31),
    );
  });

  testWidgets('plano longo em Meus Planos abre só o bloco do próximo dia', (
    tester,
  ) async {
    telaEstreita(tester);
    Nuvem.instancia.logadoForcado = true;
    final estado = await abrir();
    final plano = PlanoDoUsuario(
      id: 'plano-longo',
      titulo: 'Plano longo',
      livros: const ['genesis'],
      dias: 100,
      criadoEm: DateTime(2026, 1, 1),
      diasProprios: [
        for (var dia = 1; dia <= 100; dia++)
          DiaDePlanoDoUsuario(
            numero: dia,
            itens: [
              ItemDeCapitulo(
                Faixa(livro: 'genesis', deCapitulo: 1, ateCapitulo: 1),
              ),
            ],
          ),
      ],
    );
    await tester.pumpWidget(
      EscopoDoEstado(
        estado: estado,
        child: MaterialApp(
          theme: construirTema(brilho: Brightness.light),
          home: TelaDeUmPlano(estado: estado, planoId: plano.id, plano: plano),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Primeiro bloco aberto com 31 resumos; os demais fechados.
    expect(find.text('Dias 1 a 31'), findsOneWidget);
    expect(find.byType(TabernaculoCartaoDeDia), findsNWidgets(31));
    // Só o próximo dia aberto, com o capítulo dele.
    expect(find.text('Marcar como lido'), findsOneWidget);
    expect(find.byType(TabernaculoBotaoDeFaixa), findsOneWidget);
  });

  for (final brilho in Brightness.values) {
    testWidgets('meses recolhidos passam nas diretrizes ($brilho)', (
      tester,
    ) async {
      final semantica = tester.ensureSemantics();
      await montarCronograma(tester, brilho: brilho, escala: 1.3);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      semantica.dispose();
    });
  }
}
