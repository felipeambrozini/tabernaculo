import 'armazem_de_textos.dart';

/// Fora da web: nada a guardar, os textos já vêm nos assets do app.
ArmazemDeTextos criarArmazemDeTextos() => const _SemArmazem();

class _SemArmazem implements ArmazemDeTextos {
  const _SemArmazem();

  @override
  Future<Map<String, int>> listarDoBuild() async => const {};

  @override
  Future<Set<String>> guardados(Iterable<String> enderecos) async => const {};

  @override
  Future<void> baixar(String endereco) async {}

  @override
  Future<void> apagar(Iterable<String> enderecos) async {}

  @override
  Future<void> pedirParaGuardar() async {}
}
