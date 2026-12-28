import 'package:tabernaculo/dados/biblioteca.dart';
import 'package:tabernaculo/dados/canon.dart';
import 'package:tabernaculo/dados/conteudo.dart';
import 'package:tabernaculo/dados/estado.dart';
import 'package:tabernaculo/dados/modelos.dart';
import 'package:tabernaculo/dados/nuvem.dart';
import 'package:tabernaculo/estilo/tema.dart';
import 'package:tabernaculo/funcoes/datas.dart';
import 'package:tabernaculo/funcoes/dialogos.dart';
import 'package:tabernaculo/widgets/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Os ajustes da crítica das telas de 22/12/2026: busca de devocionais, nota,
/// áudio baixado, estante, favorito com nota e cartões com falha.
void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  tearDown(() => Nuvem.instancia.logadoForcado = null);

  const temas = {'claro': Brightness.light, 'escuro': Brightness.dark};

  Future<Estado> montar(
    WidgetTester tester,
    Widget tela, {
    Brightness brilho = Brightness.light,
    double escala = 1,
  }) async {
    final estado = Estado(await SharedPreferences.getInstance());
    await tester.pumpWidget(
      EscopoDoEstado(
        estado: estado,
        child: MaterialApp(
          theme: construirTema(brilho: brilho),
          builder: (context, filho) => MediaQuery.withClampedTextScaling(
            minScaleFactor: escala,
            child: filho!,
          ),
          home: Scaffold(body: tela),
        ),
      ),
    );
    await tester.pump();
    return estado;
  }

  Widget abridor(void Function(BuildContext) aoTocar) => Builder(
    builder: (context) => TextButton(
      onPressed: () => aoTocar(context),
      child: const Text('Abrir'),
    ),
  );

  Future<void> passaNasDiretrizes(WidgetTester tester) async {
    // A entrada esmaece no primeiro quadro; a diretriz de contraste vale
    // para a peça em repouso.
    await tester.pumpAndSettle();
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
  }

  group('busca de devocionais', () {
    const achados = [
      AchadoDevocional(
        leitura: 'manha',
        data: '05-01',
        titulo: 'Cinco de janeiro',
        texto: 'A graça.',
      ),
      AchadoDevocional(
        leitura: 'noite',
        data: '25-12',
        titulo: 'Natal',
        texto: 'A graça.',
      ),
      AchadoDevocional(
        leitura: 'manha',
        data: '29-02',
        titulo: 'Dia bissexto',
        texto: 'A graça.',
      ),
    ];
    final aba = TabernaculoAbaDevocionais(
      termoBuscado: 'graça',
      achados: achados,
      buscando: false,
      erro: false,
      aoTentarDeNovo: () {},
    );

    testWidgets('a data aceita barra, ponto, hífen e dia sem zero', (
      tester,
    ) async {
      await montar(tester, aba);
      for (final (digitado, achado) in [
        ('25/12', 'Natal'),
        ('25-12', 'Natal'),
        ('25.12.2026', 'Natal'),
        ('25/', 'Natal'),
        ('5/1', 'Cinco de janeiro'),
        ('05-01', 'Cinco de janeiro'),
        ('29/2', 'Dia bissexto'),
      ]) {
        await tester.enterText(find.byType(TextField), digitado);
        await tester.pump();
        expect(find.text('1 resultado'), findsOneWidget, reason: digitado);
        expect(find.text(achado), findsOneWidget, reason: digitado);
      }
    });

    testWidgets('o resultado mostra o dia no ano corrente', (tester) async {
      await montar(tester, aba);
      expect(find.text('Noite · 25 de dezembro'), findsOneWidget);
    });

    testWidgets('o devocional aberto dali volta para a busca, sem "hoje"', (
      tester,
    ) async {
      final hoje = DateTime.now();
      await tester.runAsync(() async {
        await Conteudo.instancia.devocional(
          DateTime(2026, 12, 25),
          Periodo.noite,
        );
        await Conteudo.instancia.devocional(
          DateTime(2026, 12, 25),
          Periodo.manha,
        );
        await Conteudo.instancia.devocional(hoje, Periodo.manha);
      });
      await montar(tester, aba);
      await tester.tap(find.text('Natal'));
      await tester.pumpAndSettle();

      expect(find.text('Voltar para a busca'), findsOneWidget);
      expect(find.text('Voltar para hoje'), findsNothing);

      // Trocar de leitura muda esta tela, no mesmo dia, e o botão continua.
      await tester.tap(find.widgetWithText(ChoiceChip, 'Manhã'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Manhã'))
            .selected,
        isTrue,
      );
      expect(find.textContaining('25 de dezembro'), findsWidgets);

      await tester.tap(find.text('Voltar para a busca'));
      await tester.pumpAndSettle();
      expect(find.text('3 resultados'), findsOneWidget);
    });

    test('29 de fevereiro não vira 1º de março', () {
      final data = diaNoAnoCorrente(29, 2)!;
      expect((data.day, data.month), (29, 2));
      expect(diaNoAnoCorrente(31, 2), isNull);
      expect(diaNoAnoCorrente(1, 13), isNull);
    });
  });

  testWidgets('tocar fora do editor de nota não descarta o texto', (
    tester,
  ) async {
    await montar(
      tester,
      abridor(
        (context) =>
            editarNota(context, referencia: 'João 3:16', notaAtual: ''),
      ),
    );
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Minha nota');
    await tester.tapAt(const Offset(5, 5));
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text('Minha nota'), findsOneWidget);

    // Sem nada a perder, o Esc fecha.
    await tester.enterText(find.byType(TextField), '');
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('o editor de nota cabe com fonte grande e pouca altura', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 320));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await montar(
      tester,
      abridor(
        (context) =>
            editarNota(context, referencia: 'João 3:16', notaAtual: ''),
      ),
      escala: 2,
    );
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('apagar o áudio baixado pede confirmação', (tester) async {
    var apagou = 0;
    await montar(
      tester,
      abridor(
        (context) => apagarAudioComConfirmacao(
          context,
          titulo: 'Apagar o áudio da Bíblia?',
          apagar: () async => apagou++,
        ),
      ),
    );
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(apagou, 0);

    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apagar'));
    await tester.pumpAndSettle();
    expect(apagou, 1);
  });

  testWidgets('o cartão da estante conta os capítulos sem ler o livro', (
    tester,
  ) async {
    final obra = obrasDaBiblioteca.firstWhere(
      (o) => o.slug == 'tesouro_de_davi',
    );
    await montar(tester, TabernaculoCartaoDaObra(obra: obra, aoAbrir: () {}));
    expect(find.text('149 capítulos'), findsOneWidget);
    expect(Biblioteca.instancia.tituloDoCapitulo(obra.slug, 1), isNull);
  });

  group('folha do versículo', () {
    Future<void> abrir(WidgetTester tester, {required String nota}) async {
      Nuvem.instancia.logadoForcado = true;
      final estado = await montar(
        tester,
        TabernaculoLinhaDeVersiculo(
          livro: 'joao',
          capituloNumero: 3,
          referencia: 'João 3',
          numero: 16,
          texto: 'Porque Deus amou o mundo.',
          comentario: null,
          falasDivinas: const [],
          noRecorte: true,
          selecionando: false,
          selecionado: false,
          aoAlternarSelecao: () {},
        ),
      );
      await estado.definirNota('joao', 3, 16, nota);
      if (nota.isEmpty && !estado.ehFavorito('joao', 3, 16)) {
        await estado.alternarFavorito('joao', 3, 16);
      }
      await tester.pump();
      await tester.runAsync(() => Conteudo.instancia.comentario('joao', 3, 16));
      await tester.tap(find.byType(TabernaculoLinhaDeVersiculo));
      await tester.pumpAndSettle();
      expect(find.text('Copiar'), findsOneWidget);
    }

    testWidgets('com nota, não oferece remover dos favoritos', (tester) async {
      await abrir(tester, nota: 'Guardar');
      expect(find.text('Editar anotação'), findsOneWidget);
      expect(find.text('Remover dos favoritos'), findsNothing);
    });

    testWidgets('sem nota, continua oferecendo', (tester) async {
      await abrir(tester, nota: '');
      expect(find.text('Remover dos favoritos'), findsOneWidget);
    });
  });

  testWidgets('o cartão da Introdução diz se está aberto', (tester) async {
    await tester.runAsync(() => Conteudo.instancia.introducao('joao'));
    await montar(
      tester,
      ListView(children: const [TabernaculoAberturaDeLivro(slug: 'joao')]),
    );
    await tester.pumpAndSettle();
    final cartao = find.bySemanticsLabel(
      RegExp('Bíblia de Estudo Charles Haddon Spurgeon'),
    );
    expect(
      tester.getSemantics(cartao),
      isSemantics(isButton: true, hasExpandedState: true, isExpanded: false),
    );
    await tester.tap(find.text('Bíblia de Estudo Charles Haddon Spurgeon'));
    await tester.pumpAndSettle();
    expect(
      tester.getSemantics(cartao.first),
      isSemantics(isButton: true, hasExpandedState: true, isExpanded: true),
    );
  });

  testWidgets('"Ir para" quebra a linha com fonte grande em 320', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final referencia = TabernaculoCartaoDeReferencia(
      referencia: (
        // O nome mais longo do cânon.
        livroPorSlug('1tessalonicenses')!,
        5,
        16,
        18,
      ),
    );
    await montar(tester, referencia, escala: 2);
    expect(tester.takeException(), isNull);
  });

  for (final MapEntry(key: nome, value: brilho) in temas.entries) {
    testWidgets('peças novas passam nas diretrizes, tema $nome', (
      tester,
    ) async {
      final semantica = tester.ensureSemantics();
      var tentativas = 0;
      await montar(
        tester,
        ListView(
          children: [
            TabernaculoCartao(
              titulo: 'Leitura de hoje',
              child: TabernaculoFalhaNoCartao(
                mensagem: 'Não foi possível carregar o cronograma',
                aoTentarDeNovo: () => tentativas++,
              ),
            ),
            // Fora da faixa pedida, com fala divina e o número recuado.
            for (final recorte in [true, false])
              TabernaculoLinhaDeVersiculo(
                livro: 'joao',
                capituloNumero: 3,
                referencia: 'João 3',
                numero: recorte ? 16 : 17,
                texto: 'Porque Deus amou o mundo.',
                comentario: null,
                falasDivinas: const [(0, 25)],
                noRecorte: recorte,
                selecionando: false,
                selecionado: false,
                aoAlternarSelecao: () {},
              ),
          ],
        ),
        brilho: brilho,
      );
      await passaNasDiretrizes(tester);
      await tester.tap(find.text('Tentar de novo'));
      expect(tentativas, 1);
      semantica.dispose();
    });
  }
  testWidgets('versículo da referência pulsa uma vez e assenta', (
    tester,
  ) async {
    Widget linha(Object? chave) => TabernaculoLinhaDeVersiculo(
      livro: 'joao',
      capituloNumero: 3,
      referencia: 'João 3',
      numero: 16,
      texto: 'Porque Deus amou o mundo.',
      comentario: null,
      falasDivinas: const [],
      noRecorte: true,
      destacado: chave != null,
      chaveDoDestaque: chave,
      selecionando: false,
      selecionado: false,
      aoAlternarSelecao: () {},
    );
    double alfaDoFundo() {
      final caixa = tester.widget<AnimatedContainer>(
        find.descendant(
          of: find.byType(TabernaculoLinhaDeVersiculo),
          matching: find.byType(AnimatedContainer),
        ),
      );
      return (caixa.decoration! as BoxDecoration).color!.a;
    }

    await montar(tester, linha('joao/3/16-16'));
    await tester.pump(const Duration(milliseconds: 60));
    expect(alfaDoFundo(), greaterThan(0.02));

    await tester.pumpAndSettle();
    expect(alfaDoFundo(), closeTo(0, 0.001));

    // Redesenho da mesma faixa não repete; faixa nova pulsa de novo.
    await montar(tester, linha('joao/3/16-16'));
    await tester.pump(const Duration(milliseconds: 60));
    expect(alfaDoFundo(), closeTo(0, 0.001));
    await montar(tester, linha('joao/3/17-17'));
    await tester.pump(const Duration(milliseconds: 60));
    expect(alfaDoFundo(), greaterThan(0.02));
    await tester.pumpAndSettle();
  });
}
