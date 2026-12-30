import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart' show listEquals, mapEquals, setEquals;
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'aparelho.dart';
import 'canon.dart';
import 'carimbo.dart';
import 'conteudo.dart';
import 'conversas.dart';
import 'leitura_de_livros.dart';
import 'modelos.dart';
import 'planos.dart';
import 'progresso_dos_dias.dart';
import 'protecao_das_notas.dart';
import 'registro.dart';
import 'uso_das_conversas.dart';

/// Estado persistido do app: progresso de leitura, favoritos, notas e preferências.
///
/// Um blob JSON por domínio em SharedPreferences, sem banco. Escala para
/// centenas de notas; o teto é o localStorage da web, por volta de 5 MB. Se as notas
/// crescerem além disso, o caminho é `drift`. Escolhido por ser o único
/// armazenamento que funciona igual em Android e web sem ramificar código.
class Estado extends ChangeNotifier {
  Estado(this._prefs) {
    conversas = Conversas.ler(_prefs, notifyListeners);
    usoDasConversas = UsoDasConversas.ler(_prefs, notifyListeners);
    leituraDeLivros = LeituraDeLivros.ler(_prefs, notifyListeners);
    // Sem avisar os ouvintes: o andamento é só local e nenhuma tela o
    // mostra; avisar faria a sincronia com a nuvem acordar à toa.
    progressoDosDias = ProgressoDosDias.ler(_prefs, () {});
    _lerTudo();
  }

  static const _kLidos = 'dias_lidos';
  static const _kPlanoAnual = 'plano_anual_por_ano';
  static const _kMarcacoes = 'marcacoes';
  static const _kUltima = 'ultima_leitura';

  /// Carimbo da última leitura, em milissegundos. Fica numa chave própria para
  /// que a chave antiga continue legível por uma versão anterior do app (que
  /// espera exatamente `livro/capitulo` nela).
  static const _kUltimaEm = 'ultima_leitura_em';
  static const _kEscala = 'escala_de_leitura';
  static const _kVelocidadeDaVoz = 'velocidade_da_voz';
  static const _kReproducaoContinua = 'reproducao_continua';
  // Pública (as outras são privadas de propósito): a notificação do lembrete
  // precisa ler o tema escolhido para colorir o destaque no Android, mesmo
  // com o app morto (ver `_corDoTema` em lib/dados/lembretes.dart).
  static const chaveModoDoTema = 'modo_do_tema';
  // Pública pelo mesmo motivo: o script de abertura do `web/index.html`
  // lê a escolha direto do armazenamento (`flutter.abertura`) antes de
  // o Flutter carregar, para saber se segura a animação até o fim.
  static const chaveDaAbertura = 'abertura';
  static const _kAjudaDispensada = 'ajuda_dispensada';
  static const _kConviteDeInstalarDispensado = 'convite_de_instalar_dispensado';
  static const _kConviteDeLembreteDispensado = 'convite_de_lembrete_dispensado';
  static const _kSwipeTooltipDispensado = 'swipe_tooltip_dispensado';
  static const _kSetasDoRodape = 'setas_do_rodape';
  static const _kTodosOsTextosOffline = 'todos_os_textos_offline';
  static const _kLetraVermelha = 'letra_vermelha';
  static const _kBibliotecaEmBlocos = 'biblioteca_em_blocos';
  static const _kComentarioNoTexto = 'comentario_no_texto';
  static const _kLembretesAtivos = 'lembretes_ativos';
  static const _kLembretesAlteradosEm = 'lembretes_alterados_em';
  static const _kMinutosLembreteManha = 'minutos_lembrete_manha';
  static const _kMinutosLembretePromessas = 'minutos_lembrete_promessas';
  static const _kMinutosLembreteLeitura = 'minutos_lembrete_leitura';
  static const _kMinutosLembreteNoite = 'minutos_lembrete_noite';
  static const _kMinutosLembreteInterpreteManha =
      'minutos_lembrete_interprete_manha';
  static const _kMinutosLembreteInterpreteNoite =
      'minutos_lembrete_interprete_noite';
  static const _kBoasVindasVistas = 'boas_vindas_vistas';
  static const _kConsentimentoDaNuvem = 'consentimento_da_nuvem';
  static const _kMaiorDeIdade = 'maior_de_idade';
  static const _kPlanos = 'planos_do_usuario';
  static const _kPlanosLidos = 'planos_lidos';
  static const _kPlanosConcluidos = 'planos_concluidos';
  static const _kPlanosRecomecados = 'planos_recomecados';
  static const _kPlanosApagados = 'planos_apagados';
  static const _kSemanaEntregue = 'semana_entregue';
  static const _kCarismaEntregue = 'carisma_entregue';
  static const _kCronologicoEntregue = 'cronologico_entregue';
  static const _kGenesisApocalipseEntregue = 'genesis_apocalipse_entregue';

  /// 6h e 18h, os horários padrão do lembrete. Minutos desde meia-noite, não
  /// `TimeOfDay`: `estado.dart` não importa `material.dart`, e um `int` grava
  /// direto no `SharedPreferences` sem serialização própria.
  static const minutosPadraoManha = 6 * 60;
  static const minutosPadraoPromessas = 6 * 60;
  static const minutosPadraoLeitura = 6 * 60;
  static const minutosPadraoNoite = 18 * 60;
  static const minutosPadraoInterpreteManha = 6 * 60;
  static const minutosPadraoInterpreteNoite = 18 * 60;

  final SharedPreferences _prefs;

  /// Datas 'AAAA-MM-DD' do cronograma já marcadas como lidas. Nos planos
  /// anuais novos a chave leva o prefixo do plano ('cronologico:AAAA-MM-DD'):
  /// o mesmo dia em planos diferentes é outra leitura, e trocar de plano no
  /// meio do ano não marca a leitura nova como lida.
  Set<String> _lidos = {};

  /// O plano anual escolhido em cada ano, e quando foi escolhido. O carimbo
  /// decide a fusão entre aparelhos: a escolha mais recente vence.
  Map<int, PlanoAnual> _planoAnualPorAno = {};
  Map<int, int> _planoAnualEscolhidoEm = {};

  /// Favoritos e notas, indexados por [Marcacao.chave].
  Map<String, Marcacao> _marcacoes = {};

  /// A ordenação de [marcacoes] pronta: a tela de notas lê a lista 3 vezes
  /// por build, e reordenar a cada acesso era o custo dominante. Nulo = sujo;
  /// todo método que mexe em `_marcacoes` invalida (ver os `= null` em
  /// `alternarFavorito`, `definirNota`, `removerMarcacao` e `importar`).
  List<Marcacao>? _marcacoesOrdenadas;

  /// Invalida o cache de [marcacoes]. Chamar depois de qualquer mexida em
  /// `_marcacoes`, antes do `notifyListeners`.
  void _sujarMarcacoes() => _marcacoesOrdenadas = null;

  /// Onde a leitura parou, para o botão "continuar".
  (String, int)? _ultimaLeitura;

  /// Quando ela parou, para a cópia da conta decidir qual aparelho vence.
  /// Zero é o carimbo de uma leitura gravada por versão sem sincronia.
  int _ultimaLeituraEm = 0;
  int _ultimoCarimbo = 0;

  /// Carimbo sempre crescente, como em `LeituraDeLivros`: duas leituras no
  /// mesmo milissegundo não podem empatar a decisão da fusão.
  int _agoraCarimbo() {
    final agora = DateTime.now().millisecondsSinceEpoch;
    return _ultimoCarimbo = agora > _ultimoCarimbo ? agora : _ultimoCarimbo + 1;
  }

  /// Multiplicador do tamanho do texto de leitura. Ver [escalasDeLeitura].
  double _escalaDeLeitura = 1.0;

  /// Velocidade da leitura em voz alta. Quem valida é a `Voz`, que conhece
  /// as velocidades possíveis (ver `Voz.restaurarVelocidade`).
  double _velocidadeDaVoz = 1.0;

  /// Se a leitura em voz alta emenda o próximo capítulo sozinha ao terminar
  /// um capítulo da Bíblia. Opt-in, desligado por padrão: ouvir seguido é
  /// escolha explícita, nunca surpresa no meio da leitura.
  bool _reproducaoContinua = false;

  /// Claro, escuro ou o do aparelho. Padrão: o do aparelho.
  ModoDoTema _modoDoTema = ModoDoTema.sistema;

  /// Quando a animação de abertura da web fica até o fim. Padrão: só na
  /// primeira vez do dia, como era antes de a escolha existir.
  ModoDaAbertura _modoDaAbertura = ModoDaAbertura.primeiraDoDia;

  /// A estante da Biblioteca em blocos (grade de capas) em vez da lista
  /// vertical. Uma escolha só, valendo em Livros, Revistas e Sermões.
  bool _bibliotecaEmBlocos = false;

  /// A primeira visita ainda não dispensou o cartão "Como usar" da Hoje.
  bool _ajudaDispensada = false;

  /// O cartão "Instalar como app" da Hoje (só web) foi dispensado.
  bool _conviteDeInstalarDispensado = false;

  /// O cartão "Lembrete diário" da Hoje foi dispensado.
  bool _conviteDeLembreteDispensado = false;

  /// Se o aviso de boas-vindas (que apresenta o plano de Jesus) já apareceu.
  bool _boasVindasVistas = false;
  bool _consentimentoDaNuvem = false;

  /// null = ainda não respondeu ao portão de idade; true/false = a resposta
  /// guardada neste aparelho. É autodeclaração: serve para lembrar a escolha e
  /// documentar o aviso, não para provar idade.
  bool? _maiorDeIdade;

  /// Se o tooltip de primeiro uso do deslize para trocar capítulo já foi dispensado.
  bool _swipeTooltipDispensado = false;

  /// Se os chevrons de capítulo aparecem no rodapé do leitor, só na web. No
  /// computador o padrão é true: são o caminho que quem só tem mouse descobre
  /// sem ler manual, e quem prefere o teclado os esconde na folha de ajustes.
  /// No navegador do celular o padrão é false, porque deslizar já passa a
  /// página, como no app; a opção continua lá para quem usa leitor de tela,
  /// que não faz o deslize.
  bool _setasDoRodape = true;
  bool _todosOsTextosOffline = false;

  /// Se as falas de Deus Pai, de Jesus e do Espírito Santo aparecem em
  /// vermelho na Bíblia. Padrão true, como nas edições de letra vermelha.
  bool _letraVermelha = true;

  /// Se o comentário de Spurgeon aparece junto do texto, abaixo de cada
  /// versículo. Padrão false: o comentário vive na folha do versículo, e a
  /// leitura fica limpa até o usuário pedir o contrário.
  bool _comentarioNoTexto = false;

  /// Se os lembretes diários estão ligados. Padrão false: notificação é
  /// opt-in, nunca ligada sem o usuário pedir.
  bool _lembretesAtivos = false;

  /// Quando os lembretes mudaram neste aparelho (ms desde a época). Viaja
  /// na cópia da conta para a fusão saber qual lado é mais novo: sem
  /// carimbo, um `ativo=false` velho da conta vencia o religar local e
  /// cancelava o cadastro do aparelho na abertura seguinte.
  int _lembretesAlteradosEm = 0;

  int _minutosLembreteManha = minutosPadraoManha;
  int _minutosLembretePromessas = minutosPadraoPromessas;
  int _minutosLembreteLeitura = minutosPadraoLeitura;
  int _minutosLembreteNoite = minutosPadraoNoite;
  int _minutosLembreteInterpreteManha = minutosPadraoInterpreteManha;
  int _minutosLembreteInterpreteNoite = minutosPadraoInterpreteNoite;

  /// Planos de leitura do usuário, do mais novo ao mais antigo.
  List<PlanoDoUsuario> _planos = [];

  /// Dias marcados como lidos em cada plano, por id do plano. Nos planos
  /// compartilhados isto é só o espelho local: a verdade vive no documento
  /// `planos/{id}` do Firestore, e quem a aplica é `aplicarPlanoDaNuvem`.
  Map<String, Set<int>> _planosLidos = {};

  /// Quando cada plano foi concluído (id → milissegundos): o único registro
  /// que fica de um plano terminado. Quem mantém é [_ajustarConclusoes].
  Map<String, int> _planosConcluidos = {};

  /// Quando cada plano foi recomeçado pelo "Fazer de novo" (id →
  /// milissegundos). Marca interna, não aparece: existe para o recomeço
  /// vencer a união dos dias lidos em [fundirPlanos].
  Map<String, int> _planosRecomecados = {};

  /// Lápides dos planos excluídos, ou de que a pessoa saiu (id →
  /// milissegundos). Sobem com a conta: sem elas, a união de [fundirPlanos]
  /// traria o plano de volta de qualquer cópia que ainda o tivesse.
  Map<String, int> _planosApagados = {};

  /// Quando a nuvem confirmou a participação em cada plano compartilhado (id
  /// → milissegundos). Só em memória: a confirmação e a fusão correm juntas
  /// na abertura, e uma saída anterior à volta pelo link não pode vencê-la.
  final Map<String, int> _participacoes = {};

  /// Histórico das conversas do chat, com a fusão e as lápides de exclusão.
  ///
  /// Moram em `lib/dados/conversas.dart`; o Estado só repassa (ver os métodos
  /// no fim da classe), para que a notificação e a sincronia com a nuvem
  /// continuem ouvindo um único ChangeNotifier.
  late final Conversas conversas;

  /// A mensagem grátis de cada persona e se a aba Conversas saiu do menu.
  late final UsoDasConversas usoDasConversas;

  /// Posição, capítulos lidos e destaques dos livros da biblioteca. Mora em
  /// `lib/dados/leitura_de_livros.dart`; as telas falam com ele por aqui para
  /// continuarem ouvindo um único ChangeNotifier.
  late final LeituraDeLivros leituraDeLivros;

  /// Os capítulos lidos até o fim de cada dia do cronograma ou de um plano,
  /// para marcar o dia só com todos lidos. Ver
  /// `lib/dados/progresso_dos_dias.dart`.
  late final ProgressoDosDias progressoDosDias;

  /// O que a conta guarda dos livros (campo `livros` do documento do usuário).
  /// Repassa à [leituraDeLivros], como as conversas: a sincronia fala com o
  /// Estado e continua ouvindo um único ChangeNotifier.
  String serializarLeituraDeLivros() => leituraDeLivros.serializar();

  Future<void> fundirLeituraDeLivros(String remota) =>
      leituraDeLivros.fundir(remota);

  static Future<Estado> abrir() async =>
      Estado(await SharedPreferences.getInstance());

  void _lerTudo() {
    _lidos = (_prefs.getStringList(_kLidos) ?? const [])
        .map(migrarChaveDeLeitura)
        .toSet();
    _lerPlanoAnual(_prefs.getString(_kPlanoAnual));

    final marcacoesCruas = _prefs.getString(_kMarcacoes);
    if (marcacoesCruas != null && marcacoesCruas.isNotEmpty) {
      try {
        final lista = json.decode(marcacoesCruas) as List;
        _marcacoes = {};
        for (final item in lista) {
          final marcacao = Marcacao.doJson(item as Map<String, dynamic>);
          _marcacoes[marcacao.chave] = marcacao;
        }
      } catch (erro, pilha) {
        // Dado corrompido não deve impedir o app de abrir. Perde-se o índice, não a fé.
        Registro.erro('Estado.lerTudo', erro, pilha);
        _marcacoes = {};
      }
    }

    final ultima = _prefs.getString(_kUltima);
    if (ultima != null) {
      final partes = ultima.split('/');
      if (partes.length == 2) {
        final capitulo = int.tryParse(partes[1]);
        if (capitulo != null && livroPorSlug(partes[0]) != null) {
          _ultimaLeitura = (partes[0], capitulo);
        }
      }
    }
    _ultimaLeituraEm = _prefs.getInt(_kUltimaEm) ?? 0;
    _ultimoCarimbo = _ultimaLeituraEm;

    // Um valor gravado por uma versão futura, ou corrompido, não deve deixar o
    // app com texto ilegível: fora da faixa oferecida, fica o padrão. Dentro
    // dela, um passo que saiu da lista (1,15×, 1,5×, 1,75×) vai para o mais
    // próximo, para quem já tinha escolhido não perder a escolha.
    final escala = _prefs.getDouble(_kEscala);
    final passo = escala == null ? null : passoDeEscalaMaisProximo(escala);
    if (passo != null) _escalaDeLeitura = passo;
    _velocidadeDaVoz = _prefs.getDouble(_kVelocidadeDaVoz) ?? 1.0;
    _reproducaoContinua = _prefs.getBool(_kReproducaoContinua) ?? false;

    final modo = _prefs.getString(chaveModoDoTema);
    _modoDoTema = ModoDoTema.values.firstWhere(
      (m) => m.chave == modo,
      orElse: () => ModoDoTema.sistema,
    );

    final abertura = _prefs.getString(chaveDaAbertura);
    _modoDaAbertura = ModoDaAbertura.values.firstWhere(
      (m) => m.chave == abertura,
      orElse: () => ModoDaAbertura.primeiraDoDia,
    );

    _ajudaDispensada = _prefs.getBool(_kAjudaDispensada) ?? false;
    _conviteDeInstalarDispensado =
        _prefs.getBool(_kConviteDeInstalarDispensado) ?? false;
    _conviteDeLembreteDispensado =
        _prefs.getBool(_kConviteDeLembreteDispensado) ?? false;
    _boasVindasVistas = _prefs.getBool(_kBoasVindasVistas) ?? false;
    _consentimentoDaNuvem = _prefs.getBool(_kConsentimentoDaNuvem) ?? false;
    _maiorDeIdade = _prefs.getBool(_kMaiorDeIdade);

    _swipeTooltipDispensado = _prefs.getBool(_kSwipeTooltipDispensado) ?? false;

    _setasDoRodape = _prefs.getBool(_kSetasDoRodape) ?? !aparelhoDeToque;
    _todosOsTextosOffline = _prefs.getBool(_kTodosOsTextosOffline) ?? false;

    _letraVermelha = _prefs.getBool(_kLetraVermelha) ?? true;
    _bibliotecaEmBlocos = _prefs.getBool(_kBibliotecaEmBlocos) ?? false;

    _comentarioNoTexto = _prefs.getBool(_kComentarioNoTexto) ?? false;

    _lembretesAtivos = _prefs.getBool(_kLembretesAtivos) ?? false;
    _lembretesAlteradosEm = _prefs.getInt(_kLembretesAlteradosEm) ?? 0;
    _minutosLembreteManha = _minutosValidos(
      _prefs.getInt(_kMinutosLembreteManha),
      minutosPadraoManha,
    );
    _minutosLembretePromessas = _minutosValidos(
      _prefs.getInt(_kMinutosLembretePromessas),
      minutosPadraoPromessas,
    );
    _minutosLembreteLeitura = _minutosValidos(
      _prefs.getInt(_kMinutosLembreteLeitura),
      minutosPadraoLeitura,
    );
    _minutosLembreteNoite = _minutosValidos(
      _prefs.getInt(_kMinutosLembreteNoite),
      minutosPadraoNoite,
    );
    // Quem já tinha lembretes recebe *O Intérprete* na hora que escolheu para
    // Manhã e Noite, até mudar.
    _minutosLembreteInterpreteManha = _minutosValidos(
      _prefs.getInt(_kMinutosLembreteInterpreteManha),
      _minutosLembreteManha,
    );
    _minutosLembreteInterpreteNoite = _minutosValidos(
      _prefs.getInt(_kMinutosLembreteInterpreteNoite),
      _minutosLembreteNoite,
    );

    final planosCru = _prefs.getString(_kPlanos);
    if (planosCru != null && planosCru.isNotEmpty) {
      try {
        _planos = [
          for (final item in json.decode(planosCru) as List)
            PlanoDoUsuario.doJson(item as Map<String, dynamic>),
        ];
      } catch (erro, pilha) {
        Registro.erro('Estado.lerTudo', erro, pilha);
        _planos = [];
      }
    }

    final planosLidosCru = _prefs.getString(_kPlanosLidos);
    if (planosLidosCru != null && planosLidosCru.isNotEmpty) {
      try {
        final mapa = json.decode(planosLidosCru) as Map<String, dynamic>;
        _planosLidos = {
          for (final MapEntry(key: id, value: dias) in mapa.entries)
            id: {
              for (final dia in dias as List)
                if (dia is int) dia,
            },
        };
      } catch (erro, pilha) {
        Registro.erro('Estado.lerTudo', erro, pilha);
        _planosLidos = {};
      }
    }
    _planosConcluidos = _lerMapaDeMs(_kPlanosConcluidos);
    _planosRecomecados = _lerMapaDeMs(_kPlanosRecomecados);
    _planosApagados = _lerMapaDeMs(_kPlanosApagados);
    // O plano da Semana nasceu com sete dias e o Sábado e o Domingo juntos;
    // quem já tinha a versão antiga recebe a nova aqui, sem perder o que leu.
    final atualizouSemana = _atualizarPlanosDaSemana();
    final deduplicouSemana = _deduplicarPlanosFixos();
    if (atualizouSemana || deduplicouSemana) {
      unawaited(_gravarPlanos());
      unawaited(_gravarPlanosLidos());
    }
    if (deduplicouSemana) unawaited(_gravarConclusoes());
    // Plano concluído antes de a data existir ganha a de agora, gravada já
    // para não mudar a cada abertura.
    if (_ajustarConclusoes()) unawaited(_gravarConclusoes());
    // As conversas do chat são lidas pelo próprio `conversas`, no construtor.
  }

  /// Atualiza os planos da Semana gravados pela versão de sete dias, com o
  /// Sábado e o Domingo no mesmo dia (ver [atualizarPlanoDaSemana]). Devolve
  /// se mudou algo.
  bool _atualizarPlanosDaSemana() {
    var mudou = false;
    for (var i = 0; i < _planos.length; i++) {
      final antes = _planos[i];
      if (!ehVersaoAntigaDoPlanoDaSemana(antes)) continue;
      _planos[i] = atualizarPlanoDaSemana(antes);
      final lidos = _planosLidos[antes.id];
      if (lidos != null) {
        final novos = diasLidosDepoisDaSemana(lidos);
        if (!setEquals(novos, lidos)) _planosLidos[antes.id] = novos;
      }
      mudou = true;
    }
    return mudou;
  }

  Map<String, int> _lerMapaDeMs(String chave) {
    final cru = _prefs.getString(chave);
    if (cru == null || cru.isEmpty) return {};
    try {
      return _mapaDeMs(json.decode(cru));
    } catch (erro, pilha) {
      Registro.erro('Estado.lerTudo', erro, pilha);
      return {};
    }
  }

  /// Lê um mapa id → milissegundos, descartando o que não for número.
  static Map<String, int> _mapaDeMs(Object? cru) => {
    if (cru is Map)
      for (final MapEntry(:key, :value) in cru.entries)
        if (key is String && value is num) key: value.toInt(),
  };

  /// Um valor fora de 0..1439 não é um horário do dia; volta ao padrão em vez
  /// de deixar o lembrete agendado para uma hora que não existe.
  int _minutosValidos(int? gravado, int padrao) =>
      (gravado != null && gravado >= 0 && gravado < 24 * 60) ? gravado : padrao;

  // --- claro ou escuro ------------------------------------------------------ //

  ModoDoTema get modoDoTema => _modoDoTema;

  Future<void> definirModoDoTema(ModoDoTema novo) async {
    if (novo == _modoDoTema) return;
    _modoDoTema = novo;
    notifyListeners();
    await _prefs.setString(chaveModoDoTema, novo.chave);
  }

  ModoDaAbertura get modoDaAbertura => _modoDaAbertura;

  /// Só persiste: quem obedece é o script de abertura do
  /// `web/index.html`, na próxima abertura. O aviso é para a folha de
  /// ajustes redesenhar o chip escolhido.
  Future<void> definirModoDaAbertura(ModoDaAbertura novo) async {
    if (novo == _modoDaAbertura) return;
    _modoDaAbertura = novo;
    notifyListeners();
    await _prefs.setString(chaveDaAbertura, novo.chave);
  }

  bool get bibliotecaEmBlocos => _bibliotecaEmBlocos;

  Future<void> definirBibliotecaEmBlocos(bool novo) async {
    if (novo == _bibliotecaEmBlocos) return;
    _bibliotecaEmBlocos = novo;
    notifyListeners();
    await _prefs.setBool(_kBibliotecaEmBlocos, novo);
  }

  // --- lembretes diários ---------------------------------------------------- //

  bool get lembretesAtivos => _lembretesAtivos;

  /// Minutos desde meia-noite. Some ao aparelho quem lê a UI; o `Estado` só
  /// guarda o número.
  int get minutosLembreteManha => _minutosLembreteManha;
  int get minutosLembretePromessas => _minutosLembretePromessas;
  int get minutosLembreteLeitura => _minutosLembreteLeitura;
  int get minutosLembreteNoite => _minutosLembreteNoite;
  int get minutosLembreteInterpreteManha => _minutosLembreteInterpreteManha;
  int get minutosLembreteInterpreteNoite => _minutosLembreteInterpreteNoite;

  /// Só liga/desliga e persiste; quem agenda de verdade no plugin é a tela que
  /// chama isto, com `Lembretes.instancia` (`estado.dart` não fala com
  /// plataforma nenhuma, só com `SharedPreferences`).
  Future<void> _tocarLembretes() async {
    _lembretesAlteradosEm = DateTime.now().millisecondsSinceEpoch;
    await _prefs.setInt(_kLembretesAlteradosEm, _lembretesAlteradosEm);
  }

  Future<void> definirLembretesAtivos(bool novo) async {
    if (novo == _lembretesAtivos) return;
    _lembretesAtivos = novo;
    notifyListeners();
    await _prefs.setBool(_kLembretesAtivos, novo);
    await _tocarLembretes();
  }

  Future<void> definirHorariosDeLembrete({
    required int minutosManha,
    required int minutosPromessas,
    required int minutosLeitura,
    required int minutosNoite,
    required int minutosInterpreteManha,
    required int minutosInterpreteNoite,
  }) async {
    if (minutosManha == _minutosLembreteManha &&
        minutosPromessas == _minutosLembretePromessas &&
        minutosLeitura == _minutosLembreteLeitura &&
        minutosNoite == _minutosLembreteNoite &&
        minutosInterpreteManha == _minutosLembreteInterpreteManha &&
        minutosInterpreteNoite == _minutosLembreteInterpreteNoite) {
      return;
    }
    _minutosLembreteManha = minutosManha;
    _minutosLembretePromessas = minutosPromessas;
    _minutosLembreteLeitura = minutosLeitura;
    _minutosLembreteNoite = minutosNoite;
    _minutosLembreteInterpreteManha = minutosInterpreteManha;
    _minutosLembreteInterpreteNoite = minutosInterpreteNoite;
    notifyListeners();
    await _prefs.setInt(_kMinutosLembreteManha, minutosManha);
    await _prefs.setInt(_kMinutosLembretePromessas, minutosPromessas);
    await _prefs.setInt(_kMinutosLembreteLeitura, minutosLeitura);
    await _prefs.setInt(_kMinutosLembreteNoite, minutosNoite);
    await _prefs.setInt(
      _kMinutosLembreteInterpreteManha,
      minutosInterpreteManha,
    );
    await _prefs.setInt(
      _kMinutosLembreteInterpreteNoite,
      minutosInterpreteNoite,
    );
    await _tocarLembretes();
  }

  bool get swipeTooltipDispensado => _swipeTooltipDispensado;

  /// Tooltip de primeiro uso do deslize: depois de "Entendi", não volta nunca mais.
  Future<void> dispensarSwipeTooltip() async {
    if (_swipeTooltipDispensado) return;
    _swipeTooltipDispensado = true;
    notifyListeners();
    await _prefs.setBool(_kSwipeTooltipDispensado, true);
  }

  // --- setas do rodapé do leitor (web) -------------------------------------- //

  bool get setasDoRodape => _setasDoRodape;

  /// Só persiste; quem obedece é a barra de chevrons no leitor (`biblia.dart`).
  Future<void> definirSetasDoRodape(bool novo) async {
    if (novo == _setasDoRodape) return;
    _setasDoRodape = novo;
    notifyListeners();
    await _prefs.setBool(_kSetasDoRodape, novo);
  }

  // --- textos offline (web) ------------------------------------------------- //

  /// Se a pessoa pediu os comentários e os livros guardados neste navegador
  /// (ver `TextosOffline`, que obedece e avisa quando muda).
  bool get todosOsTextosOffline => _todosOsTextosOffline;

  Future<void> definirTodosOsTextosOffline(bool novo) async {
    if (novo == _todosOsTextosOffline) return;
    _todosOsTextosOffline = novo;
    await _prefs.setBool(_kTodosOsTextosOffline, novo);
  }

  // --- letra vermelha ------------------------------------------------------ //

  bool get letraVermelha => _letraVermelha;

  Future<void> definirLetraVermelha(bool nova) async {
    if (nova == _letraVermelha) return;
    _letraVermelha = nova;
    notifyListeners();
    await _prefs.setBool(_kLetraVermelha, nova);
  }

  // --- comentário junto do texto ------------------------------------------- //

  bool get comentarioNoTexto => _comentarioNoTexto;

  Future<void> definirComentarioNoTexto(bool novo) async {
    if (novo == _comentarioNoTexto) return;
    _comentarioNoTexto = novo;
    notifyListeners();
    await _prefs.setBool(_kComentarioNoTexto, novo);
  }

  // --- tamanho do texto de leitura ----------------------------------------- //

  double get escalaDeLeitura => _escalaDeLeitura;

  Future<void> definirEscalaDeLeitura(double nova) async {
    if (nova == _escalaDeLeitura || !escalasDeLeitura.contains(nova)) return;
    _escalaDeLeitura = nova;
    notifyListeners();
    await _prefs.setDouble(_kEscala, nova);
  }

  double get velocidadeDaVoz => _velocidadeDaVoz;

  /// Sem notifyListeners de propósito: quem desenha a velocidade é a `Voz`,
  /// e notificar o Estado redesenharia todas as abas e faria as sincronias
  /// conferirem a cópia por uma preferência que nem sobe para a nuvem.
  Future<void> definirVelocidadeDaVoz(double nova) async {
    if (nova == _velocidadeDaVoz) return;
    _velocidadeDaVoz = nova;
    await _prefs.setDouble(_kVelocidadeDaVoz, nova);
  }

  bool get reproducaoContinua => _reproducaoContinua;

  /// Com notifyListeners, ao contrário de [definirVelocidadeDaVoz]: o switch
  /// da folha de ajustes lê este valor para se desenhar, e a preferência não
  /// entra em nenhum domínio sincronizado — avisar não gera upload espúrio.
  Future<void> definirReproducaoContinua(bool nova) async {
    if (nova == _reproducaoContinua) return;
    _reproducaoContinua = nova;
    notifyListeners();
    await _prefs.setBool(_kReproducaoContinua, nova);
  }

  // --- ajuda de primeira visita ------------------------------------------- //

  bool get ajudaDispensada => _ajudaDispensada;

  /// Ajuda é para quem chega: depois de "Entendi", não volta nunca mais.
  Future<void> dispensarAjuda() async {
    if (_ajudaDispensada) return;
    _ajudaDispensada = true;
    notifyListeners();
    await _prefs.setBool(_kAjudaDispensada, true);
  }

  // --- convite para instalar como app (web) -------------------------------- //

  bool get conviteDeInstalarDispensado => _conviteDeInstalarDispensado;

  /// O cartão "Instalar como app" da Hoje é dispensado por navegador: quem
  /// toca em "Agora não" não o vê mais. O item fixo em Sobre continua.
  Future<void> dispensarConviteDeInstalar() async {
    if (_conviteDeInstalarDispensado) return;
    _conviteDeInstalarDispensado = true;
    notifyListeners();
    await _prefs.setBool(_kConviteDeInstalarDispensado, true);
  }

  // --- convite para ligar o lembrete diário --------------------------------- //

  bool get conviteDeLembreteDispensado => _conviteDeLembreteDispensado;

  /// O cartão "Lembrete diário" da Hoje é dispensado por aparelho: quem toca
  /// em "Agora não" não o vê mais. Os lembretes continuam nos ajustes.
  Future<void> dispensarConviteDeLembrete() async {
    if (_conviteDeLembreteDispensado) return;
    _conviteDeLembreteDispensado = true;
    notifyListeners();
    await _prefs.setBool(_kConviteDeLembreteDispensado, true);
  }

  /// Algum dia já foi marcado como lido, no cronograma ou num plano. É o
  /// sinal de que a pessoa começou a ler, e a vez do convite do lembrete.
  bool get temDiaLido =>
      _lidos.isNotEmpty || _planosLidos.values.any((dias) => dias.isNotEmpty);

  // --- boas-vindas depois do primeiro login ---------------------------------- //

  bool get boasVindasVistas => _boasVindasVistas;

  /// Vale uma vez por aparelho: depois de mostrada, não volta.
  Future<void> marcarBoasVindasVistas() async {
    if (_boasVindasVistas) return;
    _boasVindasVistas = true;
    await _prefs.setBool(_kBoasVindasVistas, true);
  }

  // --- consentimento para guardar dados na nuvem ---------------------------- //

  /// Se quem usa este aparelho já consentiu em guardar favoritos, anotações,
  /// progresso e conversas na nuvem. A LGPD trata esses dados como sensíveis
  /// (revelam convicção religiosa) e pede consentimento específico antes.
  bool get consentimentoDaNuvem => _consentimentoDaNuvem;

  /// Marca o consentimento antes de gravá-lo: quem chama logo em seguida
  /// abre o login, e a conta que chegar já deve encontrá-lo registrado.
  Future<void> registrarConsentimentoDaNuvem() async {
    if (_consentimentoDaNuvem) return;
    _consentimentoDaNuvem = true;
    await _prefs.setBool(_kConsentimentoDaNuvem, true);
  }

  /// A resposta ao portão de idade do chat: null (nunca respondeu), true
  /// (declarou ter 18 anos ou mais) ou false. Fica neste aparelho, não na
  /// cópia da nuvem: a declaração vale para o navegador onde foi dada.
  bool? get maiorDeIdade => _maiorDeIdade;

  Future<void> registrarMaiorDeIdade(bool novo) async {
    if (novo == _maiorDeIdade) return;
    _maiorDeIdade = novo;
    notifyListeners();
    await _prefs.setBool(_kMaiorDeIdade, novo);
  }

  // --- progresso do cronograma --------------------------------------------- //

  /// Dia do nascimento do app (28/07/2026): as chaves antigas 'DD-MM' foram
  /// gravadas sem ano, e daqui se deduz o ano delas.
  static const _mesDeNascimentoDoApp = 7;
  static const _diaDeNascimentoDoApp = 28;
  static const _anoDeNascimentoDoApp = 2026;

  static final _chaveAntiga = RegExp(r'^(\d{2})-(\d{2})$');

  /// Chave 'AAAA-MM-DD' de um dia do cronograma, a partir do ano exibido e do
  /// [DiaDoPlano.data] ('DD-MM'). O cronograma de sempre não leva prefixo, para
  /// as chaves já gravadas continuarem valendo; os planos novos levam o
  /// próprio, e o progresso de cada um fica separado.
  static String chaveDeLeitura(
    int ano,
    String data, {
    PlanoAnual plano = PlanoAnual.tabernaculo,
  }) {
    final dia = '$ano-${data.substring(3, 5)}-${data.substring(0, 2)}';
    return plano == PlanoAnual.tabernaculo ? dia : '${plano.chave}:$dia';
  }

  /// O plano anual que vale em [ano]: o escolhido, ou o cronograma de sempre
  /// enquanto a pessoa não escolheu (sem conta, ou antes da escolha do ano).
  PlanoAnual planoAnualDoAno(int ano) =>
      _planoAnualPorAno[ano] ?? PlanoAnual.tabernaculo;

  /// Se a escolha de [ano] já foi feita. É o que faz o app pedir a escolha no
  /// primeiro login e de novo a cada 1º de janeiro: sem escolha para o ano
  /// corrente, ele pergunta.
  bool temEscolhaDoPlanoAnual(int ano) => _planoAnualPorAno.containsKey(ano);

  /// Grava a escolha do plano anual de [ano], feita no primeiro login e de
  /// novo em 1º de janeiro. Vale até 31 de dezembro daquele ano, sem troca
  /// no meio.
  Future<void> definirPlanoAnual(int ano, PlanoAnual plano) async {
    if (_planoAnualPorAno[ano] == plano && temEscolhaDoPlanoAnual(ano)) return;
    _planoAnualPorAno[ano] = plano;
    _planoAnualEscolhidoEm[ano] = _agoraCarimbo();
    notifyListeners();
    await _gravarPlanoAnual();
  }

  Future<void> _gravarPlanoAnual() => _prefs.setString(
    _kPlanoAnual,
    json.encode({
      for (final MapEntry(key: ano, value: plano) in _planoAnualPorAno.entries)
        '$ano': {'plano': plano.chave, 'em': _planoAnualEscolhidoEm[ano] ?? 0},
    }),
  );

  /// Lê as escolhas gravadas. Entrada quebrada é descartada: sem escolha, o
  /// app pergunta de novo, em vez de não abrir.
  void _lerPlanoAnual(String? cru) {
    _planoAnualPorAno = {};
    _planoAnualEscolhidoEm = {};
    if (cru == null || cru.isEmpty) return;
    try {
      final mapa = json.decode(cru) as Map<String, dynamic>;
      for (final MapEntry(key: anoTexto, value: entrada) in mapa.entries) {
        final ano = int.tryParse(anoTexto);
        if (ano == null || entrada is! Map<String, dynamic>) continue;
        final plano = PlanoAnual.pelaChave(entrada['plano'] as String?);
        if (plano == null) continue;
        _planoAnualPorAno[ano] = plano;
        final em = entrada['em'];
        _planoAnualEscolhidoEm[ano] = em is int ? em : 0;
      }
    } catch (erro, pilha) {
      Registro.erro('Estado.lerPlanoAnual', erro, pilha);
      _planoAnualPorAno = {};
      _planoAnualEscolhidoEm = {};
    }
  }

  /// Converte uma chave antiga 'DD-MM' em 'AAAA-MM-DD'; qualquer outra passa
  /// intacta, então migrar de novo não muda nada. De 28/07 em diante a chave
  /// antiga é do ano de nascimento do app, antes disso só pode ser do seguinte
  /// (um APK velho gravando depois da virada do ano).
  static String migrarChaveDeLeitura(String chave) {
    final antiga = _chaveAntiga.firstMatch(chave);
    if (antiga == null) return chave;
    final dia = int.parse(antiga[1]!);
    final mes = int.parse(antiga[2]!);
    final jaNasceu =
        mes > _mesDeNascimentoDoApp ||
        (mes == _mesDeNascimentoDoApp && dia >= _diaDeNascimentoDoApp);
    final ano = jaNasceu ? _anoDeNascimentoDoApp : _anoDeNascimentoDoApp + 1;
    return '$ano-${antiga[2]}-${antiga[1]}';
  }

  /// Dias lidos em todos os anos, para saber se há o que exportar ou apagar.
  int get diasLidosEmTodosOsAnos => _lidos.length;

  /// Dias lidos em [ano] no plano escolhido para ele. Quem trocou de plano no
  /// meio do ano tem marcas nos dois; o progresso é do plano que está valendo.
  int diasLidosNoAno(int ano) {
    final plano = planoAnualDoAno(ano);
    final prefixo = plano == PlanoAnual.tabernaculo
        ? '$ano-'
        : '${plano.chave}:$ano-';
    return _lidos.where((chave) => chave.startsWith(prefixo)).length;
  }

  /// Anos anteriores a [anoAtual] com ao menos um dia lido, do mais recente ao
  /// mais antigo. O perfil lista esses anos como registros só de consulta.
  List<int> anosAnterioresComLeitura({required int anoAtual}) {
    final anos = <int>{};
    for (final chave in _lidos) {
      // A chave pode levar o prefixo do plano ('cronologico:2027-01-01').
      final data = chave.contains(':') ? chave.split(':').last : chave;
      final ano = int.tryParse(data.split('-').first);
      if (ano != null && ano < anoAtual) anos.add(ano);
    }
    return anos.toList()..sort((a, b) => b.compareTo(a));
  }

  bool foiLido(String chave) => _lidos.contains(chave);

  Future<void> alternarLido(String chave) async {
    final estavaLido = _lidos.contains(chave);
    if (!_lidos.remove(chave)) _lidos.add(chave);
    notifyListeners();
    try {
      final gravou = await _prefs.setStringList(
        _kLidos,
        _lidos.toList()..sort(),
      );
      if (!gravou) throw StateError('Não foi possível salvar o dia lido');
    } catch (_) {
      // Interface otimista: a tela já mostrou o resultado; se a gravação
      // local falha, volta ao anterior para não prometer o que não ficou.
      if (estavaLido) {
        _lidos.add(chave);
      } else {
        _lidos.remove(chave);
      }
      notifyListeners();
      rethrow;
    }
  }

  /// Fração do cronograma de [ano] concluída, para a barra de progresso.
  ///
  /// O total entra por parâmetro em vez de ser 365 fixo: em ano bissexto o
  /// cronograma tem 366 dias, e com o divisor errado marcar o ano inteiro daria
  /// mais de cem por cento. Quem chama pega o número em [Conteudo.diasDoAno], e
  /// assim o Estado continua sem saber de assets.
  double progressoDoAno(int ano, int totalDeDias) =>
      diasLidosNoAno(ano) / totalDeDias;

  // --- última leitura ------------------------------------------------------ //

  (String, int)? get ultimaLeitura => _ultimaLeitura;

  Future<void> registrarLeitura(String livro, int capitulo) async {
    final anterior = _ultimaLeitura;
    final anteriorEm = _ultimaLeituraEm;
    _ultimaLeitura = (livro, capitulo);
    _ultimaLeituraEm = _agoraCarimbo();
    // Avisa a sincronia da cópia: a aba Bíblia de outro aparelho abre neste
    // capítulo na próxima vez que entrar em frente (ver `BibliaControlador`).
    notifyListeners();
    try {
      final gravou = await _prefs.setString(_kUltima, '$livro/$capitulo');
      final gravouEm = await _prefs.setInt(_kUltimaEm, _ultimaLeituraEm);
      if (!gravou || !gravouEm) {
        throw StateError('Não foi possível salvar o progresso');
      }
    } catch (_) {
      _ultimaLeitura = anterior;
      _ultimaLeituraEm = anteriorEm;
      notifyListeners();
      rethrow;
    }
  }

  // --- favoritos e notas --------------------------------------------------- //

  List<Marcacao> get marcacoes {
    final prontas = _marcacoesOrdenadas;
    if (prontas != null) return prontas;
    final lista = _marcacoes.values.toList();
    // Ordem canônica, depois capítulo e versículo: a lista de favoritos lê como
    // uma Bíblia, não como um histórico de cliques.
    lista.sort((a, b) {
      final ordemA = posicaoNoCanon(a.livro);
      final ordemB = posicaoNoCanon(b.livro);
      if (ordemA != ordemB) return ordemA.compareTo(ordemB);
      if (a.capitulo != b.capitulo) return a.capitulo.compareTo(b.capitulo);
      return a.versiculo.compareTo(b.versiculo);
    });
    // A lista devolvida é o próprio cache: quem recebe só lê (a tela de notas
    // filtra por cima). Todo método que mexe em `_marcacoes` invalida.
    return _marcacoesOrdenadas = lista;
  }

  List<Marcacao> get comNota =>
      marcacoes.where((m) => m.nota.trim().isNotEmpty).toList();

  Marcacao? marcacaoDe(String livro, int capitulo, int versiculo) =>
      _marcacoes[Marcacao.chaveDe(livro, capitulo, versiculo)];

  bool ehFavorito(String livro, int capitulo, int versiculo) =>
      _marcacoes.containsKey(Marcacao.chaveDe(livro, capitulo, versiculo));

  Future<void> alternarFavorito(
    String livro,
    int capitulo,
    int versiculo,
  ) async {
    final marcacao = Marcacao(
      livro: livro,
      capitulo: capitulo,
      versiculo: versiculo,
    );
    final existente = _marcacoes[marcacao.chave];
    if (existente == null) {
      _marcacoes[marcacao.chave] = marcacao;
      protegerNotasNoNavegador();
    } else if (existente.nota.trim().isEmpty) {
      _marcacoes.remove(marcacao.chave);
    } else {
      // Desmarcar um versículo que tem nota apagaria a nota junto. A nota é trabalho
      // do usuário, então ela manda: o favorito permanece enquanto houver nota.
      return;
    }
    _sujarMarcacoes();
    notifyListeners();
    try {
      await _gravarMarcacoes();
    } catch (_) {
      if (existente == null) {
        _marcacoes.remove(marcacao.chave);
      } else {
        _marcacoes[marcacao.chave] = existente;
      }
      _sujarMarcacoes();
      notifyListeners();
      rethrow;
    }
  }

  Future<void> definirNota(
    String livro,
    int capitulo,
    int versiculo,
    String nota,
  ) async {
    final base = Marcacao(
      livro: livro,
      capitulo: capitulo,
      versiculo: versiculo,
    );
    if (nota.trim().isEmpty) {
      final existente = _marcacoes[base.chave];
      if (existente == null) return;
      _marcacoes[base.chave] = existente.comNota('', em: _agoraEmMs());
    } else {
      _marcacoes[base.chave] = base.comNota(nota.trim(), em: _agoraEmMs());
      protegerNotasNoNavegador();
    }
    _sujarMarcacoes();
    notifyListeners();
    await _gravarMarcacoes();
  }

  static int _agoraEmMs() => DateTime.now().millisecondsSinceEpoch;

  Future<void> removerMarcacao(Marcacao marcacao) async {
    if (_marcacoes.remove(marcacao.chave) == null) return;
    _sujarMarcacoes();
    notifyListeners();
    await _gravarMarcacoes();
  }

  Future<void> _gravarMarcacoes() async {
    final lista = [for (final m in _marcacoes.values) m.paraJson()];
    final gravou = await _prefs.setString(_kMarcacoes, json.encode(lista));
    if (!gravou) throw StateError('Não foi possível salvar o favorito');
  }

  // --- planos de leitura do usuário ---------------------------------------- //

  /// Só os planos criados ou aceitos pelo usuário, do mais novo ao mais
  /// antigo.
  List<PlanoDoUsuario> get planosDoUsuario => List.unmodifiable(_planos);

  /// O que Meus Planos e a Hoje mostram: o plano fixo [planoDeJesus] na
  /// frente, depois [planosDoUsuario].
  List<PlanoDoUsuario> get planosParaExibir => [planoDeJesus, ..._planos];

  PlanoDoUsuario? planoDoUsuario(String id) {
    if (id == idDoPlanoDeJesus) return planoDeJesus;
    for (final plano in _planos) {
      if (plano.id == id) return plano;
    }
    return null;
  }

  bool foiLidoNoPlano(String planoId, int dia) =>
      _planosLidos[planoId]?.contains(dia) ?? false;

  int diasLidosDoPlano(String planoId) => _planosLidos[planoId]?.length ?? 0;

  /// Se todos os dias de [plano] estão marcados como lidos neste aparelho.
  bool planoEstaConcluido(PlanoDoUsuario plano) {
    final dias = plano.diasDoPlano;
    return dias.isNotEmpty &&
        dias.every((dia) => foiLidoNoPlano(plano.id, dia.numero));
  }

  /// Quando o plano foi concluído, ou null se não está concluído.
  DateTime? concluidoEm(String planoId) {
    final ms = _planosConcluidos[planoId];
    return ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
  }

  /// "Fazer de novo": zera os dias lidos do plano, apaga a data de conclusão
  /// e marca o recomeço, para que os dias antigos de outro aparelho não
  /// voltem na fusão (ver [fundirPlanos]). Vale também para [planoDeJesus].
  /// Num plano compartilhado, zera só o espelho local; a entrada da pessoa
  /// no documento do plano é com quem chama.
  Future<void> recomecarPlano(String planoId) async {
    _planosLidos.remove(planoId);
    _planosConcluidos.remove(planoId);
    _planosRecomecados[planoId] = _agoraEmMs();
    notifyListeners();
    await _gravarPlanosLidos();
    await _gravarConclusoes();
  }

  /// Mantém a data de conclusão em dia com os dias lidos: plano concluído
  /// sem data ganha a de agora; plano que deixou de estar concluído perde a
  /// sua. Só mexe na memória e diz se algo mudou; quem chama grava (com
  /// [_gravarConclusoes]) e avisa os ouvintes depois, para a data já estar
  /// na cópia que a sincronia sobe.
  bool _ajustarConclusoes() {
    var mudou = false;
    final agora = _agoraEmMs();
    for (final plano in planosParaExibir) {
      final dias = plano.diasDoPlano;
      // Sem dias montados não há como saber: nem dá nem tira a data.
      if (dias.isEmpty) continue;
      final concluido = dias.every(
        (dia) => foiLidoNoPlano(plano.id, dia.numero),
      );
      if (concluido && !_planosConcluidos.containsKey(plano.id)) {
        _planosConcluidos[plano.id] = agora;
        mudou = true;
      } else if (!concluido && _planosConcluidos.remove(plano.id) != null) {
        mudou = true;
      }
    }
    return mudou;
  }

  Future<PlanoDoUsuario> criarPlano({
    required String titulo,
    required List<String> livros,
    required int dias,
    bool incluirDevocionais = false,
    bool devocionalAntes = true,
    OrigemDoPlano origem = OrigemDoPlano.biblia,
  }) async {
    final tituloDoPlano = titulo.trim().isEmpty
        ? tituloDePlanoDoUsuario(livros, dias, origem: origem)
        : titulo.trim();
    if (origem == OrigemDoPlano.biblia &&
        tituloDoPlano == tituloDoPlanoDaSemana) {
      for (final existente in _planos) {
        if (existente.origem == OrigemDoPlano.biblia &&
            existente.titulo == tituloDoPlanoDaSemana) {
          return existente;
        }
      }
    }
    final plano = PlanoDoUsuario(
      id: novoIdDePlano(),
      titulo: tituloDoPlano,
      livros: livros,
      dias: dias,
      criadoEm: DateTime.now(),
      incluirDevocionais: origem == OrigemDoPlano.biblia && incluirDevocionais,
      devocionalAntes: devocionalAntes,
      origem: origem,
    );
    _planos.insert(0, plano);
    notifyListeners();
    await _gravarPlanos();
    return plano;
  }

  /// Entrega os planos fixos do dono ("A Semana que Mudou o Mundo", o
  /// "Carisma" e os dois planos anuais novos em Meus Planos) à conta dele,
  /// uma vez por aparelho cada (chamado de `main.dart` quando a conta é a
  /// do dono, ver `Recursos.ehAdmin`).
  Future<void> garantirPlanosDoDono() async {
    await garantirPlanoDaSemana();
    await garantirPlanoCarisma();
    await garantirPlanoCronologico();
    await garantirPlanoGenesisApocalipse();
  }

  /// Entrega "A Semana que Mudou o Mundo" à conta do dono, uma vez por
  /// aparelho.
  ///
  /// Plano com conteúdo fixo de oito dias, com os dias escritos à mão
  /// ([novoPlanoDaSemana]); não pode ser editado nem excluído. Pode ser
  /// compartilhado pelo link; participantes podem sair.
  Future<void> garantirPlanoDaSemana() => _garantirPlanoDoDono(
    chave: _kSemanaEntregue,
    eh: ehPlanoDaSemana,
    novo: () async => novoPlanoDaSemana(),
  );

  /// Entrega o "Carisma" (a Bíblia em 38 semanas, [novoPlanoCarisma]) à
  /// conta do dono, uma vez por aparelho, com as mesmas regras da Semana.
  Future<void> garantirPlanoCarisma() => _garantirPlanoDoDono(
    chave: _kCarismaEntregue,
    eh: ehPlanoCarisma,
    novo: () async => novoPlanoCarisma(),
  );

  /// Entrega a "Bíblia Em Ordem Cronológica" em Meus Planos, só na conta do
  /// dono: para os demais ela é exclusiva do plano anual. Os dias são os da
  /// versão de 365 dias do anual, em sequência.
  Future<void> garantirPlanoCronologico() => _garantirPlanoDoDono(
    chave: _kCronologicoEntregue,
    eh: ehPlanoCronologico,
    novo: () async => novoPlanoAnualDoDono(
      PlanoAnual.cronologico,
      await Conteudo.instancia.plano(planoAnual: PlanoAnual.cronologico),
    ),
  );

  /// Entrega "Gênesis a Apocalipse em Um Ano" em Meus Planos, só na conta do
  /// dono, com as mesmas regras do cronológico.
  Future<void> garantirPlanoGenesisApocalipse() => _garantirPlanoDoDono(
    chave: _kGenesisApocalipseEntregue,
    eh: ehPlanoGenesisApocalipse,
    novo: () async => novoPlanoAnualDoDono(
      PlanoAnual.genesisApocalipse,
      await Conteudo.instancia.plano(planoAnual: PlanoAnual.genesisApocalipse),
    ),
  );

  Future<void> _garantirPlanoDoDono({
    required String chave,
    required bool Function(PlanoDoUsuario) eh,
    required Future<PlanoDoUsuario> Function() novo,
  }) async {
    final jaRecebido = _prefs.getBool(chave) ?? false;
    if (_deduplicarPlanosFixos()) {
      notifyListeners();
      await _gravarPlanos();
      await _gravarPlanosLidos();
      await _gravarConclusoes();
    }
    if (jaRecebido) return;
    // Já veio da conta (outro aparelho): não entrega de novo.
    if (_planos.any(eh)) {
      await _prefs.setBool(chave, true);
      return;
    }
    final plano = await novo();
    // Outra chamada pode ter entregue enquanto o plano era montado.
    if (_planos.any(eh)) {
      await _prefs.setBool(chave, true);
      return;
    }
    _planos.insert(0, plano);
    notifyListeners();
    await _gravarPlanos();
    await _prefs.setBool(chave, true);
  }

  /// Revisa um plano depois de criado: nome, livros, dias, e a inclusão e
  /// posição dos devocionais — todas escolhas feitas em
  /// `lib/telas/novo_plano.dart` na criação. Mudar livros ou dias remonta os
  /// dias do plano (ver `PlanoDoUsuario.diasDoPlano`), o que reaproveita o
  /// número de cada dia para um conteúdo diferente — por isso o progresso
  /// marcado deste aparelho é apagado junto, para não sobrar dia marcado
  /// como lido que na verdade nunca foi. Quem chama já confirmou isso com o
  /// usuário antes (ver `editarPlano` em `lib/funcoes/planos_acoes.dart`).
  Future<PlanoDoUsuario> atualizarPlano(
    String id, {
    String? titulo,
    List<String>? livros,
    int? dias,
    bool? incluirDevocionais,
    bool? devocionalAntes,
  }) async {
    final i = _planos.indexWhere((p) => p.id == id);
    if (i == -1) throw ArgumentError('Plano não encontrado: $id');
    final atual = _planos[i];
    if (!atual.podeEditar) {
      throw ArgumentError('Plano fixo não pode ser editado: ${atual.titulo}');
    }
    final novoTitulo = titulo?.trim().isNotEmpty == true
        ? titulo!.trim()
        : atual.titulo;
    const titulosReservados = {
      tituloDoPlanoDaSemana,
      tituloDoPlanoCronologico,
      tituloDoPlanoGenesisApocalipse,
    };
    if (atual.origem == OrigemDoPlano.biblia &&
        titulosReservados.contains(novoTitulo) &&
        atual.titulo != novoTitulo) {
      throw ArgumentError('Título reservado para $novoTitulo');
    }
    final novosLivros = livros ?? atual.livros;
    final novosDias = dias ?? atual.dias;
    final atualizado = atual.copyWith(
      titulo: novoTitulo,
      livros: novosLivros,
      dias: novosDias,
      // Uma edição de verdade: marca agora, para fundirPlanos saber que este
      // lado é o mais novo quando o mesmo plano existir noutro aparelho.
      atualizadoEm: DateTime.now(),
      incluirDevocionais: incluirDevocionais,
      devocionalAntes: devocionalAntes,
    );
    final mudouODiaADia =
        !listEquals(novosLivros, atual.livros) || novosDias != atual.dias;
    // Livros ou dias mudaram: os dias escritos à mão (ver
    // `PlanoDoUsuario.diasProprios`) não valem mais — o plano volta a ser
    // montado da receita nova.
    _planos[i] = mudouODiaADia
        ? atualizado.copyWith(diasProprios: null)
        : atualizado;
    if (mudouODiaADia) _planosLidos.remove(id);
    final conclusoesMudaram = _ajustarConclusoes();
    notifyListeners();
    await _gravarPlanos();
    if (mudouODiaADia) await _gravarPlanosLidos();
    if (conclusoesMudaram) await _gravarConclusoes();
    return _planos[i];
  }

  /// Exclui o plano e o progresso dele, e deixa a lápide que leva a exclusão
  /// aos outros aparelhos da conta (ver [fundirPlanos]).
  Future<void> removerPlano(String id) async {
    if (!_tirarPlano(id)) return;
    _planosApagados[id] = _agoraEmMs();
    _participacoes.remove(id);
    notifyListeners();
    // A lápide antes de tudo: se o app fechar no meio, o plano não volta.
    await _gravarPlanosApagados();
    await _gravarPlanos();
    await _gravarPlanosLidos();
    await _gravarConclusoes();
  }

  /// Tira da memória o plano e tudo o que é dele. Devolve se ele existia.
  bool _tirarPlano(String id) {
    final antes = _planos.length;
    _planos.removeWhere((p) => p.id == id);
    if (_planos.length == antes) return false;
    _planosLidos.remove(id);
    _planosConcluidos.remove(id);
    _planosRecomecados.remove(id);
    return true;
  }

  /// Há só uma cópia de cada plano fixo do dono, mesmo que caches antigos ou
  /// sincronizações tenham trazido ids diferentes. Devolve se removeu
  /// alguma cópia.
  bool _deduplicarPlanosFixos({String? preferirId}) {
    final semana = _deduplicarPlanoFixo(ehPlanoDaSemana, preferirId);
    final carisma = _deduplicarPlanoFixo(ehPlanoCarisma, preferirId);
    final cronologico = _deduplicarPlanoFixo(ehPlanoCronologico, preferirId);
    final genesis = _deduplicarPlanoFixo(ehPlanoGenesisApocalipse, preferirId);
    return semana || carisma || cronologico || genesis;
  }

  /// Deixa uma cópia só dos planos em que [eh] vale. Prefere [preferirId], e
  /// depois a cópia compartilhada; empate desempata pela origem mais antiga e
  /// pelo id.
  bool _deduplicarPlanoFixo(
    bool Function(PlanoDoUsuario) eh,
    String? preferirId,
  ) {
    final indices = <int>[];
    for (var i = 0; i < _planos.length; i++) {
      if (eh(_planos[i])) indices.add(i);
    }
    if (indices.length < 2) return false;

    var melhor = indices.first;
    if (preferirId != null) {
      for (final i in indices) {
        if (_planos[i].id == preferirId) {
          melhor = i;
          break;
        }
      }
    } else {
      for (final i in indices.skip(1)) {
        final candidato = _planos[i];
        final atual = _planos[melhor];
        if (candidato.compartilhado && !atual.compartilhado) {
          melhor = i;
          continue;
        }
        if (candidato.compartilhado != atual.compartilhado) continue;
        final idade = candidato.criadoEm.compareTo(atual.criadoEm);
        if (idade < 0 || idade == 0 && candidato.id.compareTo(atual.id) < 0) {
          melhor = i;
        }
      }
    }

    final idDoMantido = _planos[melhor].id;
    final lidosDoMantido = _planosLidos.putIfAbsent(idDoMantido, () => <int>{});
    for (final i in indices) {
      if (i == melhor) continue;
      final idRemovido = _planos[i].id;
      lidosDoMantido.addAll(_planosLidos[idRemovido] ?? const <int>{});
      _planosLidos.remove(idRemovido);
      _planosConcluidos.remove(idRemovido);
      _planosRecomecados.remove(idRemovido);
    }
    _planos.removeWhere((p) => eh(p) && p.id != idDoMantido);
    return true;
  }

  Future<void> alternarLidoNoPlano(String planoId, int dia) async {
    final anteriores = {...?_planosLidos[planoId]};
    final concluidosAntes = {..._planosConcluidos};
    final lidos = _planosLidos.putIfAbsent(planoId, () => <int>{});
    if (!lidos.remove(dia)) lidos.add(dia);
    final conclusoesMudaram = _ajustarConclusoes();
    notifyListeners();
    try {
      if (!await _gravarPlanosLidos()) {
        throw StateError('Não foi possível salvar o dia do plano');
      }
      if (conclusoesMudaram && !await _gravarConclusoes()) {
        throw StateError('Não foi possível salvar o dia do plano');
      }
    } catch (_) {
      _planosLidos[planoId] = anteriores;
      _planosConcluidos
        ..clear()
        ..addAll(concluidosAntes);
      notifyListeners();
      rethrow;
    }
  }

  /// Substitui os dias lidos de um plano inteiros. Usado pelos planos
  /// compartilhados, onde o documento é a verdade: alternar a partir de um
  /// espelho velho apagaria dias marcados noutro aparelho.
  Future<void> substituirLidosDoPlano(String planoId, Set<int> lidos) async {
    final anteriores = _planosLidos[planoId];
    final concluidosAntes = {..._planosConcluidos};
    _planosLidos[planoId] = {...lidos};
    final conclusoesMudaram = _ajustarConclusoes();
    notifyListeners();
    try {
      if (!await _gravarPlanosLidos()) {
        throw StateError('Não foi possível salvar o dia do plano');
      }
      if (conclusoesMudaram && !await _gravarConclusoes()) {
        throw StateError('Não foi possível salvar o dia do plano');
      }
    } catch (_) {
      if (anteriores == null) {
        _planosLidos.remove(planoId);
      } else {
        _planosLidos[planoId] = anteriores;
      }
      _planosConcluidos
        ..clear()
        ..addAll(concluidosAntes);
      notifyListeners();
      rethrow;
    }
  }

  /// Guarda (ou substitui) um plano que veio da nuvem, com os dias que o
  /// usuário já marcou lá. Usado pela sincronia ao entrar na conta e pela
  /// tela do plano aberto por link. Substitui pela cópia da nuvem em caso de
  /// duplicata: o documento é a verdade do plano compartilhado.
  ///
  /// [participaEm] é o instante em que o servidor confirmou que a conta
  /// participa do plano. Só uma confirmação mais nova que a lápide traz de
  /// volta um plano excluído (a pessoa saiu e entrou de novo pelo link); sem
  /// ela (cache, documento atrasado), o plano excluído continua fora.
  Future<void> aplicarPlanoDaNuvem(
    PlanoDoUsuario plano, {
    required Set<int> lidos,
    DateTime? participaEm,
  }) async {
    final confirmada = participaEm?.millisecondsSinceEpoch;
    final apagado = _planosApagados[plano.id];
    if (apagado != null) {
      if (confirmada == null || confirmada <= apagado) return;
      _planosApagados.remove(plano.id);
    }
    // Uma leitura antiga que chega tarde não desfaz a confirmação mais nova.
    if (confirmada != null && confirmada > (_participacoes[plano.id] ?? 0)) {
      _participacoes[plano.id] = confirmada;
    }
    // Documento gravado pela versão de sete dias do plano da Semana: o
    // espelho local recebe a versão nova, e o sétimo dia antigo conta como o
    // Sábado e o Domingo.
    final migrou = ehVersaoAntigaDoPlanoDaSemana(plano);
    final atual = migrou ? atualizarPlanoDaSemana(plano) : plano;
    final dias = migrou ? diasLidosDepoisDaSemana(lidos) : lidos;
    final i = _planos.indexWhere((p) => p.id == atual.id);
    if (i >= 0) {
      // Já está na lista (aberto por link, ou outra cópia do app): troca no
      // lugar, para a posição na lista não saltar a cada abertura.
      _planos[i] = atual;
    } else {
      _planos.insert(0, atual);
    }
    _planosLidos[atual.id] = dias;
    final duplicataRemovida =
        ehPlanoFixoDoDono(atual) &&
        _deduplicarPlanosFixos(
          preferirId: atual.compartilhado ? atual.id : null,
        );
    final conclusoesMudaram = _ajustarConclusoes() || duplicataRemovida;
    notifyListeners();
    if (apagado != null) await _gravarPlanosApagados();
    await _gravarPlanos();
    await _gravarPlanosLidos();
    if (conclusoesMudaram) await _gravarConclusoes();
  }

  /// Marca um plano como compartilhado depois de ele subir para a nuvem.
  Future<void> marcarCompartilhado(String id) async {
    final i = _planos.indexWhere((p) => p.id == id);
    if (i == -1) return;
    _planos[i] = _planos[i].compartilhadoComo(true);
    notifyListeners();
    await _gravarPlanos();
  }

  Future<void> _gravarPlanos() async {
    await _prefs.setString(
      _kPlanos,
      json.encode([for (final p in _planos) p.paraJson()]),
    );
  }

  Future<bool> _gravarPlanosLidos() async {
    return _prefs.setString(
      _kPlanosLidos,
      json.encode({
        for (final MapEntry(key: id, value: dias) in _planosLidos.entries)
          id: dias.toList()..sort(),
      }),
    );
  }

  Future<void> _gravarPlanosApagados() async {
    await _prefs.setString(_kPlanosApagados, json.encode(_planosApagados));
  }

  /// Grava a data de conclusão e a marca de recomeço dos planos.
  Future<bool> _gravarConclusoes() async {
    final concluidos = await _prefs.setString(
      _kPlanosConcluidos,
      json.encode(_planosConcluidos),
    );
    final recomecados = await _prefs.setString(
      _kPlanosRecomecados,
      json.encode(_planosRecomecados),
    );
    return concluidos && recomecados;
  }

  // --- conversas do chat --------------------------------------------------- //

  // O histórico, a fusão e as lápides vivem em `conversas`
  // (lib/dados/conversas.dart). O Estado só repassa com as mesmas assinaturas:
  // as telas e a sincronia com a nuvem continuam falando com ele, e toda
  // mutação notifica os ouvintes do Estado (a nuvem é um deles, e é o que
  // faz a mudança subir sozinha).

  List<Conversa> conversasDe(String persona) => conversas.conversasDe(persona);

  Conversa? conversaDe(String persona, String conversaId) =>
      conversas.conversaDe(persona, conversaId);

  List<Mensagem> mensagensDe(String persona, String conversaId) =>
      conversas.mensagensDe(persona, conversaId);

  Future<Conversa> novaConversa(String persona, {required String titulo}) =>
      conversas.novaConversa(persona, titulo: titulo);

  Future<void> registrarMensagem(
    String persona,
    String conversaId,
    Mensagem mensagem,
  ) => conversas.registrarMensagem(persona, conversaId, mensagem);

  Future<void> marcarRespondidas(String persona, String conversaId) =>
      conversas.marcarRespondidas(persona, conversaId);

  Future<void> limparConversa(String persona, String conversaId) =>
      conversas.limparConversa(persona, conversaId);

  Future<void> restaurarConversa(String persona, Conversa conversa) =>
      conversas.restaurarConversa(persona, conversa);

  Future<void> limparTodasDe(String persona) =>
      conversas.limparTodasDe(persona);

  Future<void> restaurarConversas(String persona, List<Conversa> lista) =>
      conversas.restaurarConversas(persona, lista);

  String serializarConversas() => conversas.serializarConversas();

  Future<void> fundirConversas(String remota) =>
      conversas.fundirConversas(remota);

  // --- lembretes (horários sincronizados quando logado) --------------------- //

  String serializarLembretes() => json.encode({
    'ativo': _lembretesAtivos,
    'manha': _minutosLembreteManha,
    'promessas': _minutosLembretePromessas,
    'leitura': _minutosLembreteLeitura,
    'noite': _minutosLembreteNoite,
    'interpreteManha': _minutosLembreteInterpreteManha,
    'interpreteNoite': _minutosLembreteInterpreteNoite,
    if (_lembretesAlteradosEm > 0) 'alteradoEm': _lembretesAlteradosEm,
  });

  /// Funde horários remotos vindos da nuvem. Retorna true se algo mudou
  /// e o chamador deve rearmar os alarmes / regravar o FID.
  Future<bool> fundirLembretes(String remota) async {
    try {
      final mapa = json.decode(remota) as Map<String, dynamic>;
      // Cópia mais velha que a mudança local não vence: era o religar
      // perdido no debounce (ou o estado do meio subido por um build
      // antigo em cache) sendo desfeito na abertura seguinte, com o
      // cadastro do aparelho cancelado junto. Cópia sem carimbo é de
      // versão antiga e perde para qualquer mudança local carimbada.
      final alteradoEm = mapa['alteradoEm'] as int? ?? 0;
      if (alteradoEm < _lembretesAlteradosEm) return false;
      final ativo = mapa['ativo'] as bool? ?? _lembretesAtivos;
      final manha = _minutosValidos(mapa['manha'] as int?, minutosPadraoManha);
      final promessas = _minutosValidos(
        mapa['promessas'] as int?,
        minutosPadraoPromessas,
      );
      final leitura = _minutosValidos(
        mapa['leitura'] as int?,
        minutosPadraoLeitura,
      );
      final noite = _minutosValidos(mapa['noite'] as int?, minutosPadraoNoite);
      // Cópia de versão antiga não traz *O Intérprete*: fica o horário daqui.
      final interpreteManha = _minutosValidos(
        mapa['interpreteManha'] as int? ?? _minutosLembreteInterpreteManha,
        minutosPadraoInterpreteManha,
      );
      final interpreteNoite = _minutosValidos(
        mapa['interpreteNoite'] as int? ?? _minutosLembreteInterpreteNoite,
        minutosPadraoInterpreteNoite,
      );
      final mudou =
          alteradoEm != _lembretesAlteradosEm ||
          ativo != _lembretesAtivos ||
          manha != _minutosLembreteManha ||
          promessas != _minutosLembretePromessas ||
          leitura != _minutosLembreteLeitura ||
          noite != _minutosLembreteNoite ||
          interpreteManha != _minutosLembreteInterpreteManha ||
          interpreteNoite != _minutosLembreteInterpreteNoite;
      if (!mudou) return false;
      _lembretesAlteradosEm = alteradoEm;
      _lembretesAtivos = ativo;
      _minutosLembreteManha = manha;
      _minutosLembretePromessas = promessas;
      _minutosLembreteLeitura = leitura;
      _minutosLembreteNoite = noite;
      _minutosLembreteInterpreteManha = interpreteManha;
      _minutosLembreteInterpreteNoite = interpreteNoite;
      notifyListeners();
      await _prefs.setInt(_kLembretesAlteradosEm, alteradoEm);
      await _prefs.setBool(_kLembretesAtivos, ativo);
      await _prefs.setInt(_kMinutosLembreteManha, manha);
      await _prefs.setInt(_kMinutosLembretePromessas, promessas);
      await _prefs.setInt(_kMinutosLembreteLeitura, leitura);
      await _prefs.setInt(_kMinutosLembreteNoite, noite);
      await _prefs.setInt(_kMinutosLembreteInterpreteManha, interpreteManha);
      await _prefs.setInt(_kMinutosLembreteInterpreteNoite, interpreteNoite);
      return true;
    } catch (erro, pilha) {
      Registro.erro('Estado.fundirLembretes', erro, pilha);
      return false;
    }
  }

  // --- planos (sincronizados quando logado, mesmo sem compartilhar) --------- //

  /// O que a cópia na nuvem recebe para os planos. Vai num campo próprio
  /// (`planos`) no documento `usuarios/{uid}`, separado da cópia manual de
  /// favoritos/notas: planos já viviam só no aparelho e por isso um plano
  /// criado no celular nunca aparecia na web — agora sobem sozinhos quando
  /// há conta, sem precisar compartilhar por link.
  String serializarPlanos() => json.encode({
    'planos': [for (final p in _planos) p.paraJson()],
    'planos_lidos': {
      for (final MapEntry(key: id, value: dias) in _planosLidos.entries)
        id: dias.toList()..sort(),
    },
    // Só na cópia da própria conta, nunca no documento do plano
    // compartilhado: os outros participantes não precisam dessas datas.
    'planos_concluidos': {..._planosConcluidos},
    'planos_recomecados': {..._planosRecomecados},
    if (_planosApagados.isNotEmpty) 'planos_apagados': {..._planosApagados},
  });

  /// Funde planos remotos com os locais, por id e por dias lidos; os planos
  /// fixos do dono (a Semana e o Carisma) são reconciliados pela identidade
  /// de cada um ([ehPlanoFixoDoDono]).
  ///
  /// Funde, não substitui: criar planos em dois aparelhos offline e depois
  /// conectar não perde nenhum. O mesmo vale para os dias marcados: a união
  /// dos dois lados é o que fica, salvo depois de um "Fazer de novo"
  /// ([recomecarPlano]), quando a marca de recomeço mais nova decide os dias
  /// e a data de conclusão daquele plano. Entre duas datas de conclusão, fica
  /// a mais antiga.
  ///
  /// A exclusão vence a união: a lápide de um lado (`planos_apagados`) tira o
  /// plano do outro, com os dias dele, mesmo que tenha sido editado depois. O
  /// id nunca é reaproveitado, então só a volta a um plano compartilhado, que
  /// a nuvem confirma, desfaz uma lápide (ver [aplicarPlanoDaNuvem]).
  Future<void> fundirPlanos(String remota) async {
    try {
      final mapa = json.decode(remota) as Map<String, dynamic>;
      final planosRemotos = mapa['planos'] as List? ?? const [];
      final concluidosAntes = {..._planosConcluidos};
      final recomecadosAntes = {..._planosRecomecados};

      var mudou = false;
      for (final MapEntry(key: id, value: em) in _mapaDeMs(
        mapa['planos_apagados'],
      ).entries) {
        final participaEm = _participacoes[id];
        if (participaEm != null && participaEm > em) continue;
        final local = _planosApagados[id];
        if (local != null && local >= em) continue;
        _planosApagados[id] = em;
        _tirarPlano(id);
        mudou = true;
      }

      // O que a conta ainda guarda de um plano excluído não entra.
      bool apagado(String id, Object? _) => _planosApagados.containsKey(id);
      final lidosRemotos = {...?(mapa['planos_lidos'] as Map<String, dynamic>?)}
        ..removeWhere(apagado);
      final concluidosRemotos = _mapaDeMs(mapa['planos_concluidos'])
        ..removeWhere(apagado);
      final recomecadosRemotos = _mapaDeMs(mapa['planos_recomecados'])
        ..removeWhere(apagado);

      final idsLocais = {for (final p in _planos) p.id};
      // Planos que este aparelho remontou (livros ou dias) depois da cópia
      // remota: os dias lidos de lá foram marcados sobre a montagem antiga e
      // não podem voltar para a nova (ver `atualizarPlano`).
      final remontadosAqui = <String>{};

      for (final item in planosRemotos) {
        if (item is! Map<String, dynamic>) continue;
        final PlanoDoUsuario plano;
        try {
          plano = PlanoDoUsuario.doJson(item);
        } catch (_) {
          continue;
        }
        if (plano.id.isEmpty || apagado(plano.id, null)) continue;
        if (idsLocais.contains(plano.id)) {
          // Mesmo id já existe: `compartilhado` e `criadoPor` só andam para
          // frente (uma vez true, ou uma vez atribuído, nunca voltam), então
          // esses dois sempre promovem. Título, livros, dias e a config de
          // devocionais podem ter sido editados (`atualizarPlano`) em
          // qualquer um dos dois lados — o [PlanoDoUsuario.atualizadoEm] mais
          // novo é quem decide, como um "último a escrever vence" comum.
          final idx = _planos.indexWhere((p) => p.id == plano.id);
          final local = _planos[idx];
          final remotoMaisNovo = plano.atualizadoEm.isAfter(local.atualizadoEm);
          final base = remotoMaisNovo ? plano : local;
          final mesclado = base.copyWith(
            criadoEm: local.criadoEm,
            compartilhado: local.compartilhado || plano.compartilhado,
            criadoPor: local.criadoPor ?? plano.criadoPor,
            // A contagem local veio direto do documento do plano; a cópia da
            // conta pode ser de antes de alguém entrar ou sair.
            outrosParticipantes: local.outrosParticipantes,
          );
          final conteudoMudou =
              remotoMaisNovo &&
              (mesclado.titulo != local.titulo ||
                  !listEquals(mesclado.livros, local.livros) ||
                  mesclado.dias != local.dias);
          if (!remotoMaisNovo &&
              (!listEquals(plano.livros, local.livros) ||
                  plano.dias != local.dias)) {
            remontadosAqui.add(plano.id);
          }
          if (conteudoMudou ||
              mesclado.compartilhado != local.compartilhado ||
              mesclado.criadoPor != local.criadoPor ||
              mesclado.incluirDevocionais != local.incluirDevocionais ||
              mesclado.devocionalAntes != local.devocionalAntes) {
            _planos[idx] = mesclado;
            // Livros ou dias vieram de uma edição remota mais nova: os dias
            // deste aparelho foram marcados sobre a montagem antiga (ver
            // `atualizarPlano`, mesma limpeza para a edição local).
            if (conteudoMudou) _planosLidos.remove(plano.id);
            mudou = true;
          }
          continue;
        }
        _planos.add(plano);
        idsLocais.add(plano.id);
        mudou = true;
      }

      if (mudou) {
        // Mantém a ordem "mais novo primeiro", que é a da lista de Meus Planos.
        _planos.sort((a, b) => b.criadoEm.compareTo(a.criadoEm));
      }

      // A cópia da conta pode ser da versão de sete dias do plano da Semana:
      // atualiza depois da fusão, para o conteúdo novo não ser lido como uma
      // edição que zera os dias marcados.
      if (_atualizarPlanosDaSemana()) mudou = true;
      if (_deduplicarPlanosFixos()) mudou = true;

      // O recomeço ("Fazer de novo") vence a união dos dias: o lado com a
      // marca mais nova fica com os seus dias e a sua data de conclusão, e o
      // que o outro lado marcou antes do recomeço não volta.
      final recomecadosLaFora = <String>{};
      final recomecadosAqui = <String>{};
      for (final id in {
        ..._planosRecomecados.keys,
        ...recomecadosRemotos.keys,
      }) {
        final local = _planosRecomecados[id];
        final remoto = recomecadosRemotos[id];
        if (remoto != null && (local == null || remoto > local)) {
          recomecadosLaFora.add(id);
          _planosRecomecados[id] = remoto;
        } else if (local != null && (remoto == null || local > remoto)) {
          recomecadosAqui.add(id);
        }
      }

      for (final id in recomecadosLaFora) {
        final dias = lidosRemotos[id];
        // Remontado aqui depois da cópia remota: os dias de lá são da
        // montagem antiga, então o recomeço só zera.
        final remotos = <int>{
          if (dias is List && !remontadosAqui.contains(id))
            for (final d in dias)
              if (d is int) d,
        };
        if (!setEquals(_planosLidos[id] ?? const <int>{}, remotos)) {
          mudou = true;
        }
        if (remotos.isEmpty) {
          _planosLidos.remove(id);
        } else {
          _planosLidos[id] = remotos;
        }
        final data = concluidosRemotos[id];
        if (data == null) {
          _planosConcluidos.remove(id);
        } else {
          _planosConcluidos[id] = data;
        }
      }

      for (final entry in lidosRemotos.entries) {
        final id = entry.key;
        final dias = entry.value;
        if (dias is! List ||
            remontadosAqui.contains(id) ||
            recomecadosLaFora.contains(id) ||
            recomecadosAqui.contains(id)) {
          continue;
        }
        final remotos = {
          for (final d in dias)
            if (d is int) d,
        };
        if (remotos.isEmpty) continue;
        final locais = _planosLidos[id];
        if (locais == null) {
          _planosLidos[id] = remotos;
          mudou = true;
        } else {
          final antes = locais.length;
          locais.addAll(remotos);
          if (locais.length != antes) mudou = true;
        }
      }

      // Data de conclusão: a mais antiga dos dois lados, fora os planos em
      // que um recomeço decidiu acima. Depois a regra de sempre confere se o
      // plano está mesmo concluído com os dias que ficaram.
      for (final MapEntry(key: id, value: remota)
          in concluidosRemotos.entries) {
        if (recomecadosLaFora.contains(id) || recomecadosAqui.contains(id)) {
          continue;
        }
        final local = _planosConcluidos[id];
        if (local == null || remota < local) _planosConcluidos[id] = remota;
      }
      _ajustarConclusoes();
      final conclusoesMudaram =
          !mapEquals(concluidosAntes, _planosConcluidos) ||
          !mapEquals(recomecadosAntes, _planosRecomecados);

      if (!mudou && !conclusoesMudaram) return;
      notifyListeners();
      await _gravarPlanosApagados();
      await _gravarPlanos();
      await _gravarPlanosLidos();
      await _gravarConclusoes();
    } catch (erro, pilha) {
      Registro.erro('Estado.fundirPlanos', erro, pilha);
    }
  }

  // --- sair da conta -------------------------------------------------------- //

  /// Apaga do aparelho tudo o que é pessoal, depois que o Sair confirmou que
  /// a conta tem tudo (ver `Nuvem.sair`): favoritos e notas, dias lidos, onde
  /// a leitura parou, planos e seus dias, conversas, os horários de lembrete
  /// sincronizados, a leitura dos livros e o andamento dos dias. Assim a
  /// próxima conta a entrar não herda nada desta.
  ///
  /// Os ajustes do aparelho ficam: escala, voz, tema, consentimento, maior de
  /// idade, dispensas de ajuda e áudio baixado. Notifica uma vez só.
  ///
  /// Toda a memória é zerada antes da primeira espera (as prefs vêm depois):
  /// o Sair conta com isso para não deixar brecha entre parar as sincronias
  /// e limpar (ver `limparAoSair` em `nuvem.dart`).
  Future<void> limparDadosPessoais() async {
    _lidos = {};
    _planoAnualPorAno = {};
    _planoAnualEscolhidoEm = {};
    _marcacoes = {};
    _sujarMarcacoes();
    _ultimaLeitura = null;
    _ultimaLeituraEm = 0;
    _ultimoCarimbo = 0;
    _planos = [];
    _planosLidos = {};
    _planosConcluidos = {};
    _planosRecomecados = {};
    _planosApagados = {};
    _participacoes.clear();
    _lembretesAtivos = false;
    _lembretesAlteradosEm = 0;
    _minutosLembreteManha = minutosPadraoManha;
    _minutosLembretePromessas = minutosPadraoPromessas;
    _minutosLembreteLeitura = minutosPadraoLeitura;
    _minutosLembreteNoite = minutosPadraoNoite;
    _minutosLembreteInterpreteManha = minutosPadraoInterpreteManha;
    _minutosLembreteInterpreteNoite = minutosPadraoInterpreteNoite;
    // Chamadas sem await: cada `limpar()` zera a própria memória antes da
    // primeira espera, e as gravações terminam no fim.
    final outros = [
      conversas.limpar(),
      usoDasConversas.limpar(),
      leituraDeLivros.limpar(),
      progressoDosDias.limpar(),
    ];
    notifyListeners();
    // Tudo esperado junto: um erro de qualquer um volta para quem chamou, em
    // vez de escapar sem tratamento.
    await Future.wait([...outros, _removerChavesPessoais()]);
  }

  Future<void> _removerChavesPessoais() async {
    for (final chave in const [
      _kLidos,
      _kPlanoAnual,
      _kMarcacoes,
      _kUltima,
      _kUltimaEm,
      _kPlanos,
      _kPlanosLidos,
      _kPlanosConcluidos,
      _kPlanosRecomecados,
      _kPlanosApagados,
      _kSemanaEntregue,
      _kCarismaEntregue,
      _kCronologicoEntregue,
      _kGenesisApocalipseEntregue,
      _kLembretesAtivos,
      _kMinutosLembreteManha,
      _kMinutosLembretePromessas,
      _kMinutosLembreteLeitura,
      _kMinutosLembreteNoite,
      _kMinutosLembreteInterpreteManha,
      _kMinutosLembreteInterpreteNoite,
    ]) {
      await _prefs.remove(chave);
    }
    // As marcas de envio pendente das sincronias (ver `Sincronia`): de outra
    // conta, nunca devem disparar um reenvio para a próxima.
    for (final chave in _prefs.getKeys().toList()) {
      if (chave.startsWith('sincronia_pendente_')) await _prefs.remove(chave);
    }
  }

  // --- cópia de segurança --------------------------------------------------- //

  /// Versão do formato da cópia. Existe para que uma cópia velha ainda possa ser
  /// lida se o formato mudar, em vez de ser recusada sem explicação.
  static const versaoDaCopia = 1;

  /// Tudo que o usuário escreveu ou marcou, num JSON legível.
  ///
  /// Favoritos, notas, dias lidos e onde a Bíblia parou. O tamanho da fonte
  /// fica de fora de propósito: é preferência do aparelho, e restaurar uma
  /// cópia do celular no computador não deve mudar o tamanho da letra de lá.
  String exportar() {
    final ultima = _ultimaLeitura;
    return const JsonEncoder.withIndent('  ').convert({
      'versao': versaoDaCopia,
      'marcacoes': [for (final m in _marcacoes.values) m.paraJson()],
      'dias_lidos': _lidos.toList()..sort(),
      if (_planoAnualPorAno.isNotEmpty)
        'plano_anual': {
          for (final MapEntry(key: ano, value: plano)
              in _planoAnualPorAno.entries)
            '$ano': {
              'plano': plano.chave,
              'em': _planoAnualEscolhidoEm[ano] ?? 0,
            },
        },
      if (ultima != null)
        'ultima_leitura': {
          'livro': ultima.$1,
          'capitulo': ultima.$2,
          'em': _ultimaLeituraEm,
        },
    });
  }

  /// Funde uma cópia com o que já existe. Devolve quantas marcações e quantos
  /// dias entraram, ou lança [FormatException] se o texto não for uma cópia.
  ///
  static bool _importadaVence(Marcacao local, Marcacao chegando) {
    if (chegando.nota.trim().isEmpty) return false;
    if (local.nota.trim().isEmpty) return true;
    return chegando.em > local.em;
  }

  /// Funde, não substitui: importar no aparelho errado, ou importar duas vezes,
  /// nunca apaga uma nota que só existe aqui. Em conflito de mesma referência,
  /// vence quem tem nota, pela mesma razão de [alternarFavorito]: a nota é
  /// trabalho do usuário e some sem ter como voltar. Entre duas notas, vence a
  /// de carimbo [Marcacao.em] maior; no empate, a daqui.
  ///
  /// A última leitura da Bíblia vence pelo carimbo, para o aparelho que leu por
  /// último mandar no capítulo em que a aba abre. Cópias antigas, sem o campo,
  /// e carimbos em empate são tratados sem apagar o que já existe aqui.
  ///
  /// Dias lidos aceitam as chaves antigas 'DD-MM' (ver [migrarChaveDeLeitura]).
  Future<(int marcacoes, int dias)> importar(String texto) async {
    final Object? cru;
    try {
      cru = json.decode(texto);
    } on FormatException {
      throw const FormatException('O texto não é um JSON válido.');
    }
    if (cru is! Map<String, dynamic>) {
      throw const FormatException(
        'A cópia deveria começar com um objeto JSON.',
      );
    }
    if (cru['versao'] != versaoDaCopia) {
      throw FormatException(
        'Cópia na versão ${cru['versao']}; este app lê a versão $versaoDaCopia.',
      );
    }

    var novasMarcacoes = 0;
    for (final item in (cru['marcacoes'] as List? ?? const [])) {
      final Marcacao chegando;
      try {
        chegando = Marcacao.doJson(item as Map<String, dynamic>);
      } catch (_) {
        // Uma entrada quebrada não deve derrubar a importação inteira.
        continue;
      }
      final existente = _marcacoes[chegando.chave];
      if (existente != null && !_importadaVence(existente, chegando)) continue;
      if (existente == null || existente.nota != chegando.nota) {
        novasMarcacoes++;
      }
      _marcacoes[chegando.chave] = chegando;
    }

    var novosDias = 0;
    for (final dia in (cru['dias_lidos'] as List? ?? const [])) {
      if (dia is String && _lidos.add(migrarChaveDeLeitura(dia))) novosDias++;
    }

    // A escolha do plano anual de cada ano: vence o carimbo mais recente,
    // como a última leitura. Cópia antiga, sem o campo, não muda nada aqui.
    var mudouPlanoAnual = false;
    final planoAnualRemoto = cru['plano_anual'];
    if (planoAnualRemoto is Map<String, dynamic>) {
      for (final MapEntry(key: anoTexto, value: entrada)
          in planoAnualRemoto.entries) {
        final ano = int.tryParse(anoTexto);
        if (ano == null || entrada is! Map<String, dynamic>) continue;
        final plano = PlanoAnual.pelaChave(entrada['plano'] as String?);
        final em = entrada['em'];
        if (plano == null || em is! int) continue;
        final chegandoEm = em < 0 ? 0 : limitarCarimboNoFuturo(em);
        final localEm = _planoAnualEscolhidoEm[ano] ?? -1;
        // No empate, a ordem alfabética da chave escolhe o mesmo vencedor nos
        // dois aparelhos, como na última leitura.
        final vence =
            chegandoEm > localEm ||
            (chegandoEm == localEm &&
                plano.chave.compareTo(planoAnualDoAno(ano).chave) > 0);
        if (!vence) continue;
        _planoAnualPorAno[ano] = plano;
        _planoAnualEscolhidoEm[ano] = chegandoEm;
        _ultimoCarimbo = _ultimoCarimbo > chegandoEm
            ? _ultimoCarimbo
            : chegandoEm;
        mudouPlanoAnual = true;
      }
    }

    var mudouUltima = false;
    final ultimaRemota = cru['ultima_leitura'];
    if (ultimaRemota is Map<String, dynamic>) {
      final livro = ultimaRemota['livro'];
      final capitulo = ultimaRemota['capitulo'];
      final em = ultimaRemota['em'];
      final info = livro is String ? livroPorSlug(livro) : null;
      if (info != null &&
          capitulo is int &&
          capitulo >= 1 &&
          capitulo <= info.capitulos &&
          em is int) {
        final chegandoEm = em < 0 ? 0 : limitarCarimboNoFuturo(em);
        final local = _ultimaLeitura;
        // No empate (duas leituras sem carimbo, gravadas antes da sincronia),
        // a ordem alfabética escolhe o mesmo vencedor nos dois aparelhos. Sem
        // isso cada um empurraria o próprio livro para a conta, num vaivém.
        final vence =
            local == null ||
            chegandoEm > _ultimaLeituraEm ||
            (chegandoEm == _ultimaLeituraEm &&
                '$livro/$capitulo'.compareTo('${local.$1}/${local.$2}') > 0);
        if (vence) {
          _ultimaLeitura = (livro, capitulo);
          _ultimaLeituraEm = chegandoEm;
          _ultimoCarimbo = _ultimoCarimbo > chegandoEm
              ? _ultimoCarimbo
              : chegandoEm;
          mudouUltima = true;
        }
      }
    }

    _sujarMarcacoes();
    notifyListeners();
    await _gravarMarcacoes();
    await _prefs.setStringList(_kLidos, _lidos.toList()..sort());
    if (mudouPlanoAnual) await _gravarPlanoAnual();
    if (mudouUltima) {
      await _prefs.setString(
        _kUltima,
        '${_ultimaLeitura!.$1}/${_ultimaLeitura!.$2}',
      );
      await _prefs.setInt(_kUltimaEm, _ultimaLeituraEm);
    }
    return (novasMarcacoes, novosDias);
  }
}

/// Acesso ao [Estado] pela árvore de widgets, sem pacote de gerenciamento de estado.
/// Seis telas não têm o problema que Riverpod ou bloc resolvem.
class EscopoDoEstado extends InheritedNotifier<Estado> {
  const EscopoDoEstado({
    super.key,
    required Estado estado,
    required super.child,
  }) : super(notifier: estado);

  static Estado de(BuildContext context) {
    final escopo = context.dependOnInheritedWidgetOfExactType<EscopoDoEstado>();
    assert(
      escopo?.notifier != null,
      'EscopoDoEstado ausente acima deste widget',
    );
    return escopo!.notifier!;
  }
}
