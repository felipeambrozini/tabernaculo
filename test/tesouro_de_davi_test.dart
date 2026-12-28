import 'package:tabernaculo/dados/biblioteca.dart';
import 'package:flutter_test/flutter_test.dart';

/// O Tesouro de Davi tem 149 capítulos porque o Salmo 119 é o Alfabeto de
/// Ouro, um livro à parte. O subtítulo, que aparece na estante e no sumário,
/// tem de dizer isso; sem o aviso, o sumário parece ter um salmo faltando.
void main() {
  test('o subtítulo do Tesouro de Davi diz onde está o Salmo 119', () {
    final tesouro = obraPorSlug('tesouro_de_davi')!;
    final alfabeto = obraPorSlug('alfabeto_de_ouro')!;

    expect(tesouro.totalDeCapitulos, 149);
    expect(tesouro.subtitulo, contains('119'));
    expect(tesouro.subtitulo, contains(alfabeto.titulo));
  });
}
