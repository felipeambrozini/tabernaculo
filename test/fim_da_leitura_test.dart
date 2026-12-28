import 'package:tabernaculo/dados/conteudo.dart';
import 'package:tabernaculo/funcoes/marcar_dia_da_leitura.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('o aviso do fim da leitura leva a leitura de amanhã quando há', () {
    expect(avisoDaLeituraDoDia(null), 'Leitura do dia marcada como lida');
    expect(
      avisoDaLeituraDoDia('Tiago 4 a 5, Gálatas 1'),
      'Leitura do dia marcada como lida. Amanhã: Tiago 4 a 5, Gálatas 1',
    );
  });

  test('a leitura de amanhã vem do cronograma já carregado', () async {
    final amanha = await Conteudo.instancia.diaDoPlano(DateTime(2026, 11, 25));
    expect(amanha, isNotNull);
    expect(proximaLeituraDoCronograma('2026-11-24'), amanha!.rotulo);
  });

  test('o dia seguinte a 31 de dezembro é 1º de janeiro', () async {
    final primeiro = await Conteudo.instancia.diaDoPlano(DateTime(2027));
    expect(proximaLeituraDoCronograma('2026-12-31'), primeiro?.rotulo);
  });

  test('chave que não é data não quebra o aviso', () {
    expect(proximaLeituraDoCronograma('não é data'), isNull);
  });
}
