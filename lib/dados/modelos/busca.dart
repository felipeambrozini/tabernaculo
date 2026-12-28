import '../canon.dart';

class Achado {
  const Achado({
    required this.livro,
    required this.capitulo,
    required this.versiculo,
    required this.texto,
  });

  final String livro;
  final int capitulo;
  final int versiculo;
  final String texto;

  String get referencia => '${nomeNaReferencia(livro)} $capitulo:$versiculo';
}

/// Um resultado de busca nos devocionais (Manhã, Noite, Promessas de Deus
/// ou *O Intérprete* da manhã e da noite).
///
/// [leitura] é uma string ("manha"/"noite"/"promessas"), não o enum `Leitura`
/// de `lib/telas/devocional.dart`: `data/` não importa `telas/`, mesma ponte
/// que `Lembretes` já usa em `lib/dados/lembretes.dart`. Quem navega faz
/// `Leitura.values.byName(leitura)`. [interprete] separa a leitura de
/// *O Intérprete* da de Manhã e Noite do mesmo período: a rota é a do
/// período, com o bloco dele aberto (`livro=interprete`).
class AchadoDevocional {
  const AchadoDevocional({
    required this.leitura,
    required this.data,
    required this.titulo,
    required this.texto,
    this.interprete = false,
  });

  final String leitura;
  final bool interprete;

  /// Chave 'DD-MM', mesma convenção de [DiaDoPlano.data]: os devocionais são
  /// anuais e não guardam ano.
  final String data;

  final String titulo;
  final String texto;
}
