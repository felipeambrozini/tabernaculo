import 'package:tabernaculo/funcoes/cartao_imagem.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:share_plus_platform_interface/share_plus_platform_interface.dart';

/// Guarda o que foi compartilhado; com [recusaArquivo], faz como o navegador
/// que não aceita imagem.
class _CompartilharFalso extends SharePlatform {
  bool recusaArquivo = false;
  final pedidos = <ShareParams>[];

  @override
  Future<ShareResult> share(ShareParams params) async {
    pedidos.add(params);
    if (recusaArquivo && params.files != null) {
      throw Exception('Navigator.canShare() is false');
    }
    return ShareResult.unavailable;
  }
}

void main() {
  test('gera PNG válido para um versículo curto', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final bytes = await gerarImagemDoCartao(
      texto: '"Porque Deus amou o mundo de tal maneira."',
      referencia: 'João 3:16',
      rodape: 'https://www.felipeambrozini.com.br/tabernaculo/?ler=joao.3.16',
    );
    expect(bytes.lengthInBytes, greaterThan(1000));
    // Assinatura do PNG: 137 80 78 71 13 10 26 10.
    expect(bytes.sublist(0, 8), [137, 80, 78, 71, 13, 10, 26, 10]);
  });

  group('compartilhar na web', () {
    // Um só para o grupo: o SharePlus guarda a plataforma do primeiro uso.
    final falso = _CompartilharFalso();
    setUpAll(() => SharePlatform.instance = falso);

    Future<List<ShareParams>> compartilhar({bool recusa = false}) async {
      TestWidgetsFlutterBinding.ensureInitialized();
      falso
        ..pedidos.clear()
        ..recusaArquivo = recusa;
      await compartilharCartao(
        texto: '"No princípio."',
        referencia: 'Gênesis 1:1',
        web: true,
      );
      return falso.pedidos;
    }

    test('manda a imagem da memória com o texto, sem baixar', () async {
      final pedido = (await compartilhar()).single;
      expect(pedido.text, '"No princípio."\nGênesis 1:1');
      expect(pedido.downloadFallbackEnabled, isFalse);
      expect(pedido.files!.single.mimeType, 'image/png');
      final bytes = await pedido.files!.single.readAsBytes();
      expect(bytes.sublist(0, 4), [137, 80, 78, 71]);
    });

    test('o navegador que recusa imagem recebe só o texto', () async {
      final pedidos = await compartilhar(recusa: true);
      expect(pedidos, hasLength(2));
      expect(pedidos.last.files, isNull);
      expect(pedidos.last.text, '"No princípio."\nGênesis 1:1');
    });
  });

  test('texto longo também gera PNG válido, sem estourar', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final longo = List.filled(20, 'Palavra que permanece. ').join();
    final bytes = await gerarImagemDoCartao(
      texto: '"$longo"',
      referencia: 'Salmos 119:160',
    );
    expect(bytes.sublist(0, 8), [137, 80, 78, 71, 13, 10, 26, 10]);
  });
}
