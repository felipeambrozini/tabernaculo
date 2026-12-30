import 'dart:async';

import 'package:tabernaculo/dados/config_admin.dart';
import 'package:tabernaculo/dados/conversador.dart';
import 'package:tabernaculo/dados/estado.dart';
import 'package:tabernaculo/dados/ia.dart';
import 'package:tabernaculo/dados/modelos.dart';
import 'package:tabernaculo/dados/nuvem.dart';
import 'package:tabernaculo/dados/personas.dart';
import 'package:tabernaculo/dados/recursos.dart';
import 'package:tabernaculo/estilo/tema.dart';
import 'package:tabernaculo/funcoes/abrir_whatsapp.dart';
import 'package:tabernaculo/main.dart';
import 'package:tabernaculo/telas/chat.dart';
import 'package:tabernaculo/telas/conversas.dart';
import 'package:tabernaculo/telas/historico.dart';
import 'package:tabernaculo/widgets/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A mensagem grátis de cada persona: quem tem limite, quando ela é gasta, o
/// que a conta guarda e o que as telas mostram.
void main() {
  setUp(
    () => SharedPreferences.setMockInitialValues({
      'maior_de_idade': true,
      'consentimento_da_nuvem': true,
      'boas_vindas_vistas': true,
    }),
  );
  tearDown(() {
    Recursos.conversasForcado = null;
    Recursos.conversasSemLimiteForcado = null;
    Nuvem.instancia.logadoForcado = null;
    Nuvem.instancia.conferirUsoForcado = null;
    numeroDoWhatsappForcado = null;
    ConfigAdmin.instancia.redefinirParaTeste();
  });

  Future<Estado> abrir() async => Estado(await SharedPreferences.getInstance());

  group('UsoDasConversas', () {
    test('o que foi usado sobrevive a reabrir o app', () async {
      final estado = await abrir();
      await estado.usoDasConversas.usarGratis('spurgeon');

      final reaberto = (await abrir()).usoDasConversas;
      expect(reaberto.gratisUsada('spurgeon'), isTrue);
      expect(reaberto.gratisUsada('felipe'), isFalse);
      expect(reaberto.todasUsadas, isFalse);
    });

    test(
      'a fusão soma as usadas e a escolha mais nova do menu vence',
      () async {
        final uso = (await abrir()).usoDasConversas;
        await uso.usarGratis('spurgeon');
        await uso.definirForaDoMenu(true);

        await uso.fundir(
          '{"usadas":["felipe"],"foraDoMenu":false,"foraDoMenuEm":1}',
        );
        expect(uso.todasUsadas, isTrue);
        expect(uso.foraDoMenu, isTrue, reason: 'a da conta é mais velha');

        await uso.fundir(
          '{"usadas":[],"foraDoMenu":false,"foraDoMenuEm":9999999999999}',
        );
        expect(uso.foraDoMenu, isFalse);
        expect(uso.todasUsadas, isTrue, reason: 'mensagem usada não volta');
      },
    );

    test('registro ilegível não muda nada', () async {
      final uso = (await abrir()).usoDasConversas;
      await uso.usarGratis('spurgeon');
      await uso.fundir('lixo');
      await uso.fundir('{"usadas":3}');
      expect(uso.gratisUsada('spurgeon'), isTrue);
    });

    test('sair da conta esquece, e a conta devolve ao entrar', () async {
      final estado = await abrir();
      await estado.usoDasConversas.usarGratis('spurgeon');
      final naConta = estado.usoDasConversas.serializar();

      await estado.limparDadosPessoais();
      expect(estado.usoDasConversas.gratisUsada('spurgeon'), isFalse);

      await estado.usoDasConversas.fundir(naConta);
      expect(estado.usoDasConversas.gratisUsada('spurgeon'), isTrue);
    });

    test('sobe e desce no campo próprio da conta', () async {
      final estado = await abrir();
      final enviados = <String, String>{};
      final sincronias = sincroniasDaConta(
        estado: estado,
        conferirDono: () async {},
        lerDocumento: ({soServidor = false}) async => {
          campoDoUsoDasConversas: {
            'usadas': ['felipe'],
            'foraDoMenu': false,
            'foraDoMenuEm': 0,
          },
        },
        empurrarCampo: (campo, copia) async => enviados[campo] = copia,
      );
      final uso = sincronias.singleWhere(
        (s) => s.nome == campoDoUsoDasConversas,
      );
      await uso.comecar();
      expect(estado.usoDasConversas.gratisUsada('felipe'), isTrue);

      await estado.usoDasConversas.usarGratis('spurgeon');
      await uso.despejar();
      uso.parar();
      expect(
        enviados[campoDoUsoDasConversas],
        contains('"usadas":["felipe","spurgeon"]'),
      );
    });
  });

  group('Conversador com limite', () {
    Conversador criar(
      Estado estado, {
      required Future<String> Function() responder,
      Future<void> Function()? conferirUso,
      bool Function()? semLimite,
      String? conversaId,
    }) => Conversador(
      persona: personaSpurgeon,
      estado: estado,
      conversaId: conversaId,
      intervaloMinimo: Duration.zero,
      semLimite: semLimite ?? () => false,
      conferirUso: conferirUso ?? () async {},
      chamar:
          ({
            required persona,
            required historico,
            required pergunta,
            aoReceber,
          }) => responder(),
    );

    test('a resposta gasta a mensagem, e a segunda não sai', () async {
      final estado = await abrir();
      var chamadas = 0;
      final conversador = criar(
        estado,
        responder: () async {
          chamadas++;
          return 'Amém.';
        },
      );
      addTearDown(conversador.dispose);

      await conversador.enviar('Primeira');
      expect(conversador.esgotada, isTrue);
      expect(estado.usoDasConversas.gratisUsada('felipe'), isFalse);

      await conversador.enviar('Segunda');
      await conversador.repetir();
      expect(chamadas, 1);
      expect(estado.mensagensDe('spurgeon', conversador.id!), hasLength(2));
    });

    test('a falha não gasta, e tentar de novo responde', () async {
      final estado = await abrir();
      var falhar = true;
      final conversador = criar(
        estado,
        responder: () async =>
            falhar ? throw const IaExcecao('sem rede') : 'Amém.',
      );
      addTearDown(conversador.dispose);

      await conversador.enviar('Primeira');
      expect(conversador.erro, 'sem rede');
      expect(conversador.esgotada, isFalse);

      falhar = false;
      await conversador.repetir();
      expect(conversador.esgotada, isTrue);
    });

    test('sem conferir a conta, nada é perguntado nem gasto', () async {
      final estado = await abrir();
      var chamadas = 0;
      final conversador = criar(
        estado,
        conferirUso: () async => throw StateError('sem rede'),
        responder: () async {
          chamadas++;
          return 'Amém.';
        },
      );
      addTearDown(conversador.dispose);

      await conversador.enviar('Primeira');
      expect(chamadas, 0);
      expect(conversador.erro, contains('conferir sua mensagem grátis'));
      expect(conversador.esgotada, isFalse);
    });

    test('usada noutro aparelho: a conferência barra a pergunta', () async {
      final estado = await abrir();
      var chamadas = 0;
      final conversador = criar(
        estado,
        conferirUso: () => estado.usoDasConversas.usarGratis('spurgeon'),
        responder: () async {
          chamadas++;
          return 'Amém.';
        },
      );
      addTearDown(conversador.dispose);

      await conversador.enviar('Primeira');
      expect(chamadas, 0);
      expect(conversador.respondendo, isFalse);
      expect(conversador.esgotada, isTrue);
    });

    test('a tela fechada antes da resposta gasta do mesmo jeito', () async {
      final estado = await abrir();
      final resposta = Completer<String>();
      final conversador = criar(estado, responder: () => resposta.future);

      final envio = conversador.enviar('Primeira');
      await pumpEventQueue();
      conversador.dispose();
      resposta.complete('Amém.');
      await envio;
      expect(estado.usoDasConversas.gratisUsada('spurgeon'), isTrue);
    });

    test('apagar a conversa não devolve a mensagem', () async {
      final estado = await abrir();
      final conversador = criar(estado, responder: () async => 'Amém.');
      addTearDown(conversador.dispose);
      await conversador.enviar('Primeira');
      await estado.limparTodasDe('spurgeon');
      expect(estado.usoDasConversas.gratisUsada('spurgeon'), isTrue);
    });

    test('sem limite, nada é conferido nem gasto', () async {
      final estado = await abrir();
      var conferencias = 0;
      final conversador = criar(
        estado,
        semLimite: () => true,
        conferirUso: () async => conferencias++,
        responder: () async => 'Amém.',
      );
      addTearDown(conversador.dispose);
      await conversador.enviar('Primeira');
      await conversador.enviar('Segunda');
      expect(estado.mensagensDe('spurgeon', conversador.id!), hasLength(4));
      expect(conferencias, 0);
      expect(estado.usoDasConversas.gratisUsada('spurgeon'), isFalse);
    });
  });

  group('linkDoWhatsapp', () {
    const mensagem = 'Oi Felipe, quero habilitar as conversas';

    test('número com DDD ganha o 55, e a mensagem vai codificada', () {
      const esperado =
          'https://wa.me/5511912345678'
          '?text=Oi%20Felipe%2C%20quero%20habilitar%20as%20conversas';
      expect('${linkDoWhatsapp('11912345678', mensagem)}', esperado);
      expect('${linkDoWhatsapp('(11) 91234-5678', mensagem)}', esperado);
      expect('${linkDoWhatsapp('+55 11 91234-5678', mensagem)}', esperado);
    });
  });

  /// Sobe [tela] para uma conta com limite, com as mensagens de [usadas] já
  /// gastas.
  Future<Estado> montar(
    WidgetTester tester,
    Widget tela, {
    Set<String> usadas = const {},
    Brightness brilho = Brightness.dark,
    double escala = 1,
  }) async {
    tester.view.physicalSize = const Size(400, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    Recursos.conversasForcado ??= true;
    Recursos.conversasSemLimiteForcado ??= false;
    numeroDoWhatsappForcado = '11912345678';
    final estado = await abrir();
    for (final persona in usadas) {
      await estado.usoDasConversas.usarGratis(persona);
    }
    await tester.pumpWidget(
      EscopoDoEstado(
        estado: estado,
        child: MaterialApp(
          theme: construirTema(brilho: brilho),
          builder: (context, filho) => MediaQuery.withClampedTextScaling(
            minScaleFactor: escala,
            maxScaleFactor: escala,
            child: filho!,
          ),
          home: tela,
        ),
      ),
    );
    await tester.pumpAndSettle();
    return estado;
  }

  group('telas', () {
    testWidgets('cada carta diz se a mensagem grátis está de pé', (
      tester,
    ) async {
      final estado = await montar(tester, const TelaConversas());
      expect(find.text('1 mensagem grátis'), findsNWidgets(2));
      expect(find.text('Tirar Conversas do menu'), findsNothing);

      await estado.usoDasConversas.usarGratis('spurgeon');
      await tester.pumpAndSettle();
      expect(find.text('1 mensagem grátis'), findsOneWidget);
      expect(find.text('Mensagem grátis usada'), findsOneWidget);
      expect(find.text('Tirar Conversas do menu'), findsNothing);

      await estado.usoDasConversas.usarGratis('felipe');
      await tester.pumpAndSettle();
      expect(find.text('Tirar Conversas do menu'), findsOneWidget);
    });

    testWidgets('sem limite, as cartas não falam de mensagem grátis', (
      tester,
    ) async {
      Recursos.conversasSemLimiteForcado = true;
      await montar(tester, const TelaConversas(), usadas: {'spurgeon'});
      expect(find.textContaining('grátis'), findsNothing);
    });

    testWidgets('sem conta, a aba convida a entrar', (tester) async {
      Recursos.conversasForcado = null;
      Nuvem.instancia.logadoForcado = false;
      tester.view.physicalSize = const Size(400, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        EscopoDoEstado(
          estado: await abrir(),
          child: const MaterialApp(home: TelaConversas()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Entre para conversar'), findsOneWidget);
      expect(find.byType(TabernaculoBotaoDeEntrar), findsOneWidget);

      // Com conta e antes de saber do convite, espera em vez de limitar.
      Nuvem.instancia.logadoForcado = true;
      ConfigAdmin.instancia.definirParaTeste(conviteConferido: false);
      await tester.pumpAndSettle();
      expect(find.byType(TabernaculoVerificandoConta), findsOneWidget);

      ConfigAdmin.instancia.definirParaTeste();
      await tester.pumpAndSettle();
      expect(find.text('1 mensagem grátis'), findsNWidgets(2));

      ConfigAdmin.instancia.definirParaTeste(conversasAtivas: false);
      await tester.pumpAndSettle();
      expect(find.text('Conversas indisponíveis'), findsOneWidget);
    });

    testWidgets('o chat troca o campo pelo WhatsApp e o convite o devolve', (
      tester,
    ) async {
      final estado = await montar(tester, TelaChat(persona: personaSpurgeon));
      expect(find.text('1 mensagem grátis para Spurgeon'), findsOneWidget);
      expect(find.byType(TextField), findsOneWidget);

      await estado.usoDasConversas.usarGratis('spurgeon');
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsNothing);
      expect(
        find.text(
          'Sua mensagem grátis foi usada. Para continuar, fale com o Felipe.',
        ),
        findsOneWidget,
      );
      expect(find.text('Falar no WhatsApp'), findsOneWidget);

      Recursos.conversasSemLimiteForcado = null;
      ConfigAdmin.instancia.definirParaTeste(souConvidado: true);
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsOneWidget);
      expect(find.text('Falar no WhatsApp'), findsNothing);
    });

    testWidgets('o Felipe fala em primeira pessoa', (tester) async {
      await montar(
        tester,
        TelaChat(persona: personaFelipe),
        usadas: {'felipe'},
      );
      expect(
        find.text(
          'Sua mensagem grátis foi usada. Para continuar, fale comigo.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('o histórico sem conversas não convida a começar outra', (
      tester,
    ) async {
      await montar(
        tester,
        TelaHistorico(persona: personaSpurgeon),
        usadas: {'spurgeon'},
      );
      expect(find.byTooltip('Nova conversa'), findsNothing);
      expect(find.text('Começar conversa'), findsNothing);
      expect(find.text('Falar no WhatsApp'), findsOneWidget);
    });
  });

  group('aba fora do menu', () {
    for (final (nome, tamanho, barra) in [
      ('barra de baixo', const Size(400, 900), NavigationBar),
      ('trilho', const Size(1200, 900), NavigationRail),
    ]) {
      testWidgets('$nome: sai, desfaz, e volta pelos Ajustes', (tester) async {
        Recursos.conversasForcado = true;
        Recursos.conversasSemLimiteForcado = false;
        Nuvem.instancia.logadoForcado = true;
        tester.view.physicalSize = tamanho;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);
        final estado = await abrir();
        // Sem a escolha do ano, o diálogo dela abre por cima do app.
        await estado.definirPlanoAnual(
          DateTime.now().year,
          PlanoAnual.tabernaculo,
        );
        final uso = estado.usoDasConversas;
        await uso.usarGratis('spurgeon');
        await uso.usarGratis('felipe');
        await tester.pumpWidget(AppTabernaculo(estado: estado));
        await tester.pump(const Duration(seconds: 1));

        final aba = find.descendant(
          of: find.byType(barra),
          matching: find.text('Conversas'),
        );
        await tester.tap(aba);
        await tester.pump(const Duration(seconds: 1));
        await tester.tap(find.text('Tirar Conversas do menu'));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        expect(tester.takeException(), isNull);
        expect(aba, findsNothing);
        expect(uso.foraDoMenu, isTrue);

        await tester.tap(find.text('Desfazer'));
        await tester.pump(const Duration(seconds: 1));
        expect(aba, findsOneWidget);

        await uso.definirForaDoMenu(true);
        await tester.pump(const Duration(seconds: 1));
        expect(aba, findsNothing);

        await tester.tap(find.byTooltip('Ajustes e ajuda').first);
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        final voltar = find.text('Devolver Conversas ao menu');
        await tester.ensureVisible(voltar);
        await tester.pump(const Duration(seconds: 1));
        await tester.tap(voltar);
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        expect(aba, findsOneWidget);

        // Quem ganhou convite depois vê a aba mesmo com a escolha guardada.
        await uso.definirForaDoMenu(true);
        Recursos.conversasSemLimiteForcado = true;
        ConfigAdmin.instancia.definirParaTeste();
        await tester.pump(const Duration(seconds: 1));
        expect(aba, findsOneWidget);
        await tester.pump(const Duration(seconds: 10));
      });
    }
  });

  group('diretrizes de acessibilidade', () {
    final diretrizes = <String, AccessibilityGuideline>{
      'alvo de toque': androidTapTargetGuideline,
      'rótulo': labeledTapTargetGuideline,
      'contraste': textContrastGuideline,
    };
    final telas = <String, (Widget, Set<String>)>{
      'cartas com mensagem': (const TelaConversas(), {}),
      'cartas sem mensagem': (const TelaConversas(), {'spurgeon', 'felipe'}),
      'chat com mensagem': (TelaChat(persona: personaSpurgeon), {}),
      'chat sem mensagem': (TelaChat(persona: personaFelipe), {'felipe'}),
      'histórico sem mensagem': (
        TelaHistorico(persona: personaSpurgeon),
        {'spurgeon'},
      ),
    };
    for (final brilho in Brightness.values) {
      for (final MapEntry(key: nome, value: (tela, usadas)) in telas.entries) {
        for (final escala in [1.0, 2.0]) {
          testWidgets('$nome, ${brilho.name}, fonte ${escala}x', (
            tester,
          ) async {
            final semantica = tester.ensureSemantics();
            await montar(
              tester,
              tela,
              usadas: usadas,
              brilho: brilho,
              escala: escala,
            );
            expect(tester.takeException(), isNull);
            for (final MapEntry(key: qual, value: diretriz)
                in diretrizes.entries) {
              await expectLater(tester, meetsGuideline(diretriz), reason: qual);
            }
            semantica.dispose();
          });
        }
      }
    }
  });
}
