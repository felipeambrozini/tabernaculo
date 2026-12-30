import 'dart:async';
import 'dart:math' show pi;

import 'package:material_ui/material_ui.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../dados/audio_offline.dart';
import '../dados/config_admin.dart';
import '../dados/personas.dart';
import '../dados/recursos.dart';
import '../dados/registro.dart';
import '../dados/voz.dart';
import '../estilo/espacamento.dart';
import '../estilo/toque.dart';
import '../funcoes/aviso.dart';
import 'movimento.dart';
import 'retrato_de_persona.dart';

/// Botão de ouvir na voz de Spurgeon: o retrato dele no chat, num comprimido
/// que toca o áudio de [chave] e, enquanto toca, mostra a leitura acontecendo.
///
/// [chave] identifica o que se ouve ("introducao:joao", "capitulo:joao.3"): a
/// voz é de app inteiro, então o botão da introdução e o do capítulo mostram
/// o mesmo estado para o mesmo áudio, e ouvir um para o outro. [referencia]
/// nomeia o que terminou no aviso ("João 3"), para o fim da leitura não ser
/// um "Leitura concluída." genérico.
///
/// O botão escuta o fim da própria leitura para fechar o ciclo com a
/// confirmação "Leitura concluída.": parar no meio não é um fim, e não avisa.
class TabernaculoBotaoDeVoz extends StatefulWidget {
  const TabernaculoBotaoDeVoz({
    super.key,
    required this.chave,
    this.referencia,
    this.oQueOuvir,
    this.rotuloSemantico,
    this.mostrarSemRede = true,
  });

  final String chave;
  final String? referencia;

  /// O que se ouve, para o rótulo em repouso dizer "Ouvir o comentário" em
  /// vez de só "Ouvir". Serve onde o botão aparece sozinho, sem um título
  /// acima explicando o áudio: na folha do versículo, com o comentário já
  /// junto do texto, um "Ouvir" solto pareceria ler o versículo.
  final String? oQueOuvir;

  /// Rótulo completo para o leitor de tela quando vários botões iguais
  /// convivem na mesma tela (um por versículo, no capítulo). O texto visível
  /// continua curto; só o Semantics distingue um do outro.
  final String? rotuloSemantico;

  /// Quando falso, sem rede o botão some em vez de virar um aviso. No
  /// capítulo, com um botão por comentário, um aviso em cada versículo
  /// repetiria o mesmo erro dezenas de vezes no meio da leitura.
  final bool mostrarSemRede;

  @override
  State<TabernaculoBotaoDeVoz> createState() => _BotaoDeVozState();
}

class _BotaoDeVozState extends State<TabernaculoBotaoDeVoz> {
  StreamSubscription<String>? _conclusoes;

  // Null enquanto ainda não sabe se o áudio existe: o botão fica escondido
  // até a resposta chegar, nunca mostra um "Ouvir" que falharia ao tocar.
  bool? _disponivel;

  // true só quando a checagem falhou por rede (não por o áudio realmente
  // não existir) — o que muda entre o botão sumir para sempre ou aparecer
  // desabilitado com a dica de tentar de novo. Ver [DisponibilidadeRemota].
  bool _semRede = false;

  @override
  void initState() {
    super.initState();
    _conclusoes = Voz.instancia.conclusoes.listen((chave) {
      if (chave != widget.chave || !mounted) return;
      final referencia = widget.referencia;
      mostrarAviso(
        context,
        referencia == null
            ? 'Leitura concluída'
            : 'Leitura concluída: $referencia',
      );
    });
    _checarDisponibilidade();
  }

  Future<void> _checarDisponibilidade() async {
    // Local e remoto são checados um sem depender do outro: uma exceção de
    // plataforma num (ex: path_provider sem registro em teste de widget) não
    // pode esconder a resposta do outro.
    var offline = false;
    try {
      offline = await AudioOffline.instancia.temOffline(widget.chave);
    } catch (erro, pilha) {
      Registro.erro('Voz: conferir offline de ${widget.chave}', erro, pilha);
    }
    if (offline) {
      if (mounted) {
        setState(() {
          _disponivel = true;
          _semRede = false;
        });
      }
      return;
    }
    var remoto = DisponibilidadeRemota.semRede;
    try {
      remoto = await Voz.instancia.disponibilidadeRemota(widget.chave);
    } catch (erro, pilha) {
      Registro.erro('Voz: conferir remoto de ${widget.chave}', erro, pilha);
    }
    if (mounted) {
      setState(() {
        _disponivel = remoto == DisponibilidadeRemota.existe;
        _semRede = remoto == DisponibilidadeRemota.semRede;
      });
    }
  }

  @override
  void didUpdateWidget(covariant TabernaculoBotaoDeVoz oldWidget) {
    super.didUpdateWidget(oldWidget);
    // O mesmo State pode ser reaproveitado com outra chave (ex: navegação
    // entre capítulos sem remontar o widget) — sem isso o botão continuaria
    // mostrando a disponibilidade do capítulo anterior.
    if (widget.chave != oldWidget.chave) {
      _disponivel = null;
      _semRede = false;
      _checarDisponibilidade();
    }
  }

  @override
  void dispose() {
    _conclusoes?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // O kill switch do admin esconde o botão na hora, sem esperar trocar de
    // tela: sem ouvir a configuração, desligar o Ouvir deixava o botão à
    // vista até a próxima navegação.
    return ListenableBuilder(
      listenable: ConfigAdmin.instancia,
      builder: (context, _) {
        if (!Recursos.ouvirTextos) return const SizedBox.shrink();
        return _conteudo(context);
      },
    );
  }

  Widget _conteudo(BuildContext context) {
    if (_disponivel != true) {
      // Sem rede: o áudio pode existir de verdade, só não deu para checar —
      // aparece desabilitado com uma dica, em vez de sumir como se a leitura
      // em voz não existisse (ver DisponibilidadeRemota em lib/dados/voz.dart).
      return _semRede && widget.mostrarSemRede
          ? _botaoSemRede(context)
          : const SizedBox.shrink();
    }
    final cor = Theme.of(context).colorScheme;
    final tema = Theme.of(context).textTheme;
    return ListenableBuilder(
      listenable: Voz.instancia,
      builder: (context, _) {
        final voz = Voz.instancia;
        // O carregando fica ligado a leitura inteira (só se desliga no fim do
        // play): o preparo é "carregando sem tocar" — sem o !tocando, o
        // tooltip diria "Cancelar o preparo" com o áudio tocando.
        final preparando =
            voz.carregando && !voz.tocando && voz.tocandoChave == widget.chave;
        final ativo = voz.tocando && voz.tocandoChave == widget.chave;
        final pausado = voz.pausado && voz.tocandoChave == widget.chave;
        final repouso = !ativo && !pausado && !preparando;
        final ouvir = _ouvir;
        // A leitura fala como o pregador, não como painel de controle: quem
        // está lendo é uma pessoa, e o aviso completo vai no Semantics (o
        // rótulo visível é curto para caber na pílula em escala 2x).
        final rotulo = ativo
            ? 'O pregador está lendo. Toque para pausar a leitura.'
            : pausado
            ? 'A leitura foi pausada. Toque para retomar.'
            : preparando
            ? 'Preparando a voz de Spurgeon. Toque para cancelar.'
            : widget.rotuloSemantico ?? '$ouvir na voz de Spurgeon';
        final visivel = ativo
            ? 'O pregador está lendo…'
            : pausado
            ? 'Pausado. Toque para retomar.'
            : preparando
            ? 'Preparando a voz…'
            : ouvir;
        // Em repouso, o tooltip e o Semantics logo abaixo dizem a mesma frase,
        // e o tooltip, também exposto ao leitor de tela, a repetia ("Ouvir na
        // voz de Spurgeon Ouvir na voz de Spurgeon"). `excludeFromSemantics`
        // tira só a cópia; para o mouse ele segue valendo. Nos outros estados
        // as frases diferem (o tooltip nomeia a ação, o rótulo explica o
        // estado) e ficam as duas.
        return Tooltip(
          excludeFromSemantics: repouso,
          message: preparando
              ? 'Cancelar o preparo'
              : ativo
              ? 'Pausar a leitura'
              : pausado
              ? 'Retomar a leitura'
              : '$ouvir na voz de Spurgeon',
          // `container`: a pílula é sempre um nó só dela. Sem ele, ela se
          // fundia ao nó do cartão em volta sempre que nenhum outro botão
          // disputava o lugar, e o cartão inteiro virava o botão de ouvir.
          child: Semantics(
            container: true,
            button: true,
            label: rotulo,
            // Um nó de semântica só para a ação da pílula, com o tamanho
            // acompanhando as trocas de estado (retrato que colapsa, botões
            // que chegam, progresso que nasce) em vez de pular. A borda é
            // animada à parte: o anel do metal acende e apaga sem trocar
            // seco. Ativo, o comprimido usa o anel em vez do metal cheio:
            // a pílula do metal cheio sobre o dourado da página empilhava
            // dourado sobre dourado, e o anel reserva o fill para o chip
            // escolhido, que é o alternador de leitura e de mês. A largura
            // do anel é constante (transparente em repouso) para acender
            // sem empurrar o conteúdo.
            child: AnimatedSize(
              duration: duracaoDoMovimento(context, 200),
              curve: Curves.easeOutCubic,
              alignment: Alignment.centerLeft,
              child: AnimatedContainer(
                duration: duracaoDoMovimento(context, 200),
                curve: Curves.easeOutCubic,
                decoration: BoxDecoration(
                  color: cor.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(
                    // O anel acompanha a sessão viva: tocando ou pausada, a
                    // pílula ainda pertence ao metal do tema.
                    color: ativo || pausado
                        ? cor.primary
                        : cor.primary.withValues(alpha: 0),
                    width: 1.5,
                  ),
                ),
                child: Material(
                  color: Colors.transparent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      InkWell(
                        borderRadius: BorderRadius.circular(30),
                        // Durante o preparo o botão continua vivo: o toque cancela
                        // em vez de prender quem tocou o capítulo errado num
                        // relógio de até 90 segundos. Tocando, o toque pausa (o
                        // parar de vez mora no X ao lado); pausada, a pílula é o
                        // próprio retomar: o toque volta à leitura de onde parou
                        // sem recarregar da rede (seek+play).
                        onTap: preparando
                            ? voz.parar
                            : ativo
                            ? () => _pausar(context, voz)
                            : pausado
                            ? () => _retomar(context, voz)
                            : () => _alternar(context, voz),
                        // Sem o mínimo, a pílula preparando (sem retrato e sem os
                        // botões de velocidade e de encerrar) ficava com uns 32 dp
                        // de alvo: só o ícone de 20 e o padding de 12.
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            minHeight: TabernaculoToque.minimo,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(
                              TabernaculoEspacamento.sp6,
                              TabernaculoEspacamento.sp6,
                              TabernaculoEspacamento.sp16,
                              TabernaculoEspacamento.sp6,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                // O retrato é o convite: quem já ouve (ou está
                                // pausado no meio) não precisa do rosto de novo ao
                                // lado do rótulo — a leitura em andamento é ação,
                                // não apresentação, e um sinal a menos deixa o
                                // estado falar mais alto.
                                // O retrato colapsa com fade e largura quando a
                                // leitura começa, e volta do mesmo jeito ao
                                // encerrar: ele é o convite, não o controle.
                                // Depois do colapso ele sai da árvore de vez.
                                AnimatedSize(
                                  duration: duracaoDoMovimento(context, 200),
                                  curve: Curves.easeOutCubic,
                                  alignment: Alignment.centerLeft,
                                  child: TabernaculoTroca(
                                    milissegundos: 200,
                                    deslocamento: Offset.zero,
                                    child: repouso
                                        ? Row(
                                            key: const ValueKey('retrato'),
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              // O mesmo retrato das entradas de
                                              // conversa
                                              // ([TabernaculoRetratoDePersona]):
                                              // aro dourado, e o cabelo, que
                                              // encosta na borda de cima da foto,
                                              // preservado pelo corte alinhado
                                              // ao topo.
                                              TabernaculoRetratoDePersona(
                                                persona: personaSpurgeon,
                                                folga:
                                                    TabernaculoEspacamento.sp4,
                                                decorativo: true,
                                              ),
                                              const SizedBox(
                                                width:
                                                    TabernaculoEspacamento.sp10,
                                              ),
                                            ],
                                          )
                                        : const SizedBox.shrink(
                                            key: ValueKey('sem-retrato'),
                                          ),
                                  ),
                                ),
                                TabernaculoTroca(
                                  milissegundos: 150,
                                  deslocamento: Offset.zero,
                                  child: preparando
                                      ? TabernaculoAmpulhetaAnimada(
                                          key: const ValueKey('preparando'),
                                          tamanho: 20,
                                          cor: cor.primary,
                                        )
                                      : FaIcon(
                                          ativo
                                              ? FontAwesomeIcons.pause
                                              : FontAwesomeIcons.play,
                                          key: ValueKey(
                                            ativo ? 'pausar' : 'ouvir',
                                          ),
                                          size: 20,
                                          color: cor.primary,
                                        ),
                                ),
                                const SizedBox(
                                  width: TabernaculoEspacamento.sp6,
                                ),
                                // Flexible: em escala de texto 2x um rótulo
                                // comprido ("O pregador está lendo…") não
                                // pode estourar a largura da tela. Semantics: o
                                // rótulo completo já vive no Semantics acima, e o
                                // texto visível repetido faria o leitor de tela ler
                                // a frase duas vezes.
                                // Em repouso o rótulo quebra em até duas linhas em
                                // vez de cortar: com fonte grande, "Ouvir o
                                // comentário" virava "Ouvir o co…" e perdia
                                // justamente a palavra que diz o que se ouve.
                                Flexible(
                                  child: ExcludeSemantics(
                                    // O rótulo cruza com fade na troca de estado,
                                    // ancorado à esquerda para a frase nova não
                                    // nascer deslocada. Com fonte grande ele
                                    // segue flexível e cortando como antes.
                                    child: AnimatedSwitcher(
                                      duration: duracaoDoMovimento(
                                        context,
                                        150,
                                      ),
                                      reverseDuration: duracaoDoMovimento(
                                        context,
                                        150,
                                      ),
                                      switchInCurve: Curves.easeOutCubic,
                                      switchOutCurve: Curves.easeOutCubic,
                                      layoutBuilder: (child, anteriores) =>
                                          Stack(
                                            alignment: Alignment.centerLeft,
                                            children: [...anteriores, ?child],
                                          ),
                                      transitionBuilder: (child, animation) =>
                                          FadeTransition(
                                            opacity: animation,
                                            child: child,
                                          ),
                                      // Com a sessão viva, a letra encolhe
                                      // até caber numa linha em vez de
                                      // cortar: "Pausado. Toque para
                                      // retomar." virava "Pausado. Toque
                                      // p…" em pílula estreita ou fonte
                                      // grande, perdendo justamente a
                                      // instrução. Reticências, só sem jeito.
                                      child: repouso
                                          ? Text(
                                              visivel,
                                              key: ValueKey(visivel),
                                              maxLines: 2,
                                              style: tema.labelLarge?.copyWith(
                                                color: cor.onSurfaceVariant,
                                              ),
                                            )
                                          : FittedBox(
                                              key: ValueKey(visivel),
                                              fit: BoxFit.scaleDown,
                                              alignment:
                                                  Alignment.centerLeft,
                                              child: Text(
                                                visivel,
                                                maxLines: 1,
                                                softWrap: false,
                                                style: tema.labelLarge
                                                    ?.copyWith(
                                                      color:
                                                          ativo || pausado
                                                          ? cor.primary
                                                          : cor
                                                                .onSurfaceVariant,
                                                    ),
                                              ),
                                            ),
                                    ),
                                  ),
                                ),
                                if (ativo || pausado)
                                  _BotaoDeVelocidade(voz: voz),
                                // Tocando ou pausada, a sessão precisa de um jeito
                                // de ser encerrada de vez sem trocar de página.
                                if (ativo || pausado)
                                  _BotaoDeEncerrar(voz: voz, pausado: pausado),
                              ],
                            ),
                          ),
                        ),
                      ),
                      // A linha fina de progresso, na borda de baixo da pílula:
                      // quem ouve um capítulo de vinte minutos sabe quanto falta.
                      // Pausada, ela mostra onde a leitura parou. Durante o
                      // preparo ela é indeterminada (o valor é nulo até a duração
                      // chegar): até 90 segundos de espera não podem parecer um
                      // botão morto, e sem a duração não há o que preencher.
                      if (preparando || ativo || pausado)
                        ExcludeSemantics(child: _ProgressoDeLeitura(voz: voz)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  /// Pílula compacta e desabilitada para quando a checagem de disponibilidade
  /// falhou por rede — não porque o áudio confirmadamente não existe. O
  /// toque tenta checar de novo, já que a causa costuma ser passageira.
  /// Mantida visível (e não `SizedBox.shrink`) para não esconder que a voz
  /// existe — a ausência temporária de rede não pode parecer ausência de recurso.
  Widget _botaoSemRede(BuildContext context) {
    final cor = Theme.of(context).colorScheme;
    final tema = Theme.of(context).textTheme;
    // Com [oQueOuvir], o texto visível diz o quê: na folha do versículo não
    // há título acima, e um "Sem conexão" solto não diria do que se trata.
    final visivel = widget.oQueOuvir == null
        ? 'Sem conexão. Toque para tentar'
        : 'Áudio do comentário sem conexão. Toque para tentar';
    // O rótulo do Semantics abaixo já traz a mesma frase do tooltip.
    // A chegada é só fade, uma vez por áudio na sessão: rolar para longe e
    // voltar não repete a entrada no meio da leitura.
    return TabernaculoEntrada(
      chaveDeEntrada: 'voz-sem-rede:${widget.chave}',
      milissegundos: 200,
      deslocamento: 0,
      child: Tooltip(
        excludeFromSemantics: true,
        message: 'Sem conexão para checar o áudio. Toque para tentar de novo.',
        child: Semantics(
          container: true,
          button: true,
          label:
              '${widget.rotuloSemantico ?? '$_ouvir na voz de Spurgeon'}, indisponível sem conexão. Toque para tentar de novo',
          hint: 'Toca para verificar novamente',
          child: Material(
            color: cor.surfaceContainerHighest,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(30),
              side: BorderSide(color: cor.outline.withValues(alpha: 0.35)),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              borderRadius: BorderRadius.circular(30),
              onTap: _checarDisponibilidade,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: TabernaculoToque.minimo,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: TabernaculoEspacamento.sp14,
                    vertical: TabernaculoEspacamento.sp8,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      FaIcon(
                        FontAwesomeIcons.plugCircleXmark,
                        size: 16,
                        color: cor.onSurfaceVariant,
                      ),
                      const SizedBox(width: TabernaculoEspacamento.sp6),
                      Flexible(
                        child: Text(
                          visivel,
                          style: tema.labelMedium?.copyWith(
                            color: cor.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// "Ouvir" ou "Ouvir o comentário", conforme [TabernaculoBotaoDeVoz.oQueOuvir].
  String get _ouvir {
    final oQue = widget.oQueOuvir;
    return oQue == null ? 'Ouvir' : 'Ouvir $oQue';
  }

  Future<void> _alternar(BuildContext context, Voz voz) async {
    // [Voz.alternar] tanto inicia quanto para, conforme o estado atual.
    try {
      await voz.alternar(widget.chave);
    } on VozExcecao catch (erro) {
      if (context.mounted) _avisarErro(context, voz, erro);
    }
  }

  Future<void> _pausar(BuildContext context, Voz voz) async {
    try {
      await voz.pausar();
    } on VozExcecao catch (erro) {
      if (context.mounted) _avisarErro(context, voz, erro);
    }
  }

  Future<void> _retomar(BuildContext context, Voz voz) async {
    try {
      // Pausado tem caminho sem recarregar: seek+play quando a source ainda
      // está carregada (arquivo) ou da cache (TTS em memória).
      final retomou = await voz.retomarDaPausa();
      if (!retomou) {
        await voz.alternar(widget.chave);
      }
    } on VozExcecao catch (erro) {
      if (context.mounted) _avisarErro(context, voz, erro);
    }
  }

  /// O aviso de erro com um "Tentar de novo" à mão: um erro de rede ou de
  /// serviço é momentâneo na maioria das vezes, e sem a ação o usuário teria
  /// de descobrir sozinho que tocar de novo é o caminho.
  void _avisarErro(BuildContext context, Voz voz, VozExcecao erro) {
    mostrarErro(
      context,
      erro.mensagem,
      rotuloDeAcao: 'Tentar de novo',
      aoAgir: () => _alternar(context, voz),
    );
  }
}

/// Fração da leitura decorrida (0,0 a 1,0), ou nulo enquanto a duração total
/// ainda não é conhecida — é o nulo que deixa anel e faixa no modo
/// indeterminado, o que se move é o que se espera.
double? fracaoDeProgresso(Duration agora, Duration? total) =>
    total == null || total.inMilliseconds == 0
    ? null
    : (agora.inMilliseconds / total.inMilliseconds).clamp(0.0, 1.0);

/// "1x", "1,25x", "1,5x", "2x": vírgula decimal, sem zeros à direita.
String rotuloDaVelocidade(double velocidade) =>
    '${velocidade.toString().replaceAll(RegExp(r'\.0$'), '').replaceAll('.', ',')}x';

/// O "1x" da pílula de voz: cada toque passa para a próxima velocidade
/// (1x → 1,25x → 1,5x → 1,75x → 2x → 1x), sem menu a abrir no meio da leitura.
class _BotaoDeVelocidade extends StatelessWidget {
  const _BotaoDeVelocidade({required this.voz});

  final Voz voz;

  @override
  Widget build(BuildContext context) {
    final cor = Theme.of(context).colorScheme;
    final rotulo = rotuloDaVelocidade(voz.velocidade);
    return Padding(
      padding: const EdgeInsetsDirectional.only(
        start: TabernaculoEspacamento.sp6,
      ),
      child: Tooltip(
        message: 'Velocidade da leitura',
        child: Semantics(
          button: true,
          label: 'Velocidade da leitura: $rotulo. Toque para mudar.',
          child: InkWell(
            borderRadius: BorderRadius.circular(30),
            onTap: voz.proximaVelocidade,
            // O mesmo alvo de 48dp de altura do X ao lado.
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minWidth: TabernaculoEspacamento.sp48,
                minHeight: TabernaculoEspacamento.sp48,
              ),
              child: Center(
                child: ExcludeSemantics(
                  child: TabernaculoTroca(
                    milissegundos: 150,
                    deslocamento: Offset.zero,
                    child: Text(
                      rotulo,
                      key: ValueKey(rotulo),
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: cor.primary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// O X da pílula de voz: encerra a sessão de vez sem trocar de página. Sem
/// ele, pausar (ou uma pausa já em curso) vira um beco sem saída — e uma
/// leitura que não se pode fechar é uma gaiola. O X mata a sessão; o corpo da
/// pílula continua pausando ou retomando.
class _BotaoDeEncerrar extends StatelessWidget {
  const _BotaoDeEncerrar({required this.voz, required this.pausado});

  final Voz voz;
  final bool pausado;

  @override
  Widget build(BuildContext context) {
    final cor = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsetsDirectional.only(
        start: TabernaculoEspacamento.sp6,
      ),
      child: Tooltip(
        message: pausado ? 'Encerrar a leitura pausada' : 'Encerrar a leitura',
        child: InkWell(
          borderRadius: BorderRadius.circular(30),
          onTap: voz.parar,
          // Alvo de toque cheio de 48dp: o X encerra uma sessão de leitura de
          // vinte minutos, e um alvo de 26dp no topo da tela pedia mira.
          // O ícone continua pequeno dentro do quadrado centrado.
          child: SizedBox.square(
            dimension: TabernaculoEspacamento.sp48,
            child: Center(
              child: FaIcon(
                FontAwesomeIcons.xmark,
                size: 18,
                color: cor.onSurfaceVariant,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// O indicador "há leitura no ar" na barra de cima: aparece quando a chave
/// desta tela está tocando ou se preparando, para quem rolou para longe do
/// botão ainda poder pausar, retomar, encerrar (ou cancelar o preparo) sem
/// voltar ao topo. A mesma peça na Bíblia, na introdução e em Sobre: uma
/// leitura não pode ficar sem os controles à vista.
class TabernaculoIndicadorDeVozNaBarra extends StatelessWidget {
  const TabernaculoIndicadorDeVozNaBarra({
    super.key,
    this.chave,
    this.casaComChave,
    this.alvo,
  }) : assert(
         chave != null || casaComChave != null,
         'Informe a chave ou o critério de chaves do indicador',
       );

  /// A chave de voz desta tela ("capitulo:joao.3", "introducao:joao"): só o
  /// áudio dela aparece aqui; o de outra tela não rouba a barra.
  final String? chave;

  /// Quando a chave só se conhece ao tocar (um comentário por versículo), o
  /// indicador segue a leitura em curso pelo critério em vez de uma chave fixa.
  final bool Function(String chave)? casaComChave;

  /// O que a leitura está lendo, quando não é o texto do capítulo
  /// ("do comentário"), para os botões e tooltips da barra dizerem o quê
  /// controlam. Nulo mantém os rótulos genéricos das outras telas.
  final String? alvo;

  String get _alvo => alvo == null ? '' : ' $alvo';

  /// Se há leitura desta tela no ar, e portanto controles a mostrar.
  bool get noAr {
    final voz = Voz.instancia;
    final emCurso = voz.tocandoChave;
    return emCurso != null &&
        (voz.tocando || voz.carregando || voz.pausado) &&
        (casaComChave?.call(emCurso) ?? emCurso == chave);
  }

  @override
  Widget build(BuildContext context) {
    final cor = Theme.of(context).colorScheme;
    return ListenableBuilder(
      listenable: Voz.instancia,
      builder: (context, _) {
        final voz = Voz.instancia;
        // Preparando, o indicador mostra o preparo em curso: quem espera
        // ainda pode cancelar. O carregando continua ligado durante a
        // leitura (só se desliga no fim do play), por isso o preparo é
        // "carregando sem tocar".
        final preparando = voz.carregando && !voz.tocando;
        // Pausada de fora, o anel é o retomar: quem rolou para longe da
        // pílula não pode ter de voltar ao topo para continuar a leitura, e
        // um toque que "encerrasse" aqui jogaria fora a posição da pausa.
        final retomar = voz.pausado && !voz.tocando;
        // O indicador entra e sai com largura animada e fade, empurrando os
        // vizinhos da barra aos poucos em vez de fazê-los pular. Dentro, um
        // botão de anel só nos três estados — o que cruza é o ícone, para
        // tooltip e alvo não duplicarem durante a troca.
        return AnimatedSize(
          duration: duracaoDoMovimento(context, 200),
          curve: Curves.easeOutCubic,
          alignment: Alignment.centerRight,
          child: TabernaculoTroca(
            milissegundos: 150,
            deslocamento: Offset.zero,
            child: !noAr
                ? const SizedBox.shrink(key: ValueKey('sem-indicador'))
                : Row(
                    key: const ValueKey('indicador-de-voz'),
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      StreamBuilder<Duration>(
                        stream: voz.posicao,
                        builder: (context, posicao) {
                          final agora = posicao.data ?? Duration.zero;
                          return StreamBuilder<Duration?>(
                            stream: voz.duracao,
                            builder: (context, duracao) {
                              final total = duracao.data;
                              // Sem duração conhecida o anel fica
                              // indeterminado (o CircularProgressIndicator
                              // anima sozinho) — e no preparo ele gira pelo
                              // mesmo motivo: quem rolou para longe ainda vê
                              // o preparo em andamento, não um ícone
                              // congelado. Tocando ou pausada, o anel mostra
                              // quanto falta ou onde a leitura parou.
                              final fracao = preparando
                                  ? null
                                  : fracaoDeProgresso(agora, total);
                              return IconButton(
                                tooltip: preparando
                                    ? 'Cancelar o preparo$_alvo'
                                    : retomar
                                    ? 'Retomar a leitura$_alvo'
                                    : 'Pausar a leitura$_alvo',
                                icon: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    SizedBox(
                                      width: 28,
                                      height: 28,
                                      child: CircularProgressIndicator(
                                        value: fracao,
                                        strokeWidth: 2,
                                        color: cor.primary,
                                        backgroundColor:
                                            cor.surfaceContainerHighest,
                                      ),
                                    ),
                                    TabernaculoTroca(
                                      milissegundos: 150,
                                      deslocamento: Offset.zero,
                                      child: preparando
                                          ? const TabernaculoAmpulhetaAnimada(
                                              key: ValueKey('preparando'),
                                              tamanho: 18,
                                            )
                                          : FaIcon(
                                              retomar
                                                  ? FontAwesomeIcons.circlePlay
                                                  : FontAwesomeIcons
                                                        .circlePause,
                                              key: ValueKey(
                                                retomar ? 'retomar' : 'pausar',
                                              ),
                                              size: 18,
                                            ),
                                    ),
                                  ],
                                ),
                                onPressed: preparando
                                    ? voz.parar
                                    : retomar
                                    ? voz.retomarDaPausa
                                    : voz.pausar,
                              );
                            },
                          );
                        },
                      ),
                      // Tocando, um segundo ícone sem anel encerra de vez —
                      // o mesmo par pausar/parar da pílula, só que aqui
                      // pausar é o anel (a ação mais comum) e parar é o
                      // extra. Ele colapsa em largura ao pausar, em vez de
                      // sumir seco e encolher a barra de uma vez.
                      AnimatedSize(
                        duration: duracaoDoMovimento(context, 200),
                        curve: Curves.easeOutCubic,
                        alignment: Alignment.centerLeft,
                        child: TabernaculoTroca(
                          milissegundos: 150,
                          deslocamento: Offset.zero,
                          child: voz.tocando
                              ? IconButton(
                                  key: const ValueKey('encerrar-na-barra'),
                                  tooltip: 'Encerrar a leitura$_alvo',
                                  icon: const FaIcon(
                                    FontAwesomeIcons.stop,
                                    size: 20,
                                  ),
                                  onPressed: voz.parar,
                                )
                              : const SizedBox.shrink(
                                  key: ValueKey('sem-encerrar-na-barra'),
                                ),
                        ),
                      ),
                    ],
                  ),
          ),
        );
      },
    );
  }
}

/// A ampulheta do preparo: a areia cai (início, meio, fim) e no fim do
/// ciclo ela vira de cabeça para baixo e recomeça. Quem pede menos
/// movimento vê a ampulheta parada no início.
class TabernaculoAmpulhetaAnimada extends StatefulWidget {
  const TabernaculoAmpulhetaAnimada({super.key, this.tamanho = 20, this.cor});

  final double tamanho;
  final Color? cor;

  @override
  State<TabernaculoAmpulhetaAnimada> createState() =>
      _AmpulhetaAnimadaState();
}

class _AmpulhetaAnimadaState extends State<TabernaculoAmpulhetaAnimada>
    with SingleTickerProviderStateMixin {
  late final AnimationController _relogio = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _relogio.stop();
      _relogio.value = 0;
    } else if (!_relogio.isAnimating) {
      _relogio.repeat();
    }
  }

  @override
  void dispose() {
    _relogio.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _relogio,
      builder: (context, _) {
        final t = _relogio.value;
        final icone = t < 0.38
            ? FontAwesomeIcons.hourglassStart
            : t < 0.72
            ? FontAwesomeIcons.hourglassHalf
            : FontAwesomeIcons.hourglassEnd;
        final virada = t < 0.82
            ? 0.0
            : Curves.easeInOut.transform((t - 0.82) / 0.18) * pi;
        return Transform.rotate(
          angle: virada,
          child: FaIcon(icone, size: widget.tamanho, color: widget.cor),
        );
      },
    );
  }
}

/// A linha fina de progresso da leitura: a posição do player sobre a duração
/// total. Só é montada enquanto toca ou prepara; sem player (testes) as
/// streams ficam vazias e nada é desenhado. Enquanto a duração não chega (o
/// preparo, o primeiro instante da leitura) o valor é nulo e a faixa vira a
/// indeterminada animada — o que se move é o que se espera.
class _ProgressoDeLeitura extends StatelessWidget {
  const _ProgressoDeLeitura({required this.voz});

  final Voz voz;

  @override
  Widget build(BuildContext context) {
    final cor = Theme.of(context).colorScheme;
    return StreamBuilder<Duration>(
      stream: voz.posicao,
      builder: (context, posicao) {
        final agora = posicao.data ?? Duration.zero;
        return StreamBuilder<Duration?>(
          stream: voz.duracao,
          builder: (context, duracao) {
            final total = duracao.data;
            // Sem duração conhecida não há o que preencher: a faixa fica
            // indeterminada (o LinearProgressIndicator anima sozinho).
            final fracao = fracaoDeProgresso(agora, total);
            return LinearProgressIndicator(
              value: fracao,
              minHeight: 3,
              color: cor.primary,
              // O trilho na cor da página se destaca do comprimido e deixa o
              // fio dourado de progresso visível em vez de sumir no próprio
              // fundo da pílula.
              backgroundColor: cor.surface,
            );
          },
        );
      },
    );
  }
}
