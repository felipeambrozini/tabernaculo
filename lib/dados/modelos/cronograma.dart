import '../canon.dart';

/// Os três planos de ler a Bíblia inteira em um ano. Quem tem conta escolhe
/// um ao entrar e de novo a cada 1º de janeiro; o escolhido é a leitura de
/// hoje e o cronograma da aba Plano naquele ano. Sem conta, vale o
/// [tabernaculo], que é o cronograma de sempre.
///
/// Cada plano tem a versão de 365 dias e a de ano bissexto, com 366: o dia
/// extra é distribuído pelo ano, não dobrado em 29 de fevereiro.
enum PlanoAnual {
  tabernaculo(
    chave: 'tabernaculo',
    titulo: 'Cronograma do Tabernáculo',
    descricao:
        'Começa por Marcos, João e Lucas, segue por Atos com as cartas '
        'lidas em paralelo aos relatos, passa pelo Antigo Testamento e '
        'termina com Mateus, Hebreus e Apocalipse',
    arquivo: 'cronograma.json',
    arquivoBissexto: 'cronograma_bissexto.json',
  ),
  cronologico(
    chave: 'cronologico',
    titulo: 'Bíblia Em Ordem Cronológica',
    descricao:
        'Na ordem dos acontecimentos: Jó entre os patriarcas, os salmos '
        'na vida de Davi e Salomão, os profetas junto aos reis',
    arquivo: 'cronologico.json',
    arquivoBissexto: 'cronologico_bissexto.json',
  ),
  genesisApocalipse(
    chave: 'genesis_apocalipse',
    titulo: 'Gênesis a Apocalipse em Um Ano',
    descricao: 'Na ordem dos livros, de Gênesis a Apocalipse',
    arquivo: 'genesis_apocalipse.json',
    arquivoBissexto: 'genesis_apocalipse_bissexto.json',
  );

  const PlanoAnual({
    required this.chave,
    required this.titulo,
    required this.descricao,
    required this.arquivo,
    required this.arquivoBissexto,
  });

  /// O nome gravado na conta e no prefixo da chave do dia lido.
  final String chave;
  final String titulo;
  final String descricao;
  final String arquivo;
  final String arquivoBissexto;

  String arquivoDoAno({required bool bissexto}) =>
      bissexto ? arquivoBissexto : arquivo;

  static PlanoAnual? pelaChave(String? chave) {
    for (final plano in values) {
      if (plano.chave == chave) return plano;
    }
    return null;
  }
}

/// Uma faixa do cronograma: capítulos, ou versículos dentro de um capítulo quando o
/// dia pede algo como "Salmos 119:1 a 56".
class Faixa {
  const Faixa({
    required this.livro,
    required this.deCapitulo,
    required this.ateCapitulo,
    this.deVersiculo,
    this.ateVersiculo,
  });

  factory Faixa.doJson(Map<String, dynamic> json) => Faixa(
    livro: json['book'] as String,
    deCapitulo: json['fromChapter'] as int,
    ateCapitulo: json['toChapter'] as int,
    deVersiculo: json['fromVerse'] as int?,
    ateVersiculo: json['toVerse'] as int?,
  );

  /// O caminho de volta de [doJson], para gravar um dia de plano escrito à
  /// mão no espelho local e no documento compartilhado.
  Map<String, dynamic> paraJson() => {
    'book': livro,
    'fromChapter': deCapitulo,
    'toChapter': ateCapitulo,
    if (deVersiculo != null) 'fromVerse': deVersiculo,
    if (ateVersiculo != null) 'toVerse': ateVersiculo,
  };

  final String livro;
  final int deCapitulo;
  final int ateCapitulo;
  final int? deVersiculo;
  final int? ateVersiculo;

  bool get porVersiculo => deVersiculo != null && ateVersiculo != null;

  /// Todos os capítulos que a faixa cobre, para montar a lista de leitura do dia.
  Iterable<int> get capitulos =>
      Iterable.generate(ateCapitulo - deCapitulo + 1, (i) => deCapitulo + i);

  /// Cada capítulo ganha o seu botão; faixa por versículo fica como está.
  List<Faixa> get divididaPorCapitulo => porVersiculo
      ? [this]
      : [
          for (final capitulo in capitulos)
            Faixa(livro: livro, deCapitulo: capitulo, ateCapitulo: capitulo),
        ];

  String get rotulo {
    final nome = nomeNaReferencia(livro);
    if (porVersiculo) {
      return '$nome $deCapitulo:${intervaloDeNumeros(deVersiculo!, ateVersiculo!)}';
    }
    if (deCapitulo == ateCapitulo) return '$nome $deCapitulo';
    return '${nomeDoLivro(livro)} ${intervaloDeNumeros(deCapitulo, ateCapitulo)}';
  }
}

class DiaDoPlano {
  const DiaDoPlano({
    required this.data,
    required this.rotulo,
    required this.faixas,
  });

  factory DiaDoPlano.doJson(Map<String, dynamic> json) => DiaDoPlano(
    data: json['date'] as String,
    rotulo: json['label'] as String,
    faixas: [
      for (final f in json['ranges'] as List)
        ...Faixa.doJson(f as Map<String, dynamic>).divididaPorCapitulo,
    ],
  );

  /// Chave 'DD-MM'. O plano é anual e se repete, então não guarda ano.
  final String data;

  /// O texto original do cronograma, por exemplo "Tiago 4 a 5, Gálatas 1".
  final String rotulo;

  final List<Faixa> faixas;

  int get mes => int.parse(data.substring(3, 5));
  int get dia => int.parse(data.substring(0, 2));
}

/// As leituras diárias que podem ser citadas por um capítulo do plano.
/// `rota` bate com o fim do path que `main.dart` declara para cada uma
/// (`/devocional/manha`, `/devocional/noite`, `/devocional/promessas`) e com
/// `Leitura.name` em `lib/telas/devocional.dart`. *O Intérprete* mora dentro
/// de Manhã e Noite, então divide a rota do período e se distingue pelo
/// `?livro=interprete` (ver [interprete]).
enum TipoDeDevocional {
  manha('manha', 'Manhã'),
  noite('noite', 'Noite'),
  promessa('promessas', 'Promessa'),
  interpreteManha('manha', 'Intérprete da manhã'),
  interpreteNoite('noite', 'Intérprete da noite');

  const TipoDeDevocional(this.rota, this.nome);

  final String rota;
  final String nome;

  /// Se a leitura é de *O Intérprete*, que abre no bloco dele dentro da
  /// leitura do período.
  bool get interprete =>
      this == TipoDeDevocional.interpreteManha ||
      this == TipoDeDevocional.interpreteNoite;
}

/// Um item do dia de um plano do usuário: um capítulo, ou um devocional cujo
/// versículo citado cai dentro de um capítulo do dia (ver
/// [Conteudo.devocionaisDoCapitulo] e [montarPlanoDeLeitura]).
sealed class ItemDoDia {
  const ItemDoDia();
}

final class ItemDeCapitulo extends ItemDoDia {
  const ItemDeCapitulo(this.faixa);

  final Faixa faixa;
}

/// Um capítulo de um livro da Biblioteca num dia de plano.
final class ItemDaBiblioteca extends ItemDoDia {
  const ItemDaBiblioteca({required this.slug, required this.capitulo});

  final String slug;

  /// Número do capítulo no livro, a partir de 1.
  final int capitulo;
}

/// Um devocional citado por um capítulo do dia. [chaveDoDia] é a chave
/// 'DD-MM' do devocional em si — não tem relação com a posição do dia no
/// plano do usuário, que não tem data.
final class ItemDeDevocional extends ItemDoDia {
  const ItemDeDevocional({required this.tipo, required this.chaveDoDia});

  final TipoDeDevocional tipo;
  final String chaveDoDia;

  @override
  bool operator ==(Object other) =>
      other is ItemDeDevocional &&
      other.tipo == tipo &&
      other.chaveDoDia == chaveDoDia;

  @override
  int get hashCode => Object.hash(tipo, chaveDoDia);
}
