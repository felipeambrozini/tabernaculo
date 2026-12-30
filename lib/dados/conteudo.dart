import 'dart:convert';

import 'package:flutter/foundation.dart' show FlutterError, compute;

import 'canon.dart';
import 'ler_asset.dart';
import 'modelos.dart';
import 'registro.dart';

/// Decodifica o corpo de um asset grande. Função de módulo (não closure)
/// de propósito: é o que o [compute] aceita levar ao isolate.
Map<String, dynamic> _decodificarMapa(String cru) =>
    json.decode(cru) as Map<String, dynamic>;

/// Leitura dos assets, com cache em memória.
///
/// Um arquivo por capítulo da tradução interna, na pasta do livro, com o
/// índice leve ao lado (`assets/biblia/<slug>/indice.json` mais
/// `1.json`, `2.json`..., sem zero à esquerda (regra de 28/12/2026; a
/// divisão já rodada com zero, `0001.json`, continua lida, ver
/// `lerAssetAceitandoZero`; tools/biblia/dividir_biblia.py). Abrir João 3 baixa
/// o índice de João e o capítulo, não o livro inteiro, e na web o
/// navegador não baixa os 4 MB da Bíblia no primeiro frame. O índice não
/// traz texto de versículo: número, título e contagem de cada capítulo,
/// para o sumário sem abrir capítulo nenhum.
///
/// Na transição, livro ainda não dividido continua lido do JSON único
/// (`assets/biblia/<slug>.json`): o dividido manda quando o índice existe,
/// e o único é a queda quando ele falta ou um capítulo dele quebrou.
///
/// Os devocionais anuais seguem o mesmo formato (ver
/// tools/devocionais/dividir_devocionais.py): um arquivo por dia na pasta
/// do livro (`assets/devocionais/manha_noite/1-1.json`, sem zero à
/// esquerda, com o `01-01.json` já dividido ainda aceito; manhã e noite
/// juntas no mesmo arquivo, e o mesmo para Promessas e *O Intérprete*),
/// com o índice leve ao lado (`indice.json`: data, arquivo e, por
/// leitura, referência e título, sem o texto). Abrir o dia baixa o
/// índice e aquele dia, não os 366; o índice livro+capítulo dos planos
/// e o título da promessa leem só os índices, e a busca varre os
/// arquivos de dia livro por livro, só quando a pessoa busca. Na
/// transição vale a mesma queda da Bíblia: sem índice, ou com o dia
/// quebrado, lê o JSON único (`manha_e_noite.json` e irmãos).
class Conteudo {
  Conteudo._();

  static final Conteudo instancia = Conteudo._();

  /// Índices dos livros divididos, por slug.
  final Map<String, Map<String, dynamic>> _indices = {};

  /// Capítulos já lidos do formato dividido, por `slug/número`.
  final Map<String, Map<String, dynamic>> _capitulosDivididos = {};

  /// Livros no formato antigo, por slug: só a queda da transição.
  final Map<String, Map<String, dynamic>> _livros = {};

  /// Os devocionais anuais: pasta do livro -> JSON único da transição.
  /// A ordem é a da busca e a do índice dos planos: Manhã e Noite,
  /// Promessas, *O Intérprete*.
  static const _livrosDevocionais = <String, String>{
    'manha_noite': 'manha_e_noite.json',
    'promessas': 'promessas_de_deus.json',
    'interprete': 'o_interprete.json',
  };

  /// Índices leves dos devocionais divididos, por pasta: as entradas de
  /// dia do `indice.json`, sem texto de leitura.
  final Map<String, List<Map<String, dynamic>>> _indicesDevocionais = {};

  /// Dias já lidos do formato dividido, por `pasta/DD-MM`.
  final Map<String, Map<String, dynamic>> _diasDivididos = {};

  /// Devocionais no formato antigo, por pasta: só a queda da transição.
  final Map<String, Map<String, Map<String, dynamic>>> _corporaAntigos = {};

  /// Os dias de cada plano anual já carregados, por plano e bissexto.
  final Map<(PlanoAnual, bool), List<DiaDoPlano>> _planosAnuais = {};
  final Map<String, Introducao?> _introducoes = {};

  static bool ehBissexto(int ano) =>
      (ano % 4 == 0 && ano % 100 != 0) || ano % 400 == 0;

  /// Quantos dias o cronograma tem no ano, que é o total contra o qual o
  /// progresso é medido. Um dono só para esse número: ele estava escrito como 365
  /// à mão na fração do progresso, no rótulo da tela e na escolha do asset, e em
  /// ano bissexto os três discordavam do cronograma de 366 dias.
  static int diasDoAno(int ano) => ehBissexto(ano) ? 366 : 365;

  /// Chave 'DD-MM' de uma data (dia-mês, como se escreve a data em português).
  /// Os devocionais e o cronograma são anuais e se repetem, então nenhum deles
  /// guarda ano.
  ///
  /// 29 de fevereiro se resolve sozinho: em ano comum essa data não existe, e o
  /// próprio DateTime a normaliza para 1 de março. Não há caminho no app que
  /// produza a chave '29-02' fora de um ano bissexto.
  static String chaveDoDia(DateTime data) =>
      '${data.day.toString().padLeft(2, '0')}-'
      '${data.month.toString().padLeft(2, '0')}';

  /// `null` quando o livro ainda não foi traduzido: a ausência também é
  /// cacheada, senão cada chamada tentaria carregar de novo um asset que não
  /// existe. A tradução está em andamento livro por livro, então isto não é
  /// caso de erro, e sim o estado esperado até o 66º livro fechar.
  ///
  /// A flag só é marcada depois do `await`, nunca antes: duas telas podem
  /// pedir o mesmo livro quase juntas, e marcá-la antes fazia a segunda
  /// chamada ler o cache ainda vazio e devolver `null` prematuro em vez de
  /// esperar o carregamento (ver o mesmo bug, de verdade, em
  /// carregamento de Promessas). Não guardar o `Future` em si é de propósito: um
  /// `Future` criado dentro de `tester.runAsync` não entrega valor a quem
  /// aguarda pela zona de tempo falso do teste (ver o aviso em
  /// `widgets/carrega_uma_vez.dart`) — pior que a corrida rara é o teste
  /// nunca assentar. Duas chamadas concorrentes no app de verdade só pagam
  /// o preço de ler o asset duas vezes, igual ao carregamento dos devocionais.
  final Map<String, bool> _tentouLivro = {};
  final Map<String, bool> _tentouIndice = {};
  final Set<String> _tentouCapituloDividido = {};

  /// O índice do livro dividido, ou `null` quando ele ainda está no JSON
  /// único (ou o índice quebrou, e aí a queda é o JSON único também).
  /// Mesma regra de [_carregarLivro]: a marca só depois do `await`.
  Future<Map<String, dynamic>?> _carregarIndice(String slug) async {
    final cacheado = _indices[slug];
    if (cacheado != null) return cacheado;
    if (_tentouIndice[slug] == true) return null;
    try {
      final cru = await lerAsset('assets/biblia/$slug/indice.json');
      final dados = json.decode(cru) as Map<String, dynamic>;
      _indices[slug] = dados;
      return dados;
    } on FlutterError {
      // Sem índice: livro ainda no formato antigo, o estado da transição.
      return null;
    } catch (erro, pilha) {
      _registrarAssetQuebrado('assets/biblia/$slug/indice.json', erro, pilha);
      return null;
    } finally {
      _tentouIndice[slug] = true;
    }
  }

  /// Um capítulo do formato dividido, pelo nome de arquivo que o índice
  /// guarda. `null` quando o arquivo falta ou quebrou: quem chama cai
  /// para o JSON único, se ele ainda existir.
  Future<Map<String, dynamic>?> _carregarCapituloDividido(
    String slug,
    Map<String, dynamic> entrada,
  ) async {
    final numero = entrada['numero'] as int;
    final chave = '$slug/$numero';
    final cacheado = _capitulosDivididos[chave];
    if (cacheado != null) return cacheado;
    if (_tentouCapituloDividido.contains(chave)) return null;
    final caminho = 'assets/biblia/$slug/${entrada['arquivo']}';
    try {
      final cru = await lerAssetAceitandoZero(caminho);
      final dados = json.decode(cru) as Map<String, dynamic>;
      _capitulosDivididos[chave] = dados;
      return dados;
    } on FlutterError {
      return null;
    } catch (erro, pilha) {
      _registrarAssetQuebrado(caminho, erro, pilha);
      return null;
    } finally {
      _tentouCapituloDividido.add(chave);
    }
  }

  Future<Map<String, dynamic>?> _carregarLivro(String slug) async {
    final cacheado = _livros[slug];
    if (cacheado != null) return cacheado;
    if (_tentouLivro[slug] == true) return null;
    try {
      final cru = await lerAsset('assets/biblia/$slug.json');
      final dados = json.decode(cru) as Map<String, dynamic>;
      _livros[slug] = dados;
      return dados;
    } on FlutterError {
      // Asset ausente: livro ainda não traduzido, o estado esperado.
      return null;
    } catch (erro, pilha) {
      _registrarAssetQuebrado('assets/biblia/$slug.json', erro, pilha);
      return null;
    } finally {
      _tentouLivro[slug] = true;
    }
  }

  /// Libera uma nova tentativa dos assets que falharam. As marcas de "já
  /// tentei" também guardam falhas de rede na web, e sem limpá-las o "Tentar
  /// de novo" da tela devolveria o mesmo erro. O que carregou continua no
  /// cache, que é consultado antes das marcas.
  void esquecerFalhas() {
    _tentouLivro.clear();
    _tentouIndice.clear();
    _tentouCapituloDividido.clear();
    _tentouComentario.clear();
    _tentouFalasDivinas.clear();
    _tentouIndiceDevocional.clear();
    _tentouDiaDividido.clear();
    _tentouCorpusAntigo.clear();
    _introducoes.removeWhere((_, introducao) => introducao == null);
  }

  Future<Capitulo> capitulo(String slug, int numero) async {
    final texto = await _textoDoCapitulo(slug, numero);
    if (texto == null) {
      return Capitulo(
        livro: slug,
        numero: numero,
        titulo: '',
        versiculos: const [],
      );
    }
    final versiculos =
        texto.versiculos.entries
            .map((e) => (int.parse(e.key), e.value as String))
            .toList()
          ..sort((a, b) => a.$1.compareTo(b.$1));
    final falas = (await _carregarFalasDivinas(slug))?['$numero'] as Map?;
    return Capitulo(
      livro: slug,
      numero: numero,
      titulo: texto.titulo,
      versiculos: versiculos,
      nome: texto.nome,
      falasDivinas: {
        for (final MapEntry(:key, :value) in (falas ?? const {}).entries)
          int.parse(key as String): [
            for (final trecho in value as List)
              ((trecho as List)[0] as int, trecho[1] as int),
          ],
      },
    );
  }

  /// O texto cru de um capítulo: do formato dividido quando o índice
  /// existe, do JSON único na queda da transição. `null` só quando o
  /// livro não existe em formato nenhum; capítulo fora do livro volta
  /// vazio, com o nome do livro.
  Future<({String titulo, Map<String, dynamic> versiculos, String nome})?>
  _textoDoCapitulo(String slug, int numero) async {
    final indice = await _carregarIndice(slug);
    if (indice != null) {
      final nome = indice['nome'] as String? ?? '';
      Map<String, dynamic>? entrada;
      for (final cru in indice['capitulos'] as List) {
        final candidata = cru as Map<String, dynamic>;
        if (candidata['numero'] == numero) entrada = candidata;
      }
      if (entrada == null) {
        return (titulo: '', versiculos: const <String, dynamic>{}, nome: nome);
      }
      final capitulo = await _carregarCapituloDividido(slug, entrada);
      if (capitulo != null) {
        return (
          titulo: capitulo['titulo'] as String? ?? '',
          versiculos: capitulo['versiculos'] as Map<String, dynamic>,
          nome: nome,
        );
      }
      // Capítulo dividido quebrado ou ausente: cai para o JSON único, se
      // ele ainda estiver lá; sem ele, o capítulo abre vazio com o nome.
      final antigo = await _doJsonUnico(slug, numero);
      return antigo ??
          (titulo: '', versiculos: const <String, dynamic>{}, nome: nome);
    }
    return _doJsonUnico(slug, numero);
  }

  /// O mesmo texto, do JSON único do formato antigo.
  Future<({String titulo, Map<String, dynamic> versiculos, String nome})?>
  _doJsonUnico(String slug, int numero) async {
    final livro = await _carregarLivro(slug);
    if (livro == null) return null;
    final nome = livro['nome'] as String? ?? '';
    final capitulos = livro['capitulos'] as Map<String, dynamic>;
    final cap = capitulos['$numero'] as Map<String, dynamic>?;
    if (cap == null) {
      return (titulo: '', versiculos: const <String, dynamic>{}, nome: nome);
    }
    return (
      titulo: cap['titulo'] as String? ?? '',
      versiculos: cap['versiculos'] as Map<String, dynamic>,
      nome: nome,
    );
  }

  /// Um único versículo, para mostrar o texto de um favorito ou de uma nota sem
  /// abrir o capítulo inteiro na tela.
  Future<String> versiculo(String slug, int capitulo, int numero) async {
    final cap = await this.capitulo(slug, capitulo);
    for (final (n, texto) in cap.versiculos) {
      if (n == numero) return texto;
    }
    return '';
  }

  /// Um versículo, ou uma faixa de versículos do mesmo capítulo unidos por
  /// espaço. Promessas de Deus às vezes cita dois versículos como uma só
  /// promessa ("Salmos 102:13-14"); buscar só o primeiro perderia metade dela.
  Future<String> versiculoOuFaixa(
    String slug,
    int capitulo,
    int deVersiculo,
    int ateVersiculo,
  ) async {
    final cap = await this.capitulo(slug, capitulo);
    final textos = [
      for (final (n, texto) in cap.versiculos)
        if (n >= deVersiculo && n <= ateVersiculo) texto,
    ];
    return textos.join(' ');
  }

  /// Um plano anual: o cronograma de sempre ou um dos dois que a conta
  /// ganha, na ordem cronológica ou de Gênesis a Apocalipse (ver
  /// [PlanoAnual]). Em ano bissexto usa a variante de 366 dias, com 29 de
  /// fevereiro como dia próprio em vez de dobrar a leitura de 28/2.
  Future<List<DiaDoPlano>> plano({
    bool bissexto = false,
    PlanoAnual planoAnual = PlanoAnual.tabernaculo,
  }) async {
    final cacheado = _planosAnuais[(planoAnual, bissexto)];
    if (cacheado != null) return cacheado;
    final arquivo = planoAnual.arquivoDoAno(bissexto: bissexto);
    final cru = await lerAsset('assets/planos/$arquivo');
    final dias = [
      for (final d in json.decode(cru) as List)
        DiaDoPlano.doJson(d as Map<String, dynamic>),
    ];
    _planosAnuais[(planoAnual, bissexto)] = dias;
    return dias;
  }

  Future<DiaDoPlano?> diaDoPlano(
    DateTime data, {
    PlanoAnual planoAnual = PlanoAnual.tabernaculo,
  }) async {
    final chave = chaveDoDia(data);
    final dias = await plano(
      bissexto: ehBissexto(data.year),
      planoAnual: planoAnual,
    );
    for (final dia in dias) {
      if (dia.data == chave) return dia;
    }
    return null;
  }

  /// O mesmo que [diaDoPlano], só com o plano que já veio do asset: `null`
  /// se ele ainda não foi carregado. Para quem não pode esperar o
  /// carregamento, como o aviso do fim da leitura do dia.
  DiaDoPlano? diaDoPlanoEmCache(
    DateTime data, {
    PlanoAnual planoAnual = PlanoAnual.tabernaculo,
  }) {
    final chave = chaveDoDia(data);
    final dias = _planosAnuais[(planoAnual, ehBissexto(data.year))];
    if (dias == null) return null;
    for (final dia in dias) {
      if (dia.data == chave) return dia;
    }
    return null;
  }

  /// Decodifica um JSON grande fora da thread da interface. Os
  /// devocionais no JSON único da transição (Manhã e Noite 1,5 MB,
  /// *O Intérprete* 1,7 MB, Promessas 535 KB) e os comentários de
  /// Salmos (1,5 MB) travariam um frame na decodificação síncrona. Os
  /// assets pequenos (cronograma, introduções, capítulos, índices e
  /// dias de devocional) continuam diretos: neles o custo de subir um
  /// isolate supera o da decodificação.
  ///
  /// Via [compute], não `Isolate.run` direto: a web não tem isolates e o
  /// `Isolate.run` estoura lá, apagando os devocionais só na web (só a
  /// decodificação grande usava esse caminho; o resto do app continuava
  /// normal). O `compute` abre isolate no celular e decodifica na thread
  /// principal na web, com a mesma chamada.
  static Future<Map<String, dynamic>> _decodificarGrande(String cru) =>
      compute(_decodificarMapa, cru);

  /// As marcas de "já tentei" dos devocionais, na mesma regra das da
  /// Bíblia: só depois do `await`, nunca antes, para duas telas pedindo
  /// o mesmo dia quase juntas não lerem um cache ainda vazio (o bug que
  /// o carregamento de Promessas tinha). Não guardar
  /// o `Future` em si também é a mesma decisão de lá.
  final Set<String> _tentouIndiceDevocional = {};
  final Set<String> _tentouDiaDividido = {};
  final Set<String> _tentouCorpusAntigo = {};

  /// O índice leve do devocional dividido, ou `null` quando ele ainda
  /// está no JSON único (ou o índice quebrou, e aí a queda é o JSON
  /// único também).
  Future<List<Map<String, dynamic>>?> _indiceDevocional(String pasta) async {
    final cacheado = _indicesDevocionais[pasta];
    if (cacheado != null) return cacheado;
    if (_tentouIndiceDevocional.contains(pasta)) return null;
    try {
      final cru = await lerAsset('assets/devocionais/$pasta/indice.json');
      final dados = json.decode(cru) as Map<String, dynamic>;
      final dias = [
        for (final cru in dados['dias'] as List) cru as Map<String, dynamic>,
      ];
      _indicesDevocionais[pasta] = dias;
      return dias;
    } on FlutterError {
      // Sem índice: livro ainda no formato antigo, o estado da transição.
      return null;
    } catch (erro, pilha) {
      _registrarAssetQuebrado(
        'assets/devocionais/$pasta/indice.json',
        erro,
        pilha,
      );
      return null;
    } finally {
      _tentouIndiceDevocional.add(pasta);
    }
  }

  /// Um dia do formato dividido, pelo nome de arquivo que o índice
  /// guarda. `null` quando o arquivo falta ou quebrou: quem chama cai
  /// para o JSON único, se ele ainda existir.
  Future<Map<String, dynamic>?> _carregarDiaDividido(
    String pasta,
    Map<String, dynamic> entrada,
  ) async {
    final chave = '$pasta/${entrada['data']}';
    final cacheado = _diasDivididos[chave];
    if (cacheado != null) return cacheado;
    if (_tentouDiaDividido.contains(chave)) return null;
    final caminho = 'assets/devocionais/$pasta/${entrada['arquivo']}';
    try {
      final cru = await lerAssetAceitandoZero(caminho);
      final dados = json.decode(cru) as Map<String, dynamic>;
      _diasDivididos[chave] = dados;
      return dados;
    } on FlutterError {
      return null;
    } catch (erro, pilha) {
      _registrarAssetQuebrado(caminho, erro, pilha);
      return null;
    } finally {
      _tentouDiaDividido.add(chave);
    }
  }

  /// O devocional inteiro no JSON único, só a queda da transição.
  /// `null` quando o arquivo não existe: Promessas pode ainda não ter
  /// texto, e a ausência também é cacheada, senão cada reconstrução da
  /// tela tentaria carregar de novo um asset que não existe.
  Future<Map<String, Map<String, dynamic>>?> _corpusAntigo(String pasta) async {
    final cacheado = _corporaAntigos[pasta];
    if (cacheado != null) return cacheado;
    if (_tentouCorpusAntigo.contains(pasta)) return null;
    final caminho = 'assets/devocionais/$pasta/${_livrosDevocionais[pasta]}';
    try {
      final cru = await lerAsset(caminho);
      final dados = (await _decodificarGrande(
        cru,
      )).map((chave, valor) => MapEntry(chave, valor as Map<String, dynamic>));
      _corporaAntigos[pasta] = dados;
      return dados;
    } on FlutterError {
      return null;
    } catch (erro, pilha) {
      _registrarAssetQuebrado(caminho, erro, pilha);
      return null;
    } finally {
      _tentouCorpusAntigo.add(pasta);
    }
  }

  /// O dia [chave] (`DD-MM`) de um devocional: do arquivo do dia quando
  /// o índice existe, do JSON único na queda da transição. `null`
  /// quando o dia não existe em formato nenhum. Em Manhã e Noite e em
  /// *O Intérprete* o dia traz `manha` e `noite` juntos; em Promessas
  /// ele é a própria leitura.
  Future<Map<String, dynamic>?> _diaDevocional(
    String pasta,
    String chave,
  ) async {
    final indice = await _indiceDevocional(pasta);
    if (indice != null) {
      for (final entrada in indice) {
        if (entrada['data'] == chave) {
          final dia = await _carregarDiaDividido(pasta, entrada);
          if (dia != null) return dia;
          break;
        }
      }
      // Dia fora do índice ou arquivo quebrado: cai para o JSON único,
      // se ele ainda estiver lá.
    }
    return (await _corpusAntigo(pasta))?[chave];
  }

  /// Todos os dias de um devocional, em ordem de calendário, para a
  /// busca varrer. No dividido os arquivos de dia vêm em lotes, como os
  /// capítulos na busca da Bíblia, e só quando a pessoa busca: abrir um
  /// dia continua custando o índice mais aquele dia. Dia que faltou
  /// marca [completo] falso, e aí quem chama não guarda o resultado em
  /// cache: a próxima busca tenta o livro de novo em vez de guardar um
  /// devocional com buraco. Com o JSON único ainda presente, ele cobre
  /// o buraco inteiro.
  Future<({Map<String, Map<String, dynamic>> dias, bool completo})>
  _todosOsDiasDevocionais(String pasta) async {
    final indice = await _indiceDevocional(pasta);
    if (indice == null) {
      final antigo = await _corpusAntigo(pasta);
      return (dias: antigo ?? const {}, completo: true);
    }
    final dias = <String, Map<String, dynamic>>{};
    var completo = true;
    for (var i = 0; i < indice.length; i += 32) {
      final lote = indice.skip(i).take(32).toList();
      final carregados = await Future.wait([
        for (final entrada in lote) _carregarDiaDividido(pasta, entrada),
      ]);
      for (var j = 0; j < lote.length; j++) {
        final dia = carregados[j];
        if (dia == null) {
          completo = false;
        } else {
          dias[lote[j]['data'] as String] = dia;
        }
      }
    }
    if (!completo) {
      final antigo = await _corpusAntigo(pasta);
      if (antigo != null) return (dias: antigo, completo: true);
    }
    return (dias: dias, completo: completo);
  }

  /// A referência de cada leitura de um devocional, sem abrir dia
  /// nenhum no dividido: o índice leve já guarda referência e título
  /// por leitura. No JSON único, lê dele. É o que o índice
  /// livro+capítulo dos planos monta; aquecê-lo não baixa mais os três
  /// corpora inteiros.
  Future<List<({String chave, String? periodo, String referencia})>>
  _referenciasDevocionais(String pasta) async {
    final indice = await _indiceDevocional(pasta);
    if (indice != null) {
      return [
        for (final entrada in indice)
          ..._referenciasDaEntrada(entrada['data'] as String, entrada),
      ];
    }
    final antigo = await _corpusAntigo(pasta);
    return [
      for (final MapEntry(key: chave, value: dia)
          in (antigo ?? const <String, Map<String, dynamic>>{}).entries)
        ..._referenciasDaEntrada(chave, dia),
    ];
  }

  /// As referências de uma entrada do índice ou de um dia do JSON
  /// único: os dois têm a mesma forma por leitura (`manha`/`noite` com
  /// `referencia`, ou a referência direto no dia, em Promessas).
  List<({String chave, String? periodo, String referencia})>
  _referenciasDaEntrada(String chave, Map<String, dynamic> entrada) {
    if (entrada['manha'] is Map<String, dynamic>) {
      return [
        for (final periodo in Periodo.values)
          (
            chave: chave,
            periodo: periodo.chave,
            referencia:
                (entrada[periodo.chave] as Map<String, dynamic>)['referencia']
                    as String? ??
                '',
          ),
      ];
    }
    return [
      (
        chave: chave,
        periodo: null,
        referencia: entrada['referencia'] as String? ?? '',
      ),
    ];
  }

  /// Manhã e Noite para uma data. Manhã e Noite tem 366 dias, inclusive 29 de
  /// fevereiro, então não há fallback a fazer aqui.
  ///
  /// A referência do JSON vem abreviada ("Jo 6:37") e o versículo vem embutido
  /// no próprio texto do comentário. Aqui ela é trocada pelo nome do livro por
  /// extenso ("João 6:37") e o versículo completo é buscado na tradução
  /// interna, para o cartão mostrar o mesmo formato de Promessas de Deus:
  /// versículo em destaque, depois o livro, depois o comentário. A caixa alta de
  /// epígrafe fica por conta da tela, que aplica o mesmo tratamento às duas leituras.
  ///
  /// No raro dia cuja epígrafe encadeia mais de uma passagem, a referência do
  /// JSON traz todas separadas por vírgula ou "e"; cada uma é resolvida, e as
  /// que sobram do principal vão para [Devocional.outrosVersiculos].
  Future<Devocional?> devocional(DateTime data, Periodo periodo) async {
    final dia = await _diaDevocional('manha_noite', chaveDoDia(data));
    if (dia == null) return null;
    final entrada = dia[periodo.chave] as Map<String, dynamic>?;
    if (entrada == null) return null;
    return _comVersiculosResolvidos(Devocional.doJson(entrada));
  }

  /// Busca o(s) versículo(s)-base de [dev] na tradução interna e devolve uma
  /// cópia com [Devocional.referencia]/[Devocional.versiculo] atualizados. Sem
  /// referência que resolva, devolve [dev] como veio do asset.
  Future<Devocional> _comVersiculosResolvidos(Devocional dev) async {
    final resolvidos = faixasDaReferencia(dev.referencia);
    if (resolvidos.isEmpty) return dev;

    final pares = <(String, String)>[];
    for (final (livro, capitulo, deVersiculo, ateVersiculo) in resolvidos) {
      final texto = await versiculoOuFaixa(
        livro.slug,
        capitulo,
        deVersiculo,
        ateVersiculo,
      );
      if (texto.isEmpty) continue;
      final referencia =
          '${nomeNaReferencia(livro.slug)} $capitulo:'
          '${intervaloDeNumeros(deVersiculo, ateVersiculo)}';
      pares.add((referencia, texto));
    }
    if (pares.isEmpty) return dev;

    final (referenciaPrincipal, versiculoPrincipal) = pares.first;
    // Quando o JSON traz um trecho (com ...), respeita o trecho com reticências
    // como no livro físico: primeira/última frase sem ... na borda, meio com
    // ...texto..., trecho final com ponto. O JSON já vem corrigido para ser
    // exatamente igual à tradução interna; se for trecho, o texto do JSON é
    // o que deve aparecer no cartão, não o versículo completo buscado.
    final versiculoParaMostrar = dev.versiculo.isNotEmpty
        ? dev.versiculo
        : versiculoPrincipal;
    return Devocional(
      referencia: referenciaPrincipal,
      texto: dev.texto,
      titulo: dev.titulo,
      versiculo: versiculoParaMostrar,
      outrosVersiculos: pares.skip(1).toList(),
    );
  }

  /// A leitura de *O Intérprete* de uma data e período, com o texto de cada
  /// versículo já buscado na tradução interna. O bloco com `e` traz o texto que
  /// o livro imprime noutra forma, e esse vale no lugar do da Bíblia.
  Future<LeituraDoInterprete?> interprete(
    DateTime data,
    Periodo periodo,
  ) async {
    final dia = await _diaDevocional('interprete', chaveDoDia(data));
    final entrada = dia?[periodo.chave] as Map<String, dynamic>?;
    if (entrada == null) return null;
    final blocos = <BlocoDoInterprete>[];
    for (final cru in entrada['blocos'] as List) {
      final bloco = cru as Map<String, dynamic>;
      final comentario = bloco['c'] as String?;
      if (comentario != null) {
        blocos.add(BlocoDoInterprete(texto: comentario, ehComentario: true));
        continue;
      }
      final proprio = bloco['e'] as String?;
      final referencia = bloco['v'] as String?;
      if (referencia == null) {
        blocos.add(BlocoDoInterprete(texto: proprio ?? ''));
        continue;
      }
      final [slug, lugar] = referencia.split(' ');
      final [capitulo, numero] = [
        for (final parte in lugar.split(':')) int.parse(parte),
      ];
      blocos.add(
        BlocoDoInterprete(
          texto: proprio ?? await versiculo(slug, capitulo, numero),
          versiculo: (slug, capitulo, numero),
        ),
      );
    }
    return LeituraDoInterprete(
      titulo: entrada['titulo'] as String,
      referencia: entrada['referencia'] as String,
      blocos: blocos,
    );
  }

  /// O versículo em destaque vem da tradução interna, do mesmo jeito que em
  /// [devocional]; o texto da promessa em si é sempre o mesmo, escrito na voz
  /// de Spurgeon.
  /// Promessas de Deus. Ainda sem texto, o dia não existe em formato
  /// nenhum e volta `null`: a tela mostra o aviso em vez de estourar.
  Future<Devocional?> promessa(DateTime data) async {
    final dia = await _diaDevocional('promessas', chaveDoDia(data));
    if (dia == null) return null;
    return _comVersiculosResolvidos(Devocional.doJson(dia));
  }

  /// O título que Promessas de Deus dá ao dia [chaveDoDia] — para o botão do
  /// plano mostrar o assunto da promessa em vez do rótulo genérico do tipo.
  /// Sai do índice leve, que guarda o título de cada dia, ou do JSON
  /// único já carregado na transição. `null` se nenhum dos dois aqueceu
  /// ainda ou o dia não tem título.
  String? tituloDaPromessa(String chaveDoDia) {
    final indice = _indicesDevocionais['promessas'];
    if (indice != null) {
      for (final entrada in indice) {
        if (entrada['data'] == chaveDoDia) {
          return entrada['titulo'] as String?;
        }
      }
      return null;
    }
    return _corporaAntigos['promessas']?[chaveDoDia]?['titulo'] as String?;
  }

  Map<String, List<ItemDeDevocional>>? _indiceDeDevocionais;
  Future<void>? _carregandoIndiceDeDevocionais;

  /// Garante que o índice livro+capítulo → devocionais está carregado.
  /// Idempotente: chamadas repetidas reaproveitam o mesmo carregamento, do
  /// mesmo jeito que [_carregarLivro] cacheia por slug.
  Future<void> aquecerIndiceDeDevocionais() =>
      _carregandoIndiceDeDevocionais ??= _montarIndiceDeDevocionais();

  Future<void> _montarIndiceDeDevocionais() async {
    final indice = <String, List<ItemDeDevocional>>{};

    // Só as referências, dos índices leves: aquecer o índice dos planos
    // não baixa mais os três corpora inteiros nem abre dia nenhum. Na
    // transição, livro ainda no JSON único é lido dele.
    for (final referencia in await _referenciasDevocionais('manha_noite')) {
      _indexarReferencia(
        indice,
        referencia.referencia,
        referencia.periodo == Periodo.manha.chave
            ? TipoDeDevocional.manha
            : TipoDeDevocional.noite,
        referencia.chave,
      );
    }
    for (final referencia in await _referenciasDevocionais('promessas')) {
      _indexarReferencia(
        indice,
        referencia.referencia,
        TipoDeDevocional.promessa,
        referencia.chave,
      );
    }
    for (final referencia in await _referenciasDevocionais('interprete')) {
      _indexarReferencia(
        indice,
        referencia.referencia,
        referencia.periodo == Periodo.manha.chave
            ? TipoDeDevocional.interpreteManha
            : TipoDeDevocional.interpreteNoite,
        referencia.chave,
      );
    }

    _indiceDeDevocionais = indice;
  }

  void _indexarReferencia(
    Map<String, List<ItemDeDevocional>> indice,
    String referencia,
    TipoDeDevocional tipo,
    String chaveDoDia,
  ) {
    for (final (livro, capitulo, _, _) in faixasDaReferencia(referencia)) {
      final chaveIndice = '${livro.slug}-$capitulo';
      (indice[chaveIndice] ??= []).add(
        ItemDeDevocional(tipo: tipo, chaveDoDia: chaveDoDia),
      );
    }
  }

  /// Os devocionais (Manhã, Noite, Promessas e *O Intérprete* da manhã e da
  /// noite) cuja referência cita este
  /// capítulo. Vazio se [aquecerIndiceDeDevocionais] ainda não terminou, ou
  /// se nenhum devocional cita este capítulo — os dois casos são o mesmo
  /// "nada a mostrar" para quem monta um plano (ver [montarPlanoDeLeitura]).
  List<ItemDeDevocional> devocionaisDoCapitulo(
    String livroSlug,
    int capitulo,
  ) => _indiceDeDevocionais?['$livroSlug-$capitulo'] ?? const [];

  /// Busca nos devocionais de Spurgeon (Manhã, Noite, Promessas de Deus e
  /// *O Intérprete* da manhã e da noite).
  ///
  /// Diferente de [buscar]: sem stream e sem teto. Os corpora somam
  /// 732 + 366 + 732 registros — 3,7 MB, não os 4,7 MB da Bíblia inteira —
  /// então uma varredura completa não precisa de stream nem de limite de
  /// resultados, desde que o texto já venha normalizado (ver
  /// [_devocionaisParaBusca]). O índice leve não traz texto, de
  /// propósito, igual ao da Bíblia: um índice de busca duplicaria os
  /// 3,7 MB dentro do pacote e no download offline. A busca varre então
  /// os arquivos de dia, livro por livro, e só quando a pessoa busca:
  /// abrir um dia, aquecer o índice dos planos e mostrar o título da
  /// promessa não baixam texto de leitura nenhum além do dia aberto.
  Future<List<AchadoDevocional>> buscarDevocionais(String termo) async {
    final alvo = _normalizar(termo);
    if (alvo.length < 3) return const [];
    final expressao = _regexDePalavra(alvo);
    return [
      for (final item in await _devocionaisParaBusca())
        if (expressao.hasMatch(item.titulo) || expressao.hasMatch(item.texto))
          item.achado,
    ];
  }

  /// Cada devocional com título e texto já normalizados, montado na primeira
  /// busca. Normalizar os corpora de novo a cada busca custava umas 25 vezes
  /// a varredura em si (medido na VM: ~120 ms contra 5 ms, antes de
  /// *O Intérprete* entrar), num bloco único que trava a interface — a busca
  /// da Bíblia não precisa disto porque vem em stream, e a pausa entre um
  /// livro e outro deixa a tela respirar.
  List<({AchadoDevocional achado, String titulo, String texto})>? _paraBusca;

  Future<List<({AchadoDevocional achado, String titulo, String texto})>>
  _devocionaisParaBusca() async {
    final pronto = _paraBusca;
    if (pronto != null) return pronto;
    // Os dias já lidos para abrir uma leitura entram do cache; o resto
    // vem em lotes por livro, só nesta primeira busca.
    final devocionais = await _todosOsDiasDevocionais('manha_noite');
    final promessas = await _todosOsDiasDevocionais('promessas');
    final interprete = await _todosOsDiasDevocionais('interprete');
    final itens = <({AchadoDevocional achado, String titulo, String texto})>[];

    void incluir(
      String leitura,
      String data,
      String titulo,
      String texto, {
      bool interprete = false,
    }) {
      itens.add((
        achado: AchadoDevocional(
          leitura: leitura,
          data: data,
          titulo: titulo,
          texto: texto,
          interprete: interprete,
        ),
        titulo: _normalizar(titulo),
        texto: _normalizar(texto),
      ));
    }

    void incluirDevocional(
      String leitura,
      String data,
      Map<String, dynamic> entrada,
    ) {
      final devocional = Devocional.doJson(entrada);
      // Sem as quebras das estrofes: a frase buscada pode ir de um verso ao
      // outro.
      incluir(leitura, data, devocional.titulo, devocional.textoCorrido);
    }

    for (final MapEntry(key: data, value: dia) in devocionais.dias.entries) {
      for (final periodo in Periodo.values) {
        final entrada = dia[periodo.chave] as Map<String, dynamic>?;
        if (entrada != null) incluirDevocional(periodo.chave, data, entrada);
      }
    }
    for (final MapEntry(key: data, value: entrada) in promessas.dias.entries) {
      incluirDevocional('promessas', data, entrada);
    }
    for (final MapEntry(key: data, value: dia) in interprete.dias.entries) {
      for (final periodo in Periodo.values) {
        final entrada = dia[periodo.chave] as Map<String, dynamic>?;
        if (entrada == null) continue;
        // O texto buscável é o comentário e a Escritura na tradução do
        // próprio livro (blocos `c` e `e`); o versículo numerado (`v`) não
        // traz texto no JSON, ele vem da Bíblia ao abrir a leitura.
        final texto = [
          for (final cru in entrada['blocos'] as List)
            if (cru is Map<String, dynamic>)
              ...[cru['c'] as String?, cru['e'] as String?].nonNulls,
        ].join(' ');
        incluir(
          periodo.chave,
          data,
          entrada['titulo'] as String? ?? '',
          texto,
          interprete: true,
        );
      }
    }
    // Livro com dia faltando não entra no cache: a próxima busca tenta
    // de novo em vez de guardar uma busca com buraco.
    if (devocionais.completo && promessas.completo && interprete.completo) {
      _paraBusca = itens;
    }
    return itens;
  }

  /// Introdução de um livro. Devolve nulo quando ainda não foi escrita.
  Future<Introducao?> introducao(String slug) async {
    if (_introducoes.containsKey(slug)) return _introducoes[slug];
    Introducao? introducao;
    try {
      final cru = await lerAsset('assets/biblia/introducoes/$slug.json');
      introducao = Introducao.doJson(json.decode(cru) as Map<String, dynamic>);
    } on FlutterError {
      introducao = null;
    } catch (erro, pilha) {
      _registrarAssetQuebrado(
        'assets/biblia/introducoes/$slug.json',
        erro,
        pilha,
      );
      introducao = null;
    }
    _introducoes[slug] = introducao;
    return introducao;
  }

  final Map<String, Map<String, dynamic>> _falasDivinas = {};
  final Map<String, bool> _tentouFalasDivinas = {};

  /// Mesmo padrão de [_carregarComentarios]. Sem o arquivo o capítulo abre
  /// normal, só sem letra vermelha.
  Future<Map<String, dynamic>?> _carregarFalasDivinas(String slug) async {
    final cacheado = _falasDivinas[slug];
    if (cacheado != null) return cacheado;
    if (_tentouFalasDivinas[slug] == true) return null;
    try {
      final cru = await lerAsset('assets/biblia/falas_divinas/$slug.json');
      final dados = json.decode(cru) as Map<String, dynamic>;
      _falasDivinas[slug] = dados;
      return dados;
    } on FlutterError {
      return null;
    } catch (erro, pilha) {
      _registrarAssetQuebrado(
        'assets/biblia/falas_divinas/$slug.json',
        erro,
        pilha,
      );
      return null;
    } finally {
      _tentouFalasDivinas[slug] = true;
    }
  }

  final Map<String, Map<String, dynamic>> _comentarios = {};

  /// A flag só é marcada depois do `await`, nunca antes — mesmo bug de
  /// o carregamento de Promessas, se duas telas pedirem o comentário do mesmo
  /// versículo quase juntas, e mesmo motivo de guardar uma flag e não o
  /// `Future` em si.
  final Map<String, bool> _tentouComentario = {};

  Future<Map<String, dynamic>?> _carregarComentarios(String slug) async {
    final cacheado = _comentarios[slug];
    if (cacheado != null) return cacheado;
    if (_tentouComentario[slug] == true) return null;
    try {
      final cru = await lerAsset('assets/biblia/comentarios/$slug.json');
      final dados = await _decodificarGrande(cru);
      _comentarios[slug] = dados;
      return dados;
    } on FlutterError {
      return null;
    } catch (erro, pilha) {
      _registrarAssetQuebrado(
        'assets/biblia/comentarios/$slug.json',
        erro,
        pilha,
      );
      return null;
    } finally {
      _tentouComentario[slug] = true;
    }
  }

  /// Comentário de Spurgeon sobre um versículo. Nulo quando ainda não foi
  /// escrito: os comentários são redigidos aos poucos, versículo por
  /// versículo, então a ausência é o estado esperado para a maioria da
  /// Bíblia, não um erro.
  Future<String?> comentario(String slug, int capitulo, int numero) async {
    final dados = await _carregarComentarios(slug);
    if (dados == null) return null;
    final capitulos = dados['capitulos'] as Map<String, dynamic>?;
    final versiculos = capitulos?['$capitulo'] as Map<String, dynamic>?;
    return versiculos?['$numero'] as String?;
  }

  /// Comentários de um capítulo inteiro (versículo -> texto), pelo mesmo
  /// carregamento por livro e cache de [comentario]. Vazio sem arquivo ou
  /// sem comentários naquele capítulo.
  Future<Map<int, String>> comentariosDoCapitulo(
    String slug,
    int capitulo,
  ) async {
    final dados = await _carregarComentarios(slug);
    final capitulos = dados?['capitulos'] as Map<String, dynamic>?;
    final versiculos = capitulos?['$capitulo'] as Map<String, dynamic>?;
    return {
      for (final entrada
          in versiculos?.entries ?? const <MapEntry<String, dynamic>>[])
        if (int.tryParse(entrada.key) != null && entrada.value is String)
          int.parse(entrada.key): entrada.value as String,
    };
  }

  /// Busca no texto da Bíblia, emitindo os achados livro por livro.
  ///
  /// O índice leve de cada livro não traz texto, de propósito: um índice
  /// de busca com os versículos duplicaria os 4 MB da Bíblia dentro do
  /// pacote e no download offline, e duas cópias do mesmo texto um dia
  /// divergem. A busca varre então os arquivos de capítulo, livro por
  /// livro, e só quando a pessoa busca: abrir um capítulo continua
  /// custando o índice mais aquele capítulo. Os capítulos de um livro
  /// vêm em lotes, para a primeira busca não virar 1.189 leituras uma
  /// atrás da outra; na web, o download offline já guardou os arquivos,
  /// e a leitura sai do cache do navegador. Como é um stream, a tela já
  /// mostra Gênesis enquanto o resto carrega, o teto para a varredura
  /// cedo nos termos comuns, e cancelar a busca interrompe a leitura.
  /// Livro ainda no JSON único é varrido dele, como antes.
  ///
  /// Teto de achados de uma busca. Público porque a tela precisa dizer que a
  /// lista foi cortada: sem isso, buscar "Deus" parecia dar exatamente 300
  /// ocorrências na Bíblia inteira, e a pessoa não tinha como saber que faltava.
  static const limiteDeBusca = 300;

  /// Versículos de um livro com o texto já normalizado, montado na primeira
  /// busca que varre o livro. Normalizar os ~31 mil versículos a cada busca
  /// custava a maior parte do tempo (o mesmo que [_paraBusca] resolveu nos
  /// devocionais). O cache é por livro, então a primeira passada continua em
  /// stream — a pausa entre um livro e outro deixa a tela respirar — e as
  /// seguintes reaproveitam tudo.
  final Map<
    String,
    List<({int capitulo, int versiculo, String texto, String normalizado})>
  >
  _bibliaParaBusca = {};

  Future<
    List<({int capitulo, int versiculo, String texto, String normalizado})>
  >
  _versiculosParaBusca(Livro livro) async {
    final prontos = _bibliaParaBusca[livro.slug];
    if (prontos != null) return prontos;
    final lista =
        <({int capitulo, int versiculo, String texto, String normalizado})>[];

    void incluir(int numero, Map<String, dynamic> versiculos) {
      for (final entrada in versiculos.entries) {
        final texto = entrada.value as String;
        lista.add((
          capitulo: numero,
          versiculo: int.parse(entrada.key),
          texto: texto,
          normalizado: _normalizar(texto),
        ));
      }
    }

    final indice = await _carregarIndice(livro.slug);
    if (indice != null) {
      final entradas = [
        for (final cru in indice['capitulos'] as List)
          cru as Map<String, dynamic>,
      ];
      var completo = true;
      for (var i = 0; i < entradas.length; i += 16) {
        final lote = entradas.skip(i).take(16).toList();
        final capitulos = await Future.wait([
          for (final entrada in lote)
            _carregarCapituloDividido(livro.slug, entrada),
        ]);
        for (var j = 0; j < lote.length; j++) {
          final capitulo = capitulos[j];
          if (capitulo == null) {
            completo = false;
            continue;
          }
          incluir(
            lote[j]['numero'] as int,
            capitulo['versiculos'] as Map<String, dynamic>,
          );
        }
      }
      // Capítulo que faltou não entra no cache: a próxima busca tenta o
      // livro de novo em vez de guardar uma Bíblia com buraco.
      if (completo) _bibliaParaBusca[livro.slug] = lista;
      return lista;
    }

    final dados = await _carregarLivro(livro.slug);
    if (dados == null) return lista;
    final capitulos = dados['capitulos'] as Map<String, dynamic>;
    for (var n = 1; n <= livro.capitulos; n++) {
      final cap = capitulos['$n'] as Map<String, dynamic>?;
      if (cap == null) continue;
      incluir(n, cap['versiculos'] as Map<String, dynamic>);
    }
    return _bibliaParaBusca[livro.slug] = lista;
  }

  Stream<Achado> buscar(String termo, {int limite = limiteDeBusca}) async* {
    final alvo = _normalizar(termo);
    if (alvo.length < 3) return;
    final expressao = _regexDePalavra(alvo);
    var total = 0;
    for (final livro in canon) {
      for (final versiculo in await _versiculosParaBusca(livro)) {
        if (expressao.hasMatch(versiculo.normalizado)) {
          yield Achado(
            livro: livro.slug,
            capitulo: versiculo.capitulo,
            versiculo: versiculo.versiculo,
            texto: versiculo.texto,
          );
          if (++total >= limite) return;
        }
      }
    }
  }

  /// Asset ausente (`FlutterError`) é o estado esperado de conteúdo ainda
  /// não escrito e fica em silêncio; qualquer outra falha — JSON quebrado,
  /// esquema errado — é um arquivo publicado corrompido, que sem este
  /// registro sumiria da tela do mesmo jeito, sem ninguém saber por quê.
  static void _registrarAssetQuebrado(
    String caminho,
    Object erro,
    StackTrace pilha,
  ) => Registro.erro('Conteudo: $caminho', erro, pilha);

  /// Busca sem acento e sem caixa: procurar "coracao" precisa achar "coração".
  /// Pública porque a tela de busca usa a mesma normalização para realçar o termo
  /// no texto original; duas normalizações diferentes desalinhariam o destaque.
  static String normalizar(String valor) => _normalizar(valor);

  /// Casa o termo só como palavra (ou expressão) inteira, não como pedaço de
  /// outra: sem os limites `\b`, buscar "amor" também achava "amorreus".
  /// Pública para a tela de busca usar a mesma regra ao grifar o termo achado.
  static RegExp regexDePalavra(String alvoNormalizado) =>
      _regexDePalavra(alvoNormalizado);

  static RegExp _regexDePalavra(String alvoNormalizado) =>
      RegExp(r'\b' + RegExp.escape(alvoNormalizado) + r'\b');

  static String _normalizar(String valor) {
    final minusculo = valor.toLowerCase();
    final saida = StringBuffer();
    for (final unidade in minusculo.codeUnits) {
      saida.writeCharCode(_semAcento[unidade] ?? unidade);
    }
    return saida.toString();
  }

  static final Map<int, int> _semAcento = _montarTabelaDeAcentos();

  static Map<int, int> _montarTabelaDeAcentos() {
    const acentuados = 'áàâãäéèêëíìîïóòôõöúùûüçñ';
    const simples = 'aaaaaeeeeiiiiooooouuuucn';
    final tabela = <int, int>{};
    for (var i = 0; i < acentuados.length; i++) {
      tabela[acentuados.codeUnitAt(i)] = simples.codeUnitAt(i);
    }
    return tabela;
  }
}
