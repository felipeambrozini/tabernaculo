import 'package:tabernaculo/funcoes/datas.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('parametroDeData', () {
    test('escreve no padrão brasileiro, com zero à esquerda', () {
      expect(parametroDeData(DateTime(2026, 12, 13)), '13-12-2026');
      expect(parametroDeData(DateTime(2026, 1, 5)), '05-01-2026');
    });
  });

  group('dataDoParametro', () {
    test('lê o padrão brasileiro', () {
      expect(dataDoParametro('13-12-2026'), DateTime(2026, 12, 13));
      expect(dataDoParametro('05-01-2026'), DateTime(2026, 1, 5));
    });

    test('lê o formato antigo aaaa-mm-dd, para links já compartilhados', () {
      expect(dataDoParametro('2026-12-13'), DateTime(2026, 12, 13));
      expect(dataDoParametro('2025-12-25'), DateTime(2025, 12, 25));
    });

    test('ida e volta: o que escreve, lê', () {
      final data = DateTime(2024, 2, 29);
      expect(dataDoParametro(parametroDeData(data)), data);
    });

    test('recusa ausente, incompleto e fora do calendário', () {
      expect(dataDoParametro(null), isNull);
      expect(dataDoParametro(''), isNull);
      expect(dataDoParametro('13-12'), isNull);
      expect(dataDoParametro('13-12-2026-1'), isNull);
      expect(dataDoParametro('31-02-2026'), isNull);
      expect(dataDoParametro('2026-13-01'), isNull);
      expect(dataDoParametro('13-12-26'), isNull);
      expect(dataDoParametro('amanhã'), isNull);
    });
  });
}
