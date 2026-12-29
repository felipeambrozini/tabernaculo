import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:tabernaculo/dados/sons.dart';

void main() {
  tearDown(() {
    Sons.aoTocarParaTestes = null;
    Sons.semAnimacoesParaTestes = null;
  });

  group('WAV sintetizado', () {
    test('conclusão é um WAV de 1,1 s com som de verdade', () {
      final wav = Sons.wavDeConclusao();
      expect(String.fromCharCodes(wav.sublist(0, 4)), 'RIFF');
      expect(String.fromCharCodes(wav.sublist(8, 12)), 'WAVE');
      // 44 bytes de cabeçalho + 1,1 s a 22050 amostras de 2 bytes.
      expect(wav.length, 44 + (1.1 * 22050).round() * 2);
      expect(_maiorAmostra(wav), greaterThan(10000));
    });

    test('troca de capítulo é mais curta e mais baixa que a conclusão', () {
      final troca = Sons.wavDeTrocaDeCapitulo();
      expect(troca.length, 44 + (0.35 * 22050).round() * 2);
      expect(
        _maiorAmostra(troca),
        lessThan(_maiorAmostra(Sons.wavDeConclusao())),
      );
      expect(_maiorAmostra(troca), greaterThan(1000));
    });
  });

  group('tocar', () {
    test('cada som chama o gancho com o seu nome', () async {
      final tocados = <String>[];
      Sons.aoTocarParaTestes = tocados.add;
      Sons.semAnimacoesParaTestes = false;

      await Sons.conclusao();
      await Sons.trocaDeCapitulo();

      expect(tocados, ['conclusao', 'troca-de-capitulo']);
    });

    test('com animações reduzidas não toca nada', () async {
      final tocados = <String>[];
      Sons.aoTocarParaTestes = tocados.add;
      Sons.semAnimacoesParaTestes = true;

      await Sons.conclusao();
      await Sons.trocaDeCapitulo();

      expect(tocados, isEmpty);
    });
  });
}

int _maiorAmostra(Uint8List wav) {
  final dados = ByteData.sublistView(wav);
  var maior = 0;
  for (var i = 44; i + 1 < wav.length; i += 2) {
    final amostra = dados.getInt16(i, Endian.little).abs();
    if (amostra > maior) maior = amostra;
  }
  return maior;
}
