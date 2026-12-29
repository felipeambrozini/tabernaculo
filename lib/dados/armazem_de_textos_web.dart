import 'dart:convert';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

import 'armazem_de_audio_web.dart' show pedirAoNavegadorParaGuardar;
import 'armazem_de_textos.dart';

/// O mesmo nome está em `web/firebase-messaging-sw.js` (`CACHE`): é dele que o
/// service worker responde sem rede, e é ele que, na versão nova do app, tira
/// daqui os arquivos que mudaram.
const nomeDoCacheDoApp = 'devocional-offline';

ArmazemDeTextos criarArmazemDeTextos() => _ArmazemNoNavegador();

class _ArmazemNoNavegador implements ArmazemDeTextos {
  // Aberto uma vez: o download de fundo chama baixar() milhares de vezes, e
  // reabrir o cache a cada arquivo é uma ida a mais ao navegador por arquivo.
  Future<web.Cache>? _cacheAberto;

  Future<web.Cache> _cache() =>
      _cacheAberto ??= web.window.caches.open(nomeDoCacheDoApp).toDart;

  /// O endereço completo, como o Flutter o pede: é a chave no cache.
  String _url(String endereco) =>
      Uri.parse(web.document.baseURI).resolve(endereco).toString();

  @override
  Future<Map<String, int>> listarDoBuild() async {
    // Espera o service worker terminar de instalar: sem ele o cache não é
    // servido, e o download disputaria a rede com o da casca do app. Sem
    // worker nenhum (desenvolvimento, navegador antigo), nunca passa daqui.
    await web.window.navigator.serviceWorker.ready.toDart;
    final resposta = await web.window
        .fetch(
          _url('precache_manifest.json').toJS,
          web.RequestInit(cache: 'no-store'),
        )
        .toDart;
    if (!resposta.ok) return const {};
    final manifesto =
        jsonDecode((await resposta.text().toDart).toDart)
            as Map<String, dynamic>;
    return {
      for (final entrada
          in (manifesto['entries'] as List).cast<Map<String, dynamic>>())
        entrada['url'] as String: (entrada['size'] as num).toInt(),
    };
  }

  @override
  Future<Set<String>> guardados(Iterable<String> enderecos) async {
    final chaves = (await (await _cache()).keys().toDart).toDart;
    final urls = {for (final pedido in chaves) pedido.url};
    return {
      for (final endereco in enderecos)
        if (urls.contains(_url(endereco))) endereco,
    };
  }

  // `add` já recusa resposta que não seja 2xx.
  @override
  Future<void> baixar(String endereco) async =>
      (await _cache()).add(_url(endereco).toJS).toDart;

  @override
  Future<void> apagar(Iterable<String> enderecos) async {
    final cache = await _cache();
    for (final endereco in enderecos) {
      await cache.delete(_url(endereco).toJS).toDart;
    }
  }

  @override
  Future<void> pedirParaGuardar() => pedirAoNavegadorParaGuardar();
}
