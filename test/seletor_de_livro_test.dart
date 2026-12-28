import 'package:tabernaculo/dados/audio_offline.dart';
import 'package:tabernaculo/dados/estado.dart';
import 'package:tabernaculo/dados/recursos.dart';
import 'package:tabernaculo/dados/voz.dart';
import 'package:tabernaculo/estilo/tema.dart';
import 'package:tabernaculo/widgets/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// O botão de baixar o áudio na grade de capítulos do seletor da Bíblia, nos
/// dois temas, com as diretrizes de acessibilidade do `flutter_test`.

const _temas = {'claro': Brightness.light, 'escuro': Brightness.dark};

final _diretrizes = <String, AccessibilityGuideline>{
  'o alvo de toque de 48 dp': androidTapTargetGuideline,
  'o rótulo em todo alvo de toque': labeledTapTargetGuideline,
  'o contraste de texto': textContrastGuideline,
};

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    Recursos.ouvirTextosForcado = true;
    AudioOffline.temOfflineParaTeste = (_) => false;
  });
  tearDown(() {
    Recursos.ouvirTextosForcado = null;
    Voz.baseUrlForTest = null;
    Voz.disponibilidadeRemotaParaTeste = null;
    AudioOffline.temOfflineParaTeste = null;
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
        child: MaterialApp(
          theme: construirTema(brilho: brilho),
          home: const Scaffold(
            body: TabernaculoSeletorDeLivro(
              livroAtual: 'joao',
              capituloAtual: 3,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('TabernaculoSeletorDeLivro e o áudio do livro', () {
    testWidgets('com o áudio disponível, mostra "Baixar o áudio"', (
      tester,
    ) async {
      Voz.baseUrlForTest = 'https://test.audio';
      await montar(tester, Brightness.light);
      expect(find.textContaining('Baixar o áudio'), findsOneWidget);
    });

    testWidgets('sem áudio no Storage, não mostra o botão', (tester) async {
      await montar(tester, Brightness.light);
      expect(find.textContaining('Baixar o áudio'), findsNothing);
    });

    testWidgets('com o Ouvir desligado no painel, não mostra o botão', (
      tester,
    ) async {
      Voz.baseUrlForTest = 'https://test.audio';
      Recursos.ouvirTextosForcado = false;
      await montar(tester, Brightness.light);
      expect(find.textContaining('Baixar o áudio'), findsNothing);
    });

    for (final MapEntry(key: nomeDoTema, value: brilho) in _temas.entries) {
      for (final MapEntry(key: nomeDaDiretriz, value: diretriz)
          in _diretrizes.entries) {
        testWidgets('no tema $nomeDoTema, com o botão visível, atende '
            '$nomeDaDiretriz', (tester) async {
          final semantica = tester.ensureSemantics();
          Voz.baseUrlForTest = 'https://test.audio';
          await montar(tester, brilho);
          expect(find.textContaining('Baixar o áudio'), findsOneWidget);
          await expectLater(tester, meetsGuideline(diretriz));
          semantica.dispose();
        });
      }
    }
  });

  group('TabernaculoSeletorDeLivro e o filtro por grupo', () {
    Future<void> montarNaLista(WidgetTester tester, Brightness brilho) async {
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
            // Um livro que não existe abre direto na lista de livros.
            home: const Scaffold(
              body: TabernaculoSeletorDeLivro(livroAtual: 'livro-x'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    // A fileira de grupos rola de lado: o chip sai da vista antes do toque.
    Future<void> grupo(WidgetTester tester, String nome) async {
      final chip = find.widgetWithText(ChoiceChip, nome);
      await tester.ensureVisible(chip);
      await tester.pumpAndSettle();
      await tester.tap(chip);
      await tester.pumpAndSettle();
    }

    Finder livro(String nome) =>
        find.widgetWithText(ChoiceChip, nome, skipOffstage: false);

    testWidgets('Todos vem escolhido e mostra os dois testamentos', (
      tester,
    ) async {
      await montarNaLista(tester, Brightness.light);
      final todos = tester.widget<ChoiceChip>(
        find.widgetWithText(ChoiceChip, 'Todos'),
      );
      expect(todos.selected, isTrue);
      expect(find.text('Antigo Testamento'), findsOneWidget);
      expect(livro('Gênesis'), findsOneWidget);
    });

    testWidgets('um grupo mostra só os livros dele', (tester) async {
      await montarNaLista(tester, Brightness.light);
      await grupo(tester, 'Profetas Menores');

      expect(find.text('Antigo Testamento'), findsNothing);
      expect(livro('Oseias'), findsOneWidget);
      expect(livro('Malaquias'), findsOneWidget);
      expect(livro('Daniel'), findsNothing);
      expect(livro('Mateus'), findsNothing);
    });

    testWidgets('Atos e Apocalipse têm chip de grupo com nome próprio', (
      tester,
    ) async {
      await montarNaLista(tester, Brightness.light);
      await grupo(tester, 'Histórico (Atos)');
      expect(livro('Atos'), findsOneWidget);
      expect(livro('Romanos'), findsNothing);
    });

    testWidgets('o chip escolhido no fim da fileira fica à vista quando a '
        'lista é refeita', (tester) async {
      await montarNaLista(tester, Brightness.light);
      await grupo(tester, 'Profético (Apocalipse)');
      final chip = find.widgetWithText(ChoiceChip, 'Profético (Apocalipse)');
      expect(tester.widget<ChoiceChip>(chip).selected, isTrue);
      final rect = tester.getRect(chip);
      expect(rect.left, greaterThanOrEqualTo(0));
      expect(rect.right, lessThanOrEqualTo(400));
    });

    testWidgets('a busca procura dentro do grupo e diz como sair dele', (
      tester,
    ) async {
      await montarNaLista(tester, Brightness.light);
      await grupo(tester, 'Evangelhos');

      await tester.enterText(find.byType(TextField), 'jo');
      await tester.pumpAndSettle();
      expect(livro('João'), findsOneWidget);
      expect(livro('Jonas'), findsNothing);

      await tester.enterText(find.byType(TextField), 'romanos');
      await tester.pumpAndSettle();
      expect(
        find.text('Nenhum livro com "romanos" em Evangelhos'),
        findsOneWidget,
      );

      // O botão ao lado do aviso tira o grupo sem caçar o chip Todos.
      await tester.tap(find.text('Buscar na Bíblia inteira'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Todos'))
            .selected,
        isTrue,
      );
      expect(livro('Romanos'), findsOneWidget);
    });

    for (final MapEntry(key: nomeDoTema, value: brilho) in _temas.entries) {
      for (final MapEntry(key: nomeDaDiretriz, value: diretriz)
          in _diretrizes.entries) {
        testWidgets('no tema $nomeDoTema, com um grupo escolhido, atende '
            '$nomeDaDiretriz', (tester) async {
          final semantica = tester.ensureSemantics();
          await montarNaLista(tester, brilho);
          await grupo(tester, 'Epístolas Paulinas');
          await expectLater(tester, meetsGuideline(diretriz));
          semantica.dispose();
        });

        testWidgets('no tema $nomeDoTema, com Todos, atende '
            '$nomeDaDiretriz', (tester) async {
          final semantica = tester.ensureSemantics();
          await montarNaLista(tester, brilho);
          await expectLater(tester, meetsGuideline(diretriz));
          semantica.dispose();
        });
      }
    }
  });
}
