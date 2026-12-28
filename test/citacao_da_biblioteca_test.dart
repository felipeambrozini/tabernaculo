import 'package:tabernaculo/dados/biblioteca.dart';
import 'package:tabernaculo/dados/citacoes_da_biblioteca.dart';
import 'package:tabernaculo/dados/modelos.dart';
import 'package:tabernaculo/funcoes/citacao_da_biblioteca.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// A remissão da resposta do chat a um livro da Biblioteca: o marcador que o
/// modelo escreve, o capítulo que o aplicativo escolhe e o link que a tela
/// desenha.

void main() {
  final consolador = obrasDaBiblioteca.firstWhere(
    (obra) => obra.slug == 'o_consolador_dos_aflitos',
  );

  group('obraDoMarcador', () {
    test('aceita o slug do histórico e o título que o modelo copiou', () {
      expect(obraDoMarcador('o_consolador_dos_aflitos'), same(consolador));
      expect(obraDoMarcador('O Consolador dos Aflitos'), same(consolador));
      // O modelo pode repetir o subtítulo da lista do sistema.
      expect(
        obraDoMarcador(
          'O Consolador dos Aflitos: Sete discursos sobre Isaías 61',
        ),
        same(consolador),
      );
      expect(obraDoMarcador('Livro Inventado'), isNull);
    });
  });

  group('semMarcadoresDeCitacao', () {
    test('devolve o título ao modelo, sem o número do capítulo', () {
      expect(
        semMarcadoresDeCitacao(
          'Como escrevi no [[o_consolador_dos_aflitos#4]], a dor não é sinal.',
        ),
        'Como escrevi no O Consolador dos Aflitos, a dor não é sinal.',
      );
    });

    test('texto sem marcador volta como veio', () {
      expect(semMarcadoresDeCitacao('Amem.'), 'Amem.');
    });
  });

  group('pedacosDaResposta', () {
    test('separa o texto das menções e guarda o capítulo', () {
      final pedacos = pedacosDaResposta(
        'Como escrevi no [[o_consolador_dos_aflitos#4]], a dor não é sinal.',
      );
      expect(pedacos, hasLength(3));
      expect((pedacos[0] as TextoDaResposta).texto, 'Como escrevi no ');
      final citacao = pedacos[1] as CitacaoDaBiblioteca;
      expect(citacao.obra.slug, 'o_consolador_dos_aflitos');
      expect(citacao.capitulo, 4);
      expect((pedacos[2] as TextoDaResposta).texto, ', a dor não é sinal.');
    });

    test('título desconhecido vira texto, sem colchetes', () {
      final pedacos = pedacosDaResposta(
        'Como escrevi no [[Livro Inventado]], a dor não é sinal.',
      );
      expect(
        pedacos.map((p) => p is TextoDaResposta ? p.texto : '').join(),
        'Como escrevi no Livro Inventado, a dor não é sinal.',
      );
    });

    test('sem capítulo válido, a menção fica no livro, sem link', () {
      for (final texto in [
        '[[o_consolador_dos_aflitos]]',
        '[[o_consolador_dos_aflitos#0]]',
        '[[o_consolador_dos_aflitos#nn]]',
      ]) {
        final pedacos = pedacosDaResposta(texto);
        expect(pedacos.single, isA<CitacaoDaBiblioteca>());
        expect(
          (pedacos.single as CitacaoDaBiblioteca).capitulo,
          isNull,
          reason: texto,
        );
      }
    });
  });

  group('spansDaResposta', () {
    test('o link cobre só "capítulo N"; o título vem no texto comum', () {
      final spans = spansDaResposta(
        pedacosDaResposta(
          'Como escrevi no [[o_consolador_dos_aflitos#4]], a dor.',
        ),
        estiloDoLink: const TextStyle(color: Colors.blue),
        aoAbrir: (_, _) {},
      );
      expect(spans, hasLength(4));
      expect((spans[0] as TextSpan).text, 'Como escrevi no ');
      expect(spans[1], isA<WidgetSpan>());
      expect((spans[2] as TextSpan).text, ' de O Consolador dos Aflitos');
      expect((spans[3] as TextSpan).text, ', a dor.');
    });

    testWidgets('o toque na menção abre o capítulo com rótulo próprio', (
      tester,
    ) async {
      final semantica = tester.ensureSemantics();
      ObraDaBiblioteca? obraAberta;
      int? capituloAberto;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SelectionArea(
              child: Text.rich(
                TextSpan(
                  children: spansDaResposta(
                    pedacosDaResposta(
                      'Como escrevi no [[o_consolador_dos_aflitos#4]], a dor.',
                    ),
                    estiloDoLink: const TextStyle(color: Colors.blue),
                    aoAbrir: (obra, capitulo) {
                      obraAberta = obra;
                      capituloAberto = capitulo;
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      expect(
        find.bySemanticsLabel(
          'Abrir o capítulo 4 de O Consolador dos Aflitos na Biblioteca',
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('capítulo 4'));
      expect(obraAberta, same(consolador));
      expect(capituloAberto, 4);
      semantica.dispose();
    });
  });

  group('resolverCitacoesDaBiblioteca', () {
    test('escolhe o capítulo lendo o livro citado', () async {
      final resolvido = await resolverCitacoesDaBiblioteca(
        'Como escrevi no [[Um Catecismo Puritano]], é isso.',
        'O que as Escrituras ensinam principalmente?',
      );
      // A pergunta 3 do catecismo é a que trata exatamente do assunto.
      expect(resolvido, 'Como escrevi no [[um_catecismo_puritano#3]], é isso.');
    });

    test('o marcador já resolvido no histórico mantém o capítulo', () async {
      expect(
        await resolverCitacoesDaBiblioteca(
          '[[um_catecismo_puritano#2]]',
          'O que as Escrituras ensinam principalmente?',
        ),
        '[[um_catecismo_puritano#2]]',
      );
    });

    test('livro desconhecido vira palavra comum, sem colchetes', () async {
      expect(
        await resolverCitacoesDaBiblioteca(
          'Como escrevi no [[Livro Inventado]], a dor não é sinal.',
          'ansiedade',
        ),
        'Como escrevi no Livro Inventado, a dor não é sinal.',
      );
    });

    test('resposta sem marcador volta como veio', () async {
      expect(await resolverCitacoesDaBiblioteca('Amem.', 'ansiedade'), 'Amem.');
    });
  });
}
