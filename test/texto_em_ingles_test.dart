import 'dart:convert';
import 'dart:io';

import 'package:tabernaculo/dados/biblioteca.dart';
import 'package:tabernaculo/dados/modelos.dart';
import 'package:tabernaculo/dados/texto_base.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Revista e púlpitos ainda sem tradução abrem pelo original em inglês
/// (`assets/livros/<slug>_en.json`, arquivo local fora do git), só atrás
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
