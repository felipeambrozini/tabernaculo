import 'dart:convert';

import 'package:tabernaculo/dados/conteudo.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// O "Tentar de novo" só vale se a segunda tentativa chegar à rede: o
/// `rootBundle.loadString` guarda para sempre até a carga que falhou.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('uma carga que falhou é refeita na tentativa seguinte', () async {
    final mensageiro =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    var pedidos = 0;
    mensageiro.setMockMessageHandler('flutter/assets', (_) async {
      pedidos++;
      if (pedidos == 1) return null;
      return ByteData.sublistView(utf8.encode('[]'));
    });
    addTearDown(() => mensageiro.setMockMessageHandler('flutter/assets', null));

    await expectLater(Conteudo.instancia.plano(), throwsA(anything));
    expect(await Conteudo.instancia.plano(), isEmpty);
    expect(pedidos, 2);
  });
}
