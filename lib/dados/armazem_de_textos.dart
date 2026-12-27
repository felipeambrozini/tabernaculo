/// Onde o `TextosOffline` guarda os textos do app na web: o mesmo cache que o
/// service worker (`web/firebase-messaging-sw.js`) usa para abrir sem rede.
///
/// Mesma costura condicional de `armazem_de_audio.dart`. No Android, no iOS e
/// nos testes não há o que guardar, porque os textos vêm dentro do app.
library;

export 'armazem_de_textos_io.dart'
    if (dart.library.js_interop) 'armazem_de_textos_web.dart';

abstract interface class ArmazemDeTextos {
  /// Os textos do build publicado: endereço (`assets/assets/biblia/...`) e
  /// tamanho em bytes. Vazio onde não há o que guardar. Lança sem rede.
  Future<Map<String, int>> listarDoBuild();

  /// Quais dos [enderecos] já estão guardados.
  Future<Set<String>> guardados(Iterable<String> enderecos);

  /// Baixa e guarda um texto. Lança se a rede ou o espaço faltar.
  Future<void> baixar(String endereco);

  Future<void> apagar(Iterable<String> enderecos);

  /// Pede ao navegador que não apague sozinho o que está guardado.
  Future<void> pedirParaGuardar();
}
