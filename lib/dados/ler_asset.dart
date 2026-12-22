import 'package:flutter/services.dart' show rootBundle;

/// O texto de um asset, sem o cache do Flutter: o `rootBundle.loadString`
/// guarda para sempre até a carga que falhou, e na web, onde o asset vem da
/// rede, o "Tentar de novo" repetia o mesmo erro até recarregar a página. Quem
/// chama já guarda o que carregou.
Future<String> lerAsset(String caminho) =>
    rootBundle.loadString(caminho, cache: false);
