import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tabernaculo/dados/canon.dart';
import 'package:tabernaculo/dados/estado.dart';
import 'package:tabernaculo/dados/modelos.dart';
import 'package:tabernaculo/widgets/widgets.dart';

/// Os dias crus de um asset de plano anual, como estão no disco.
List<Map<String, dynamic>> _diasCrus(String arquivo) => [
  for (final d
      in json.decode(File('assets/planos/$arquivo').readAsStringSync()) as List)
    d as Map<String, dynamic>,
];

List<DiaDoPlano> _plano(String arquivo) => [
  for (final d in _diasCrus(arquivo)) DiaDoPlano.doJson(d),
];

/// A sequência de capítulos do plano, na ordem dos dias.
List<(String, int)> _sequencia(List<DiaDoPlano> plano) => [
  for (final dia in plano)
    for (final faixa in dia.faixas)
      for (final capitulo in faixa.capitulos) (faixa.livro, capitulo),
];

void main() {
  group('os dois planos novos', () {
    for (final planoAnual in [
      PlanoAnual.cronologico,
      PlanoAnual.genesisApocalipse,
    ]) {
      for (final bissexto in [false, true]) {
        final arquivo = planoAnual.arquivoDoAno(bissexto: bissexto);
        final dias = _plano(arquivo);
        final total = bissexto ? 366 : 365;

        test('$arquivo tem $total dias e a Bíblia inteira uma vez', () {
          expect(dias.length, total);
          expect(dias.map((d) => d.data).toSet().length, total);
          if (bissexto) {
            expect(dias.map((d) => d.data), contains('29-02'));
          } else {
            expect(dias.map((d) => d.data), isNot(contains('29-02')));
          }
          final sequencia = _sequencia(dias);
          expect(sequencia.length, 1189);
          expect(sequencia.toSet().length, 1189);
          for (final livro in canon) {
            for (var capitulo = 1; capitulo <= livro.capitulos; capitulo++) {
              expect(
                sequencia,
                contains((livro.slug, capitulo)),
                reason: 'falta ${livro.nome} $capitulo em $arquivo',
              );
            }
          }
          expect(dias.first.rotulo, 'Gênesis 1 a 3');
          expect(dias.last.faixas.last.livro, 'apocalipse');
          expect(dias.last.faixas.last.ateCapitulo, 22);
        });

        test('$arquivo põe cada capítulo na sua faixa', () {
          for (final dia in _diasCrus(arquivo)) {
            for (final faixa in dia['ranges'] as List) {
              final f = faixa as Map<String, dynamic>;
              expect(
                f['fromChapter'],
                f['toChapter'],
                reason: '${dia['date']}: faixa agrupada em $arquivo',
              );
              expect(f.containsKey('fromVerse'), isFalse);
            }
          }
        });
      }
    }

    test('Gênesis a Apocalipse segue a ordem dos livros', () {
      final sequencia = _sequencia(_plano('genesis_apocalipse.json'));
      final canonica = [
        for (final livro in canon)
          for (var capitulo = 1; capitulo <= livro.capitulos; capitulo++)
            (livro.slug, capitulo),
      ];
      expect(sequencia, canonica);
    });

    test('o cronológico põe cada livro no seu tempo', () {
      final sequencia = _sequencia(_plano('cronologico.json'));
      int posicao(String livro, int capitulo) =>
          sequencia.indexOf((livro, capitulo));
      // Jó entre os patriarcas, antes de Abraão.
      expect(posicao('genesis', 11), lessThan(posicao('jo', 1)));
      expect(posicao('jo', 42), lessThan(posicao('genesis', 12)));
      // O Salmo 90, de Moisés, fecha o Pentateuco.
      expect(posicao('deuteronomio', 34), lessThan(posicao('salmos', 90)));
      expect(posicao('salmos', 90), lessThan(posicao('josue', 1)));
      // O Salmo 51 vem depois do pecado com Bate-Seba.
      expect(posicao('2samuel', 12), lessThan(posicao('salmos', 51)));
      // Jonas junto aos reis, depois de 2 Reis 14.
      expect(posicao('2reis', 14), lessThan(posicao('jonas', 1)));
      // Gálatas dentro de Atos, entre os capítulos 16 e 17.
      expect(posicao('atos', 16), lessThan(posicao('galatas', 1)));
      expect(posicao('galatas', 6), lessThan(posicao('atos', 17)));
    });
  });

  group('a escolha do plano anual', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    Future<Estado> reabrir() async =>
        Estado(await SharedPreferences.getInstance());

    test('sem escolha vale o cronograma de sempre', () async {
      final estado = await Estado.abrir();
      expect(estado.temEscolhaDoPlanoAnual(2027), isFalse);
      expect(estado.planoAnualDoAno(2027), PlanoAnual.tabernaculo);
    });

    test('a escolha de cada ano persiste e não vaza para o outro', () async {
      final estado = await Estado.abrir();
      await estado.definirPlanoAnual(2027, PlanoAnual.cronologico);
      expect(estado.temEscolhaDoPlanoAnual(2027), isTrue);
      expect(estado.temEscolhaDoPlanoAnual(2028), isFalse);
      expect(estado.planoAnualDoAno(2028), PlanoAnual.tabernaculo);

      final outro = await reabrir();
      expect(outro.planoAnualDoAno(2027), PlanoAnual.cronologico);
    });

    test('o progresso é de cada plano, sem marcar o outro', () async {
      final estado = await Estado.abrir();
      await estado.definirPlanoAnual(2027, PlanoAnual.cronologico);
      await estado.alternarLido(
        Estado.chaveDeLeitura(2027, '01-01', plano: PlanoAnual.cronologico),
      );
      expect(estado.diasLidosNoAno(2027), 1);
      // O progresso de um plano não marca o dia do outro: cada um tem as
      // suas chaves.
      await estado.definirPlanoAnual(2027, PlanoAnual.genesisApocalipse);
      expect(estado.diasLidosNoAno(2027), 0);
      await estado.definirPlanoAnual(2027, PlanoAnual.cronologico);
      expect(estado.diasLidosNoAno(2027), 1);
      expect(estado.anosAnterioresComLeitura(anoAtual: 2028), [2027]);
    });

    test('a escolha sobe na cópia e a mais recente vence na fusão', () async {
      final estado = await Estado.abrir();
      await estado.definirPlanoAnual(2027, PlanoAnual.cronologico);
      final copia = estado.exportar();

      SharedPreferences.setMockInitialValues({});
      final outro = await Estado.abrir();
      await outro.importar(copia);
      expect(outro.planoAnualDoAno(2027), PlanoAnual.cronologico);

      // Uma cópia velha, com escolha anterior, não desfaz a daqui.
      final velha = json.encode({
        'versao': 1,
        'marcacoes': [],
        'dias_lidos': [],
        'plano_anual': {
          '2027': {'plano': 'genesis_apocalipse', 'em': 1},
        },
      });
      await outro.importar(velha);
      expect(outro.planoAnualDoAno(2027), PlanoAnual.cronologico);
    });

    test('sair da conta apaga a escolha do aparelho', () async {
      final estado = await Estado.abrir();
      await estado.definirPlanoAnual(2027, PlanoAnual.cronologico);
      await estado.limparDadosPessoais();
      expect(estado.temEscolhaDoPlanoAnual(2027), isFalse);
      expect((await reabrir()).temEscolhaDoPlanoAnual(2027), isFalse);
    });
  });

  group('o diálogo da escolha', () {
    testWidgets('apresenta os três planos e devolve o escolhido', (
      tester,
    ) async {
      PlanoAnual? resultado;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  resultado = await showDialog<PlanoAnual>(
                    context: context,
                    builder: (_) => const TabernaculoEscolhaDoPlanoAnual(
                      ano: 2027,
                      inicial: PlanoAnual.tabernaculo,
                    ),
                  );
                },
                child: const Text('abrir'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('abrir'));
      await tester.pumpAndSettle();
      expect(find.text('Cronograma do Tabernáculo'), findsOneWidget);
      expect(find.text('Bíblia Em Ordem Cronológica'), findsOneWidget);
      expect(find.text('Gênesis a Apocalipse em Um Ano'), findsOneWidget);

      await tester.tap(find.text('Bíblia Em Ordem Cronológica'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Escolher este'));
      await tester.pumpAndSettle();
      expect(resultado, PlanoAnual.cronologico);
    });

    testWidgets('não tem Depois: a escolha é feita ali', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => showDialog<PlanoAnual>(
                  context: context,
                  barrierDismissible: false,
                  builder: (_) => const TabernaculoEscolhaDoPlanoAnual(
                    ano: 2027,
                    inicial: PlanoAnual.tabernaculo,
                  ),
                ),
                child: const Text('abrir'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('abrir'));
      await tester.pumpAndSettle();
      expect(find.text('Depois'), findsNothing);
      expect(find.text('Escolher este'), findsOneWidget);
    });
  });
}
