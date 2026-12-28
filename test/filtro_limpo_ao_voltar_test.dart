import 'package:tabernaculo/dados/estado.dart';
import 'package:tabernaculo/dados/temas_da_biblioteca.dart';
import 'package:tabernaculo/telas/biblioteca.dart';
import 'package:tabernaculo/widgets/widgets.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// O filtro não sobrevive a abrir outra aba: com o shell mantendo a tela
/// viva (Offstage + TickerMode), voltar para a Biblioteca ou para a Bíblia
/// precisa começar sem filtro ativo.
void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('Biblioteca', () {
    Future<void> montar(WidgetTester tester, bool ativa) async {
      final estado = Estado(await SharedPreferences.getInstance());
      await tester.pumpWidget(
        EscopoDoEstado(
          estado: estado,
          child: MaterialApp(
            home: TickerMode(enabled: ativa, child: const TelaBiblioteca()),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    Future<void> escolherTema(WidgetTester tester, String nome) async {
      await tester.tap(find.byTooltip('Filtrar por tema'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ChoiceChip, nome));
      await tester.pumpAndSettle();
    }

    testWidgets('voltar para a aba com o filtro ativo limpa o tema', (
      tester,
    ) async {
      await montar(tester, true);
      await escolherTema(tester, temasComObras.first.nome);
      expect(find.byType(TabernaculoTemaEscolhido), findsOneWidget);

      // Sai da aba (outra aba por cima) e volta.
      await montar(tester, false);
      await montar(tester, true);

      expect(find.byType(TabernaculoTemaEscolhido), findsNothing);
      expect(find.byTooltip('Filtrar por tema'), findsOneWidget);
    });

    testWidgets('sem sair da aba, o tema escolhido continua ativo', (
      tester,
    ) async {
      await montar(tester, true);
      await escolherTema(tester, temasComObras.first.nome);
      expect(find.byType(TabernaculoTemaEscolhido), findsOneWidget);

      // Reconstruir sem desligar o TickerMode não é troca de aba.
      await montar(tester, true);
      expect(find.byType(TabernaculoTemaEscolhido), findsOneWidget);
    });

    testWidgets('voltar para a aba com a busca ativa limpa a busca', (
      tester,
    ) async {
      await montar(tester, true);
      await tester.enterText(find.byType(TextField), 'graça');
      await tester.pumpAndSettle();
      expect(find.byType(TabernaculoCartaoDaObra), findsOneWidget);

      // Sai da aba (outra aba por cima) e volta.
      await montar(tester, false);
      await montar(tester, true);

      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        isEmpty,
      );
      expect(find.byType(TabernaculoCartaoDaObra), findsAtLeastNWidgets(2));
    });

    testWidgets('voltar sem filtro ativo não quebra nada', (tester) async {
      await montar(tester, true);
      await montar(tester, false);
      await montar(tester, true);
      expect(find.byType(TabernaculoTemaEscolhido), findsNothing);
      expect(find.byTooltip('Filtrar por tema'), findsOneWidget);
    });
  });

  group('seletor de livro da Bíblia', () {
    Future<void> montar(WidgetTester tester, bool ativa) async {
      tester.view.physicalSize = const Size(400, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final estado = Estado(await SharedPreferences.getInstance());
      await tester.pumpWidget(
        EscopoDoEstado(
          estado: estado,
          child: MaterialApp(
            home: TickerMode(
              enabled: ativa,
              child: const Scaffold(
                // Um livro que não existe abre direto na lista de livros.
                body: TabernaculoSeletorDeLivro(livroAtual: 'livro-x'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    Finder livro(String nome) =>
        find.widgetWithText(ChoiceChip, nome, skipOffstage: false);

    bool grupoEscolhido(WidgetTester tester, String nome) => tester
        .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, nome))
        .selected;

    testWidgets('voltar para a aba com o filtro ativo limpa grupo e busca', (
      tester,
    ) async {
      await montar(tester, true);

      final chip = find.widgetWithText(ChoiceChip, 'Profetas Menores');
      await tester.ensureVisible(chip);
      await tester.pumpAndSettle();
      await tester.tap(chip);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Miqueias');
      await tester.pumpAndSettle();

      expect(grupoEscolhido(tester, 'Profetas Menores'), isTrue);
      expect(livro('Gênesis'), findsNothing);

      // Sai da aba (outra aba por cima) e volta: a folha continua na pilha
      // da aba, mas o filtro volta a zero.
      await montar(tester, false);
      await montar(tester, true);

      expect(grupoEscolhido(tester, 'Todos'), isTrue);
      expect(grupoEscolhido(tester, 'Profetas Menores'), isFalse);
      expect(livro('Gênesis'), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        isEmpty,
      );
    });

    testWidgets('sem sair da aba, o grupo escolhido continua ativo', (
      tester,
    ) async {
      await montar(tester, true);

      final chip = find.widgetWithText(ChoiceChip, 'Profetas Menores');
      await tester.ensureVisible(chip);
      await tester.pumpAndSettle();
      await tester.tap(chip);
      await tester.pumpAndSettle();

      // Reconstruir sem desligar o TickerMode não é troca de aba.
      await montar(tester, true);
      expect(grupoEscolhido(tester, 'Profetas Menores'), isTrue);
      expect(livro('Gênesis'), findsNothing);
    });

    testWidgets('voltar sem filtro ativo não quebra nada', (tester) async {
      await montar(tester, true);
      await montar(tester, false);
      await montar(tester, true);
      expect(grupoEscolhido(tester, 'Todos'), isTrue);
      expect(livro('Gênesis'), findsOneWidget);
    });
  });
}
