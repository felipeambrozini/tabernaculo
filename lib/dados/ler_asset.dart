import 'package:flutter/foundation.dart' show FlutterError;
import 'package:flutter/services.dart' show rootBundle;

/// O texto de um asset, sem o cache do Flutter: o `rootBundle.loadString`
/// guarda para sempre até a carga que falhou, e na web, onde o asset vem da
/// rede, o "Tentar de novo" repetia o mesmo erro até recarregar a página. Quem
/// chama já guarda o que carregou.
Future<String> lerAsset(String caminho) =>
    rootBundle.loadString(caminho, cache: false);

/// Os nomes que o mesmo arquivo dividido pode ter na transição do zero à
/// esquerda: a regra de 28/12/2026 é nome sem zero (`1.json`, `1_en.json`,
/// `1-1.json` no devocional), mas divisão já rodada com zero (`0001.json`,
/// `01-01.json`) continua valendo, e o índice pode apontar para um nome
/// enquanto o arquivo no disco já tem o outro. Devolve [caminho] primeiro e
/// as variantes depois, sem repetir.
List<String> variantesDoNome(String caminho) {
  final corte = caminho.lastIndexOf('/');
  final pasta = corte < 0 ? '' : caminho.substring(0, corte + 1);
  final nome = caminho.substring(corte + 1);
  final semZero = nome.replaceAllMapped(
    RegExp(r'(^|[^0-9])0+([0-9])'),
    (m) => '${m[1]}${m[2]}',
  );
  // O caminho de volta, para índice já sem zero e arquivo ainda com ele:
  // número sozinho volta a quatro dígitos (Bíblia e Biblioteca) e data
  // dia-mês a dois e dois (devocional).
  final comZero = semZero
      .replaceAllMapped(
        RegExp(r'^([0-9]+)(_en)?\.json$'),
        (m) => '${m[1]!.padLeft(4, '0')}${m[2] ?? ''}.json',
      )
      .replaceAllMapped(
        RegExp(r'^([0-9]+)-([0-9]+)\.json$'),
        (m) => '${m[1]!.padLeft(2, '0')}-${m[2]!.padLeft(2, '0')}.json',
      );
  return {caminho, '$pasta$semZero', '$pasta$comZero'}.toList();
}

/// [lerAsset] aceitando o nome com e sem zero à esquerda (ver
/// [variantesDoNome]): tenta o caminho como veio e, se o asset não existe,
/// as variantes. Erro que não é ausência sobe na hora, sem tentar outro
/// nome por cima dele.
Future<String> lerAssetAceitandoZero(String caminho) async {
  final variantes = variantesDoNome(caminho);
  for (var i = 0; i < variantes.length; i++) {
    try {
      return await lerAsset(variantes[i]);
    } on FlutterError {
      if (i == variantes.length - 1) rethrow;
    }
  }
  throw StateError('sem variante para $caminho');
}
