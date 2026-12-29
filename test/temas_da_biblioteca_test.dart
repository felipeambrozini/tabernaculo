import 'package:tabernaculo/dados/biblioteca.dart';
import 'package:tabernaculo/dados/estado.dart';
import 'package:tabernaculo/dados/modelos.dart';
import 'package:tabernaculo/dados/recursos.dart';
import 'package:tabernaculo/dados/temas_da_biblioteca.dart';
import 'package:tabernaculo/estilo/tema.dart';
import 'package:tabernaculo/telas/biblioteca.dart';
import 'package:tabernaculo/widgets/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// O mapa de temas da Biblioteca e o filtro por tema da estante, com as
/// diretrizes de acessibilidade do `flutter_test` nos dois temas do app.

/// Livros com tema que ainda estão sendo traduzidos e por isso não estão em
/// `obrasDaBiblioteca`. Ao entrar na estante, saem daqui.
const _emTraducao = {
  'memorias_de_stambourne',
  'mensagens_a_multidao',
  'conselhos_aos_obreiros_cristaos',
};

const _temas = {'claro': Brightness.light, 'escuro': Brightness.dark};

final _diretrizes = <String, AccessibilityGuideline>{
  'o alvo de toque de 48 dp': androidTapTargetGuideline,
  'o rótulo em todo alvo de toque': labeledTapTargetGuideline,
  'o contraste de texto': textContrastGuideline,
};

void main() {
  group('temaDaObra', () {
    test('todo livro da estante tem tema', () {
      final semTema = [
        for (final obra in obrasDaBiblioteca)
          if (!temaDaObra.containsKey(obra.slug)) obra.slug,
      ];
      expect(semTema, isEmpty, reason: 'ponha o tema em temaDaObra');
    });

    test('todo slug do mapa é de um livro da estante ou em tradução', () {
      // Pega o erro de digitação num slug, que deixaria o livro sem tema sem
      // ninguém notar.
      final naEstante = {for (final obra in obrasDaBiblioteca) obra.slug};
      final soltos = temaDaObra.keys.where(
        (slug) => !naEstante.contains(slug) && !_emTraducao.contains(slug),
      );
      expect(soltos, isEmpty);
    });

    test('obrasDoTema mantém a ordem da estante', () {
      expect(obrasDoTema(null), obrasDaBiblioteca);
      final puritanos = obrasDoTema(TemaDaBiblioteca.puritanos);
      expect(puritanos, isNotEmpty);
      expect(
        puritanos,
        obrasDaBiblioteca
            .where((o) => temaDaObra[o.slug] == TemaDaBiblioteca.puritanos)
            .toList(),
      );
    });

    test('a folha só oferece tema com livro na estante', () {
      for (final tema in temasComObras) {
        expect(obrasDoTema(tema), isNotEmpty, reason: tema.nome);
      }
    });

    test('com a dividida, o tema Sermões sai da folha de Livros', () {
      // Todas as obras do tema Sermões moram na seção Sermões: na folha
      // do funil, que é da seção Livros, o tema abriria uma estante vazia.
      expect(
        temasDaFolha(dividida: true),
        isNot(contains(TemaDaBiblioteca.sermoes)),
      );
      expect(temasComObras, temasDaFolha(dividida: true));
      for (final tema in temasDaFolha(dividida: true)) {
        expect(
          obrasDaBiblioteca.any(
            (o) =>
                temaDaObra[o.slug] == tema &&
                o.secaoEfetiva == SecaoDaBiblioteca.livros,
          ),
          isTrue,
          reason: tema.nome,
        );
      }
      // Sem a dividida a estante é uma só, e o tema volta para a folha.
      expect(temasDaFolha(dividida: false), contains(TemaDaBiblioteca.sermoes));
    });
  });

  group('filtro por tema na estante', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      Recursos.bibliotecaForcado = true;
    });
    tearDown(() => Recursos.bibliotecaForcado = null);

    Future<void> montar(WidgetTester tester, Brightness brilho) async {
      tester.view.physicalSize = const Size(400, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final estado = Estado(await SharedPreferences.getInstance());
      await tester.pumpWidget(
        EscopoDoEstado(
          estado: estado,
          child: MaterialApp.router(
            theme: construirTema(brilho: brilho),
            routerConfig: GoRouter(
              initialLocation: '/biblioteca',
              routes: [
                GoRoute(
                  path: '/biblioteca',
                  builder: (_, _) => const TelaBiblioteca(),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    Future<void> escolher(WidgetTester tester, String tema) async {
      await tester.tap(find.byType(TabernaculoBotaoDeTema));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ChoiceChip, tema));
      await tester.pumpAndSettle();
    }

    final puritanos = obrasDoTema(TemaDaBiblioteca.puritanos);

    testWidgets('o funil fica ao lado da busca de Livros, fora da barra '
        'da Biblioteca', (tester) async {
      await montar(tester, Brightness.light);
      final busca = tester.getCenter(find.byType(TabernaculoBusca));
      final filtro = tester.getCenter(find.byType(TabernaculoBotaoDeTema));
      expect(filtro.dx, greaterThan(busca.dx));
      expect(filtro.dy, closeTo(busca.dy, 1));
      expect(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.byType(TabernaculoBotaoDeTema),
        ),
        findsNothing,
      );
    });

    testWidgets('o funil só aparece na seção Livros, e o tema escolhido '
        'não filtra as outras seções', (tester) async {
      await montar(tester, Brightness.light);
      expect(find.byType(TabernaculoBotaoDeTema), findsOneWidget);

      await escolher(tester, 'Puritanos');
      await tester.tap(find.text('Sermões'));
      await tester.pumpAndSettle();
      expect(find.byType(TabernaculoBotaoDeTema), findsNothing);
      // Sem o filtro de Livros, a estante de Sermões abre inteira.
      expect(find.text('Tipos e Emblemas'), findsOneWidget);
      expect(find.text('Puritanos, ${puritanos.length} livros'), findsNothing);

      await tester.tap(find.text('Meus planos'));
      await tester.pumpAndSettle();
      expect(find.byType(TabernaculoBotaoDeTema), findsNothing);

      await tester.tap(find.text('Livros'));
      await tester.pumpAndSettle();
      expect(find.byType(TabernaculoBotaoDeTema), findsOneWidget);
      expect(find.byTooltip('Tema: Puritanos'), findsOneWidget);
    });

    testWidgets('escolher um tema mostra só os livros dele, e Ver todos '
        'volta à estante inteira', (tester) async {
      await montar(tester, Brightness.light);
      await escolher(tester, 'Puritanos');

      expect(
        find.text('Puritanos, ${puritanos.length} livros'),
        findsOneWidget,
      );
      expect(find.byTooltip('Tema: Puritanos'), findsOneWidget);
      expect(
        find.byType(TabernaculoCartaoDaObra),
        findsNWidgets(puritanos.length),
      );
      expect(find.text('Tesouro de Davi'), findsNothing);

      await tester.tap(find.text('Ver todos'));
      await tester.pumpAndSettle();
      expect(find.text('Ver todos'), findsNothing);
      expect(find.byTooltip('Filtrar por tema'), findsOneWidget);
      expect(find.text(obrasDaBiblioteca.first.titulo), findsOneWidget);
    });

    testWidgets('Todos na folha tira o filtro; fechar a folha não mexe nele', (
      tester,
    ) async {
      await montar(tester, Brightness.light);
      await escolher(tester, 'Puritanos');

      // Fechar sem escolher (toque fora da folha) mantém o tema.
      await tester.tap(find.byType(TabernaculoBotaoDeTema));
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(200, 20));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Tema: Puritanos'), findsOneWidget);

      await escolher(tester, 'Todos');
      expect(find.byTooltip('Filtrar por tema'), findsOneWidget);
      expect(find.text('Ver todos'), findsNothing);
    });

    testWidgets('com a Biblioteca desligada no painel, o filtro some', (
      tester,
    ) async {
      Recursos.bibliotecaForcado = false;
      await montar(tester, Brightness.light);
      expect(find.byType(TabernaculoBotaoDeTema), findsNothing);
    });

    for (final MapEntry(key: nomeDoTema, value: brilho) in _temas.entries) {
      for (final MapEntry(key: nomeDaDiretriz, value: diretriz)
          in _diretrizes.entries) {
        testWidgets('no tema $nomeDoTema, com a folha aberta, atende '
            '$nomeDaDiretriz', (tester) async {
          final semantica = tester.ensureSemantics();
          await montar(tester, brilho);
          await tester.tap(find.byType(TabernaculoBotaoDeTema));
          await tester.pumpAndSettle();
          expect(find.text('Filtrar por tema'), findsOneWidget);
          await expectLater(tester, meetsGuideline(diretriz));
          semantica.dispose();
        });

        testWidgets('no tema $nomeDoTema, com um tema escolhido, atende '
            '$nomeDaDiretriz', (tester) async {
          final semantica = tester.ensureSemantics();
          await montar(tester, brilho);
          await escolher(tester, 'Puritanos');
          expect(find.text('Ver todos'), findsOneWidget);
          await expectLater(tester, meetsGuideline(diretriz));
          semantica.dispose();
        });
      }
    }
  });
}
