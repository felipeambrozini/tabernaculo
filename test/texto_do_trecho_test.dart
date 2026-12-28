import 'package:tabernaculo/dados/canon.dart';
import 'package:tabernaculo/widgets/area_de_selecao.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('textoDoTrecho', () {
    test('leva o trecho entre aspas, a origem e o link', () {
      expect(
        textoDoTrecho(
          trecho: 'Busca a tua força no Senhor',
          referencia: 'Manhã e Noite, 10 de dezembro',
          link: '${enderecoDoSite}devocional/manha?data=10-12-2026',
        ),
        '"Busca a tua força no Senhor"\n'
        'Manhã e Noite, 10 de dezembro\n'
        '${enderecoDoSite}devocional/manha?data=10-12-2026',
      );
    });

    test('sem origem nem link, o trecho sai sozinho', () {
      expect(textoDoTrecho(trecho: 'Graça'), 'Graça');
    });
  });

  test('linkDoCapitulo abre o capítulo pelo parâmetro ler', () {
    expect(linkDoCapitulo('joao', 1), '$enderecoDoSite?ler=joao.1');
    expect(alvoDoLink('joao.1'), ('joao', 1, null));
  });
}
