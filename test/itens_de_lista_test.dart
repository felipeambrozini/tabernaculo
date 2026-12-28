import 'dart:convert';
import 'dart:io';

import 'package:tabernaculo/funcoes/itens_de_lista.dart';
import 'package:flutter_test/flutter_test.dart';

/// A lista que vem corrida dentro de um parágrafo (devocionais e livros da
/// Biblioteca) aparece com um item por linha. A divisão é só da exibição: o
/// parágrafo segue um só nos dados, e o índice de favorito, nota e progresso
/// não muda.
void main() {
  group('divide', () {
    test('o devocional da noite de 17/12: introdução e os quatro pontos', () {
      final dia = _diaDoDevocional(
        'manha_noite',
        'manha_e_noite.json',
        '17-12',
      );
      final texto =
          (dia['noite'] as Map<String, dynamic>)['devocional'] as String;

      final itens = itensDeLista(texto);

      expect(itens, hasLength(5));
      expect(itens[0], startsWith('Jesus, o grande EU SOU'));
      expect(itens[0], endsWith('quatro privilégios preciosos.'));
      expect(itens[1], startsWith('1. Será salvo.'));
      expect(itens[2], startsWith('2. Entrará.'));
      expect(itens[3], startsWith('3. Sairá.'));
      expect(itens[4], startsWith('4. Achará pastagens.'));
    });

    test('números com ponto depois de dois-pontos', () {
      expect(itensDeLista('Três coisas: 1. Fé. 2. Esperança. 3. Amor.'), [
        'Três coisas:',
        '1. Fé.',
        '2. Esperança.',
        '3. Amor.',
      ]);
    });

    test('números entre parênteses, com e sem ponto', () {
      expect(
        itensDeLista('Deram-Lhe honras. (1.) Uma procissão. (2.) Vinho.'),
        ['Deram-Lhe honras.', '(1.) Uma procissão.', '(2.) Vinho.'],
      );
      expect(itensDeLista('Santidade: (1) Natureza. (2) Hábitos.'), [
        'Santidade:',
        '(1) Natureza.',
        '(2) Hábitos.',
      ]);
    });

    test('algarismos romanos', () {
      expect(itensDeLista('Verso 8. (I.) A característica. (II.) O tema.'), [
        'Verso 8.',
        '(I.) A característica.',
        '(II.) O tema.',
      ]);
      expect(itensDeLista('I. O pecado. II. A graça. III. A glória.'), [
        'I. O pecado.',
        'II. A graça.',
        'III. A glória.',
      ]);
    });

    test('letras com parêntese', () {
      expect(itensDeLista('Duas razões: a) A lei. b) O amor.'), [
        'Duas razões:',
        'a) A lei.',
        'b) O amor.',
      ]);
      expect(itensDeLista('Duas razões: (a) A lei. (b) O amor.'), [
        'Duas razões:',
        '(a) A lei.',
        '(b) O amor.',
      ]);
    });

    test('item que começa em minúscula depois de dois-pontos', () {
      expect(
        itensDeLista(
          'Não pode ser presa, pois: 1. é a voz de Deus; '
          '2. é acompanhada pelo Espírito.',
        ),
        [
          'Não pode ser presa, pois:',
          '1. é a voz de Deus;',
          '2. é acompanhada pelo Espírito.',
        ],
      );
    });

    test('parágrafo que continua a lista do anterior, com zero à esquerda', () {
      expect(itensDeLista('03. O pecado é ruim. 04. Era uma boa frase.'), [
        '03. O pecado é ruim.',
        '04. Era uma boa frase.',
      ]);
      expect(itensDeLista('6. Esteja fazendo o bem. 7. Ponha diante de si.'), [
        '6. Esteja fazendo o bem.',
        '7. Ponha diante de si.',
      ]);
    });

    test('lista aninhada: o tópico não se repete, os subitens sim', () {
      expect(itensDeLista('2. Operação santa: (1) Natureza. (2) Hábitos.'), [
        '2. Operação santa:',
        '(1) Natureza.',
        '(2) Hábitos.',
      ]);
    });

    test('a referência entre parênteses no fim do item fica no item', () {
      expect(
        itensDeLista('1. É graça. (1 João 3:1.) Considera. 2. Excede tudo.'),
        ['1. É graça. (1 João 3:1.) Considera.', '2. Excede tudo.'],
      );
    });
  });

  group('não divide', () {
    for (final (caso, texto) in [
      ('referência bíblica', 'Leia 1 Coríntios 13:1. O amor é paciente.'),
      ('referência com número de livro', 'Veja 1 João 1:9. 2 Pedro fala.'),
      ('capítulo com ponto', 'Leia o Salmo 23. O Senhor é o meu pastor.'),
      ('o "I" do inglês', 'He said, I am here. I. Then he left.'),
      ('data', 'Pregado em 25 de dezembro de 1854. 2. Foi bem recebido.'),
      ('abreviatura de volume', 'Vol. I. Gênesis, 18/-. Vol. II. Êxodo.'),
      ('abreviatura de capítulo', 'Veja o cap. 1. Ele trata. cap. 2. Ele.'),
      ('um item só', '1. A Sagrada Escritura é a regra (2 Timóteo 3:15-17).'),
      ('sequência que não começa em 1', 'O ano de 2. Depois 3. Fim.'),
      ('ano de quatro algarismos', 'Londres, 1858. Contém notas. 1859. Mais.'),
      ('letra com ponto', 'Ela foi a. B. Depois veio b. C. de novo.'),
      ('item que não começa palavra', 'Somou: 1. 2. 3.'),
    ]) {
      test(caso, () => expect(itensDeLista(texto), [texto]));
    }

    test('a enumeração em prosa, com o último item colado ao "e"', () {
      const texto =
          'Tomou três pontos: (1) o nosso arsenal, a Palavra; (2) o nosso '
          'exército, a Igreja; e (3) a nossa força, o Espírito.';
      expect(itensDeLista(texto), [texto]);
    });

    test('a Confissão de 1689: artigo numerado com prova bíblica', () {
      for (final paragrafo in _paragrafosDaObra(
        'assets/biblioteca/livros/confissao_de_fe_batista_de_1689',
      )) {
        expect(itensDeLista(paragrafo), [paragrafo]);
      }
    });
  });

  test('em todos os devocionais e livros, juntar os itens devolve o texto '
      'original', () {
    final textos = <String>[
      for (final (pasta, antigo) in [
        ('manha_noite', 'manha_e_noite.json'),
        ('promessas', 'promessas_de_deus.json'),
      ])
        ..._textosDeDevocionais(pasta, antigo),
      for (final arquivo in Directory(
        'assets/biblioteca',
      ).listSync(recursive: true).whereType<File>())
        // A obra de um JSON só e os capítulos da dividida, sem o índice
        // (só o início de cada capítulo) e sem o inglês ainda por
        // traduzir, que não é o texto que a tela mostra.
        if (arquivo.path.endsWith('.json') &&
            !arquivo.path.endsWith('_en.json') &&
            !arquivo.uri.pathSegments.last.startsWith('indice'))
          ..._paragrafosDoArquivo(arquivo),
    ];
    var divididos = 0;
    for (final texto in textos) {
      final itens = itensDeLista(texto);
      if (itens.length > 1) divididos++;
      expect(itens.join(' '), texto);
      expect(itens.where((item) => item.trim().isEmpty), isEmpty);
    }
    // Uma rede para mudança de regra: se a conta despencar, a detecção parou
    // de pegar listas; se disparar, começou a pegar o que não é lista.
    expect(divididos, inInclusiveRange(600, 900));
  });
}

/// Um dia de devocional: do arquivo do dia no dividido, da chave no
/// JSON único da transição.
Map<String, dynamic> _diaDoDevocional(
  String pasta,
  String antigo,
  String chave,
) {
  // O arquivo do dia é sem zero (`1-1.json`); a chave do índice e a
  // divisão antiga são com zero (`01-01.json`). Aceita os dois.
  for (final nome in {chave, _semZero(chave)}) {
    final dividido = File('assets/devocionais/$pasta/$nome.json');
    if (dividido.existsSync()) {
      return jsonDecode(dividido.readAsStringSync()) as Map<String, dynamic>;
    }
  }
  final dados =
      jsonDecode(File('assets/devocionais/$pasta/$antigo').readAsStringSync())
          as Map<String, dynamic>;
  return dados[chave] as Map<String, dynamic>;
}

Iterable<String> _textosDeDevocionais(String pasta, String antigo) sync* {
  final indice = File('assets/devocionais/$pasta/indice.json');
  final dias = indice.existsSync()
      ? [
          for (final cru
              in (jsonDecode(indice.readAsStringSync())
                      as Map<String, dynamic>)['dias']
                  as List)
            _diaDoDevocional(
              pasta,
              antigo,
              // O nome do arquivo do dia; a data do índice é com zero
              // e o arquivo, sem.
              ((cru as Map<String, dynamic>)['arquivo'] as String?)?.replaceAll(
                    '.json',
                    '',
                  ) ??
                  cru['data'] as String,
            ),
        ]
      : [
          for (final dia
              in (jsonDecode(
                        File(
                          'assets/devocionais/$pasta/$antigo',
                        ).readAsStringSync(),
                      )
                      as Map<String, dynamic>)
                  .values)
            dia as Map<String, dynamic>,
        ];
  for (final mapa in dias) {
    if (mapa['devocional'] case final String texto) {
      yield texto;
      continue;
    }
    for (final periodo in mapa.values) {
      if (periodo case {'devocional': final String texto}) yield texto;
    }
  }
}

String _semZero(String chave) => chave
    .split('-')
    .map((parte) => int.tryParse(parte)?.toString() ?? parte)
    .join('-');

/// Os parágrafos de uma obra da Biblioteca, dividida (pasta com um JSON
/// por capítulo) ou ainda de um JSON só, na transição.
Iterable<String> _paragrafosDaObra(String caminho) {
  final pasta = Directory(caminho);
  if (pasta.existsSync()) {
    return [
      for (final arquivo in pasta.listSync().whereType<File>())
        if (arquivo.path.endsWith('.json') &&
            !arquivo.uri.pathSegments.last.startsWith('indice'))
          ..._paragrafosDoArquivo(arquivo),
    ];
  }
  return _paragrafosDoArquivo(File('$caminho.json'));
}

/// Os parágrafos de um arquivo: o capítulo dividido traz `paragrafos`
/// direto; o JSON único traz a lista de capítulos.
Iterable<String> _paragrafosDoArquivo(File arquivo) {
  final dados = jsonDecode(arquivo.readAsStringSync()) as Map<String, dynamic>;
  if (dados['paragrafos'] case final List paragrafos) {
    return [for (final p in paragrafos) p as String];
  }
  return [
    for (final capitulo in dados['capitulos'] as List)
      for (final p in (capitulo as Map)['paragrafos'] as List) p as String,
  ];
}
