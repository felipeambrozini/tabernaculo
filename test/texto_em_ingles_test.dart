import 'dart:convert';
import 'dart:io';

import 'package:tabernaculo/dados/biblioteca.dart';
import 'package:tabernaculo/dados/modelos.dart';
import 'package:tabernaculo/dados/sermoes.dart';
import 'package:tabernaculo/dados/texto_base.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Revista e púlpitos ainda sem tradução abrem pelo original em inglês
/// (`assets/biblioteca/<seção>/<slug>_en.json`, arquivo local fora do
/// git), só atrás
/// da Biblioteca dividida. O `.json` final substitui o `_en` quando a
/// tradução fechar.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('as três obras em inglês ficam fora do catálogo', () {
    expect(obrasEmIngles, hasLength(3));
    for (final obra in obrasEmIngles) {
      expect(obra.textoEmIngles, isTrue, reason: obra.slug);
      expect(obra.totalDeCapitulos, greaterThan(0), reason: obra.slug);
      expect(obraPorSlug(obra.slug), isNull, reason: obra.slug);
      expect(obraParaAbrir(obra.slug), obra, reason: obra.slug);
    }
    expect(obraDaRevista.totalDeCapitulos, 1046);
    expect(obrasDosPulpitos.first.totalDeCapitulos, 335);
    expect(obrasDosPulpitos.last.totalDeCapitulos, 3225);
  });

  test('o _en nunca vai para o git', () {
    expect(File('.gitignore').readAsStringSync(), contains('*_en.json'));
  });

  test('sem o .json final, lê o _en e deriva número e ano', () async {
    final mensageiro =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    mensageiro.setMockMessageHandler('flutter/assets', (mensagem) async {
      final chave = utf8.decode(mensagem!.buffer.asUint8List());
      if (!chave.endsWith('_en.json')) return null;
      return ByteData.sublistView(
        utf8.encode(
          json.encode({
            'slug': 'o_pulpito_de_new_park_street',
            'capitulos': [
              {
                'titulo': '1. The Immutability of God',
                'paragrafos': [
                  'Delivered on sabbath morning, january 7, 1855 by the '
                      'rev. c. h. spurgeon at new park street chapel',
                  '"I am the LORD, I change not" (Malachi 3:6)',
                ],
              },
              {
                'titulo': 'January 1865: What Shall Be Done for Jesus?',
                'paragrafos': ['Texto da revista.'],
              },
            ],
          }),
        ),
      );
    });
    addTearDown(() => mensageiro.setMockMessageHandler('flutter/assets', null));
    Biblioteca.instancia.esquecer('o_pulpito_de_new_park_street');
    addTearDown(
      () => Biblioteca.instancia.esquecer('o_pulpito_de_new_park_street'),
    );

    final capitulos = await Biblioteca.instancia.capitulos(
      'o_pulpito_de_new_park_street',
    );
    expect(capitulos, hasLength(2));
    expect(capitulos!.first.numero, 1);
    expect(capitulos.first.ano, 1855);
    expect(capitulos.first.tema, isNull);
    expect(capitulos.last.numero, isNull);
    expect(capitulos.last.ano, 1865);
  });

  // O Tabernáculo Metropolitano é dividido: um JSON por sermão na pasta
  // dele, com indice_en.json ao lado enquanto está em inglês. O _en real
  // só existe no PC de quem traduz; aqui os dados de exemplo entram pelo
  // canal de assets, no formato exato da divisão.
  test('obra dividida: índice para o sumário, arquivo para o sermão', () async {
    const slug = 'o_pulpito_do_tabernaculo_metropolitano';
    const pasta = 'assets/biblioteca/sermoes/$slug';
    final pedidos = <String>[];
    final mensageiro =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    mensageiro.setMockMessageHandler('flutter/assets', (mensagem) async {
      final chave = utf8.decode(mensagem!.buffer.asUint8List());
      pedidos.add(chave);
      final dados = switch (chave) {
        '$pasta/indice_en.json' => {
          'slug': slug,
          'capitulos': [
            {
              'titulo': '348. The First Sermon',
              'arquivo': '0001_en.json',
              'inicio': [
                'Delivered on sabbath morning, january 4, 1857',
                '"I am the LORD, I change not" (Malachi 3:6)',
              ],
            },
            {
              'titulo': '349. The Second Sermon',
              'arquivo': '0002_en.json',
              'inicio': [
                'Delivered on sabbath evening, january 4, 1857',
                '"In the beginning God created" (Genesis 1:1)',
              ],
            },
          ],
        },
        '$pasta/0002_en.json' => {
          'titulo': '349. The Second Sermon',
          'paragrafos': [
            'Delivered on sabbath evening, january 4, 1857',
            '"In the beginning God created" (Genesis 1:1)',
            'Primeiro parágrafo do sermão inteiro.',
            'Último parágrafo do sermão inteiro.',
          ],
        },
        _ => null,
      };
      if (dados == null) return null;
      return ByteData.sublistView(utf8.encode(json.encode(dados)));
    });
    addTearDown(() => mensageiro.setMockMessageHandler('flutter/assets', null));
    Biblioteca.instancia.esquecer(slug);
    addTearDown(() => Biblioteca.instancia.esquecer(slug));

    // O sumário lê só o índice: nenhum arquivo de sermão foi pedido, e os
    // filtros trabalham sobre ele (número e ano derivados, texto-base do
    // início).
    final indice = await Biblioteca.instancia.capitulos(slug);
    expect(indice, hasLength(2));
    expect(pedidos.where((c) => c.contains('000')), isEmpty);
    expect(indice!.first.numero, 348);
    expect(indice.first.ano, 1857);
    expect(indice.first.paragrafos, hasLength(2));
    expect(temMetadadosDeSermoes(indice), isTrue);
    expect(anosDosSermoes(indice), [1857]);
    expect(
      indice.where((c) => sermaoPassa(c, busca: '349')).single.titulo,
      contains('Second'),
    );
    expect(
      indice
          .where((c) => sermaoPassa(c, livroDaBiblia: 'genesis'))
          .single
          .numero,
      349,
    );
    expect(contagemDeSermoesPorLivroDaBiblia(indice), {
      'malaquias': 1,
      'genesis': 1,
    });

    // Abrir o sermão lê o arquivo dele, inteiro, uma vez só.
    final sermao = await Biblioteca.instancia.capitulo(slug, 1);
    expect(sermao!.paragrafos, hasLength(4));
    expect(sermao.numero, 349);
    expect(sermao.arquivo, '0002_en.json');
    await Biblioteca.instancia.capitulo(slug, 1);
    expect(pedidos.where((c) => c.endsWith('0002_en.json')), hasLength(1));
    expect(await Biblioteca.instancia.capitulo(slug, 99), isNull);
  });

  test('texto-base em inglês filtra pelos 66 livros', () {
    const capitulo = CapituloDoLivro(
      titulo: '1. The Immutability of God',
      paragrafos: [
        'Delivered on sabbath morning, january 7, 1855',
        '"I am the LORD, I change not" (Malachi 3:6)',
      ],
    );
    expect(livroDoTextoBase(capitulo)?.slug, 'malaquias');
  });
}
