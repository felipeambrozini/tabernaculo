import 'package:tabernaculo/telas/sobre.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('relato no PWA vai sem versão', () {
    expect(
      mensagemDoRelatoDeProblema(plataforma: 'Web'),
      'Tabernáculo: relatar um problema\n\n'
      'Web\n\n'
      'Descreva o que aconteceu:\n',
    );
  });

  test('relato no app nativo leva versão e plataforma', () {
    expect(
      mensagemDoRelatoDeProblema(plataforma: 'Android', versao: '1.58.0+113'),
      'Tabernáculo: relatar um problema\n\n'
      'Versão 1.58.0+113, Android\n\n'
      'Descreva o que aconteceu:\n',
    );
  });
}
