import 'dart:math';

import 'biblioteca.dart';
import 'canon.dart';
import 'conteudo.dart';
import 'modelos.dart';

part 'plano_de_jesus_dias.dart';
part 'plano_da_semana_dias.dart';
part 'plano_carisma_dias.dart';

int _contadorIdPlano = 0;

/// Qual acervo os slugs de [PlanoDoUsuario.livros] abrem.
enum OrigemDoPlano { biblia, biblioteca }

/// O id do plano que todo mundo ganha ao entrar na conta. Fixo: não vive em
/// `planos_do_usuario` nem na nuvem, então não há como editá-lo, excluí-lo ou
/// compartilhá-lo — ver [planoDeJesus].
const idDoPlanoDeJesus = 'jesus';

/// "A Vida de Jesus em 30 dias": os quatro evangelhos em harmonia, num dia a dia fixo.
/// Tem seus dias próprios em vez de distribuir capítulos ([diasDoPlano]).
final planoDeJesus = PlanoDoUsuario(
  id: idDoPlanoDeJesus,
  titulo: 'A Vida de Jesus em 30 dias',
  livros: const ['mateus', 'marcos', 'lucas', 'joao'],
  dias: _diasDoPlanoDeJesus.length,
  criadoEm: DateTime.fromMillisecondsSinceEpoch(0),
);

/// Um dia de um plano de leitura criado pelo usuário.
///
/// Diferente de [DiaDoPlano], não tem data: o plano do usuário é uma
/// sequência de 1 a N dias, e não um calendário.
class DiaDePlanoDoUsuario {
  const DiaDePlanoDoUsuario({
    required this.numero,
    required this.itens,
    this.titulo,
    this.descricao,
  });

  /// Posição do dia no plano, de 1 em diante. É a chave de progresso.
  final int numero;

  final List<ItemDoDia> itens;

  /// Título e descrição do dia, quando o plano os traz escritos à mão (ver
  /// [PlanoDoUsuario.diasProprios]). Nos dias montados a partir de livros e
  /// dias, são nulos.
  final String? titulo;
  final String? descricao;

  /// Só as faixas de capítulo do dia, na ordem, sem os devocionais
  /// intercalados — o que a maioria do código precisa (rótulo, contagem de
  /// capítulos, o botão que abre a Bíblia).
  List<Faixa> get faixas => [
    for (final item in itens)
      if (item is ItemDeCapitulo) item.faixa,
  ];

  /// Capítulos da Biblioteca do dia, na ordem.
  List<ItemDaBiblioteca> get capitulosDaBiblioteca => [
    for (final item in itens)
      if (item is ItemDaBiblioteca) item,
  ];

  /// Rótulo curto do dia: capítulos seguidos do mesmo livro voltam a aparecer
  /// juntos ("Gênesis 1-3"), embora cada um tenha o seu botão.
  String get rotulo {
    final capitulosDaBibliotecaNoDia = capitulosDaBiblioteca;
    if (capitulosDaBibliotecaNoDia.isNotEmpty) {
      return capitulosDaBibliotecaNoDia
          .map(
            (item) => '${nomeDaObraDaBiblioteca(item.slug)} ${item.capitulo}',
          )
          .join(', ');
    }
    final juntas = <Faixa>[];
    for (final faixa in faixas) {
      final anterior = juntas.isEmpty ? null : juntas.last;
      if (anterior != null &&
          anterior.livro == faixa.livro &&
          !anterior.porVersiculo &&
          !faixa.porVersiculo &&
          anterior.ateCapitulo + 1 == faixa.deCapitulo) {
        juntas[juntas.length - 1] = Faixa(
          livro: faixa.livro,
          deCapitulo: anterior.deCapitulo,
          ateCapitulo: faixa.ateCapitulo,
        );
      } else {
        juntas.add(faixa);
      }
    }
    return juntas.map((f) => f.rotulo).join(', ');
  }

  /// O dia no formato gravado no espelho local ([PlanoDoUsuario.paraJson]) e
  /// no documento compartilhado: título, descrição e os trechos de leitura.
  /// Só os itens de capítulo entram — os dias escritos à mão não têm
  /// devocionais intercalados.
  Map<String, dynamic> paraJson() => {
    'numero': numero,
    if (titulo != null) 'titulo': titulo,
    if (descricao != null) 'descricao': descricao,
    'faixas': [for (final faixa in faixas) faixa.paraJson()],
    if (capitulosDaBiblioteca.isNotEmpty)
      'capitulosDaBiblioteca': [
        for (final item in capitulosDaBiblioteca)
          {'slug': item.slug, 'capitulo': item.capitulo},
      ],
  };

  /// Lê um dia gravado por [paraJson]; null se não sobra nenhum trecho válido.
  /// [numero] é a posição no plano de quem lê (a chave de progresso), não a
  /// gravada.
  ///
  /// Dado da nuvem é escrito por outro aparelho (ou por alguém mal
  /// intencionado, com o id do plano), então cada trecho é conferido antes de
  /// entrar: livro conhecido, capítulo dentro dele e faixa de versículo
  /// coerente.
  static DiaDePlanoDoUsuario? doJson(
    Map<String, dynamic> json, {
    int numero = 1,
  }) {
    // O contêiner também vem de fora: uma lista de faixas com outro tipo
    // derrubaria a tela inteira no cast, não só este dia.
    final itens = <ItemDoDia>[];
    final faixas = json['faixas'];
    if (faixas is List) {
      for (final item in faixas) {
        if (item is! Map<String, dynamic>) continue;
        final faixa = _faixaGravada(item);
        if (faixa != null) itens.add(ItemDeCapitulo(faixa));
      }
    }
    final capitulosDaBiblioteca = json['capitulosDaBiblioteca'];
    if (capitulosDaBiblioteca is List) {
      for (final item in capitulosDaBiblioteca) {
        if (item is! Map<String, dynamic>) continue;
        final capitulo = _capituloDaBibliotecaGravado(item);
        if (capitulo != null) itens.add(capitulo);
      }
    }
    if (itens.isEmpty) return null;
    final titulo = json['titulo'];
    final descricao = json['descricao'];
    return DiaDePlanoDoUsuario(
      numero: numero,
      titulo: titulo is String ? titulo : null,
      descricao: descricao is String ? descricao : null,
      itens: itens,
    );
  }
}

/// Um capítulo da Biblioteca lido de JSON gravado, ou null se não faz sentido.
ItemDaBiblioteca? _capituloDaBibliotecaGravado(Map<String, dynamic> json) {
  final slug = json['slug'];
  final capitulo = json['capitulo'];
  if (slug is! String || capitulo is! int) return null;
  final obra = obraPorSlug(slug);
  if (obra == null) return null;
  if (capitulo < 1) return null;
  final total = obra.totalDeCapitulos;
  if (total > 0 && capitulo > total) return null;
  return ItemDaBiblioteca(slug: slug, capitulo: capitulo);
}

/// Uma [Faixa] lida de JSON gravado, ou null se o trecho não faz sentido.
Faixa? _faixaGravada(Map<String, dynamic> json) {
  final slug = json['book'];
  final deCapitulo = json['fromChapter'];
  final ateCapitulo = json['toChapter'];
  if (slug is! String) return null;
  final livro = livroPorSlug(slug);
  if (livro == null) return null;
  if (deCapitulo is! int || ateCapitulo is! int) return null;
  if (deCapitulo < 1 || ateCapitulo > livro.capitulos) return null;
  if (ateCapitulo < deCapitulo) return null;
  final deVersiculo = json['fromVerse'];
  final ateVersiculo = json['toVerse'];
  final temDeVersiculo = deVersiculo != null;
  final temAteVersiculo = ateVersiculo != null;
  if (temDeVersiculo != temAteVersiculo) return null;
  if (temDeVersiculo &&
      (deVersiculo is! int ||
          ateVersiculo is! int ||
          deVersiculo < 1 ||
          ateVersiculo < deVersiculo)) {
    return null;
  }
  return Faixa(
    livro: slug,
    deCapitulo: deCapitulo,
    ateCapitulo: ateCapitulo,
    deVersiculo: temDeVersiculo ? deVersiculo as int : null,
    ateVersiculo: temAteVersiculo ? ateVersiculo as int : null,
  );
}

OrigemDoPlano _origemGravada(Object? cru) => switch (cru) {
  'biblioteca' => OrigemDoPlano.biblioteca,
  _ => OrigemDoPlano.biblia,
};

bool _livroConhecido(String slug, OrigemDoPlano origem) => switch (origem) {
  OrigemDoPlano.biblia => livroPorSlug(slug) != null,
  OrigemDoPlano.biblioteca => obraPorSlug(slug) != null,
};

/// Lê a lista de dias escritos à mão gravada por [PlanoDoUsuario.paraJson] ou
/// pelo documento compartilhado. Renumera de 1 em diante (o número é a chave
/// de progresso) e descarta dia sem nenhum trecho válido; null se não sobra
/// nenhum.
List<DiaDePlanoDoUsuario>? _diasPropriosGravados(Object? cru) {
  if (cru is! List) return null;
  final dias = <DiaDePlanoDoUsuario>[];
  for (final item in cru) {
    if (item is! Map<String, dynamic>) continue;
    final dia = DiaDePlanoDoUsuario.doJson(item, numero: dias.length + 1);
    if (dia == null) continue;
    dias.add(dia);
  }
  return dias.isEmpty ? null : dias;
}

/// Um plano de leitura criado pelo usuário na aba Meus Planos.
///
/// Guarda só a receita — livros e dias — e monta os dias na hora
/// ([diasDoPlano]): é determinístico, e mudar o algoritmo de distribuição
/// nunca deixa um plano gravado inconsistente. Os planos com dias escritos à
/// mão ([diasProprios]) guardam os dias prontos em vez da receita.
///
/// [compartilhado] diz que o plano também vive num documento `planos/{id}`
/// do Firestore (ver `lib/dados/planos_nuvem.dart`): aí o progresso é de cada
/// participante, gravado na própria entrada do documento. A cópia local é o
/// espelho; o documento é a verdade.
class PlanoDoUsuario {
  PlanoDoUsuario({
    required this.id,
    required this.titulo,
    required this.livros,
    required this.dias,
    required this.criadoEm,
    DateTime? atualizadoEm,
    this.compartilhado = false,
    this.criadoPor,
    this.incluirDevocionais = false,
    this.devocionalAntes = true,
    this.outrosParticipantes = 0,
    this.diasProprios,
    this.origem = OrigemDoPlano.biblia,
  }) : atualizadoEm = atualizadoEm ?? criadoEm;

  factory PlanoDoUsuario.doJson(Map<String, dynamic> json) {
    final diasProprios = _diasPropriosGravados(json['diasProprios']);
    final origem = _origemGravada(json['origem']);
    return PlanoDoUsuario(
      id: json['id'] as String? ?? '',
      titulo: json['titulo'] as String? ?? '',
      livros: [
        for (final l in json['livros'] as List? ?? const [])
          if (l is String && _livroConhecido(l, origem)) l,
      ],
      dias: diasProprios?.length ?? json['dias'] as int? ?? 1,
      criadoEm: DateTime.fromMillisecondsSinceEpoch(
        json['criadoEm'] as int? ?? 0,
      ),
      // Ausente em cópia gravada por uma versão anterior a este campo: cai no
      // padrão do construtor (mesmo instante de criadoEm), o mesmo que dizer
      // "nunca foi editado depois de criado".
      atualizadoEm: json['atualizadoEm'] is int
          ? DateTime.fromMillisecondsSinceEpoch(json['atualizadoEm'] as int)
          : null,
      compartilhado: json['compartilhado'] as bool? ?? false,
      criadoPor: json['criadoPor'] as String?,
      incluirDevocionais: json['incluirDevocionais'] as bool? ?? false,
      devocionalAntes: json['devocionalAntes'] as bool? ?? true,
      outrosParticipantes: json['outrosParticipantes'] as int? ?? 0,
      diasProprios: diasProprios,
      origem: origem,
    );
  }

  /// De um documento `planos/{id}` do Firestore, cujo esquema é outro (ver
  /// `lib/dados/planos_nuvem.dart`). O documento não traz o próprio id nem o
  /// campo `compartilhado` — quem vem de lá é compartilhado por definição.
  factory PlanoDoUsuario.doJsonDaNuvem(
    Map<String, dynamic> json, {
    required String id,
    required DateTime criadoEm,
  }) {
    final diasProprios = _diasPropriosGravados(json['diasProprios']);
    final origem = _origemGravada(json['origem']);
    return PlanoDoUsuario(
      id: id,
      titulo: json['titulo'] as String? ?? '',
      livros: [
        for (final l in json['livros'] as List? ?? const [])
          if (l is String && _livroConhecido(l, origem)) l,
      ],
      dias: diasProprios?.length ?? json['dias'] as int? ?? 1,
      criadoEm: criadoEm,
      compartilhado: true,
      criadoPor: json['criadoPor'] as String?,
      incluirDevocionais: json['incluirDevocionais'] as bool? ?? false,
      devocionalAntes: json['devocionalAntes'] as bool? ?? true,
      outrosParticipantes: contarOutrosParticipantes(
        json['participantes'],
        criadoPor: json['criadoPor'] as String?,
      ),
      diasProprios: diasProprios,
      origem: origem,
    );
  }

  /// Identidade estável do plano, e o id do documento na nuvem quando
  /// compartilhado. Gerado por [novoIdDePlano], para um link compartilhado
  /// não ser adivinhável de propósito.
  final String id;
  final String titulo;

  /// Slugs dos livros, na ordem de leitura escolhida ao criar ou editar o
  /// plano (não necessariamente a canônica).
  final List<String> livros;

  /// Quantos dias o plano tem. Pode ser maior que o número de dias de
  /// verdade quando passou do total de capítulos — a montagem corta os dias
  /// vazios (ver [montarPlanoDeLeitura]).
  final int dias;
  final DateTime criadoEm;

  /// Os dias escritos à mão, quando o plano não é uma receita de livros e
  /// dias: é o caso dos planos embutidos e do plano da série de sermões que
  /// nasce na conta do dono (ver [novoPlanoDaSemana]). Quando não é nulo,
  /// vence [diasDoPlano] e [dias] é o comprimento dele. Fica no espelho local
  /// e no documento compartilhado, para os participantes lerem os mesmos
  /// trechos.
  final List<DiaDePlanoDoUsuario>? diasProprios;

  /// Acervo dos slugs em [livros]: Bíblia ou Biblioteca.
  final OrigemDoPlano origem;

  /// Quando título, livros, dias ou a configuração de devocionais mudaram
  /// pela última vez. É o desempate de [Estado.fundirPlanos]: o lado com o
  /// instante mais novo vence quando o mesmo plano existe em dois aparelhos
  /// com conteúdo diferente. Cai em [criadoEm] por padrão — um plano recém
  /// criado nunca foi editado.
  final DateTime atualizadoEm;
  final bool compartilhado;

  /// O uid de quem criou, só em plano compartilhado — é quem tem o poder de
  /// excluir para todos, salvo plano inexcluível; os demais só podem sair (ver
  /// `excluirPlano` e `sairDoPlano` em `lib/funcoes/planos_acoes.dart`).
  final String? criadoPor;

  /// Se o plano intercala os devocionais dos livros entre os capítulos —
  /// ver [montarPlanoDeLeitura]. Escolhido na criação do plano
  /// (`lib/telas/novo_plano.dart`).
  final bool incluirDevocionais;

  /// Só relevante com [incluirDevocionais]: se o devocional do capítulo
  /// aparece antes ou depois dele no dia.
  final bool devocionalAntes;

  /// Quantas pessoas, além de quem criou, participam do plano compartilhado.
  /// Vem do mapa `participantes` do documento (ver [contarOutrosParticipantes])
  /// e só se atualiza quando o documento desce: ao entrar na conta ou com o
  /// plano aberto. O cartão de Meus Planos mostra o selo de grupo só com
  /// alguém aqui; plano local, ou compartilhado sem ninguém ter entrado, fica 0.
  final int outrosParticipantes;

  /// Plano embutido no app (ver [planoDeJesus]): imutável para o usuário.
  bool get fixo => id == idDoPlanoDeJesus;

  /// Conteúdo imutável: planos fixos e os planos fixos do dono (a Semana,
  /// o Carisma e os dois planos anuais, ver [ehPlanoFixoDoDono]) não podem
  /// ser editados.
  bool get podeEditar => !fixo && !ehPlanoFixoDoDono(this);

  /// Os planos fixos do dono permanecem disponíveis; só não podem ser
  /// excluídos. Quem não quer mais participar pode sair sem apagar para os
  /// demais.
  bool get podeExcluir => !fixo && !ehPlanoFixoDoDono(this);

  /// Se os dias se leem agrupados em semanas de [diasPorSemana] (o Carisma):
  /// a tela do plano mostra cada semana com um check que se marca sozinho
  /// quando os sete dias dela estão lidos.
  bool get porSemanas => ehPlanoCarisma(this);

  List<DiaDePlanoDoUsuario> get diasDoPlano {
    final proprios = diasProprios;
    if (proprios != null) return proprios;
    if (fixo) return _diasFixosDeJesus();
    return montarPlanoDeLeitura(
      livros: livros,
      dias: dias,
      incluirDevocionais: origem == OrigemDoPlano.biblia && incluirDevocionais,
      devocionalAntes: devocionalAntes,
      origem: origem,
    );
  }

  int get totalDeCapitulos {
    if (fixo || diasProprios != null) {
      return {
        for (final dia in diasDoPlano)
          for (final faixa in dia.faixas)
            for (final capitulo in faixa.capitulos) (faixa.livro, capitulo),
      }.length;
    }
    var total = 0;
    for (final slug in livros) {
      total += switch (origem) {
        OrigemDoPlano.biblia => livroPorSlug(slug)?.capitulos ?? 0,
        OrigemDoPlano.biblioteca => obraPorSlug(slug)?.totalDeCapitulos ?? 0,
      };
    }
    return total;
  }

  /// Valor de [copyWith] para "não mexe": [diasProprios] precisa aceitar null
  /// como mudança de verdade (voltar aos dias montados de livros e dias).
  static const Object _semMudanca = Object();

  /// Uma cópia com os campos dados trocados; os omitidos (null) ficam. O id
  /// não entra: é a identidade do plano, não algo que se edita.
  ///
  /// [diasProprios] é a exceção: passar `diasProprios: null` limpa os dias
  /// escritos à mão (ver [_semMudanca]), para uma edição de livros ou dias
  /// não manter os dias antigos.
  PlanoDoUsuario copyWith({
    String? titulo,
    List<String>? livros,
    int? dias,
    DateTime? criadoEm,
    DateTime? atualizadoEm,
    bool? compartilhado,
    String? criadoPor,
    bool? incluirDevocionais,
    bool? devocionalAntes,
    int? outrosParticipantes,
    Object? diasProprios = _semMudanca,
  }) => PlanoDoUsuario(
    id: id,
    titulo: titulo ?? this.titulo,
    livros: livros ?? this.livros,
    dias: dias ?? this.dias,
    criadoEm: criadoEm ?? this.criadoEm,
    atualizadoEm: atualizadoEm ?? this.atualizadoEm,
    compartilhado: compartilhado ?? this.compartilhado,
    criadoPor: criadoPor ?? this.criadoPor,
    incluirDevocionais: incluirDevocionais ?? this.incluirDevocionais,
    devocionalAntes: devocionalAntes ?? this.devocionalAntes,
    outrosParticipantes: outrosParticipantes ?? this.outrosParticipantes,
    diasProprios: identical(diasProprios, _semMudanca)
        ? this.diasProprios
        : diasProprios as List<DiaDePlanoDoUsuario>?,
    origem: origem,
  );

  /// Virar compartilhado não é uma edição de conteúdo: o [atualizadoEm]
  /// fica, para este lado não "ganhar" de uma edição de verdade mais nova no
  /// próximo `fundirPlanos`.
  PlanoDoUsuario compartilhadoComo(bool novo) => copyWith(compartilhado: novo);

  Map<String, dynamic> paraJson() => {
    'id': id,
    'titulo': titulo,
    'livros': livros,
    'dias': dias,
    'origem': origem.name,
    'criadoEm': criadoEm.millisecondsSinceEpoch,
    'atualizadoEm': atualizadoEm.millisecondsSinceEpoch,
    if (compartilhado) 'compartilhado': true,
    if (criadoPor != null) 'criadoPor': criadoPor,
    'incluirDevocionais': incluirDevocionais,
    'devocionalAntes': devocionalAntes,
    if (outrosParticipantes > 0) 'outrosParticipantes': outrosParticipantes,
    if (diasProprios != null)
      'diasProprios': [for (final dia in diasProprios!) dia.paraJson()],
  };
}

/// Quantas entradas do mapa `participantes` de um documento `planos/{id}`
/// não são de [criadoPor]. Sem [criadoPor] (documento antigo), desconta uma
/// entrada, a de quem criou.
int contarOutrosParticipantes(Object? participantes, {String? criadoPor}) {
  if (participantes is! Map) return 0;
  if (criadoPor == null) {
    return participantes.isEmpty ? 0 : participantes.length - 1;
  }
  return participantes.keys.where((uid) => uid != criadoPor).length;
}

/// Gerador criptográfico: o id de um plano compartilhado é o único controle
/// de acesso a ele (ver firestore.rules, `planos/{planoId}`) — quem o
/// conhece entra. Um `Random()` comum (não semeado por entropia do sistema)
/// não é o bastante para isso.
final _aleatorioSeguro = Random.secure();

/// Um id novo de plano: instante em base 36 mais contador + aleatório.
/// O contador garante unicidade mesmo em laços apertados; os 128 bits
/// aleatórios (32 dígitos hex) são o que torna o id de um link
/// compartilhado inviável de adivinhar por varredura — é o único
/// controle de acesso ao plano. Ids antigos, mais curtos, seguem válidos.
String novoIdDePlano() {
  _contadorIdPlano++;
  final aleatorio = List.generate(
    4,
    (_) =>
        _aleatorioSeguro.nextInt(0x100000000).toRadixString(16).padLeft(8, '0'),
  ).join();
  return '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}${_contadorIdPlano.toRadixString(36).padLeft(2, '0')}$aleatorio';
}

/// Distribui os capítulos de [livros] por [dias] dias, do primeiro capítulo
/// do primeiro livro ao último do último, na ordem dada em [livros] (a ordem
/// de leitura que quem criou escolheu).
///
/// Cada dia recebe um trecho contíguo dos capítulos, com contagens o mais
/// parecidas possível (Salmos tem 150 capítulos; em 30 dias, uns dias pegam
/// 5 e outros 6). Os capítulos de um mesmo livro que ficam no mesmo dia
/// viram uma faixa só — "Salmos 51 a 55" — e a virada de livro quebra a
/// faixa, como no cronograma anual.
///
/// Quando [dias] passa do total de capítulos, os dias que sobrariam vazios
/// são cortados: a tela de criação já impede isso (valida dias até o total),
/// e esta defesa é para planos gravados por uma versão futura ou corrompidos.
List<DiaDePlanoDoUsuario> montarPlanoDeLeitura({
  required List<String> livros,
  required int dias,
  bool incluirDevocionais = false,
  bool devocionalAntes = true,
  OrigemDoPlano origem = OrigemDoPlano.biblia,
}) {
  if (origem == OrigemDoPlano.biblioteca) {
    return montarPlanoDeLeituraDaBiblioteca(livros: livros, dias: dias);
  }
  final capitulos = <(String, int)>[];
  for (final slug in livros) {
    final livro = livroPorSlug(slug);
    if (livro == null) continue;
    for (var numero = 1; numero <= livro.capitulos; numero++) {
      capitulos.add((slug, numero));
    }
  }
  if (capitulos.isEmpty) return const [];
  if (dias < 1) return const [];

  final porDia = capitulos.length / dias;
  final plano = <DiaDePlanoDoUsuario>[];
  for (var dia = 0; dia < dias; dia++) {
    final de = (dia * porDia).round();
    final ate = ((dia + 1) * porDia).round();
    if (ate <= de) continue;
    final faixas = _agruparEmFaixas(capitulos.sublist(de, ate));
    plano.add(
      DiaDePlanoDoUsuario(
        numero: plano.length + 1,
        itens: incluirDevocionais
            ? _itensComDevocionais(faixas, devocionalAntes)
            : [for (final f in faixas) ItemDeCapitulo(f)],
      ),
    );
  }
  return plano;
}

/// Distribui os capítulos dos livros da Biblioteca por [dias] dias, na ordem
/// escolhida, com contagens o mais parecidas possível.
List<DiaDePlanoDoUsuario> montarPlanoDeLeituraDaBiblioteca({
  required List<String> livros,
  required int dias,
}) {
  final capitulos = <(String, int)>[];
  for (final slug in livros) {
    final obra = obraPorSlug(slug);
    if (obra == null) continue;
    for (var numero = 1; numero <= obra.totalDeCapitulos; numero++) {
      capitulos.add((slug, numero));
    }
  }
  if (capitulos.isEmpty || dias < 1) return const [];

  final porDia = capitulos.length / dias;
  final plano = <DiaDePlanoDoUsuario>[];
  for (var dia = 0; dia < dias; dia++) {
    final de = (dia * porDia).round();
    final ate = ((dia + 1) * porDia).round();
    if (ate <= de) continue;
    plano.add(
      DiaDePlanoDoUsuario(
        numero: plano.length + 1,
        itens: [
          for (final (slug, capitulo) in capitulos.sublist(de, ate))
            ItemDaBiblioteca(slug: slug, capitulo: capitulo),
        ],
      ),
    );
  }
  return plano;
}

/// Para cada faixa, busca os devocionais de cada capítulo que ela cobre e os
/// intercala antes ou depois do [ItemDeCapitulo] correspondente.
List<ItemDoDia> _itensComDevocionais(List<Faixa> faixas, bool antes) {
  final itens = <ItemDoDia>[];
  for (final faixa in faixas) {
    // Um devocional cuja referência cita mais de um capítulo da mesma faixa
    // (raro, mas possível) seria encontrado uma vez por capítulo citado; o
    // Set dedupe antes de intercalar, preservando a ordem de entrada — que
    // importa aqui (manhã antes de noite, por exemplo).
    final devocionais = {
      for (final capitulo in faixa.capitulos)
        ...Conteudo.instancia.devocionaisDoCapitulo(faixa.livro, capitulo),
    }.toList();
    if (antes) itens.addAll(devocionais);
    itens.add(ItemDeCapitulo(faixa));
    if (!antes) itens.addAll(devocionais);
  }
  return itens;
}

/// Cada capítulo ganha a sua faixa — e o seu botão —, mesmo quando o trecho
/// do dia tem vários seguidos do mesmo livro.
List<Faixa> _agruparEmFaixas(List<(String, int)> trecho) => [
  for (final (livro, capitulo) in trecho)
    Faixa(livro: livro, deCapitulo: capitulo, ateCapitulo: capitulo),
];

/// Nome curto de um livro do plano, da Bíblia ou da Biblioteca.
String nomeDaObraDaBiblioteca(String slug) => obraPorSlug(slug)?.titulo ?? slug;

/// Nome curto de um livro do plano, da Bíblia ou da Biblioteca.
String nomeDoLivroDoPlano(
  String slug, {
  OrigemDoPlano origem = OrigemDoPlano.biblia,
}) => switch (origem) {
  OrigemDoPlano.biblia => nomeDoLivro(slug),
  OrigemDoPlano.biblioteca => nomeDaObraDaBiblioteca(slug),
};

/// Os nomes dos livros num resumo curto para listas: "Gênesis", "Gênesis e
/// Êxodo" ou "Gênesis, Êxodo e mais 3 livros".
String resumoDosLivros(List<String> livros) => resumoDosLivrosDoPlano(livros);

/// Os nomes dos livros num resumo curto para listas.
String resumoDosLivrosDoPlano(
  List<String> livros, {
  OrigemDoPlano origem = OrigemDoPlano.biblia,
}) {
  final nomes = [
    for (final slug in livros) nomeDoLivroDoPlano(slug, origem: origem),
  ];
  return switch (nomes.length) {
    0 => '',
    1 => nomes.first,
    2 => '${nomes[0]} e ${nomes[1]}',
    3 => '${nomes[0]}, ${nomes[1]} e ${nomes[2]}',
    _ => '${nomes[0]}, ${nomes[1]} e mais ${nomes.length - 2} livros',
  };
}

/// Os nomes de todos os livros do plano, sem truncar — ao contrário de
/// [resumoDosLivros]: "Gênesis, Êxodo e Levítico".
String listaDosLivros(List<String> livros) => listaDosLivrosDoPlano(livros);

/// Os nomes de todos os livros do plano, sem truncar. A Bíblia inteira, na
/// ordem do cânon, vira "Gênesis a Apocalipse" em vez de 66 nomes.
String listaDosLivrosDoPlano(
  List<String> livros, {
  OrigemDoPlano origem = OrigemDoPlano.biblia,
}) {
  if (origem == OrigemDoPlano.biblia &&
      livros.length == canon.length &&
      livros.indexed.every((par) => canon[par.$1].slug == par.$2)) {
    return '${canon.first.nome} a ${canon.last.nome}';
  }
  final nomes = [
    for (final slug in livros) nomeDoLivroDoPlano(slug, origem: origem),
  ];
  return switch (nomes.length) {
    0 => '',
    1 => nomes.first,
    _ => '${nomes.sublist(0, nomes.length - 1).join(', ')} e ${nomes.last}',
  };
}

/// Título padrão de um plano, para quando quem cria não dá nome próprio:
/// "Gênesis em 30 dias" ou "Gênesis, Êxodo e mais 64 livros em 365 dias".
String tituloDePlano(List<String> livros, int dias) =>
    tituloDePlanoDoUsuario(livros, dias);

/// Título padrão de um plano da Bíblia ou da Biblioteca.
String tituloDePlanoDoUsuario(
  List<String> livros,
  int dias, {
  OrigemDoPlano origem = OrigemDoPlano.biblia,
}) {
  final livrosTexto = resumoDosLivrosDoPlano(livros, origem: origem);
  if (livrosTexto.isEmpty) return 'Plano de leitura em $dias dias';
  return '$livrosTexto em $dias ${dias == 1 ? 'dia' : 'dias'}';
}

List<DiaDePlanoDoUsuario> _diasFixosDeJesus() => [
  for (final (indice, faixas) in _diasDoPlanoDeJesus.indexed)
    DiaDePlanoDoUsuario(
      numero: indice + 1,
      titulo: _titulosDoPlanoDeJesus[indice].titulo,
      descricao: _titulosDoPlanoDeJesus[indice].descricao,
      itens: _itensDasFaixas(faixas),
    ),
];

/// Os itens de um dia a partir de (livro, capítulo, de versículo, até
/// versículo) — versículos nulos = capítulo inteiro.
List<ItemDoDia> _itensDasFaixas(List<(String, int, int?, int?)> faixas) => [
  for (final (livro, capitulo, de, ate) in faixas)
    ItemDeCapitulo(
      Faixa(
        livro: livro,
        deCapitulo: capitulo,
        ateCapitulo: capitulo,
        deVersiculo: de,
        ateVersiculo: ate,
      ),
    ),
];

/// Os dias da série de sermões, com título e descrição de cada um.
List<DiaDePlanoDoUsuario> _diasDaSemana() => [
  for (final (indice, dia) in _diasDoPlanoDaSemana.indexed)
    DiaDePlanoDoUsuario(
      numero: indice + 1,
      titulo: dia.titulo,
      descricao: dia.descricao,
      itens: _itensDasFaixas(dia.faixas),
    ),
];

/// O nome que identifica "A Semana que Mudou o Mundo" em qualquer aparelho:
/// o plano não é entregue de novo quando já existe um com este título (ver
/// `Estado.garantirPlanoDaSemana`).
const tituloDoPlanoDaSemana = 'A Semana que Mudou o Mundo';

/// Um plano novo da série de sermões, com os dias escritos à mão (ver
/// [_diasDoPlanoDaSemana]).
///
/// Conteúdo fixo e compartilhável pelo link; não pode ser editado nem excluído.
/// Participantes podem sair. O id é gerado como o de todo plano porque o link
/// se protege por um id difícil de adivinhar.
PlanoDoUsuario novoPlanoDaSemana({DateTime? criadoEm}) => PlanoDoUsuario(
  id: novoIdDePlano(),
  titulo: tituloDoPlanoDaSemana,
  livros: const ['mateus', 'marcos', 'lucas', 'joao'],
  dias: _diasDoPlanoDaSemana.length,
  criadoEm: criadoEm ?? DateTime.now(),
  diasProprios: _diasDaSemana(),
);

/// O título do sétimo dia na primeira versão do plano da Semana, quando o
/// Sábado e o Domingo dividiam o mesmo cartão.
const _tituloDoSetimoDiaAntigo =
    'Sábado e Domingo (O Silêncio do Túmulo e a Ressurreição)';

/// Se [plano] é a versão de sete dias do plano da Semana, com o Sábado e o
/// Domingo no mesmo dia.
///
/// O título e o sétimo dia antigo identificam a versão: um plano editado pelo
/// dono (outro título, ou dias remontados de livros e dias) não é tocado.
bool ehVersaoAntigaDoPlanoDaSemana(PlanoDoUsuario plano) {
  final dias = plano.diasProprios;
  return plano.origem == OrigemDoPlano.biblia &&
      plano.titulo == tituloDoPlanoDaSemana &&
      dias != null &&
      dias.length == 7 &&
      dias.last.titulo == _tituloDoSetimoDiaAntigo;
}

/// Atualiza a versão de sete dias do plano da Semana para a de oito, com o
/// Sábado e o Domingo em dias separados. Devolve o mesmo plano quando ele não
/// é a versão antiga; o id, o progresso e as demais escolhas ficam como estão.
PlanoDoUsuario atualizarPlanoDaSemana(PlanoDoUsuario plano) {
  if (!ehVersaoAntigaDoPlanoDaSemana(plano)) return plano;
  return plano.copyWith(
    dias: _diasDoPlanoDaSemana.length,
    diasProprios: _diasDaSemana(),
    // O conteúdo mudou: o espelho da conta e a fusão precisam preferir esta
    // cópia à antiga que ainda está na nuvem.
    atualizadoEm: DateTime.now(),
  );
}

/// Os dias lidos depois de [atualizarPlanoDaSemana]: quem marcou o sétimo dia
/// antigo leu o Sábado e o Domingo juntos, então os dois dias novos contam.
Set<int> diasLidosDepoisDaSemana(Set<int> lidos) =>
    lidos.contains(7) ? {...lidos, 8} : lidos;

/// Se [plano] é "A Semana que Mudou o Mundo": identificada pelo título, em
/// qualquer aparelho (ver `Estado.garantirPlanoDaSemana`).
bool ehPlanoDaSemana(PlanoDoUsuario plano) =>
    plano.origem == OrigemDoPlano.biblia &&
    plano.titulo == tituloDoPlanoDaSemana;

/// O nome que identifica o plano "Carisma" em qualquer aparelho, junto com os
/// dias escritos à mão (ver [ehPlanoCarisma]).
const tituloDoPlanoCarisma = 'Carisma';

/// Quantos dias tem cada semana de um plano lido [PlanoDoUsuario.porSemanas].
const diasPorSemana = 7;

/// Se [plano] é o "Carisma". "Carisma" é uma palavra comum: um plano que
/// alguém criou com esse nome continua editável, porque o Carisma de verdade
/// é o que tem os dias escritos à mão.
bool ehPlanoCarisma(PlanoDoUsuario plano) =>
    plano.origem == OrigemDoPlano.biblia &&
    plano.titulo == tituloDoPlanoCarisma &&
    plano.diasProprios != null;

/// Os títulos dos dois planos anuais novos. Para todo mundo eles vivem só
/// no plano anual escolhido; na conta do dono aparecem também em Meus
/// Planos, como planos fixos de 365 dias (ver [novoPlanoAnualDoDono]).
const tituloDoPlanoCronologico = 'Bíblia Em Ordem Cronológica';
const tituloDoPlanoGenesisApocalipse = 'Gênesis a Apocalipse em Um Ano';

/// Se [plano] é a cópia de Meus Planos de um dos planos anuais novos: o
/// título junto com os dias escritos à mão, como o Carisma. Um plano comum
/// com o mesmo título continua editável.
bool ehPlanoCronologico(PlanoDoUsuario plano) =>
    plano.origem == OrigemDoPlano.biblia &&
    plano.titulo == tituloDoPlanoCronologico &&
    plano.diasProprios != null;

bool ehPlanoGenesisApocalipse(PlanoDoUsuario plano) =>
    plano.origem == OrigemDoPlano.biblia &&
    plano.titulo == tituloDoPlanoGenesisApocalipse &&
    plano.diasProprios != null;

/// Os planos de conteúdo fixo que nascem na conta do dono e são
/// compartilhados pelo link: não podem ser editados nem excluídos, e há só
/// um de cada na conta (ver `Estado._deduplicarPlanosFixos`).
bool ehPlanoFixoDoDono(PlanoDoUsuario plano) =>
    ehPlanoDaSemana(plano) ||
    ehPlanoCarisma(plano) ||
    ehPlanoCronologico(plano) ||
    ehPlanoGenesisApocalipse(plano);

/// Um plano novo de Meus Planos com os dias de um plano anual, na versão de
/// 365 dias: sequência de Dia 1 a Dia 365, cada capítulo na sua faixa e no
/// seu botão, como no anual. Só nasce na conta do dono; para os demais o
/// plano anual é exclusivo da escolha de 1º de janeiro.
PlanoDoUsuario novoPlanoAnualDoDono(
  PlanoAnual planoAnual,
  List<DiaDoPlano> diasDoAno, {
  DateTime? criadoEm,
}) => PlanoDoUsuario(
  id: novoIdDePlano(),
  titulo: planoAnual.titulo,
  livros: [for (final livro in canon) livro.slug],
  dias: diasDoAno.length,
  criadoEm: criadoEm ?? DateTime.now(),
  diasProprios: [
    for (final (indice, dia) in diasDoAno.indexed)
      DiaDePlanoDoUsuario(
        numero: indice + 1,
        itens: [for (final faixa in dia.faixas) ItemDeCapitulo(faixa)],
      ),
  ],
);

/// Um plano novo "Carisma": a Bíblia inteira em 266 dias, 38 semanas de 7
/// dias (ver [_diasDoPlanoCarisma]).
///
/// Como a Semana, nasce uma vez na conta do dono, é compartilhável pelo link
/// e não pode ser editado nem excluído; participantes podem sair.
PlanoDoUsuario novoPlanoCarisma({DateTime? criadoEm}) => PlanoDoUsuario(
  id: novoIdDePlano(),
  titulo: tituloDoPlanoCarisma,
  livros: [for (final livro in canon) livro.slug],
  dias: _diasDoPlanoCarisma.length,
  criadoEm: criadoEm ?? DateTime.now(),
  diasProprios: [
    for (final (indice, faixas) in _diasDoPlanoCarisma.indexed)
      DiaDePlanoDoUsuario(
        numero: indice + 1,
        itens: [
          for (final (livro, de, ate) in faixas)
            ItemDeCapitulo(
              Faixa(livro: livro, deCapitulo: de, ateCapitulo: ate),
            ),
        ],
      ),
  ],
);

/// A semana do dia [numero] (de 1 em diante) num plano por semanas.
int semanaDoDia(int numero) => (numero - 1) ~/ diasPorSemana + 1;

/// Se a [semana] está completa: todos os seus dias, até [totalDeDias], estão
/// em [lidos]. É o check da semana, que não se grava: sai dos dias marcados.
bool semanaCompleta(int semana, Set<int> lidos, int totalDeDias) {
  final primeiro = (semana - 1) * diasPorSemana + 1;
  final ultimo = min(semana * diasPorSemana, totalDeDias);
  if (primeiro > ultimo) return false;
  for (var dia = primeiro; dia <= ultimo; dia++) {
    if (!lidos.contains(dia)) return false;
  }
  return true;
}

/// Quantas semanas de um plano de [totalDeDias] dias estão completas.
int semanasCompletas(Set<int> lidos, int totalDeDias) {
  final semanas = (totalDeDias + diasPorSemana - 1) ~/ diasPorSemana;
  var completas = 0;
  for (var semana = 1; semana <= semanas; semana++) {
    if (semanaCompleta(semana, lidos, totalDeDias)) completas++;
  }
  return completas;
}
