import 'package:tabernaculo/dados/conteudo.dart';
import 'package:tabernaculo/dados/estado.dart';
import 'package:tabernaculo/dados/modelos.dart';
import 'package:tabernaculo/dados/nuvem.dart';
import 'package:tabernaculo/estilo/tema.dart';
import 'package:tabernaculo/widgets/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Um cabeçalho (`Semantics(header: true)`) precisa ser um nó só dele. Sem
/// `container: true`, o nó se funde ao do ancestral e o leitor de tela ouve o
/// título junto com o texto que vem depois, como um cabeçalho só.
void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  tearDown(() {
    Nuvem.instancia.logadoForcado = null;
    Nuvem.instancia.nomeForcado = null;
  });

  const temas = {'claro': Brightness.light, 'escuro': Brightness.dark};

  Future<void> montar(
    WidgetTester tester,
    Brightness brilho,
    Widget filho,
  ) async {
    tester.view.physicalSize = const Size(400, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final estado = Estado(await SharedPreferences.getInstance());
    await tester.pumpWidget(
      EscopoDoEstado(
        estado: estado,
        child: MaterialApp(
          theme: construirTema(brilho: brilho),
          home: Scaffold(body: SingleChildScrollView(child: filho)),
        ),
      ),
    );
    await tester.pump();
  }

  /// O título é um cabeçalho com o próprio texto, e o texto que vem depois
  /// fica fora dele.
  void conferir(WidgetTester tester, String titulo, String outro) {
    final cabecalho = tester.getSemantics(find.bySemanticsLabel(titulo));
    expect(cabecalho, isSemantics(isHeader: true, label: titulo));
    // O outro texto é lido, mas num nó à parte, não como parte do cabeçalho.
    expect(find.bySemanticsLabel(RegExp(RegExp.escape(outro))), findsWidgets);
    expect(cabecalho.label, isNot(contains(outro)));
    // E o título continua sendo lido antes do texto que vem depois dele.
    final ordem = tester.semantics
        .simulatedAccessibilityTraversal()
        .map((no) => no.label)
        .toList();
    final iTitulo = ordem.indexOf(titulo);
    final iOutro = ordem.indexWhere((l) => l.contains(outro));
    expect(iTitulo, isNonNegative);
    expect(iTitulo, lessThan(iOutro));
  }

  for (final MapEntry(key: nomeDoTema, value: brilho) in temas.entries) {
    group('no tema $nomeDoTema', () {
      testWidgets('seção de texto: o título é um cabeçalho só dele', (
        tester,
      ) async {
        final semantica = tester.ensureSemantics();
        await montar(
          tester,
          brilho,
          const TabernaculoSecaoDeTexto(
            titulo: 'Seus dados',
            texto: 'Guardamos só o que o app precisa para funcionar.',
          ),
        );
        conferir(
          tester,
          'Seus dados',
          'Guardamos só o que o app precisa para funcionar.',
        );
        semantica.dispose();
      });

      testWidgets('cartão de dia: o título do dia é um cabeçalho só dele', (
        tester,
      ) async {
        final semantica = tester.ensureSemantics();
        await montar(
          tester,
          brilho,
          TabernaculoCartaoDeDia(
            numero: 5,
            rotulo: 'Gênesis 13 a 15',
            titulo: 'Abraão e Ló',
            descricao: 'A separação e a promessa.',
            itens: const <ItemDoDia>[],
            lido: false,
            aoAlternar: () {},
          ),
        );
        conferir(tester, 'Abraão e Ló', 'A separação e a promessa.');
        semantica.dispose();
      });

      testWidgets('cabeçalho da Hoje: a saudação é um cabeçalho só dela', (
        tester,
      ) async {
        final semantica = tester.ensureSemantics();
        Nuvem.instancia.nomeForcado = 'Maria';
        await montar(
          tester,
          brilho,
          TabernaculoCabecalhoDaHoje(data: DateTime(2026, 11, 25, 9)),
        );
        conferir(tester, 'Bom dia, Maria', '25 de novembro');
        semantica.dispose();
      });

      testWidgets('apoio em crise: o título é um cabeçalho só dele', (
        tester,
      ) async {
        final semantica = tester.ensureSemantics();
        await montar(tester, brilho, const TabernaculoApoioEmCrise());
        conferir(tester, 'Você não está sozinho', 'O CVV atende de graça');
        semantica.dispose();
      });

      testWidgets('leitura de hoje: o título é um cabeçalho só dele', (
        tester,
      ) async {
        final semantica = tester.ensureSemantics();
        final dia = await tester.runAsync(() async {
          await Conteudo.instancia.plano(bissexto: false);
          return Conteudo.instancia.diaDoPlano(DateTime(2026, 3, 1));
        });
        final estado = Estado(await SharedPreferences.getInstance());
        await montar(
          tester,
          brilho,
          TabernaculoCartaoLeituraProgresso(
            dia: dia!,
            estado: estado,
            ano: 2026,
            logado: false,
            verificandoConta: false,
          ),
        );
        conferir(tester, 'Leitura de hoje', dia.rotulo);
        semantica.dispose();
      });
    });
  }
}
