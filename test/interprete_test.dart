import 'dart:convert';
import 'dart:io';

import 'package:tabernaculo/controladores/devocional_controlador.dart';
import 'package:tabernaculo/dados/audio_offline.dart';
import 'package:tabernaculo/dados/canon.dart';
import 'package:tabernaculo/dados/config_admin.dart';
import 'package:tabernaculo/dados/conteudo.dart';
import 'package:tabernaculo/dados/estado.dart';
import 'package:tabernaculo/dados/modelos.dart';
import 'package:tabernaculo/dados/recursos.dart';
import 'package:tabernaculo/dados/voz.dart';
import 'package:tabernaculo/estilo/tema.dart';
import 'package:tabernaculo/funcoes/datas.dart';
import 'package:tabernaculo/funcoes/lembretes_acoes.dart';
import 'package:tabernaculo/telas/devocional.dart';
import 'package:tabernaculo/widgets/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// *O Intérprete*: o asset inteiro, o interruptor dele, os lembretes e os dois
/// blocos da aba Devocional.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final data = DateTime(2026, 1, 1);

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    Recursos.ouvirTextosForcado = false;
    AudioOffline.temOfflineParaTeste = (_) => false;
  });
  tearDown(() {
    AudioOffline.temOfflineParaTeste = null;
    Recursos.ouvirTextosForcado = null;
    Recursos.interpreteForcado = null;
    ConfigAdmin.instancia.redefinirParaTeste();
  });

  group('asset', () {
    test('tem as 732 leituras, com todo versículo na Bíblia do app', () async {
      var leituras = 0;
      for (var i = 0; i < 366; i++) {
        final dia = DateTime(2024, 1, 1 + i);
        for (final periodo in Periodo.values) {
          final onde = '${Conteudo.chaveDoDia(dia)} ${periodo.name}';
          final leitura = await Conteudo.instancia.interprete(dia, periodo);
          expect(leitura, isNotNull, reason: onde);
          leituras++;
          expect(leitura!.titulo.trim(), isNotEmpty, reason: onde);
          for (final bloco in leitura.blocos) {
            expect(bloco.texto.trim(), isNotEmpty, reason: onde);
            expect(bloco.texto, isNot(contains('[[')), reason: onde);
          }
          expect(
            leitura.blocos.where((b) => !b.ehComentario),
            isNotEmpty,
            reason: onde,
          );
          // Toda passagem abre a Bíblia pelo toque.
          for (final passagem in leitura.passagens) {
            expect(
              faixasDaReferencia(passagem),
              hasLength(1),
              reason: '$onde: $passagem',
            );
          }
        }
      }
      expect(leituras, 732);
    });

    test(
      'o texto que o livro imprime noutra forma vence o da Bíblia',
      () async {
        final blocos = [
          for (var i = 0; i < 366; i++)
            for (final periodo in Periodo.values)
              ...(await Conteudo.instancia.interprete(
                DateTime(2024, 1, 1 + i),
                periodo,
              ))!.blocos,
        ];
        final hazael = blocos.singleWhere(
          (b) => b.versiculo == ('2reis', 8, 12),
        );
        expect(hazael.texto, endsWith('o mal que farás aos filhos de Israel.'));
      },
    );

    test('a poesia citada no comentário vem em estrofe', () async {
      final leitura = await Conteudo.instancia.interprete(
        DateTime(2026, 9, 1),
        Periodo.noite,
      );
      expect(
        leitura!.blocos.map((b) => b.texto),
        contains(
          endsWith(
            '\n\n"Fora, desespero; o meu gracioso Senhor me ouve!\n'
            'Ainda que ventos e ondas assaltem a minha quilha,\n'
            'ele a preserva; ele a governa,\n'
            'mesmo quando o barco mais parece balançar.\n'
            'As tempestades são o triunfo da sua arte;\n'
            'bem pode ele fechar os olhos, mas não o coração."',
          ),
        ),
      );
    });
  });

  group('interruptor', () {
    test('ligado para todos, e o painel desliga', () {
      expect(Recursos.interprete, isTrue);
      ConfigAdmin.instancia.definirParaTeste(interpreteAtivo: false);
      expect(Recursos.interprete, isFalse);
    });

    test('os recursos extras não mexem nele e seguem desligados', () {
      expect(Recursos.recursosExtras, isFalse);
      ConfigAdmin.instancia.definirParaTeste(recursosExtrasAtivo: true);
      expect(Recursos.recursosExtras, isTrue);
      ConfigAdmin.instancia.definirParaTeste(interpreteAtivo: false);
      expect(Recursos.interprete, isFalse);
    });

    test('blocos só em Manhã e Noite, e só com ele ligado', () {
      Recursos.interpreteForcado = false;
      expect(temBlocos(Leitura.manha), isFalse);
      Recursos.interpreteForcado = true;
      expect(temBlocos(Leitura.manha), isTrue);
      expect(temBlocos(Leitura.noite), isTrue);
      expect(temBlocos(Leitura.promessas), isFalse);
    });
  });

  group('lembretes', () {
    test('o toque abre o bloco de O Intérprete no período certo', () {
      expect(
        caminhoDoLembrete('interprete_manha'),
        '/devocional/manha?livro=interprete',
      );
      expect(
        caminhoDoLembrete('interprete_noite'),
        '/devocional/noite?livro=interprete',
      );
    });

    test('os outros lembretes abrem o que sempre abriram', () {
      expect(
        caminhoDoLembrete('manha'),
        '/devocional/manha?livro=manha-e-noite',
      );
      expect(
        caminhoDoLembrete('noite'),
        '/devocional/noite?livro=manha-e-noite',
      );
      expect(caminhoDoLembrete('promessas'), '/devocional/promessas');
      expect(caminhoDoLembrete('leitura'), '/plano');
      expect(caminhoDoLembrete('lixo'), isNull);
    });

    test('desligado no painel, o toque cai na Hoje', () {
      ConfigAdmin.instancia.definirParaTeste(interpreteAtivo: false);
      expect(caminhoDoLembrete('interprete_manha'), '/hoje');
      expect(
        caminhoDoLembrete('manha'),
        '/devocional/manha?livro=manha-e-noite',
      );

      ConfigAdmin.instancia.definirParaTeste(
        interpreteAtivo: true,
        manhaAtivo: false,
      );
      expect(caminhoDoLembrete('interprete_manha'), '/hoje');
      expect(
        caminhoDoLembrete('interprete_noite'),
        '/devocional/noite?livro=interprete',
      );
    });

    test('o conteúdo da Function é o do asset, dia a dia', () {
      Map<String, dynamic> ler(String caminho) =>
          json.decode(File(caminho).readAsStringSync()) as Map<String, dynamic>;
      // Um arquivo por dia no dividido, o JSON único na transição: o
      // mapa dia a dia é o mesmo nos dois formatos.
      final indice = File('assets/devocionais/interprete/indice.json');
      final asset = indice.existsSync()
          ? <String, dynamic>{
              for (final cru in ler(indice.path)['dias'] as List)
                (cru as Map<String, dynamic>)['data'] as String: ler(
                  'assets/devocionais/interprete/${cru['arquivo']}',
                ),
            }
          : ler('assets/devocionais/interprete/o_interprete.json');
      final push = ler('functions/src/assets/conteudo-lembretes.json');
      expect(push.keys.toSet(), asset.keys.toSet());
      for (final dia in asset.keys) {
        final leitura = asset[dia] as Map<String, dynamic>;
        final conteudo = push[dia] as Map<String, dynamic>;
        expect(
          (conteudo['im'], conteudo['in']),
          (
            (leitura['manha'] as Map)['referencia'],
            (leitura['noite'] as Map)['referencia'],
          ),
          reason: dia,
        );
      }
    });
  });

  group('endereços', () {
    test('o livro só entra na URL com O Intérprete ligado', () {
      String caminho(Leitura leitura) => DevocionalControlador.caminhoDaLeitura(
        leitura,
        data,
        livro: LivroDoDevocional.interprete,
      );
      Recursos.interpreteForcado = false;
      expect(caminho(Leitura.manha), '/devocional/manha?data=01-01-2026');
      Recursos.interpreteForcado = true;
      expect(
        caminho(Leitura.manha),
        '/devocional/manha?data=01-01-2026&livro=interprete',
      );
      expect(
        caminho(Leitura.promessas),
        '/devocional/promessas?data=01-01-2026',
      );
    });

    test('o link de Compartilhar leva a data e o livro', () {
      final controlador = DevocionalControlador(
        dataInicial: data,
        leituraInicial: Leitura.noite,
      );
      addTearDown(controlador.dispose);
      expect(
        controlador.linkDaLeitura(livro: LivroDoDevocional.interprete),
        '${enderecoDoSite}devocional/noite?data=01-01-2026&livro=interprete',
      );
    });

    test('data sem livro abre Manhã e Noite; sem nada, nenhum bloco', () {
      final comData = DevocionalControlador(dataInicial: data);
      final semNada = DevocionalControlador();
      addTearDown(comData.dispose);
      addTearDown(semNada.dispose);
      expect(comData.livro, LivroDoDevocional.manhaENoite);
      expect(semNada.livro, isNull);
      expect(LivroDoDevocional.doParametro('lixo'), isNull);
    });

    test('o áudio fica em pasta própria, por período', () {
      expect(
        caminhoRelativoParaChave(chaveDeDevocional('interprete_manha', 5, 3)),
        'devocionais/o_interprete/manha/05-03.mp3',
      );
      expect(
        caminhoRelativoParaChave(chaveDeDevocional('manha', 5, 3)),
        'devocionais/manha_e_noite/manha/05-03.mp3',
      );
    });
  });

  /// Lê fora do tempo falso o que as telas vão pedir (ver
  /// `widgets/carrega_uma_vez.dart`).
  Future<void> aquecer(WidgetTester tester) => tester.runAsync(() async {
    await Conteudo.instancia.devocional(data, Periodo.manha);
    await Conteudo.instancia.interprete(data, Periodo.manha);
    for (final livro in ['josue', 'genesis', 'joao']) {
      await Conteudo.instancia.introducao(livro);
    }
  });

  Future<Widget> app(
    GoRouter roteador, [
    Brightness brilho = Brightness.light,
  ]) async => EscopoDoEstado(
    estado: Estado(await SharedPreferences.getInstance()),
    child: MaterialApp.router(
      theme: construirTema(brilho: brilho),
      routerConfig: roteador,
    ),
  );

  GoRouter rotas(String inicial) {
    final roteador = GoRouter(
      initialLocation: inicial,
      routes: [
        for (final leitura in Leitura.values)
          GoRoute(
            path: '/devocional/${leitura.name}',
            pageBuilder: (context, state) => NoTransitionPage(
              key: state.pageKey,
              child: TelaDevocional(
                leituraInicial: leitura,
                dataInicial: dataDoParametro(state.uri.queryParameters['data']),
                livroInicial: LivroDoDevocional.doParametro(
                  state.uri.queryParameters['livro'],
                ),
              ),
            ),
          ),
      ],
    );
    addTearDown(roteador.dispose);
    return roteador;
  }

  void telaAlta(WidgetTester tester) {
    tester.view.physicalSize = const Size(400, 6000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  final cartao = find.byType(TabernaculoCartaoDoInterprete);
  final manhaENoite = find.byType(TabernaculoCartaoDeLeitura);

  group('aba Devocional', () {
    testWidgets('com O Intérprete desligado, a tela é a de sempre', (
      tester,
    ) async {
      telaAlta(tester);
      Recursos.interpreteForcado = false;
      await aquecer(tester);
      await tester.pumpWidget(
        await app(rotas('/devocional/manha?data=01-01-2026&livro=interprete')),
      );
      await tester.pumpAndSettle();
      expect(find.text('O Intérprete'), findsNothing);
      expect(find.byType(TabernaculoSecaoExpansivel), findsNothing);
      expect(manhaENoite, findsOneWidget);
    });

    testWidgets('pela aba, os dois blocos aparecem recolhidos', (tester) async {
      telaAlta(tester);
      Recursos.interpreteForcado = true;
      await aquecer(tester);
      await tester.pumpWidget(await app(rotas('/devocional/manha')));
      await tester.pumpAndSettle();
      expect(find.text('Manhã e Noite'), findsOneWidget);
      expect(find.text('O Intérprete'), findsOneWidget);
      expect(cartao, findsNothing);
      expect(manhaENoite, findsNothing);
    });

    testWidgets('a URL escolhe o bloco, inclusive com a tela já aberta', (
      tester,
    ) async {
      telaAlta(tester);
      Recursos.interpreteForcado = true;
      await aquecer(tester);
      final roteador = rotas(
        '/devocional/manha?data=01-01-2026&livro=interprete',
      );
      await tester.pumpWidget(await app(roteador));
      await tester.pumpAndSettle();
      expect(cartao, findsOneWidget);
      expect(manhaENoite, findsNothing);
      // As introduções dos dois livros do trecho vêm antes do texto.
      expect(find.byType(TabernaculoAberturaDeLivro), findsNWidgets(2));
      expect(find.text('Gênesis 1'), findsOneWidget);
      expect(find.text('João 1'), findsOneWidget);

      roteador.go('/devocional/manha?data=01-01-2026&livro=manha-e-noite');
      await tester.pumpAndSettle();
      expect(cartao, findsNothing);
      expect(manhaENoite, findsOneWidget);
    });

    testWidgets('recolher limpa a URL, e o mesmo link abre o bloco de novo', (
      tester,
    ) async {
      telaAlta(tester);
      Recursos.interpreteForcado = true;
      await aquecer(tester);
      const link = '/devocional/manha?data=01-01-2026&livro=interprete';
      final roteador = rotas(link);
      await tester.pumpWidget(await app(roteador));
      await tester.pumpAndSettle();

      await tester.tap(find.text('O Intérprete'));
      await tester.pumpAndSettle();
      expect(cartao, findsNothing);
      expect(manhaENoite, findsNothing);
      expect(
        roteador.routerDelegate.currentConfiguration.uri.toString(),
        '/devocional/manha?data=01-01-2026',
      );

      roteador.go(link);
      await tester.pumpAndSettle();
      expect(cartao, findsOneWidget);
    });

    testWidgets('abrir o segundo bloco não recolhe o primeiro', (tester) async {
      telaAlta(tester);
      Recursos.interpreteForcado = true;
      await aquecer(tester);
      final roteador = rotas('/devocional/manha?data=01-01-2026');
      await tester.pumpWidget(await app(roteador));
      await tester.pumpAndSettle();
      expect(manhaENoite, findsOneWidget);

      await tester.ensureVisible(find.text('O Intérprete'));
      await tester.tap(find.text('O Intérprete'));
      await tester.pumpAndSettle();
      expect(manhaENoite, findsOneWidget);
      expect(cartao, findsOneWidget);

      // Recolhido o último, vale o outro: a URL (e a troca de dia) segue com
      // o bloco que continua aberto.
      await tester.ensureVisible(find.text('O Intérprete'));
      await tester.tap(find.text('O Intérprete'));
      await tester.pumpAndSettle();
      expect(manhaENoite, findsOneWidget);
      expect(
        roteador.routerDelegate.currentConfiguration.uri.queryParameters,
        containsPair('livro', 'manha-e-noite'),
      );
    });
  });

  group('acessibilidade', () {
    const estrofe =
        '"Mais bênçãos do que podemos dar\nsejam, Senhor, para sempre tuas."';
    const leitura = LeituraDoInterprete(
      titulo: 'No princípio',
      referencia: 'Gênesis 1:1; João 1:1',
      blocos: [
        BlocoDoInterprete(texto: 'Uma introdução.', ehComentario: true),
        BlocoDoInterprete(
          texto: 'Bem o disse Watts:\n\n$estrofe\n\nAssim seja.',
          ehComentario: true,
        ),
        BlocoDoInterprete(
          texto: 'No princípio, Deus criou os céus e a terra.',
          versiculo: ('genesis', 1, 1),
        ),
        BlocoDoInterprete(texto: 'Escritura em tradução própria.'),
        BlocoDoInterprete(
          texto: 'No princípio era o Verbo.',
          versiculo: ('joao', 1, 1),
        ),
      ],
    );

    for (final brilho in Brightness.values) {
      testWidgets('cartões e blocos cumprem as diretrizes (${brilho.name})', (
        tester,
      ) async {
        final semantica = tester.ensureSemantics();
        tester.view.physicalSize = const Size(400, 1800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await aquecer(tester);
        await tester.pumpWidget(
          EscopoDoEstado(
            estado: Estado(await SharedPreferences.getInstance()),
            child: MaterialApp(
              theme: construirTema(brilho: brilho),
              home: Scaffold(
                body: ListView(
                  children: [
                    TabernaculoPreviaDoInterprete(
                      data: data,
                      leitura: Leitura.manha,
                    ),
                    TabernaculoSecaoExpansivel(
                      icone: LivroDoDevocional.interprete.icone,
                      titulo: LivroDoDevocional.interprete.titulo,
                      abertaPorPadrao: true,
                      children: [
                        TabernaculoCartaoDoInterprete(
                          leitura: leitura,
                          nomeDaLeitura: 'O Intérprete, manhã',
                          data: data,
                          vozChave: 'devocional:interprete_manha:01-01',
                          link: 'https://exemplo.test',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        // O cabeçalho diz o período, como o cartão do Manhã e Noite.
        expect(find.text('O Intérprete da manhã'), findsOneWidget);
        expect(find.text('Ler tudo'), findsOneWidget);
        expect(find.text('Compartilhar'), findsOneWidget);
        expect(
          find.bySemanticsLabel(RegExp('Comentário de Spurgeon')),
          findsNWidgets(2),
        );
        // O verso citado sai centralizado, sem deixar o nó do comentário.
        expect(
          tester.widget<Text>(find.text(estrofe)).textAlign,
          TextAlign.center,
        );
        expect(tester.widget<Text>(find.text('Assim seja.')).textAlign, isNull);
        expect(
          find.bySemanticsLabel(
            RegExp('Comentário de Spurgeon.*Watts.*tuas.*Assim', dotAll: true),
          ),
          findsOneWidget,
        );
        // O versículo é um nó só dele: fundido ao cartão, saía longe do
        // comentário que o explica.
        for (final rotulo in [
          '1 No princípio, Deus criou os céus e a terra.',
          'Escritura em tradução própria.',
          '1 No princípio era o Verbo.',
        ]) {
          expect(find.bySemanticsLabel(rotulo), findsOneWidget);
        }
        for (final diretriz in [
          androidTapTargetGuideline,
          labeledTapTargetGuideline,
          textContrastGuideline,
        ]) {
          await expectLater(tester, meetsGuideline(diretriz));
        }
        semantica.dispose();
      });
    }

    testWidgets('com a letra a 200% nada estoura', (tester) async {
      tester.view.physicalSize = const Size(320, 3000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        EscopoDoEstado(
          estado: Estado(await SharedPreferences.getInstance()),
          child: MaterialApp(
            theme: construirTema(brilho: Brightness.light),
            home: MediaQuery(
              data: const MediaQueryData(
                size: Size(320, 3000),
                textScaler: TextScaler.linear(2),
              ),
              child: Scaffold(
                body: SingleChildScrollView(
                  child: TabernaculoCartaoDoInterprete(
                    leitura: leitura,
                    nomeDaLeitura: 'O Intérprete, manhã',
                    data: data,
                    vozChave: 'devocional:interprete_manha:01-01',
                    link: 'https://exemplo.test',
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}
