import 'package:tabernaculo/dados/estado.dart';
import 'package:tabernaculo/dados/protecao_das_notas.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A primeira nota ou favorito pede ao navegador que não apague os dados; tirar
/// não pede, e o pedido não se repete na mesma abertura.
void main() {
  late Estado estado;
  var pedidos = 0;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    estado = Estado(await SharedPreferences.getInstance());
    pedidos = 0;
    pedidoDeProtecaoParaTeste = () async => pedidos++;
  });
  tearDown(() => pedidoDeProtecaoParaTeste = null);

  final gestos = <String, Future<void> Function()>{
    'favoritar um versículo': () => estado.alternarFavorito('joao', 3, 16),
    'anotar um versículo': () => estado.definirNota('joao', 3, 16, 'Nota'),
    'destacar um parágrafo': () =>
        estado.leituraDeLivros.alternarDestaque('somente_pela_graca', 1, 2),
    'anotar um parágrafo': () =>
        estado.leituraDeLivros.definirNota('somente_pela_graca', 1, 2, 'Nota'),
  };
  for (final MapEntry(key: nome, value: gesto) in gestos.entries) {
    test('$nome pede uma vez só', () async {
      await gesto();
      expect(pedidos, 1);
      await estado.definirNota('salmos', 23, 1, 'Outra');
      expect(pedidos, 1);
    });
  }

  test('nota vazia não pede', () async {
    await estado.definirNota('joao', 3, 16, ' ');
    await estado.leituraDeLivros.definirNota('somente_pela_graca', 1, 2, ' ');
    expect(pedidos, 0);
  });
}
