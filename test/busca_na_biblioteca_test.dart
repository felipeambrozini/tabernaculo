import 'dart:convert';
import 'dart:io';

import 'package:tabernaculo/dados/biblioteca.dart';
import 'package:tabernaculo/dados/busca_na_biblioteca.dart';
import 'package:tabernaculo/dados/canon.dart';
import 'package:tabernaculo/dados/conteudo.dart';
import 'package:tabernaculo/dados/estado.dart';
import 'package:tabernaculo/dados/recursos.dart';
import 'package:tabernaculo/estilo/tema.dart';
import 'package:tabernaculo/telas/biblioteca.dart';
import 'package:tabernaculo/telas/busca.dart';
import 'package:tabernaculo/widgets/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));
  tearDown(() => Recursos.bibliotecaForcado = null);

  Future<List<AchadoDeLivro>> buscar(String termo) async => [
    await for (final lote in buscarNaBiblioteca(termo)) ...lote,
  ];

  // Primeiro, com a memória ainda vazia: os outros testes carregam os livros.
  testWidgets('os livros só são lidos com a aba Biblioteca aberta', (
    tester,
  ) async {
    await tester.runAsync(() async {
      for (final livro in canon) {
        await Conteudo.instancia.capitulo(livro.slug, 1);
      }
      await Conteudo.instancia.buscarDevocionais('promessa');
    });
    final estado = Estado(await SharedPreferences.getInstance());
    await tester.pumpWidget(
      EscopoDoEstado(
        estado: estado,
        child: const MaterialApp(home: TelaBusca()),
      ),
    );
    await tester.enterText(find.byType(TextField), 'Teversham');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(
      obrasDaBiblioteca.where((o) => Biblioteca.instancia.carregado(o.slug)),
      isEmpty,
    );

    await tester.runAsync(() async {
      await tester.tap(find.text('Biblioteca'));
      for (var i = 0; i < 400; i++) {
        await tester.pump(const Duration(milliseconds: 50));
        await Future<void>.delayed(const Duration(milliseconds: 20));
        if (find.byType(TabernaculoEsqueletoDaBiblioteca).evaluate().isEmpty &&
            i > 20) {
          break;
        }
      }
    });
    await tester.pumpAndSettle();
    expect(find.text('Autobiografia'), findsWidgets);
    expect(find.text('O menino-pregador dos Fens'), findsWidgets);
  });

  group('buscarNaBiblioteca', () {
    test('ignora acento e caixa e aponta o parágrafo certo', () async {
      final achados = await buscar('TEVERSHAM');
      expect(achados, isNotEmpty);
      for (final achado in achados) {
        final capitulo = (await Biblioteca.instancia.capitulo(
          achado.slug,
          achado.capitulo - 1,
          guardarEmMemoria: false,
        ))!;
        expect(capitulo.titulo, achado.tituloDoCapitulo);
        expect(
          capitulo.paragrafos[achado.paragrafo - 1],
          contains('Teversham'),
        );
        expect(achado.trecho, contains('Teversham'));
        expect(achado.trecho.length, lessThan(420));
      }
    });

    test('acha o mesmo que a regra da Bíblia no texto normalizado', () async {
      for (final termo in ['coração', 'orfaos', 'pao da vida', 'Jeová-Jiré']) {
        final alvo = Conteudo.normalizar(termo);
        final regra = Conteudo.regexDePalavra(alvo);
        final esperados = <String>[];
        for (final obra in obrasDaBiblioteca) {
          final capitulos = await Biblioteca.instancia.capitulos(obra.slug);
          for (final (c, doIndice) in capitulos!.indexed) {
            final capitulo = doIndice.arquivo == null
                ? doIndice
                : (await Biblioteca.instancia.capitulo(
                    obra.slug,
                    c,
                    guardarEmMemoria: false,
                  ))!;
            for (final (p, texto) in capitulo.paragrafos.indexed) {
              if (esperados.length >= Conteudo.limiteDeBusca) break;
              final corrido = texto.replaceAll('\n', ' ');
              if (regra.hasMatch(Conteudo.normalizar(corrido))) {
                esperados.add('${obra.slug}/${c + 1}/${p + 1}');
              }
            }
          }
        }
        final achados = [
          for (final a in await buscar(termo))
            '${a.slug}/${a.capitulo}/${a.paragrafo}',
        ];
        expect(achados, esperados, reason: termo);
        expect(achados, isNotEmpty, reason: termo);
      }
    });

    test('para no teto e recusa menos de três letras', () async {
      expect(await buscar('Deus'), hasLength(Conteudo.limiteDeBusca));
      expect(await buscar('de'), isEmpty);
    });

    test('um livro que falhou não derruba os outros, mas avisa', () async {
      const quebrado = 'somente_pela_graca';
      for (final obra in obrasDaBiblioteca) {
        await Biblioteca.instancia.capitulos(obra.slug);
      }
      Biblioteca.instancia.esquecer(quebrado);
      final mensageiro =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      // Só o livro quebrado falha: no formato dividido a busca lê o
      // arquivo de cada capítulo, então derrubar o canal inteiro
      // derrubaria a estante toda, e não um livro só. Os outros assets
      // vêm do disco, como o canal de verdade os serve no teste.
      mensageiro.setMockMessageHandler('flutter/assets', (mensagem) async {
        final chave = utf8.decode(
          mensagem!.buffer.asUint8List(
            mensagem.offsetInBytes,
            mensagem.lengthInBytes,
          ),
        );
        if (chave.contains(quebrado)) return null;
        final arquivo = File(chave);
        if (!arquivo.existsSync()) return null;
        return ByteData.sublistView(arquivo.readAsBytesSync());
      });
      addTearDown(
        () => mensageiro.setMockMessageHandler('flutter/assets', null),
      );
      final achados = <AchadoDeLivro>[];
      Object? erro;
      await buscarNaBiblioteca(
        'Teversham',
      ).handleError((Object e) => erro = e).forEach(achados.addAll);
      expect(achados, isNotEmpty);
      expect(erro, isA<BuscaIncompleta>());

      // A falha não fica guardada: com a rede de volta, o livro abre.
      mensageiro.setMockMessageHandler('flutter/assets', null);
      rootBundle.evict('assets/biblioteca/livros/$quebrado/indice.json');
      rootBundle.evict('assets/biblioteca/livros/$quebrado.json');
      expect(await Biblioteca.instancia.capitulos(quebrado), isNotNull);
    });
  });

  for (final brilho in Brightness.values) {
    testWidgets('a lupa da estante abre a busca na aba dos livros ($brilho)', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final semantica = tester.ensureSemantics();
      final estado = Estado(await SharedPreferences.getInstance());
      await tester.pumpWidget(
        EscopoDoEstado(
          estado: estado,
          child: MaterialApp(
            theme: construirTema(brilho: brilho),
            home: const TelaBiblioteca(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await tester.tap(find.byType(TabernaculoBotaoDeBusca));
      await tester.pumpAndSettle();
      expect(find.byType(TelaBusca), findsOneWidget);
      expect(find.text('Busque nos livros'), findsOneWidget);
      semantica.dispose();
    });
  }

  testWidgets('com a Biblioteca desligada, a busca fica com duas abas', (
    tester,
  ) async {
    Recursos.bibliotecaForcado = false;
    final estado = Estado(await SharedPreferences.getInstance());
    await tester.pumpWidget(
      EscopoDoEstado(
        estado: estado,
        child: const MaterialApp(
          home: TelaBusca(abaInicial: AbaDaBusca.biblioteca),
        ),
      ),
    );
    expect(find.byType(Tab), findsNWidgets(2));
    expect(find.text('Biblioteca'), findsNothing);
  });

  group('a aba', () {
    const achado = AchadoDeLivro(
      slug: 'autobiografia',
      obra: 'Autobiografia',
      capitulo: 19,
      tituloDoCapitulo: 'O menino-pregador dos Fens',
      paragrafo: 3,
      trecho: '... a casinha de colmo em Teversham, onde preguei',
    );

    Future<void> montar(
      WidgetTester tester, {
      Brightness brilho = Brightness.light,
      List<AchadoDeLivro> achados = const [achado],
      bool erro = false,
      List<String>? abertos,
    }) async {
      final roteador = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => Scaffold(
              body: TabernaculoAbaDaBiblioteca(
                termoBuscado: 'Teversham',
                achados: achados,
                buscando: false,
                erro: erro,
                aoTentarDeNovo: () {},
                aoAparecer: () {},
                aoSair: () {},
              ),
            ),
          ),
          GoRoute(
            path: '/consultar/:slug/:n',
            builder: (_, state) {
              abertos?.add(state.uri.toString());
              return const Scaffold();
            },
          ),
        ],
      );
      addTearDown(roteador.dispose);
      await tester.pumpWidget(
        MaterialApp.router(
          theme: construirTema(brilho: brilho),
          routerConfig: roteador,
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('o toque abre o capítulo no parágrafo', (tester) async {
      final abertos = <String>[];
      await montar(tester, abertos: abertos);
      expect(find.text('1 resultado'), findsOneWidget);
      await tester.tap(find.text('Autobiografia'));
      await tester.pumpAndSettle();
      expect(abertos, ['/consultar/autobiografia/19?paragrafo=3']);
    });

    testWidgets('com falha, mantém os achados e oferece tentar de novo', (
      tester,
    ) async {
      await montar(tester, erro: true);
      expect(find.text('Autobiografia'), findsOneWidget);
      expect(find.text('Alguns livros não carregaram'), findsOneWidget);
      await montar(tester, erro: true, achados: const []);
      expect(find.text('Não foi possível carregar'), findsOneWidget);
    });

    for (final brilho in Brightness.values) {
      testWidgets('atende às diretrizes de acessibilidade ($brilho)', (
        tester,
      ) async {
        final semantica = tester.ensureSemantics();
        await montar(tester, brilho: brilho, erro: true);
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        semantica.dispose();
      });
    }
  });
}
