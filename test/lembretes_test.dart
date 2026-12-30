import 'dart:async';

import 'package:tabernaculo/dados/estado.dart';
import 'package:tabernaculo/dados/lembretes.dart';
import 'package:tabernaculo/dados/recursos.dart';
import 'package:tabernaculo/estilo/tema.dart';
import 'package:tabernaculo/funcoes/aviso.dart';
import 'package:tabernaculo/funcoes/lembretes_acoes.dart';
import 'package:tabernaculo/widgets/widgets.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Implementação falsa: grava o que foi chamado, sem canal de plataforma.
///
/// `Lembretes.instancia` é um campo estático mutável exatamente para isto —
/// ver o comentário em `lib/dados/lembretes.dart`.
class _LembretesFalsas implements Lembretes {
  bool permissaoSimulada = true;
  String? chaveDeAberturaSimulada;
  void Function(String)? _callback;

  final agendamentos =
      <
        (
          TimeOfDay manha,
          TimeOfDay promessas,
          TimeOfDay leitura,
          TimeOfDay noite,
          TimeOfDay interpreteManha,
          TimeOfDay interpreteNoite,
        )
      >[];
  int vezesCancelado = 0;
  final planosAnuais = <String>[];

  @override
  Future<void> inicializar({
    required void Function(String chaveDaLeitura) aoTocarNotificacao,
  }) async {
    _callback = aoTocarNotificacao;
  }

  @override
  Future<String?> chaveQueAbriuOApp() async => chaveDeAberturaSimulada;

  @override
  Future<bool> pedirPermissao() async => permissaoSimulada;

  @override
  Future<bool> permissaoConcedida() async => permissaoSimulada;

  @override
  Future<void> agendar({
    required TimeOfDay manha,
    required TimeOfDay promessas,
    required TimeOfDay leitura,
    required TimeOfDay noite,
    required TimeOfDay interpreteManha,
    required TimeOfDay interpreteNoite,
    required String planoAnual,
  }) async {
    planosAnuais.add(planoAnual);
    agendamentos.add((
      manha,
      promessas,
      leitura,
      noite,
      interpreteManha,
      interpreteNoite,
    ));
  }

  @override
  Future<void> cancelar() async {
    vezesCancelado++;
  }

  bool agendadoSimulado = false;

  @override
  Future<bool> agendados() async => agendadoSimulado;

  @override
  String fusoAtual = 'America/Sao_Paulo';

  /// Simula o toque numa notificação com o app já aberto.
  void simularToque(String chave) => _callback?.call(chave);
}

void main() {
  late _LembretesFalsas falsas;
  late Estado estado;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    falsas = _LembretesFalsas();
    Lembretes.instancia = falsas;
    estado = await Estado.abrir();
  });

  group('alternarLembretes', () {
    test('ligar com permissão concedida agenda nos horários salvos', () async {
      final concedida = await alternarLembretes(estado, true);

      expect(concedida, isTrue);
      expect(estado.lembretesAtivos, isTrue);
      expect(falsas.agendamentos, hasLength(1));
      final (
        manha,
        promessas,
        leitura,
        noite,
        interpreteManha,
        interpreteNoite,
      ) = falsas.agendamentos.single;
      expect(manha, const TimeOfDay(hour: 6, minute: 0));
      expect(promessas, const TimeOfDay(hour: 6, minute: 0));
      expect(leitura, const TimeOfDay(hour: 6, minute: 0));
      expect(noite, const TimeOfDay(hour: 18, minute: 0));
      expect(interpreteManha, const TimeOfDay(hour: 6, minute: 0));
      expect(interpreteNoite, const TimeOfDay(hour: 18, minute: 0));
    });

    test('ligar com permissão negada não liga nem agenda', () async {
      falsas.permissaoSimulada = false;
      final concedida = await alternarLembretes(estado, true);

      expect(concedida, isFalse);
      expect(estado.lembretesAtivos, isFalse);
      expect(falsas.agendamentos, isEmpty);
    });

    test('desligar cancela e persiste', () async {
      await alternarLembretes(estado, true);
      await alternarLembretes(estado, false);

      expect(estado.lembretesAtivos, isFalse);
      expect(falsas.vezesCancelado, 1);
    });
  });

  group('aplicarHorarioDeLembrete', () {
    test('com os lembretes desligados, só grava, não agenda', () async {
      await aplicarHorarioDeLembrete(estado, minutosManha: 7 * 60);

      expect(estado.minutosLembreteManha, 7 * 60);
      expect(falsas.agendamentos, isEmpty);
    });

    test(
      'com os lembretes ligados, grava e reagenda com o novo horário',
      () async {
        await alternarLembretes(estado, true);
        falsas.agendamentos.clear();

        await aplicarHorarioDeLembrete(estado, minutosManha: 7 * 60 + 30);

        expect(estado.minutosLembreteManha, 7 * 60 + 30);
        expect(falsas.agendamentos, hasLength(1));
        final (
          manha,
          promessas,
          leitura,
          noite,
          interpreteManha,
          interpreteNoite,
        ) = falsas.agendamentos.single;
        expect(manha, const TimeOfDay(hour: 7, minute: 30));
        // Os outros horários não mudaram nesta chamada, mas o reagendamento
        // leva todos juntos: agendar() sempre substitui todos.
        expect(promessas, const TimeOfDay(hour: 6, minute: 0));
        expect(leitura, const TimeOfDay(hour: 6, minute: 0));
        expect(noite, const TimeOfDay(hour: 18, minute: 0));
        expect(interpreteManha, const TimeOfDay(hour: 6, minute: 0));
        expect(interpreteNoite, const TimeOfDay(hour: 18, minute: 0));
      },
    );

    test('trocar só a noite não move o horário da manhã', () async {
      await alternarLembretes(estado, true);
      falsas.agendamentos.clear();

      await aplicarHorarioDeLembrete(estado, minutosNoite: 21 * 60);

      final (
        manha,
        promessas,
        leitura,
        noite,
        interpreteManha,
        interpreteNoite,
      ) = falsas.agendamentos.single;
      expect(manha, const TimeOfDay(hour: 6, minute: 0));
      expect(promessas, const TimeOfDay(hour: 6, minute: 0));
      expect(leitura, const TimeOfDay(hour: 6, minute: 0));
      expect(noite, const TimeOfDay(hour: 21, minute: 0));
      expect(interpreteManha, const TimeOfDay(hour: 6, minute: 0));
      expect(interpreteNoite, const TimeOfDay(hour: 18, minute: 0));
    });
  });

  group('os horários de O Intérprete', () {
    test('mudam sozinhos e não mexem em Manhã e Noite', () async {
      await alternarLembretes(estado, true);
      falsas.agendamentos.clear();

      await aplicarHorarioDeLembrete(estado, minutosInterpreteManha: 7 * 60);
      await aplicarHorarioDeLembrete(estado, minutosInterpreteNoite: 20 * 60);

      final (manha, _, _, noite, interpreteManha, interpreteNoite) =
          falsas.agendamentos.last;
      expect(manha, const TimeOfDay(hour: 6, minute: 0));
      expect(noite, const TimeOfDay(hour: 18, minute: 0));
      expect(interpreteManha, const TimeOfDay(hour: 7, minute: 0));
      expect(interpreteNoite, const TimeOfDay(hour: 20, minute: 0));
    });
  });

  group('reagendarLembretesSeNecessario', () {
    test('com os lembretes desligados, não agenda', () async {
      await reagendarLembretesSeNecessario(estado);

      expect(falsas.agendamentos, isEmpty);
    });

    test('ligado e sem nada agendado (ex.: reboot), agenda', () async {
      await estado.definirLembretesAtivos(true);

      await reagendarLembretesSeNecessario(estado);

      expect(falsas.agendamentos, hasLength(1));
    });

    test(
      'ligado, rearma sempre — regravar atualiza o fuso de quem viajou',
      () async {
        await alternarLembretes(estado, true);
        falsas.agendamentos.clear();

        await reagendarLembretesSeNecessario(estado);

        expect(falsas.agendamentos, hasLength(1));
      },
    );
  });

  group('toque na notificação', () {
    test('o payload chega ao callback registrado em inicializar', () async {
      final recebidas = <String>[];
      await falsas.inicializar(aoTocarNotificacao: recebidas.add);

      falsas.simularToque('promessas');

      expect(recebidas, ['promessas']);
    });
  });

  group('a seção Lembretes na folha de ajustes', () {
    // Explícito, e não o padrão do ambiente de teste: lembretesSuportados
    // depende da plataforma, e o teste não deveria valer ou não conforme um
    // padrão não declarado em nenhum lugar.
    Future<void> comoAndroid(
      WidgetTester tester,
      Future<void> Function() corpo,
    ) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      try {
        await corpo();
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    }

    Future<void> abrirAFolha(WidgetTester tester, {ThemeData? tema}) async {
      await tester.pumpWidget(
        EscopoDoEstado(
          estado: estado,
          child: MaterialApp(
            theme: tema,
            home: Scaffold(
              body: Center(child: TabernaculoBotaoDeAjustes(estado: estado)),
            ),
          ),
        ),
      );
      await tester.tap(find.byType(TabernaculoBotaoDeAjustes));
      await tester.pumpAndSettle();
    }

    testWidgets('tocar o interruptor liga de verdade, não só na UI', (
      tester,
    ) async {
      //Viewport maior para acomodar a folha de ajustes expandida.
      tester.view.physicalSize = const Size(800, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await comoAndroid(tester, () async {
        await abrirAFolha(tester);

        // A seção Lembretes vem dentro de ExpansionTile colapsado por padrão.
        // Tapa no primeiro ExpansionTile da lista (há 2: Lembretes e Áudio).
        // O ensureVisible vem antes do toque: o conteúdo acima (leitura, voz)
        // pode deixar a seção fora da viewport.
        final tile = find.byType(ExpansionTile).first;
        await tester.ensureVisible(tile);
        await tester.tap(tile);
        await tester.pumpAndSettle();

        // Agora o interruptor está visível na viewport (a expansão pode ter
        // empurrado o conteúdo). Usamos ensureVisible no SwitchListTile por texto.
        await tester.ensureVisible(
          find.widgetWithText(
            SwitchListTile,
            'Avisar no horário do devocional',
          ),
        );
        await tester.tap(
          find.widgetWithText(
            SwitchListTile,
            'Avisar no horário do devocional',
          ),
        );
        await tester.pumpAndSettle();

        expect(estado.lembretesAtivos, isTrue);
        expect(falsas.agendamentos, hasLength(1));
        expect(find.text('Manhã'), findsOneWidget);
        expect(find.text('Promessas'), findsOneWidget);
        expect(find.text('Leitura do Dia'), findsOneWidget);
        expect(find.text('Noite'), findsOneWidget);
        expect(find.text('O Intérprete da Manhã'), findsOneWidget);
        expect(find.text('O Intérprete da Noite'), findsOneWidget);
        expect(find.text('Avisar no horário · 6 horários'), findsOneWidget);
      });
    });

    testWidgets('com O Intérprete desligado, ficam os quatro horários', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800, 2000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      Recursos.interpreteForcado = false;
      addTearDown(() => Recursos.interpreteForcado = null);
      await estado.definirLembretesAtivos(true);

      await comoAndroid(tester, () async {
        await abrirAFolha(tester);
        expect(find.text('Noite'), findsOneWidget);
        expect(find.textContaining('O Intérprete da'), findsNothing);
        expect(find.text('Avisar no horário · 4 horários'), findsOneWidget);
      });
    });

    for (final brilho in Brightness.values) {
      testWidgets('os horários passam nas diretrizes (${brilho.name})', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(400, 2400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);
        await estado.definirLembretesAtivos(true);
        final alca = tester.ensureSemantics();

        await comoAndroid(tester, () async {
          await abrirAFolha(tester, tema: construirTema(brilho: brilho));
          expect(find.text('O Intérprete da Manhã'), findsOneWidget);
          // O botão diz de qual leitura é a hora.
          expect(
            find.bySemanticsLabel(RegExp('^O Intérprete da Manhã, 6:00')),
            findsOneWidget,
          );
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          await expectLater(tester, meetsGuideline(textContrastGuideline));
        });
        alca.dispose();
      });
    }

    testWidgets('permissão negada avisa e não liga', (tester) async {
      //Viewport maior para acomodar a folha de ajustes expandida.
      tester.view.physicalSize = const Size(800, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await comoAndroid(tester, () async {
        falsas.permissaoSimulada = false;
        await abrirAFolha(tester);

        // A seção Lembretes vem dentro de ExpansionTile colapsado por padrão.
        // Tapa no primeiro ExpansionTile da lista (há 2: Lembretes e Áudio).
        // O ensureVisible vem antes do toque: o conteúdo acima (leitura, voz)
        // pode deixar a seção fora da viewport.
        final tile = find.byType(ExpansionTile).first;
        await tester.ensureVisible(tile);
        await tester.tap(tile);
        await tester.pumpAndSettle();

        // Agora o interruptor está visível na viewport (a expansão pode ter
        // empurrado o conteúdo). Usamos ensureVisible no SwitchListTile por texto.
        await tester.ensureVisible(
          find.widgetWithText(
            SwitchListTile,
            'Avisar no horário do devocional',
          ),
        );
        await tester.tap(
          find.widgetWithText(
            SwitchListTile,
            'Avisar no horário do devocional',
          ),
        );
        await tester.pumpAndSettle();

        expect(estado.lembretesAtivos, isFalse);
        expect(falsas.agendamentos, isEmpty);
        expect(
          find.textContaining('Permissão de notificação negada'),
          findsOneWidget,
        );
        // Deixa o aviso fechar sozinho, senão o timer dele fica pendente:
        // é um erro, então vive duracaoDeErro, não os 3s de uma confirmação.
        await tester.pump(duracaoDeErro);
        await tester.pumpAndSettle();
      });
    });
  });

  group('cadastroPrecisaSerGravado', () {
    final cadastro = <String, dynamic>{
      'fid': 'abc',
      'minutosManha': 420,
      'minutosPromessas': 720,
      'minutosLeitura': 1080,
      'minutosNoite': 1260,
      'minutosInterpreteManha': 390,
      'minutosInterpreteNoite': 1140,
      'fuso': 'America/Sao_Paulo',
    };

    Future<bool> precisa(Map<String, dynamic>? gravado) =>
        cadastroPrecisaSerGravado(() async => gravado, cadastro);

    test('cadastro igual não regrava, mesmo com campos da Function', () async {
      final gravado = {
        ...cadastro,
        'ultimoEnvioManha': '2026-11-04',
        'proximoEnvio': '2026-11-05T09:00:00Z',
      };
      expect(await precisa(gravado), isFalse);
      expect(decisaoDoCadastro(gravado, cadastro), DecisaoDoCadastro.nada);
    });

    test(
      'cadastro igual sem proximoEnvio recria, para o gatilho marcar',
      () async {
        // Sem o campo, a consulta da Function nunca enxerga o documento: era
        // o aparelho ligado na tela e mudo para sempre.
        final gravado = {...cadastro, 'ultimoEnvioManha': '2026-11-04'};
        expect(await precisa(gravado), isTrue);
        expect(decisaoDoCadastro(gravado, cadastro), DecisaoDoCadastro.recriar);
      },
    );

    test('cadastro mudado mescla, preservando o proximoEnvio', () {
      final gravado = {
        ...cadastro,
        'minutosManha': 1,
        'proximoEnvio': '2026-11-05T09:00:00Z',
      };
      expect(decisaoDoCadastro(gravado, cadastro), DecisaoDoCadastro.mesclar);
      expect(decisaoDoCadastro(null, cadastro), DecisaoDoCadastro.mesclar);
    });

    test('documento inexistente grava', () async {
      expect(await precisa(null), isTrue);
    });

    for (final campo in cadastro.keys.where((c) => c != 'fid')) {
      test('mudar $campo regrava', () async {
        final gravado = {
          ...cadastro,
          campo: campo == 'fuso' ? 'Europe/Lisbon' : 1,
        };
        expect(await precisa(gravado), isTrue);
      });
    }

    test('falha na leitura grava', () async {
      final precisaGravar = await cadastroPrecisaSerGravado(
        () async => throw Exception('sem rede'),
        cadastro,
      );
      expect(precisaGravar, isTrue);
    });
  });

  group('registrarNoFcm', () {
    test('liga o ouvinte de onRegistered antes de chamar register()', () async {
      // Na web, o firebase_messaging 17 recusa register() sem esse ouvinte.
      final ordem = <String>[];
      final controlador = StreamController<String>.broadcast();
      addTearDown(controlador.close);

      final ouvinte = await registrarNoFcm(
        ouvinte: null,
        aoRegistrar: () {
          ordem.add('onRegistered');
          return controlador.stream;
        },
        registrar: () async => ordem.add('register'),
      );
      addTearDown(ouvinte.cancel);

      expect(ordem, ['onRegistered', 'register']);
    });

    test('reaproveita o ouvinte nas chamadas seguintes', () async {
      final controlador = StreamController<String>.broadcast();
      addTearDown(controlador.close);
      var leituras = 0;
      Stream<String> aoRegistrar() {
        leituras++;
        return controlador.stream;
      }

      final primeiro = await registrarNoFcm(
        ouvinte: null,
        aoRegistrar: aoRegistrar,
        registrar: () async {},
      );
      addTearDown(primeiro.cancel);
      final segundo = await registrarNoFcm(
        ouvinte: primeiro,
        aoRegistrar: aoRegistrar,
        registrar: () async {},
      );

      expect(leituras, 1);
      expect(identical(primeiro, segundo), isTrue);
    });

    test('a falha do register() chega a quem chamou', () async {
      final controlador = StreamController<String>.broadcast();
      addTearDown(controlador.close);

      expect(
        registrarNoFcm(
          ouvinte: null,
          aoRegistrar: () => controlador.stream,
          registrar: () async => throw StateError('sem permissão'),
        ),
        throwsStateError,
      );
    });
  });

  group('convite da Hoje', () {
    // Com um dia do cronograma marcado: a vez do convite.
    Future<Estado> comDiaLido({Map<String, Object> extra = const {}}) async {
      SharedPreferences.setMockInitialValues({
        'dias_lidos': ['2026-12-01'],
        ...extra,
      });
      return Estado(await SharedPreferences.getInstance());
    }

    // Numa lista, como na Hoje: com fonte grande o cartão rola em vez de
    // estourar.
    Widget hoje(Estado estado, {Brightness brilho = Brightness.light}) =>
        MaterialApp(
          theme: construirTema(brilho: brilho),
          home: Scaffold(
            body: ListenableBuilder(
              listenable: estado,
              builder: (context, _) => ListView(
                children: [TabernaculoCartaoDeLembrete(estado: estado)],
              ),
            ),
          ),
        );

    testWidgets('sem dia lido não aparece', (tester) async {
      await tester.pumpWidget(hoje(estado));
      expect(find.text('Lembrete diário'), findsNothing);
    });

    testWidgets('com os lembretes já ligados não aparece', (tester) async {
      final comLido = await comDiaLido(extra: {'lembretes_ativos': true});
      await tester.pumpWidget(hoje(comLido));
      expect(comLido.lembretesAtivos, isTrue);
      expect(find.text('Lembrete diário'), findsNothing);
    });

    testWidgets('depois do primeiro dia lido, liga os lembretes e some', (
      tester,
    ) async {
      final comLido = await comDiaLido();
      await tester.pumpWidget(hoje(comLido));
      expect(find.text('Lembrete diário'), findsOneWidget);

      await tester.tap(find.text('Ligar lembretes'));
      await tester.pumpAndSettle();

      expect(comLido.lembretesAtivos, isTrue);
      expect(falsas.agendamentos, hasLength(1));
      expect(find.text('Lembrete diário'), findsNothing);
      expect(find.text('Lembretes ligados'), findsOneWidget);
      await tester.pump(duracaoDeAviso);
      await tester.pumpAndSettle();
    });

    testWidgets('permissão negada avisa e o convite fica', (tester) async {
      falsas.permissaoSimulada = false;
      final comLido = await comDiaLido();
      await tester.pumpWidget(hoje(comLido));

      await tester.tap(find.text('Ligar lembretes'));
      await tester.pumpAndSettle();

      expect(comLido.lembretesAtivos, isFalse);
      expect(
        find.textContaining('Permissão de notificação negada'),
        findsOneWidget,
      );
      expect(find.text('Lembrete diário'), findsOneWidget);
      await tester.pump(duracaoDeErro);
      await tester.pumpAndSettle();
    });

    testWidgets('Agora não dispensa de vez', (tester) async {
      final comLido = await comDiaLido();
      await tester.pumpWidget(hoje(comLido));

      await tester.tap(find.text('Agora não'));
      await tester.pump();
      expect(find.text('Lembrete diário'), findsNothing);
      expect(comLido.conviteDeLembreteDispensado, isTrue);

      final reaberto = Estado(await SharedPreferences.getInstance());
      expect(reaberto.conviteDeLembreteDispensado, isTrue);
    });

    for (final brilho in Brightness.values) {
      testWidgets('atende às diretrizes de toque, rótulo e contraste '
          '(${brilho.name})', (tester) async {
        final semantica = tester.ensureSemantics();
        final comLido = await comDiaLido();
        await tester.pumpWidget(hoje(comLido, brilho: brilho));
        expect(find.text('Lembrete diário'), findsOneWidget);
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        semantica.dispose();
      });
    }

    testWidgets('com fonte em 200%, os botões quebram linha sem estourar', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final comLido = await comDiaLido();
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(360, 800),
            textScaler: TextScaler.linear(2),
          ),
          child: hoje(comLido),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.text('Ligar lembretes'), findsOneWidget);
    });
  });
}
