import 'package:tabernaculo/dados/canon.dart';
import 'package:tabernaculo/dados/estado.dart';
import 'package:tabernaculo/dados/nuvem.dart';
import 'package:tabernaculo/dados/planos.dart';
import 'package:tabernaculo/estilo/tema.dart';
import 'package:tabernaculo/telas/meu_plano.dart';
import 'package:tabernaculo/widgets/cabecalho_da_semana.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('plano Carisma', () {
    test('a Bíblia inteira em 266 dias e 38 semanas, na ordem do cânon', () {
      final plano = novoPlanoCarisma(criadoEm: DateTime(2026));
      expect(plano.titulo, 'Carisma');
      expect(plano.dias, 266);
      expect(plano.porSemanas, isTrue);
      expect(plano.totalDeCapitulos, 1189);
      expect(plano.livros, [for (final livro in canon) livro.slug]);
      final dias = plano.diasDoPlano;
      expect(dias, hasLength(266));
      expect(semanaDoDia(dias.last.numero), 38);
      expect(dias.first.rotulo, 'Gênesis 1 a 4');
      expect(dias[11].rotulo, 'Gênesis 50, Êxodo 1 a 4');
      expect(dias.last.rotulo, 'Apocalipse 19 a 22');
      // Cada capítulo da Bíblia uma vez só, na ordem canônica.
      final capitulos = [
        for (final dia in dias)
          for (final faixa in dia.faixas)
            for (final capitulo in faixa.capitulos) (faixa.livro, capitulo),
      ];
      expect(capitulos, [
        for (final livro in canon)
          for (var c = 1; c <= livro.capitulos; c++) (livro.slug, c),
      ]);
    });

    test('não pode ser editado nem excluído; um Carisma comum pode', () {
      final plano = novoPlanoCarisma();
      expect(plano.podeEditar, isFalse);
      expect(plano.podeExcluir, isFalse);
      expect(ehPlanoFixoDoDono(plano), isTrue);
      // "Carisma" é palavra comum: sem os dias escritos à mão é um plano
      // como qualquer outro.
      final comum = plano.copyWith(diasProprios: null);
      expect(comum.podeEditar, isTrue);
      expect(comum.podeExcluir, isTrue);
      expect(comum.porSemanas, isFalse);
    });

    test('o cabeçalho lista a Bíblia inteira como Gênesis a Apocalipse', () {
      final plano = novoPlanoCarisma();
      expect(listaDosLivrosDoPlano(plano.livros), 'Gênesis a Apocalipse');
      expect(listaDosLivrosDoPlano(['genesis', 'exodo']), 'Gênesis e Êxodo');
    });

    test('a ida e volta do JSON local e da nuvem preserva os dias', () {
      final plano = novoPlanoCarisma(criadoEm: DateTime(2026));
      final local = PlanoDoUsuario.doJson(plano.paraJson());
      expect(local.diasDoPlano, hasLength(266));
      expect(local.porSemanas, isTrue);
      final nuvem = PlanoDoUsuario.doJsonDaNuvem(
        plano.paraJson(),
        id: plano.id,
        criadoEm: DateTime(2026),
      );
      expect(nuvem.dias, 266);
      expect(nuvem.diasDoPlano[11].rotulo, 'Gênesis 50, Êxodo 1 a 4');
    });

    test('a semana se completa sozinha com os sete dias lidos', () {
      expect(semanaDoDia(1), 1);
      expect(semanaDoDia(7), 1);
      expect(semanaDoDia(8), 2);
      expect(semanaDoDia(12), 2);
      final seis = {1, 2, 3, 4, 5, 6};
      expect(semanaCompleta(1, seis, 266), isFalse);
      expect(semanaCompleta(1, {...seis, 7}, 266), isTrue);
      expect(semanasCompletas({...seis, 7, 8}, 266), 1);
      // Desmarcar um dia desfaz o check da semana.
      expect(semanasCompletas({2, 3, 4, 5, 6, 7, 8}, 266), 0);
      expect(semanasCompletas({for (var d = 1; d <= 266; d++) d}, 266), 38);
    });

    test('garantirPlanoCarisma entrega uma vez só', () async {
      final estado = Estado(await SharedPreferences.getInstance());
      await Future.wait([
        estado.garantirPlanoCarisma(),
        estado.garantirPlanoCarisma(),
      ]);
      expect(estado.planosDoUsuario, hasLength(1));
      expect(estado.planosDoUsuario.single.titulo, tituloDoPlanoCarisma);
      await estado.garantirPlanoCarisma();
      expect(estado.planosDoUsuario, hasLength(1));
    });

    test('garantirPlanosDoDono entrega os quatro planos fixos', () async {
      final estado = Estado(await SharedPreferences.getInstance());
      await estado.garantirPlanosDoDono();
      expect(estado.planosDoUsuario.map((p) => p.titulo).toSet(), {
        tituloDoPlanoDaSemana,
        tituloDoPlanoCarisma,
        tituloDoPlanoCronologico,
        tituloDoPlanoGenesisApocalipse,
      });
      final cronologico = estado.planosDoUsuario.singleWhere(
        ehPlanoCronologico,
      );
      expect(cronologico.dias, 365);
      expect(cronologico.podeEditar, isFalse);
      expect(cronologico.podeExcluir, isFalse);
      expect(cronologico.diasDoPlano.first.rotulo, 'Gênesis 1 a 3');
      // Entregar de novo não duplica.
      await estado.garantirPlanosDoDono();
      expect(estado.planosDoUsuario, hasLength(4));
    });

    test('duas cópias do Carisma viram uma, com os dias das duas', () async {
      final estado = Estado(await SharedPreferences.getInstance());
      final base = novoPlanoCarisma(criadoEm: DateTime(2026));
      final outra = PlanoDoUsuario.doJson(
        base.paraJson()..['id'] = 'outra',
      ).copyWith(compartilhado: true, criadoPor: 'eu');
      await estado.aplicarPlanoDaNuvem(base, lidos: {1});
      await estado.aplicarPlanoDaNuvem(outra, lidos: {2});
      final carismas = estado.planosDoUsuario.where(ehPlanoCarisma).toList();
      expect(carismas, hasLength(1));
      expect(carismas.single.id, 'outra');
      expect(estado.foiLidoNoPlano('outra', 1), isTrue);
      expect(estado.foiLidoNoPlano('outra', 2), isTrue);
    });

    test('um plano comum chamado Carisma não é fundido ao Carisma', () async {
      final estado = Estado(await SharedPreferences.getInstance());
      await estado.garantirPlanoCarisma();
      await estado.criarPlano(titulo: 'Carisma', livros: ['genesis'], dias: 10);
      await estado.garantirPlanosDoDono();
      expect(
        estado.planosDoUsuario.where((p) => p.titulo == 'Carisma'),
        hasLength(2),
      );
    });
  });

  group('tela do Carisma', () {
    setUp(() => Nuvem.instancia.logadoForcado = true);
    tearDown(() => Nuvem.instancia.logadoForcado = null);

    for (final MapEntry(key: nomeDoTema, value: brilho) in {
      'claro': Brightness.light,
      'escuro': Brightness.dark,
    }.entries) {
      testWidgets(
        'no tema $nomeDoTema, a semana com os sete dias lidos ganha o check',
        (tester) async {
          final estado = Estado(await SharedPreferences.getInstance());
          await estado.garantirPlanoCarisma();
          final plano = estado.planosDoUsuario.single;
          for (var dia = 1; dia <= 8; dia++) {
            await estado.alternarLidoNoPlano(plano.id, dia);
          }
          await tester.pumpWidget(
            MaterialApp(
              theme: construirTema(brilho: brilho),
              home: EscopoDoEstado(
                estado: estado,
                child: TelaDeUmPlano(
                  estado: estado,
                  planoId: plano.id,
                  plano: plano,
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(
            find.text('8 de 266 dias lidos', skipOffstage: false),
            findsOneWidget,
          );
          expect(
            find.text('1 de 38 semanas lidas', skipOffstage: false),
            findsOneWidget,
          );
          final semanas = tester
              .widgetList<TabernaculoCabecalhoDaSemana>(
                find.byType(TabernaculoCabecalhoDaSemana, skipOffstage: false),
              )
              .toList();
          expect(semanas.first.semana, 1);
          expect(semanas.first.completa, isTrue);
          expect(semanas[1].semana, 2);
          expect(semanas[1].diasLidos, 1);
          expect(semanas[1].completa, isFalse);
          // Só o bloco aberto monta as semanas dele; os demais ficam recolhidos.
          expect(semanas, hasLength(4));
          expect(semanas.last.semana, 4);

          final semantica = tester.ensureSemantics();
          try {
            await expectLater(
              tester,
              meetsGuideline(androidTapTargetGuideline),
            );
            await expectLater(
              tester,
              meetsGuideline(labeledTapTargetGuideline),
            );
            await expectLater(tester, meetsGuideline(textContrastGuideline));
          } finally {
            semantica.dispose();
          }
        },
      );
    }

    testWidgets('cabeçalho da semana a 320dp com fonte 3x não estoura', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: construirTema(brilho: Brightness.light),
          home: const MediaQuery(
            data: MediaQueryData(
              size: Size(320, 640),
              textScaler: TextScaler.linear(3),
            ),
            child: Scaffold(
              body: TabernaculoCabecalhoDaSemana(
                semana: 38,
                diasLidos: 3,
                diasNaSemana: 7,
              ),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
    });

    for (final MapEntry(key: nomeDoTema, value: brilho) in {
      'claro': Brightness.light,
      'escuro': Brightness.dark,
    }.entries) {
      testWidgets('cabeçalho da semana no tema $nomeDoTema', (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: construirTema(brilho: brilho),
            home: const Scaffold(
              body: Column(
                children: [
                  TabernaculoCabecalhoDaSemana(
                    semana: 1,
                    diasLidos: 7,
                    diasNaSemana: 7,
                  ),
                  TabernaculoCabecalhoDaSemana(
                    semana: 2,
                    diasLidos: 3,
                    diasNaSemana: 7,
                  ),
                ],
              ),
            ),
          ),
        );
        expect(find.text('Semana lida'), findsOneWidget);
        expect(find.text('3 de 7 dias'), findsOneWidget);
        expect(find.bySemanticsLabel('Semana 1, lida'), findsOneWidget);
        expect(
          find.bySemanticsLabel('Semana 2, 3 de 7 dias lidos'),
          findsOneWidget,
        );
        final semantica = tester.ensureSemantics();
        try {
          await expectLater(tester, meetsGuideline(textContrastGuideline));
        } finally {
          semantica.dispose();
        }
      });
    }
  });
}
