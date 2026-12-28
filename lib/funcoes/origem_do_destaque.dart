import '../dados/biblioteca.dart';
import '../dados/conteudo.dart';
import '../dados/estado.dart';
import '../dados/leitura_de_livros.dart';
import '../dados/modelos.dart';
import 'datas.dart';

/// De onde vem um favorito ou nota que não é da Bíblia: o título do cartão e
/// o texto de trás, para as telas de notas da Biblioteca e do Devocional.
class OrigemDoDestaque {
  const OrigemDoDestaque({
    required this.referencia,
    required this.rotaDeAbrir,
    required this.rotulo,
  });

  /// "Respigas entre os Feixes, capítulo 3" ou "Manhã, 17 de novembro".
  final String referencia;

  /// A rota que reabre o texto.
  final String rotaDeAbrir;

  /// De onde veio: "Devocional" ou o nome do livro da Biblioteca.
  final String rotulo;

  /// Nulo para um slug que o app não conhece (livro tirado do catálogo).
  static OrigemDoDestaque? de(DestaqueDeLivro d) {
    if (ehSlugDeDevocional(d.slug)) {
      final leitura = leituraDoSlug(d.slug);
      final data = dataDoDestaque(d);
      final leituraRotulo = switch (leitura) {
        'manha' => 'Manhã',
        'noite' => 'Noite',
        'promessas' => 'Promessas de Deus',
        _ => null,
      };
      if (leituraRotulo == null || data == null) return null;
      return OrigemDoDestaque(
        referencia: '$leituraRotulo, ${dataLonga(data)}',
        rotaDeAbrir: '/$leitura?data=${parametroDeData(data)}',
        rotulo: 'Devocional',
      );
    }
    final obra = obraPorSlug(d.slug);
    if (obra == null) return null;
    return OrigemDoDestaque(
      referencia: '${obra.titulo}, capítulo ${d.capitulo + 1}',
      rotaDeAbrir: '/biblioteca/${d.slug}/${d.capitulo + 1}',
      rotulo: obra.titulo,
    );
  }

  /// O dia de um destaque de devocional, no ano corrente (a rota de hoje
  /// continua valendo) ou em 2024 para 29 de fevereiro.
  static DateTime? dataDoDestaque(DestaqueDeLivro d) =>
      diaNoAnoCorrente(d.capitulo % 100, d.capitulo ~/ 100);
}

/// O texto de trás de um destaque, carregado sob demanda como o versículo no
/// cartão da Bíblia: a lista não traz todos os livros para a memória de uma
/// vez. Vazio quando o texto não existe mais (livro encurtado, data inválida).
Future<String> textoDoDestaque(DestaqueDeLivro destaque) async {
  if (ehSlugDeDevocional(destaque.slug)) {
    final data = OrigemDoDestaque.dataDoDestaque(destaque);
    if (data == null) return '';
    final dev = switch (leituraDoSlug(destaque.slug)) {
      'manha' => await Conteudo.instancia.devocional(data, Periodo.manha),
      'noite' => await Conteudo.instancia.devocional(data, Periodo.noite),
      _ => await Conteudo.instancia.promessa(data),
    };
    return dev?.textoCorrido ?? '';
  }
  // O capítulo inteiro, não o índice: no dividido o índice só traz o
  // início, e o parágrafo grifado pode estar depois dele.
  final capitulo = await Biblioteca.instancia.capitulo(
    destaque.slug,
    destaque.capitulo,
  );
  if (capitulo == null || destaque.paragrafo >= capitulo.paragrafos.length) {
    return '';
  }
  return capitulo.paragrafos[destaque.paragrafo];
}

/// Quantos favoritos e notas há nas três origens (Bíblia, Devocional e
/// Biblioteca), contados como a tela de notas com `?aba=todas` conta as
/// abas: destaque de slug desconhecido ([OrigemDoDestaque.de] nulo) fica de
/// fora, e destaque com nota conta também como nota. O perfil mostra esses
/// números, e o "Ver todos" dele abre essa tela.
({int favoritos, int notas}) contarFavoritosENotas(Estado estado) {
  final destaques = [
    for (final d in estado.leituraDeLivros.todosOsDestaques)
      if (OrigemDoDestaque.de(d) != null) d,
  ];
  final destaquesComNota = destaques.where((d) => d.nota.trim().isNotEmpty);
  return (
    favoritos: estado.marcacoes.length + destaques.length,
    notas: estado.comNota.length + destaquesComNota.length,
  );
}
