import 'dart:convert';
import 'dart:io';

import 'package:tabernaculo/dados/canon.dart';
import 'package:tabernaculo/dados/conteudo.dart';
import 'package:tabernaculo/dados/modelos.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_test/flutter_test.dart';

/// Estes testes leem os assets do disco. Não são um teste de widget: são a garantia
/// de que o texto extraído dos PDFs continua íntegro depois de qualquer mexida no
/// extrator, que é onde os erros silenciosos aparecem.
void main() {
  // Só para os testes de buscarDevocionais, que passam por `rootBundle`
  // (Conteudo lê os dois JSONs de devocional do bundle, não do disco direto
  // como o resto deste arquivo). Sem isto, `rootBundle.loadString` não tem
  // canal de plataforma para responder. Mesmo padrão de `fontes_test.dart`.
  TestWidgetsFlutterBinding.ensureInitialized();

  group('normalizacao da busca', () {
    test('ignora acento e caixa', () {
      expect(Conteudo.normalizar('CORAÇÃO'), 'coracao');
      expect(Conteudo.normalizar('Após'), 'apos');
      expect(Conteudo.normalizar('Jesus'), 'jesus');
    });

    test('preserva o comprimento, para o realce nao sair deslocado', () {
      // A tela de busca mapeia posicoes do texto normalizado de volta no original.
      // Se a normalizacao mudasse o tamanho, o destaque cairia na letra errada.
      const amostras = ['coração', 'ÁGUAS', 'Habacuque', 'após três dias'];
      for (final amostra in amostras) {
        expect(
          Conteudo.normalizar(amostra).length,
          amostra.length,
          reason: amostra,
        );
      }
    });
  });

  // A tradução interna da KJB 1611 está completa: os 66 livros estão em
  // assets/biblia/, um JSON por capítulo na pasta de cada livro, com o
  // índice leve ao lado (ver README.md e tools/biblia/dividir_biblia.py).
  // Na transição, livro ainda no JSON único também conta como presente,
  // do mesmo jeito que o app lê os dois formatos. Este grupo valida só os
  // livros já presentes; um livro ausente é pulado, não é falha. O total
  // exato de 31.102 versículos só faz sentido com os 66 prontos, e vira o
  // teste `skip` mais abaixo.
  bool livroPresente(String slug) =>
      File('assets/biblia/$slug/indice.json').existsSync() ||
      File('assets/biblia/$slug.json').existsSync();

  /// Os capítulos de um livro como mapa número -> {titulo, versiculos},
  /// lidos do formato dividido ou, na transição, do JSON único. No
  /// dividido, o índice também é conferido contra os arquivos: contagem
  /// de versículos e título de cada entrada batem com o capítulo.
  Map<String, dynamic> capitulosDoLivro(String slug) {
    final indice = File('assets/biblia/$slug/indice.json');
    if (!indice.existsSync()) {
      final dados =
          json.decode(File('assets/biblia/$slug.json').readAsStringSync())
              as Map<String, dynamic>;
      return dados['capitulos'] as Map<String, dynamic>;
    }
    final dados =
        json.decode(indice.readAsStringSync()) as Map<String, dynamic>;
    expect(dados['slug'], slug);
    final capitulos = <String, dynamic>{};
    for (final cru in dados['capitulos'] as List) {
      final entrada = cru as Map<String, dynamic>;
      final capitulo =
          json.decode(
                File(
                  'assets/biblia/$slug/${entrada['arquivo']}',
                ).readAsStringSync(),
              )
              as Map<String, dynamic>;
      expect(capitulo['numero'], entrada['numero'], reason: slug);
      expect(capitulo['titulo'], entrada['titulo'], reason: slug);
      expect(
        (capitulo['versiculos'] as Map).length,
        entrada['versiculos'],
        reason: '$slug ${entrada['numero']}',
      );
      capitulos['${entrada['numero']}'] = capitulo;
    }
    return capitulos;
  }

  /// Os dias de um devocional como mapa `DD-MM` -> dia, lidos do formato
  /// dividido (um arquivo por dia, com o índice leve ao lado) ou, na
  /// transição, do JSON único. No dividido, o índice também é conferido
  /// contra os dias: referência (e título, onde há) de cada leitura bate
  /// com o arquivo do dia.
  Map<String, dynamic> diasDoDevocional(String pasta, String antigo) {
    final indice = File('assets/devocionais/$pasta/indice.json');
    if (!indice.existsSync()) {
      return json.decode(
            File('assets/devocionais/$pasta/$antigo').readAsStringSync(),
          )
          as Map<String, dynamic>;
    }
    final dados =
        json.decode(indice.readAsStringSync()) as Map<String, dynamic>;
    expect(dados['livro'], pasta);
    final dias = <String, dynamic>{};
    for (final cru in dados['dias'] as List) {
      final entrada = cru as Map<String, dynamic>;
      final dia =
          json.decode(
                File(
                  'assets/devocionais/$pasta/${entrada['arquivo']}',
                ).readAsStringSync(),
              )
              as Map<String, dynamic>;
      for (final periodo in ['manha', 'noite']) {
        final noIndice = entrada[periodo] as Map<String, dynamic>?;
        if (noIndice == null) continue;
        final noDia = dia[periodo] as Map<String, dynamic>;
        expect(noDia['referencia'], noIndice['referencia'], reason: pasta);
        if (noIndice.containsKey('titulo')) {
          expect(noDia['titulo'], noIndice['titulo'], reason: pasta);
        }
      }
      if (entrada.containsKey('titulo')) {
        expect(dia['titulo'], entrada['titulo'], reason: pasta);
        expect(dia['referencia'], entrada['referencia'], reason: pasta);
      }
      dias[entrada['data'] as String] = dia;
    }
    return dias;
  }

  final livrosPresentes = canon
      .where((livro) => livroPresente(livro.slug))
      .toList();

  group('assets de Biblia', () {
    test('nenhum capitulo faltando e nenhum versiculo vazio', () {
      for (final livro in livrosPresentes) {
        final capitulos = capitulosDoLivro(livro.slug);
        expect(capitulos.length, livro.capitulos, reason: livro.nome);
        for (var n = 1; n <= livro.capitulos; n++) {
          final cap = capitulos['$n'] as Map<String, dynamic>?;
          expect(cap, isNotNull, reason: '${livro.nome} $n');
          final versiculos = cap!['versiculos'] as Map<String, dynamic>;
          expect(versiculos, isNotEmpty, reason: '${livro.nome} $n vazio');
          // O versiculo 1 tem de existir sempre: foi assim que se descobriu que o
          // texto do v.1 estava caindo no sobrescrito em alguns capitulos.
          expect(
            versiculos.containsKey('1'),
            isTrue,
            reason: '${livro.nome} $n:1',
          );
          for (final entrada in versiculos.entries) {
            expect(
              (entrada.value as String).trim(),
              isNotEmpty,
              reason: '${livro.nome} $n:${entrada.key}',
            );
          }
        }
      }
    });

    test(
      'total exato de 31.102 versiculos',
      () {
        var totalVersiculos = 0;
        for (final livro in canon) {
          for (final cap in capitulosDoLivro(livro.slug).values) {
            totalVersiculos +=
                ((cap as Map<String, dynamic>)['versiculos']
                        as Map<String, dynamic>)
                    .length;
          }
        }
        expect(totalVersiculos, 31102);
      },
      skip: livrosPresentes.length < canon.length
          ? 'faltam ${canon.length - livrosPresentes.length} livros traduzir'
          : false,
    );

    test(
      'sobrescrito do salmo fica no titulo, fora do versiculo 1',
      () {
        final cap3 = capitulosDoLivro('salmos')['3'] as Map<String, dynamic>;
        expect(cap3['titulo'] as String, contains('Davi'));
        final v1 = (cap3['versiculos'] as Map<String, dynamic>)['1'] as String;
        expect(v1, isNot(contains('Salmo de Davi')));
      },
      skip: !livroPresente('salmos') ? 'salmos ainda não foi traduzido' : false,
    );

    test('nenhum versiculo carrega texto de nota nem de apendice', () {
      const intrusos = [
        'Em hebraico',
        'A Septuaginta traz',
        'Table of Contents',
        'BVBooks',
        'http',
      ];
      for (final livro in livrosPresentes) {
        for (final cap in capitulosDoLivro(livro.slug).values) {
          for (final texto
              in ((cap as Map<String, dynamic>)['versiculos']
                      as Map<String, dynamic>)
                  .values) {
            for (final intruso in intrusos) {
              expect(
                texto as String,
                isNot(contains(intruso)),
                reason: livro.nome,
              );
            }
          }
        }
      }
    });
  });

  group('devocional Manha e Noite', () {
    test('366 dias, todos com manha e noite e com texto', () {
      final dados = diasDoDevocional('manha_noite', 'manha_e_noite.json');

      expect(dados.length, 366);
      // 29 de fevereiro existe no devocional, ao contrario do cronograma de leitura.
      expect(dados.containsKey('29-02'), isTrue);

      for (final entrada in dados.entries) {
        final dia = entrada.value as Map<String, dynamic>;
        for (final periodo in ['manha', 'noite']) {
          final leitura = dia[periodo] as Map<String, dynamic>?;
          expect(leitura, isNotNull, reason: '${entrada.key} $periodo');
          final texto = leitura!['devocional'] as String;
          expect(
            texto.length,
            // 01-01 noite é a mais curta das 732 entradas, com 439: um
            // parágrafo completo, não um defeito de extração.
            greaterThan(400),
            reason: '${entrada.key} $periodo',
          );
          expect(texto, isNot(contains('PLANO CRONOL')), reason: entrada.key);
        }
      }
    });

    test('a referencia de todo dia resolve livro, capitulo e versiculo', () {
      // A tela troca a referencia abreviada do asset pelo nome do livro por
      // extenso mais o versiculo completo da King James; se uma referencia não
      // resolvesse, o dia cairia de volta na abreviação crua em silêncio.
      //
      // O raro dia cita mais de uma passagem, separadas por vírgula ou "e"
      // (12 de julho pela manhã cita três); por isso a contagem de resolvidos
      // precisa bater com a contagem de trechos, não só ser maior que zero, ou
      // um dia com uma passagem faltando passaria em silêncio.
      final dados = diasDoDevocional('manha_noite', 'manha_e_noite.json');

      final naoResolvidas = <String>[];
      for (final entrada in dados.entries) {
        final dia = entrada.value as Map<String, dynamic>;
        for (final periodo in ['manha', 'noite']) {
          final referencia =
              (dia[periodo] as Map<String, dynamic>)['referencia'] as String;
          final trechos = trechosDaReferencia(referencia);
          if (versiculosDaReferencia(referencia).length != trechos.length) {
            naoResolvidas.add('${entrada.key} $periodo: "$referencia"');
          }
        }
      }
      expect(naoResolvidas, isEmpty);
    });
  });

  group('regexDePalavra', () {
    test('não casa o termo como pedaço de outra palavra', () {
      final regex = Conteudo.regexDePalavra(Conteudo.normalizar('amor'));
      expect(
        regex.hasMatch(Conteudo.normalizar('os amorreus habitavam a terra')),
        isFalse,
      );
      expect(regex.hasMatch(Conteudo.normalizar('Deus é amor')), isTrue);
    });
  });

  group('buscarDevocionais', () {
    test('acha um termo de Manhã com a leitura e a data certas', () async {
      final achados = await Conteudo.instancia.buscarDevocionais(
        'fatigantes peregrinações',
      );
      expect(achados, hasLength(1));
      expect(achados.single.leitura, 'manha');
      expect(achados.single.data, '01-01');
    });

    test('acha um termo de Promessas com a leitura "promessas"', () async {
      final achados = await Conteudo.instancia.buscarDevocionais(
        'primeira promessa ao homem caído',
      );
      expect(achados, hasLength(1));
      expect(achados.single.leitura, 'promessas');
      expect(achados.single.data, '01-01');
    });

    test(
      'acha um termo só de O Intérprete, com período e bloco certos',
      () async {
        final achados = await Conteudo.instancia.buscarDevocionais(
          'leitura em família deste ano',
        );
        expect(achados, hasLength(1));
        expect(achados.single.leitura, 'manha');
        expect(achados.single.interprete, isTrue);
        expect(achados.single.data, '01-01');
      },
    );

    test('ignora acento e caixa, igual à busca da Bíblia', () async {
      final achados = await Conteudo.instancia.buscarDevocionais(
        'FATIGANTES PEREGRINACOES',
      );
      expect(achados, hasLength(1));
    });

    test('acha a frase que vai de um verso ao outro da estrofe', () async {
      final achados = await Conteudo.instancia.buscarDevocionais(
        'de força em força e crescer diariamente',
      );
      expect(achados, hasLength(1));
      expect(achados.single.data, '23-12');
      expect(achados.single.texto, isNot(contains('\n')));
    });

    test('a estrofe vem em bloco próprio, um verso por linha', () async {
      final dev = await Conteudo.instancia.devocional(
        DateTime(2026, 12, 23),
        Periodo.manha,
      );
      expect(
        dev!.texto.split('\n\n').last,
        'Assim podemos ir de força em força\n'
        'e crescer diariamente na graça,\n'
        'até que, erguidos finalmente à Tua imagem,\n'
        'Te vejamos face a face.',
      );
    });

    test('o hino que o original imprime sem aspas também é estrofe', () async {
      final dev = await Conteudo.instancia.devocional(
        DateTime(2026, 12, 25),
        Periodo.noite,
      );
      expect(
        dev!.texto.split('\n\n').last,
        'Alegremente encerro este dia festivo,\n'
        'segurando o corno sagrado do altar;\n'
        'os meus deslizes e faltas são lavados,\n'
        'o Cordeiro suportou todos os meus excessos.',
      );
    });

    test('termo sem nenhum achado devolve lista vazia', () async {
      final achados = await Conteudo.instancia.buscarDevocionais(
        'xilofone inexistente',
      );
      expect(achados, isEmpty);
    });

    test('menos de três letras devolve lista vazia, sem varrer nada', () async {
      final achados = await Conteudo.instancia.buscarDevocionais('jo');
      expect(achados, isEmpty);
    });
  });

  group('buscar na Biblia', () {
    test('duas passadas devolvem os mesmos achados', () async {
      // O texto normalizado fica em cache por livro depois da primeira
      // passada: a segunda precisa devolver exatamente o mesmo.
      final primeira = await Conteudo.instancia
          .buscar('deus', limite: 3)
          .toList();
      expect(primeira, hasLength(3));
      final segunda = await Conteudo.instancia
          .buscar('deus', limite: 3)
          .toList();
      expect(
        segunda.map((a) => '${a.livro}:${a.capitulo}:${a.versiculo}'),
        primeira.map((a) => '${a.livro}:${a.capitulo}:${a.versiculo}'),
      );
    });

    test('termo raro no fim do canon acha varrendo os capitulos', () async {
      // O índice leve não traz texto: a busca lê os arquivos de capítulo
      // livro por livro. Um termo que só aparece em Apocalipse prova que
      // a varredura chega ao fim, e não para nos primeiros livros.
      final achados = await Conteudo.instancia
          .buscar('alfa e o ômega')
          .toList();
      expect(achados, isNotEmpty);
      expect(achados.every((a) => a.livro == 'apocalipse'), isTrue);
    });

    test('capitulo abre pelo indice e pelo arquivo do capitulo', () async {
      final genesis1 = await Conteudo.instancia.capitulo('genesis', 1);
      expect(genesis1.nome, 'Gênesis');
      expect(
        genesis1.versiculos.first.$2,
        'No princípio, Deus criou os céus e a terra.',
      );
      final salmo23 = await Conteudo.instancia.capitulo('salmos', 23);
      expect(salmo23.versiculos, hasLength(6));
      expect(salmo23.versiculos.first.$2, contains('O SENHOR é o meu pastor'));
    });
  });

  group('devocional Promessas de Deus', () {
    test('a referencia de todo dia resolve livro, capitulo e versiculo(s)', () {
      // Promessas de Deus agora também busca o versículo ao vivo, para a pessoa
      // resolver a referência; e ela às vezes é uma faixa de dois versículos
      // ("Salmos 102:13-14"), não só um único versículo.
      final dados = diasDoDevocional('promessas', 'promessas_de_deus.json');

      final naoResolvidas = <String>[];
      for (final entrada in dados.entries) {
        final referencia =
            (entrada.value as Map<String, dynamic>)['referencia'] as String;
        if (faixaDeVersiculoDaReferencia(referencia) == null) {
          naoResolvidas.add('${entrada.key}: "$referencia"');
        }
      }
      expect(naoResolvidas, isEmpty);
    });
  });

  group('versículo e faixa', () {
    test(
      'versiculo devolve o texto pedido e vazio para número ausente',
      () async {
        final texto = await Conteudo.instancia.versiculo('joao', 3, 16);
        expect(texto, startsWith('Porque Deus amou o mundo'));
        expect(await Conteudo.instancia.versiculo('joao', 3, 999), '');
      },
    );

    test(
      'versiculoOuFaixa une os versículos de uma faixa por espaço',
      () async {
        final faixa = await Conteudo.instancia.versiculoOuFaixa(
          'salmos',
          102,
          13,
          14,
        );
        final soO13 = await Conteudo.instancia.versiculo('salmos', 102, 13);
        // A promessa inteira é o 13 mais o 14, unidos por espaço, não só o
        // primeiro (o caso comentado em conteudo.dart: "Salmos 102:13-14").
        expect(faixa, startsWith(soO13));
        expect(faixa, isNot(equals(soO13)));
        expect(faixa, contains(' '));
      },
    );

    test('faixa fora do capítulo devolve texto vazio', () async {
      expect(
        await Conteudo.instancia.versiculoOuFaixa('salmos', 102, 130, 140),
        '',
      );
    });

    test(
      'capitulo de livro ausente devolve capítulo vazio, sem estourar',
      () async {
        final cap = await Conteudo.instancia.capitulo('livro-inexistente', 1);
        expect(cap.versiculos, isEmpty);
        expect(cap.numero, 1);
      },
    );
  });

  group('índice de devocionais por capítulo', () {
    test(
      'Gênesis 1 encontra os devocionais de 05-01 (manhã e noite)',
      () async {
        await Conteudo.instancia.aquecerIndiceDeDevocionais();
        final achados = Conteudo.instancia.devocionaisDoCapitulo('genesis', 1);

        expect(
          achados,
          containsAll([
            const ItemDeDevocional(
              tipo: TipoDeDevocional.manha,
              chaveDoDia: '05-01',
            ),
            const ItemDeDevocional(
              tipo: TipoDeDevocional.noite,
              chaveDoDia: '05-01',
            ),
            // O Intérprete abre o ano em Gênesis 1, manhã e noite.
            const ItemDeDevocional(
              tipo: TipoDeDevocional.interpreteManha,
              chaveDoDia: '01-01',
            ),
            const ItemDeDevocional(
              tipo: TipoDeDevocional.interpreteNoite,
              chaveDoDia: '01-01',
            ),
          ]),
        );
      },
    );

    test('capítulo sem nenhum devocional devolve lista vazia', () async {
      await Conteudo.instancia.aquecerIndiceDeDevocionais();
      // Números não é citado por nenhum devocional nos assets atuais.
      expect(Conteudo.instancia.devocionaisDoCapitulo('numeros', 36), isEmpty);
    });
  });

  group('asset que falta', () {
    // Conteúdo ainda não escrito é o estado esperado e fica em silêncio; só
    // um arquivo publicado quebrado (JSON inválido) vira registro de erro.
    // Sem este teste, se o bundle lançasse outra coisa que não FlutterError
    // para asset ausente, cada livro sem introdução viraria erro no registro.
    test('não é registrado como erro', () async {
      final linhas = <String>[];
      final original = debugPrint;
      debugPrint = (mensagem, {wrapWidth}) => linhas.add(mensagem ?? '');
      addTearDown(() => debugPrint = original);

      expect(await Conteudo.instancia.introducao('nao-existe'), isNull);
      expect(await Conteudo.instancia.comentario('nao-existe', 1, 1), isNull);
      expect(linhas.where((l) => l.contains('Conteudo:')), isEmpty);
    });
  });
}
