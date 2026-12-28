import 'dart:convert';

import 'package:tabernaculo/dados/biblioteca.dart';
import 'package:tabernaculo/dados/ler_asset.dart';
import 'package:tabernaculo/dados/revista.dart';
import 'package:tabernaculo/dados/sermoes.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// A Biblioteca dividida obra por obra (28/12/2026): pasta da obra com
/// índice leve e um JSON por capítulo sem zero à esquerda, revista em
/// pasta por ano, e o JSON único antigo como queda da transição. Os
/// dados de exemplo entram pelo canal de assets, no formato exato que
/// `tools/biblioteca/dividir_biblioteca.py` grava.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  void servir(Map<String, Object> assets, List<String> pedidos) {
    final mensageiro =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    mensageiro.setMockMessageHandler('flutter/assets', (mensagem) async {
      final chave = utf8.decode(mensagem!.buffer.asUint8List());
      pedidos.add(chave);
      final dados = assets[chave];
      if (dados == null) return null;
      return ByteData.sublistView(utf8.encode(json.encode(dados)));
    });
    addTearDown(() => mensageiro.setMockMessageHandler('flutter/assets', null));
  }

  test('variantes do nome aceitam com e sem zero à esquerda', () {
    expect(variantesDoNome('assets/biblia/genesis/1.json'), [
      'assets/biblia/genesis/1.json',
      'assets/biblia/genesis/0001.json',
    ]);
    expect(variantesDoNome('assets/biblia/genesis/0001.json'), [
      'assets/biblia/genesis/0001.json',
      'assets/biblia/genesis/1.json',
    ]);
    expect(
      variantesDoNome('assets/devocionais/promessas/1-1.json'),
      contains('assets/devocionais/promessas/01-01.json'),
    );
    expect(
      variantesDoNome('assets/devocionais/promessas/01-01.json'),
      contains('assets/devocionais/promessas/1-1.json'),
    );
    expect(
      variantesDoNome(
        'assets/biblioteca/revista/a_espada_e_a_colher_de_pedreiro/'
        '1865/1_en.json',
      ),
      contains(
        'assets/biblioteca/revista/a_espada_e_a_colher_de_pedreiro/'
        '1865/0001_en.json',
      ),
    );
    // Número com zero no meio não perde o zero: 101 com zero é 0101, e
    // sem zero continua 101.
    expect(variantesDoNome('assets/biblia/salmos/101.json'), [
      'assets/biblia/salmos/101.json',
      'assets/biblia/salmos/0101.json',
    ]);
    expect(variantesDoNome('assets/biblia/salmos/0101.json'), [
      'assets/biblia/salmos/0101.json',
      'assets/biblia/salmos/101.json',
    ]);
  });

  test(
    'livro dividido: índice leve para o sumário, capítulo um por vez',
    () async {
      const slug = 'somente_pela_graca';
      const pasta = 'assets/biblioteca/livros/$slug';
      final pedidos = <String>[];
      servir({
        '$pasta/indice.json': {
          'slug': slug,
          'capitulos': [
            {
              'titulo': 'Capítulo um',
              'arquivo': '1.json',
              'inicio': ['Primeiro parágrafo.'],
            },
            {
              'titulo': 'Capítulo dois',
              'arquivo': '2.json',
              'inicio': ['Abertura do dois.'],
            },
          ],
        },
        '$pasta/2.json': {
          'titulo': 'Capítulo dois',
          'paragrafos': ['Abertura do dois.', 'Meio.', 'Fim.'],
        },
      }, pedidos);
      Biblioteca.instancia.esquecer(slug);
      addTearDown(() => Biblioteca.instancia.esquecer(slug));

      final indice = await Biblioteca.instancia.capitulos(slug);
      expect(indice, hasLength(2));
      expect(indice!.first.paragrafos, ['Primeiro parágrafo.']);
      // O sumário lê só o índice: nenhum capítulo foi pedido ainda.
      expect(pedidos, ['$pasta/indice.json']);

      final capitulo = await Biblioteca.instancia.capitulo(slug, 1);
      expect(capitulo!.paragrafos, hasLength(3));
      expect(pedidos.last, '$pasta/2.json');
      // Guardado: abrir de novo não relê o arquivo.
      await Biblioteca.instancia.capitulo(slug, 1);
      expect(pedidos.where((c) => c.endsWith('/2.json')), hasLength(1));
    },
  );

  test('sem índice, cai para o JSON único antigo', () async {
    const slug = 'somente_pela_graca';
    final pedidos = <String>[];
    servir({
      'assets/biblioteca/livros/$slug.json': {
        'slug': slug,
        'capitulos': [
          {
            'titulo': 'Capítulo um',
            'paragrafos': ['Texto inteiro.', 'Segundo.'],
          },
        ],
      },
    }, pedidos);
    Biblioteca.instancia.esquecer(slug);
    addTearDown(() => Biblioteca.instancia.esquecer(slug));

    final capitulos = await Biblioteca.instancia.capitulos(slug);
    expect(capitulos!.single.paragrafos, hasLength(2));
    expect(capitulos.single.arquivo, isNull);
    final capitulo = await Biblioteca.instancia.capitulo(slug, 0);
    expect(capitulo!.paragrafos, hasLength(2));
  });

  test('índice sem zero lê arquivo ainda com zero, e o contrário', () async {
    const slug = 'o_pulpito_do_tabernaculo_metropolitano';
    const pasta = 'assets/biblioteca/sermoes/$slug';
    final pedidos = <String>[];
    servir({
      '$pasta/indice_en.json': {
        'slug': slug,
        'capitulos': [
          {
            'titulo': '348. The First Sermon',
            'arquivo': '1_en.json',
            'inicio': ['Delivered on january 4, 1857'],
          },
          {
            'titulo': '349. The Second Sermon',
            'arquivo': '0002_en.json',
            'inicio': ['Delivered on january 4, 1857'],
          },
        ],
      },
      // O primeiro ainda com zero no disco, o segundo já sem: a transição
      // do ajuste do Metropolitano não quebra a leitura em nenhum sentido.
      '$pasta/0001_en.json': {
        'titulo': '348. The First Sermon',
        'paragrafos': ['Delivered on january 4, 1857', 'Corpo.'],
      },
      '$pasta/2_en.json': {
        'titulo': '349. The Second Sermon',
        'paragrafos': ['Delivered on january 4, 1857', 'Corpo.'],
      },
    }, pedidos);
    Biblioteca.instancia.esquecer(slug);
    addTearDown(() => Biblioteca.instancia.esquecer(slug));

    final indice = await Biblioteca.instancia.capitulos(slug);
    expect(indice!.first.numero, 348);
    expect(
      (await Biblioteca.instancia.capitulo(slug, 0))!.paragrafos,
      hasLength(2),
    );
    expect(
      (await Biblioteca.instancia.capitulo(slug, 1))!.paragrafos,
      hasLength(2),
    );
    expect(temMetadadosDeSermoes(indice), isTrue);
  });

  test('revista dividida por ano: busca e filtro pelo índice', () async {
    const slug = 'a_espada_e_a_colher_de_pedreiro';
    const pasta = 'assets/biblioteca/revista/$slug';
    final pedidos = <String>[];
    servir({
      '$pasta/indice_en.json': {
        'slug': slug,
        'capitulos': [
          {
            'titulo': 'Preface to the 1865 Volume',
            'ano': 1865,
            'arquivo': '1865/1_en.json',
            'inicio': ['Preface.'],
          },
          {
            'titulo': 'January 1892: The Last Text',
            'ano': 1892,
            'arquivo': '1892/1_en.json',
            'inicio': ['Opening.'],
          },
        ],
      },
      '$pasta/1892/1_en.json': {
        'titulo': 'January 1892: The Last Text',
        'ano': 1892,
        'paragrafos': ['Opening.', 'Body.', 'End.'],
      },
    }, pedidos);
    Biblioteca.instancia.esquecer(slug);
    addTearDown(() => Biblioteca.instancia.esquecer(slug));

    final indice = await Biblioteca.instancia.capitulos(slug);
    expect(indice, hasLength(2));
    // Busca e filtros trabalham sobre o índice, sem baixar texto: só os
    // índices foram pedidos (o final, que falta, e o _en).
    expect(pedidos, ['$pasta/indice.json', '$pasta/indice_en.json']);
    expect(anosDaRevista.first, 1865);
    expect(anosDaRevista.last, 1892);
    expect(contagemDaRevistaPorAno(indice!), {1865: 1, 1892: 1});
    expect(
      indice.where((c) => textoDaRevistaPassa(c, ano: 1892)).single.titulo,
      contains('Last'),
    );
    expect(
      indice.where((c) => textoDaRevistaPassa(c, busca: 'preface')).single.ano,
      1865,
    );

    final texto = await Biblioteca.instancia.capitulo(slug, 1);
    expect(texto!.paragrafos, hasLength(3));
    expect(pedidos.last, '$pasta/1892/1_en.json');
  });
}
