import 'package:tabernaculo/widgets/assinatura_de_spurgeon.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ehAssinaturaDeSpurgeon', () {
    test('reconhece as formas da assinatura nos livros', () {
      for (final assinatura in [
        'C. H. Spurgeon',
        'C. H. Spurgeon.',
        'C. H. SPURGEON.',
        ' C.H. Spurgeon ',
        'Charles Haddon Spurgeon',
        'Charles H. Spurgeon',
        'Charles Spurgeon',
      ]) {
        expect(ehAssinaturaDeSpurgeon(assinatura), isTrue, reason: assinatura);
      }
    });

    test('não confunde frase com assinatura', () {
      for (final texto in [
        'Seu afetuoso ministro, C. H. Spurgeon',
        'C. H. Spurgeon pregou no Tabernáculo.',
        'Thomas Spurgeon',
        'C. H. S.',
        'Mrs. C. H. Spurgeon',
        '',
      ]) {
        expect(ehAssinaturaDeSpurgeon(texto), isFalse, reason: texto);
      }
    });
  });
}
