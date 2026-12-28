import 'dart:async';

import 'package:tabernaculo/dados/canon.dart';
import 'package:tabernaculo/funcoes/aviso.dart';
import 'package:tabernaculo/funcoes/dialogos.dart';
import 'package:tabernaculo/widgets/widgets.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('TabernaculoLarguraDeLeitura', () {
    testWidgets('numa janela larga, centraliza e limita a largura do conteúdo', (
      tester,
    ) async {
      // Simula uma janela bem mais larga que o limite de leitura.
      tester.view.physicalSize = const Size(1200, 600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      const chave = Key('conteudo');
      await tester.pumpWidget(
        const MaterialApp(
          home: TabernaculoLarguraDeLeitura(
            maxWidth: 720,
            child: ColoredBox(
              key: chave,
              color: Colors.red,
              child: SizedBox.expand(),
            ),
          ),
        ),
      );

      expect(tester.getSize(find.byKey(chave)).width, 720);
      // Centralizado: a mesma folga (240) sobra de cada lado dos 1200 disponíveis.
      expect(tester.getTopLeft(find.byKey(chave)).dx, 240);
    });

    testWidgets(
      'numa janela estreita, como no celular, não encolhe o conteúdo',
      (tester) async {
        tester.view.physicalSize = const Size(400, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        const chave = Key('conteudo');
        await tester.pumpWidget(
          const MaterialApp(
            home: TabernaculoLarguraDeLeitura(
              maxWidth: 720,
              child: ColoredBox(
                key: chave,
                color: Colors.red,
                child: SizedBox.expand(),
              ),
            ),
          ),
        );

        expect(tester.getSize(find.byKey(chave)).width, 400);
        expect(tester.getTopLeft(find.byKey(chave)).dx, 0);
      },
    );
  });

  group('confirmarRemocao', () {
    Widget appComBotao(
      void Function(bool) aoConfirmar, {
      bool comNota = false,
    }) {
      return MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              aoConfirmar(
                await confirmarRemocao(
                  context,
                  referencia: 'Gênesis 1:1',
                  comNota: comNota,
                ),
              );
            },
            child: const Text('abrir'),
          ),
        ),
      );
    }

    testWidgets('cancelar não remove', (tester) async {
      bool? resultado;
      await tester.pumpWidget(appComBotao((r) => resultado = r));
      await tester.tap(find.text('abrir'));
      await tester.pumpAndSettle();

      expect(find.text('Remover dos favoritos?'), findsOneWidget);
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();

      expect(resultado, isFalse);
    });

    testWidgets('confirmar remove, e o aviso muda quando há anotação', (
      tester,
    ) async {
      bool? resultado;
      await tester.pumpWidget(appComBotao((r) => resultado = r, comNota: true));
      await tester.tap(find.text('abrir'));
      await tester.pumpAndSettle();

      expect(find.textContaining('a anotação serão removidos'), findsOneWidget);
      await tester.tap(find.text('Remover'));
      await tester.pumpAndSettle();

      expect(resultado, isTrue);
    });
  });

  group('alvos de toque', () {
    testWidgets('o cartão de referência tem 48 dp de altura', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TabernaculoCartaoDeReferencia(
              referencia: (livroPorSlug('genesis')!, 1, 1, 1),
            ),
          ),
        ),
      );

      expect(
        tester.getSize(find.byType(TabernaculoCartaoDeReferencia)).height,
        greaterThanOrEqualTo(48),
      );
    });
  });

  group('TabernaculoAvisoDeErro', () {
    testWidgets('oferece Tentar de novo e chama', (tester) async {
      var tentativas = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TabernaculoAvisoDeErro(aoTentarDeNovo: () => tentativas++),
          ),
        ),
      );

      await tester.tap(find.text('Tentar de novo'));
      expect(tentativas, 1);
    });
  });

  group('TabernaculoLivrosEscolhidos', () {
    const seteLivros = [
      'genesis',
      'exodo',
      'levitico',
      'numeros',
      'deuteronomio',
      'josue',
      'juizes',
    ];

    Widget appComLivros(List<String> livros) {
      return MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => TabernaculoLivrosEscolhidos(
              livros: livros,
              aoRemover: (slug) => setState(() => livros.remove(slug)),
              aoRestaurar: (slugs, indice) => setState(() {
                var ponto = indice;
                if (ponto < 0) ponto = 0;
                if (ponto > livros.length) ponto = livros.length;
                for (final slug in slugs) {
                  if (!livros.contains(slug)) {
                    livros.insert(ponto, slug);
                    ponto++;
                  }
                }
              }),
            ),
          ),
        ),
      );
    }

    testWidgets('com 7+ livros, colapsa no resumo e expande em Ver todos', (
      tester,
    ) async {
      await tester.pumpWidget(appComLivros([...seteLivros]));
      await tester.pumpAndSettle();

      expect(find.text('7 livros: Gênesis…Juízes'), findsOneWidget);
      expect(find.text('Ver todos (7)'), findsOneWidget);
      expect(find.text('7 · Juízes'), findsNothing);

      await tester.tap(find.text('Ver todos (7)'));
      await tester.pumpAndSettle();

      expect(find.text('7 · Juízes'), findsOneWidget);
      expect(find.text('Ver menos'), findsOneWidget);
    });

    testWidgets('remover um chip mostra Desfazer, que recoloca no ponto', (
      tester,
    ) async {
      await tester.pumpWidget(appComLivros(['genesis', 'exodo']));
      await tester.pumpAndSettle();

      // O excluir do chip é só-ícone: pega pelo nome acessível, que é o
      // que o leitor de tela anuncia.
      await tester.tap(find.byTooltip('Delete').first);
      await tester.pumpAndSettle();

      expect(find.text('Gênesis removido'), findsOneWidget);
      await tester.tap(find.text('Desfazer'));
      await tester.pumpAndSettle();

      expect(find.text('1 · Gênesis'), findsOneWidget);
      expect(find.text('2 · Êxodo'), findsOneWidget);
      // O aviso sai por `mostrarAviso`, que fecha sozinho num timer próprio.
      await tester.pump(duracaoDeAviso);
    });

    testWidgets('Limpar tira todos e o Desfazer traz de volta', (tester) async {
      await tester.pumpWidget(appComLivros(['genesis', 'exodo']));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Limpar'));
      await tester.pumpAndSettle();

      expect(find.text('2 livros removidos'), findsOneWidget);
      await tester.tap(find.text('Desfazer'));
      await tester.pumpAndSettle();

      expect(find.text('1 · Gênesis'), findsOneWidget);
      expect(find.text('2 · Êxodo'), findsOneWidget);
      await tester.pump(duracaoDeAviso);
    });
  });

  group('mostrarAviso com ação', () {
    late ScaffoldMessengerState mensageiro;
    final navegador = GlobalKey<NavigatorState>();

    Future<void> montar(WidgetTester tester, {required bool leitor}) async {
      await tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(accessibleNavigation: leitor),
          child: MaterialApp(
            navigatorKey: navegador,
            navigatorObservers: [ObservadorDoAviso()],
            home: Scaffold(
              body: Builder(
                builder: (context) {
                  mensageiro = ScaffoldMessenger.of(context);
                  return const SizedBox();
                },
              ),
            ),
          ),
        ),
      );
    }

    void mostrar() => mostrarAvisoNo(
      mensageiro,
      'Dia 2 de Cartas marcado como lido',
      rotuloDeAcao: 'Desfazer',
      aoAgir: () {},
      duracao: duracaoDeAvisoAutomatico,
    );

    testWidgets('sem leitor de tela, fecha sozinho depois da duração', (
      tester,
    ) async {
      await montar(tester, leitor: false);
      mostrar();
      await tester.pumpAndSettle();
      expect(find.text('Desfazer'), findsOneWidget);
      expect(find.byIcon(Icons.close), findsNothing);

      await tester.pump(duracaoDeAvisoAutomatico);
      await tester.pumpAndSettle();
      expect(find.text('Desfazer'), findsNothing);
    });

    testWidgets('com leitor de tela, fica até a pessoa fechar no X', (
      tester,
    ) async {
      await montar(tester, leitor: true);
      mostrar();
      await tester.pumpAndSettle();

      // Bem depois dos 8 s, o Desfazer continua ao alcance do leitor.
      await tester.pump(const Duration(minutes: 1));
      await tester.pumpAndSettle();
      expect(find.text('Desfazer'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();
      expect(find.text('Desfazer'), findsNothing);
    });

    testWidgets('com leitor de tela, abrir outra tela fecha o aviso', (
      tester,
    ) async {
      await montar(tester, leitor: true);
      mostrar();
      await tester.pumpAndSettle();

      // Um diálogo por cima não leva o aviso: o Desfazer ainda vale.
      unawaited(
        showDialog<void>(
          context: navegador.currentContext!,
          builder: (_) => const AlertDialog(content: Text('Diálogo')),
        ),
      );
      await tester.pumpAndSettle();
      navegador.currentState!.pop();
      await tester.pumpAndSettle();
      expect(find.text('Desfazer'), findsOneWidget);

      // Uma tela inteira, sim: o Desfazer não diria respeito a ela.
      unawaited(
        navegador.currentState!.push(
          MaterialPageRoute<void>(
            builder: (_) => const Scaffold(body: Text('Outra tela')),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Desfazer'), findsNothing);
    });

    testWidgets('com leitor de tela, aviso sem ação ainda fecha sozinho', (
      tester,
    ) async {
      await montar(tester, leitor: true);
      mostrarAvisoNo(mensageiro, 'Link copiado');
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.close), findsNothing);

      await tester.pump(duracaoDeAviso);
      await tester.pumpAndSettle();
      expect(find.text('Link copiado'), findsNothing);
    });
  });

  group('TabernaculoBotaoDeLido', () {
    for (final lido in [false, true]) {
      testWidgets('anuncia o estado ${lido ? 'lido' : 'não lido'} junto do '
          'texto visível', (tester) async {
        final semantica = tester.ensureSemantics();
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Center(
                child: TabernaculoBotaoDeLido(
                  lido: lido,
                  rotulo: 'Gênesis 1',
                  aoAlternar: () {},
                ),
              ),
            ),
          ),
        );

        final texto = lido ? 'Dia lido' : 'Marcar como lido';
        // Um nó só: o texto visível vem primeiro (controle por voz), o
        // tooltip diz qual dia, e o estado marcado diz se está lido.
        expect(
          tester.getSemantics(find.text(texto)),
          isSemantics(
            label: texto,
            tooltip: lido
                ? 'Desmarcar Gênesis 1'
                : 'Marcar Gênesis 1 como lido',
            isButton: true,
            hasTapAction: true,
            hasCheckedState: true,
            isChecked: lido,
          ),
        );
        semantica.dispose();
      });
    }
  });
}
