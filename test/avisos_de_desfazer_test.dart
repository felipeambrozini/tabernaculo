import 'package:tabernaculo/dados/conteudo.dart';
import 'package:tabernaculo/dados/estado.dart';
import 'package:tabernaculo/dados/nuvem.dart';
import 'package:tabernaculo/dados/modelos.dart';
import 'package:tabernaculo/dados/personas.dart';
import 'package:tabernaculo/dados/planos.dart';
import 'package:tabernaculo/telas/chat.dart';
import 'package:tabernaculo/widgets/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// O aviso de plano concluído e os avisos com "Desfazer": o cartão da Hoje, o
/// cronograma e o chat.

void main() {
  setUpAll(() => TestWidgetsFlutterBinding.ensureInitialized());
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    // O cronograma só existe com conta.
    Nuvem.instancia.logadoForcado = true;
  });
  tearDown(() {
    Nuvem.instancia.logadoForcado = null;
    Nuvem.instancia.carregandoContaForcado = null;
  });

  Future<Estado> abrir() async => Estado(await SharedPreferences.getInstance());

  group('cartão do plano na Hoje', () {
    Future<(Estado, String)> montar(WidgetTester tester) async {
      final estado = await abrir();
      final plano = await estado.criarPlano(
        titulo: 'Cartas',
        livros: ['2joao', '3joao'],
        dias: 2,
      );
      await estado.alternarLidoNoPlano(plano.id, 1);
      await tester.pumpWidget(
        EscopoDoEstado(
          estado: estado,
          child: MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: ListenableBuilder(
                  listenable: estado,
                  builder: (_, _) =>
                      TabernaculoPlanosEmAndamento(estado: estado),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      return (estado, plano.id);
    }

    testWidgets('marcar o último dia avisa que o plano foi concluído', (
      tester,
    ) async {
      final (estado, id) = await montar(tester);
      expect(find.byType(TabernaculoBotaoDeLido), findsOneWidget);
      expect(find.text('Você concluiu o plano Cartas'), findsNothing);

      await tester.tap(find.byType(TabernaculoBotaoDeLido));
      await tester.pump();
      await tester.pump();

      expect(estado.foiLidoNoPlano(id, 2), isTrue);
      // O plano deixou de estar em andamento e o cartão saiu da tela, mas o
      // aviso continua.
      expect(find.byType(TabernaculoBotaoDeLido), findsNothing);
      expect(find.text('Você concluiu o plano Cartas'), findsOneWidget);
      await tester.pump(const Duration(seconds: 12));
    });

    testWidgets('concluir pelo teclado deixa o foco na âncora da aba', (
      tester,
    ) async {
      final estado = await abrir();
      final plano = await estado.criarPlano(
        titulo: 'Cartas',
        livros: ['2joao', '3joao'],
        dias: 2,
      );
      await estado.alternarLidoNoPlano(plano.id, 1);
      await tester.pumpWidget(
        EscopoDoEstado(
          estado: estado,
          child: MaterialApp(
            home: TabernaculoAncoraDeFoco(
              child: Scaffold(
                body: SingleChildScrollView(
                  child: ListenableBuilder(
                    listenable: estado,
                    builder: (_, _) =>
                        TabernaculoPlanosEmAndamento(estado: estado),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      // O foco no botão de marcar, como o Tab o deixaria, e Enter.
      final botao = find.descendant(
        of: find.byType(TabernaculoBotaoDeLido),
        matching: find.byType(TextButton),
      );
      final no = Focus.of(tester.element(find.text('Marcar como lido')));
      no.requestFocus();
      await tester.pump();
      expect(no.hasPrimaryFocus, isTrue);
      tester.widget<TextButton>(botao).onPressed!();
      await tester.pump();
      await tester.pump();

      expect(find.byType(TabernaculoBotaoDeLido), findsNothing);
      expect(FocusManager.instance.primaryFocus, isA<NoDeAncoraDeFoco>());
      await tester.pump(const Duration(seconds: 12));
    });

    testWidgets('plano ainda em andamento não mostra o cartão nem o aviso', (
      tester,
    ) async {
      final estado = await abrir();
      await estado.criarPlano(
        titulo: 'Parado',
        livros: ['2joao', '3joao'],
        dias: 2,
      );
      await tester.pumpWidget(
        EscopoDoEstado(
          estado: estado,
          child: MaterialApp(
            home: Scaffold(body: TabernaculoPlanosEmAndamento(estado: estado)),
          ),
        ),
      );
      await tester.pump();
      expect(find.byType(TabernaculoBotaoDeLido), findsNothing);
      expect(find.text('Você concluiu o plano Parado'), findsNothing);
    });
  });

  group('dia marcado pelo cartão do plano na Hoje', () {
    // Três dias, o primeiro já lido: o próximo a marcar é o 2, e o plano
    // continua em andamento depois dele (o cartão não sai da Hoje).
    Future<(Estado, PlanoDoUsuario)> montar(WidgetTester tester) async {
      final estado = await abrir();
      final plano = await estado.criarPlano(
        titulo: 'Cartas',
        livros: ['1joao', '2joao', '3joao'],
        dias: 3,
      );
      expect(plano.diasDoPlano, hasLength(3));
      await estado.alternarLidoNoPlano(plano.id, 1);
      await tester.pumpWidget(
        EscopoDoEstado(
          estado: estado,
          child: MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: ListenableBuilder(
                  listenable: estado,
                  builder: (_, _) =>
                      TabernaculoPlanosEmAndamento(estado: estado),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      return (estado, plano);
    }

    testWidgets('o botão de lido mostra o texto "Marcar como lido"', (
      tester,
    ) async {
      await montar(tester);
      expect(
        find.descendant(
          of: find.byType(TabernaculoBotaoDeLido),
          matching: find.text('Marcar como lido'),
        ),
        findsOneWidget,
      );
      expect(find.text('Dia lido'), findsNothing);
    });

    testWidgets('tocar marca o dia 2 com aviso e Desfazer, que o desmarca', (
      tester,
    ) async {
      final (estado, plano) = await montar(tester);
      expect(estado.foiLidoNoPlano(plano.id, 2), isFalse);

      await tester.tap(find.byType(TabernaculoBotaoDeLido));
      await tester.pump();
      await tester.pump();

      expect(estado.foiLidoNoPlano(plano.id, 2), isTrue);
      expect(find.text('Dia 2 de Cartas marcado como lido'), findsOneWidget);
      expect(find.text('Desfazer'), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text('Desfazer'));
      await tester.pump();
      await tester.pump();

      expect(estado.foiLidoNoPlano(plano.id, 2), isFalse);
      // O dia 1 continua como estava.
      expect(estado.foiLidoNoPlano(plano.id, 1), isTrue);
      // Consome os 8 s do aviso.
      await tester.pump(const Duration(seconds: 9));
    });

    testWidgets('sem conta, tocar não marca nem avisa', (tester) async {
      final (estado, plano) = await montar(tester);
      Nuvem.instancia.logadoForcado = false;

      await tester.tap(find.byType(TabernaculoBotaoDeLido));
      await tester.pump();
      await tester.pump();

      expect(estado.foiLidoNoPlano(plano.id, 2), isFalse);
      expect(find.text('Dia 2 de Cartas marcado como lido'), findsNothing);
      expect(find.text('Desfazer'), findsNothing);
      await tester.pump(const Duration(seconds: 9));
    });
  });

  group('leitura de hoje enquanto a conta é verificada', () {
    testWidgets('mostra as faixas e deixa o botão de marcar sem toque', (
      tester,
    ) async {
      await tester.runAsync(() async {
        await Conteudo.instancia.plano(bissexto: false);
        await Conteudo.instancia.diaDoPlano(DateTime(2026, 3, 1));
      });
      Nuvem.instancia.logadoForcado = false;
      Nuvem.instancia.carregandoContaForcado = true;
      final estado = await abrir();

      await tester.pumpWidget(
        EscopoDoEstado(
          estado: estado,
          child: MaterialApp(
            home: Scaffold(
              body: TabernaculoLeituraDeHoje(data: DateTime(2026, 3, 1)),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(TabernaculoBotaoDeFaixa), findsWidgets);
      expect(find.text('Marcar como lido').hitTestable(), findsNothing);
    });
  });

  group('TabernaculoBoasVindasDialogo no plano do link', () {
    Future<List<bool?>> abrirDialogo(
      WidgetTester tester, {
      required bool noPlanoDoLink,
    }) async {
      final resultados = <bool?>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async => resultados.add(
                  await showDialog<bool>(
                    context: context,
                    builder: (_) => TabernaculoBoasVindasDialogo(
                      noPlanoDoLink: noPlanoDoLink,
                    ),
                  ),
                ),
                child: const Text('Abrir'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Abrir'));
      await tester.pumpAndSettle();
      return resultados;
    }

    testWidgets('só tem o "Entendi", que fecha devolvendo false', (
      tester,
    ) async {
      final resultados = await abrirDialogo(tester, noPlanoDoLink: true);
      expect(find.text('Entendi'), findsOneWidget);
      expect(find.text('Ver o plano'), findsNothing);
      expect(find.text('Depois'), findsNothing);

      await tester.tap(find.text('Entendi'));
      await tester.pumpAndSettle();

      expect(resultados, [false]);
      expect(find.byType(TabernaculoBoasVindasDialogo), findsNothing);
    });

    testWidgets('fora do plano do link, oferece "Depois" e "Ver o plano"', (
      tester,
    ) async {
      final resultados = await abrirDialogo(tester, noPlanoDoLink: false);
      expect(find.text('Entendi'), findsNothing);
      expect(find.text('Depois'), findsOneWidget);

      await tester.tap(find.text('Ver o plano'));
      await tester.pumpAndSettle();

      expect(resultados, [true]);
    });
  });

  group('aba dos meus planos da Biblioteca', () {
    Future<void> mostrar(WidgetTester tester, Estado estado) async {
      await tester.pumpWidget(
        EscopoDoEstado(
          estado: estado,
          child: const MaterialApp(
            home: Scaffold(
              body: TabernaculoAbaDosMeusPlanos(
                origem: OrigemDoPlano.biblioteca,
              ),
            ),
          ),
        ),
      );
      await tester.pump();
    }

    testWidgets('logado e sem planos, diz que ainda não há nenhum', (
      tester,
    ) async {
      final estado = await abrir();
      await mostrar(tester, estado);

      expect(
        find.text(
          'Nenhum plano ainda: toque em Criar plano para escolher os livros',
        ),
        findsOneWidget,
      );
      expect(
        find.text('Os planos concluídos ficam no seu perfil'),
        findsNothing,
      );
    });

    testWidgets('um plano da Bíblia não conta como plano da Biblioteca', (
      tester,
    ) async {
      final estado = await abrir();
      await estado.criarPlano(
        titulo: 'Cartas',
        livros: ['2joao', '3joao'],
        dias: 2,
      );
      await mostrar(tester, estado);

      expect(find.text('Cartas'), findsNothing);
      expect(
        find.text(
          'Nenhum plano ainda: toque em Criar plano para escolher os livros',
        ),
        findsOneWidget,
      );
    });

    testWidgets('com todos os planos concluídos, manda para o perfil', (
      tester,
    ) async {
      final estado = await abrir();
      final plano = await estado.criarPlano(
        titulo: 'Cartas',
        livros: ['somente_pela_graca'],
        dias: 2,
        origem: OrigemDoPlano.biblioteca,
      );
      for (final dia in plano.diasDoPlano) {
        await estado.alternarLidoNoPlano(plano.id, dia.numero);
      }
      expect(estado.planoEstaConcluido(plano), isTrue);
      await mostrar(tester, estado);

      expect(
        find.text('Os planos concluídos ficam no seu perfil'),
        findsOneWidget,
      );
      expect(find.textContaining('Nenhum plano ainda'), findsNothing);
    });
  });

  group('aba do cronograma', () {
    testWidgets('tocar marca o dia com Desfazer, e o Desfazer desmarca', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.runAsync(() => Conteudo.instancia.plano(bissexto: false));
      final estado = await abrir();
      final hoje = DateTime(2026, 3, 1);
      final chave = Estado.chaveDeLeitura(2026, '01-03');

      await tester.pumpWidget(
        EscopoDoEstado(
          estado: estado,
          child: MaterialApp(
            home: Scaffold(body: TabernaculoAbaDoCronograma(hoje: hoje)),
          ),
        ),
      );
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await tester.pump();
      await tester.pump();
      expect(estado.foiLido(chave), isFalse);

      await tester.tap(find.text('Marcar como lido').first);
      await tester.pump();
      await tester.pump();

      expect(estado.foiLido(chave), isTrue);
      expect(find.text('Dia marcado como lido'), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text('Desfazer'));
      await tester.pump();

      expect(estado.foiLido(chave), isFalse);
      await tester.pump(const Duration(seconds: 12));
    });
  });

  group('apagar a conversa pelo chat', () {
    testWidgets('mostra "Conversa apagada" e o Desfazer restaura', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({'maior_de_idade': true});
      final estado = await abrir();
      final conversa = await estado.novaConversa(
        personaSpurgeon.id,
        titulo: 'O que é fé?',
      );
      await estado.registrarMensagem(
        personaSpurgeon.id,
        conversa.id,
        Mensagem(
          id: 'm1',
          papel: Mensagem.papelUsuario,
          texto: 'O que é fé?',
          momento: 1,
        ),
      );
      await estado.registrarMensagem(
        personaSpurgeon.id,
        conversa.id,
        Mensagem(
          id: 'm2',
          papel: Mensagem.papelAssistente,
          texto: 'Fé é a certeza das coisas.',
          momento: 2,
        ),
      );

      await tester.pumpWidget(
        EscopoDoEstado(
          estado: estado,
          child: MaterialApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => TelaChat(
                        persona: personaSpurgeon,
                        conversaId: conversa.id,
                      ),
                    ),
                  ),
                  child: const Text('Abrir chat'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Abrir chat'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump();

      await tester.tap(find.byTooltip('Apagar esta conversa'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text('Apagar'));
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));

      expect(estado.conversasDe(personaSpurgeon.id), isEmpty);
      // O chat saiu da tela e o aviso ficou na de baixo.
      expect(find.byType(TelaChat), findsNothing);
      expect(find.text('Conversa apagada'), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text('Desfazer'));
      await tester.pump();
      await tester.pump();

      final restauradas = estado.conversasDe(personaSpurgeon.id);
      expect(restauradas.map((c) => c.id), [conversa.id]);
      expect(estado.mensagensDe(personaSpurgeon.id, conversa.id), hasLength(2));
      await tester.pump(const Duration(seconds: 12));
    });
  });
}
