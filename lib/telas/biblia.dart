import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';

import '../controladores/biblia_controlador.dart';
import '../controladores/notas_controlador.dart';
import '../dados/aparelho.dart';
import '../dados/canon.dart';
import '../dados/conteudo.dart';
import '../dados/dia_da_leitura.dart';
import '../dados/estado.dart';
import '../dados/modelos.dart';
import '../dados/sons.dart';
import '../dados/voz.dart';
import '../estilo/espacamento.dart';
import '../funcoes/marcar_dia_da_leitura.dart';
import '../widgets/widgets.dart';

/// Leitor da Bíblia. Abre em Gênesis 1 ou onde a leitura parou.
class TelaBiblia extends StatefulWidget {
  const TelaBiblia({
    super.key,
    this.livroInicial,
    this.capituloInicial,
    this.destacar,
    this.dia,
    this.voltarPara,
  });

  final String? livroInicial;
  final int? capituloInicial;

  /// Faixa de versículos a destacar, para quando o cronograma pede
  /// "Salmos 119:1 a 56" e não o capítulo inteiro.
  final (int, int)? destacar;

  /// O dia do cronograma ou do plano de onde a leitura veio, quando veio de
  /// um: chegar ao fim do último capítulo dele marca o dia como lido.
  final DiaDaLeitura? dia;

  /// Ver [TabernaculoAppBar.voltarPara]: a Bíblia aberta por cima (rota `/ler`)
  /// precisa de saída quando o F5 a deixa sozinha na pilha.
  final String? voltarPara;

  @override
  State<TelaBiblia> createState() => _TelaBibliaState();
}

class _TelaBibliaState extends State<TelaBiblia> {
  late final _controller = BibliaControlador(
    livroInicial: widget.livroInicial,
    capituloInicial: widget.capituloInicial,
  );

  /// A reprodução contínua mora no controller; a assinatura mora aqui porque
  /// precisa do ciclo de vida da tela (cancela no dispose) e do context da
  /// rota da frente (ver `aoConcluirAudio`).
  StreamSubscription<String>? _assinaturaConclusoes;

  /// Muda a chave do carregamento para refazer o pedido que falhou.
  int _tentativa = 0;

  /// A página que vira, para os controles (chevrons, teclado, ação
  /// semântica e "Próximo") virarem do mesmo jeito que o deslize.
  final _chaveDaPagina = GlobalKey<TabernaculoPaginaQueViraState>();

  /// O capítulo que estava à vista na última notificação do controller, para
  /// reconhecer a troca de capítulo (que não muda a rota) e mostrar as barras.
  late String _capituloNaTela = '${_controller.livro}/${_controller.capitulo}';

  void _tentarDeNovo() {
    Conteudo.instancia.esquecerFalhas();
    setState(() => _tentativa++);
  }

  /// Os controles de voz da AppBar: o do capítulo à vista e o do comentário.
  TabernaculoIndicadorDeVozNaBarra get _vozDoCapitulo =>
      TabernaculoIndicadorDeVozNaBarra(
        chave: chaveDeCapitulo(_controller.livro, _controller.capitulo),
      );

  static const _vozDoComentario = TabernaculoIndicadorDeVozNaBarra(
    casaComChave: _ehComentario,
    alvo: 'do comentário',
  );

  static bool _ehComentario(String chave) => chave.startsWith('comentario:');

  bool get _vozNaBarra => _vozDoCapitulo.noAr || _vozDoComentario.noAr;

  /// Quem começa a ouvir com as barras escondidas precisa dos controles.
  void _aoMudarVoz() {
    if (_vozNaBarra) EscopoDasBarras.talvezDe(context)?.mostrar();
  }

  void _aoMudarNoController() {
    final atual = '${_controller.livro}/${_controller.capitulo}';
    if (atual == _capituloNaTela) return;
    _capituloNaTela = atual;
    EscopoDasBarras.talvezDe(context)?.mostrar();
  }

  /// Passa de capítulo pelos controles (ação semântica, setas do teclado,
  /// chevrons do rodapé e "Próximo" no fim do texto) e avisa o leitor de
  /// tela: a troca muda a tela inteira, e sem o aviso quem não vê não sabe
  /// se funcionou. O deslize fica de fora, porque o aviso do "Desfazer" já
  /// diz o capítulo que entrou (ver
  /// [BibliaControlador.passarCapituloComDesfazer]).
  void _passar(int passo) {
    if (_controller.proximoCapitulo(passo) == null) return;
    final pagina = _chaveDaPagina.currentState;
    if (pagina == null) {
      _passarSemAnimacao(passo);
    } else {
      pagina.virar(passo, _passarSemAnimacao);
    }
  }

  /// A troca em si, no meio da virada (ou na hora, sem página montada).
  void _passarSemAnimacao(int passo) {
    if (_controller.proximoCapitulo(passo) == null) return;
    _controller.passarCapitulo(context, passo);
    if (!MediaQuery.accessibleNavigationOf(context)) return;
    SemanticsService.sendAnnouncement(
      View.of(context),
      '${_controller.livroAtual.nome} ${_controller.capitulo}',
      Directionality.of(context),
    );
  }

  @override
  void initState() {
    super.initState();
    _controller.addListener(_aoMudarNoController);
    Voz.instancia.addListener(_aoMudarVoz);
    _assinaturaConclusoes = Voz.instancia.conclusoes.listen((chave) {
      if (!mounted) return;
      _controller.aoConcluirAudio(context, chave);
    });
  }

  @override
  void dispose() {
    _assinaturaConclusoes?.cancel();
    _controller.removeListener(_aoMudarNoController);
    Voz.instancia.removeListener(_aoMudarVoz);
    _controller.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Depender do TickerMode aqui é o que acorda este método quando a aba
    // Bíblia volta à frente: o go_router envolve cada aba em Offstage +
    // TickerMode, e a troca de aba liga e desliga o TickerMode.
    _controller.aoChangeDependencies(
      context: context,
      ativa: TickerMode.valuesOf(context).enabled,
      livroInicial: widget.livroInicial,
      capituloInicial: widget.capituloInicial,
      estado: EscopoDoEstado.de(context),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Teclado na web: as setas passam de capítulo e Ctrl+F abre a
    // busca, que antes só existiam como dois chevrons pequenos no rodapé e um
    // ícone na barra. Setas horizontais não rolam uma lista vertical, então não
    // há conflito com a rolagem do capítulo.
    //
    // Envolve a tela inteira, e não só o corpo: o evento de tecla sobe a partir
    // de quem tem o foco, e o foco pode estar num botão da AppBar. Com o
    // atalho só no corpo, a tecla passava por fora dele e nada acontecia. A
    // âncora de foco fica dentro dos atalhos: é nela que a troca de aba põe o
    // foco (ver TabernaculoAncoraDeFoco).
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final cor = Theme.of(context).colorScheme;
        final estado = EscopoDoEstado.de(context);
        final livro = _controller.livro;
        final capitulo = _controller.capitulo;

        return CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.arrowRight): () =>
                _passar(1),
            const SingleActivator(LogicalKeyboardKey.arrowLeft): () =>
                _passar(-1),
            const SingleActivator(LogicalKeyboardKey.keyF, control: true): () =>
                _controller.abrirBusca(context, peloTeclado: true),
            // O mesmo atalho no Mac, onde a busca é Cmd+F.
            const SingleActivator(LogicalKeyboardKey.keyF, meta: true): () =>
                _controller.abrirBusca(context, peloTeclado: true),
          },
          // "Voltar" sai da seleção antes de sair da tela.
          child: TabernaculoAncoraDeFoco(
            child: PopScope(
              canPop: !_controller.selecionando,
              onPopInvokedWithResult: (_, _) => _controller.limparSelecao(),
              child: Scaffold(
                appBar: TabernaculoAppBar(
                  voltarPara: widget.voltarPara,
                  esconderAoRolar: true,
                  title: Tooltip(
                    message: 'Escolher livro e capítulo',
                    child: TabernaculoBotaoTerciario(
                      onPressed: () => _controller.abrirSeletor(context),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Flexible com reticências porque a barra tem duas ações e um
                          // livro de nome longo em celular estreito estouraria a linha.
                          Flexible(
                            child: Text(
                              '${_controller.livroAtual.nome} $capitulo',
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(
                                context,
                              ).appBarTheme.titleTextStyle,
                            ),
                          ),
                          const SizedBox(width: TabernaculoEspacamento.sp8),
                          FaIcon(
                            FontAwesomeIcons.chevronDown,
                            color: cor.primary,
                            size: 20,
                          ),
                        ],
                      ),
                    ),
                  ),
                  actions: [
                    _vozDoCapitulo,
                    // O player do comentário fica acima do texto de cada
                    // versículo e sai da tela ao rolar; mudar a opção ou o
                    // recurso no /admin também o tira da página. O indicador
                    // fica montado sempre: quando nada toca, ele se recolhe;
                    // quando um comentário toca, mantém os controles à vista.
                    _vozDoComentario,
                    TabernaculoBotaoDeBusca(
                      aoBuscar: () => _controller.abrirBusca(context),
                    ),
                    const TabernaculoBotaoDeNotas(
                      origem: OrigemDasNotas.biblia,
                    ),
                    TabernaculoBotaoDeAjustes(estado: estado),
                  ],
                ),
                body: TabernaculoBarrasAoRolar(
                  podeEsconder: () => !_vozNaBarra,
                  child: Focus(
                    autofocus: true,
                    child: TabernaculoLarguraDeLeitura(
                      child: Column(
                        children: [
                          Expanded(
                            // Por fora da carga: a página que entra é a do
                            // capítulo novo, ainda na espera ou não. A alça
                            // fica irmã da página, e não dentro dela:
                            // dentro, deslizaria junto e sairia da borda na
                            // virada (como no leitor de livros).
                            child: Stack(
                              children: [
                                Positioned.fill(
                                  child: TabernaculoPaginaQueVira(
                                    key: _chaveDaPagina,
                                    pagina: '$livro/$capitulo',
                                    temVizinho: (passo) =>
                                        _controller.proximoCapitulo(passo) !=
                                        null,
                                    aoPassar: (passo) =>
                                        _controller.passarCapituloComDesfazer(
                                          context,
                                          passo,
                                        ),
                                    // Deslizar para fora da borda, em
                                    // Gênesis 1 ou em Apocalipse 22, fecha
                                    // a Bíblia como na Biblioteca: som de
                                    // livro fechando e volta à Hoje, sem
                                    // perder o lugar da leitura.
                                    aoPassarDaBorda: (_) {
                                      unawaited(Sons.livroFechando());
                                      GoRouter.of(context).go('/hoje');
                                    },
                                    child: TabernaculoCarregaUmaVez<Capitulo>(
                                      chave: '$livro/$capitulo/$_tentativa',
                                      carregar: () => Conteudo.instancia
                                          .capitulo(livro, capitulo),
                                      construir: (context, snap) =>
                                          _corpoDoCapitulo(
                                            context,
                                            estado,
                                            snap,
                                          ),
                                    ),
                                  ),
                                ),
                                // A alça é um indício de que dá para deslizar, não um
                                // controle: quem desliza usa a tela inteira como alvo.
                                if (aparelhoDeToque)
                                  TabernaculoAlcaDeDeslize(
                                    primeiraVez: !estado.swipeTooltipDispensado,
                                  ),
                              ],
                            ),
                          ),
                          // Ligar ou desligar as setas nas configurações
                          // cresce e recolhe a barra sem empurrar o texto
                          // de uma vez.
                          TabernaculoAltura(
                            milissegundos: 220,
                            alinhamento: Alignment.bottomCenter,
                            child: kIsWeb && estado.setasDoRodape
                                ? TabernaculoBarraDeCapitulo(
                                    key: const ValueKey('barra-de-capitulo'),
                                    podeVoltar:
                                        !(livro == canon.first.slug &&
                                            capitulo == 1),
                                    podeAvancar:
                                        !(livro == canon.last.slug &&
                                            capitulo == canon.last.capitulos),
                                    aoVoltar: () => _passar(-1),
                                    aoAvancar: () => _passar(1),
                                  )
                                : const SizedBox.shrink(
                                    key: ValueKey('sem-barra-de-capitulo'),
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
      },
    );
  }

  /// Com [TelaBiblia.dia], envolve o leitor no vigia do fim: quem rolou até o
  /// fim de um capítulo do dia (ou ficou com ele aberto, se cabe na tela) leu
  /// esse capítulo, e o dia é marcado quando todos os capítulos dele foram
  /// lidos. Sem dia, a leitura segue como sempre, sem vigia nem espera
  /// correndo à toa.
  Widget _comVigiaDoDia(Estado estado, Capitulo capitulo, Widget leitor) {
    final dia = widget.dia;
    if (dia == null) return leitor;
    return TabernaculoVigiaDoFim(
      chave: '${capitulo.livro}.${capitulo.numero}',
      rolagem: _controller.rolagem,
      aoChegarAoFim: () => registrarCapituloLidoDoDia(
        context,
        estado,
        dia,
        capitulo.livro,
        capitulo.numero,
      ),
      child: leitor,
    );
  }

  /// O corpo do capítulo carregado: erro, espera, vazio, ou o leitor.
  /// Extraído do [build] para cada caso ler direto, sem um método de
  /// duzentas linhas.
  Widget _corpoDoCapitulo(
    BuildContext context,
    Estado estado,
    AsyncSnapshot<Capitulo> snap,
  ) {
    if (snap.hasError) {
      return TabernaculoAvisoDeErro(aoTentarDeNovo: _tentarDeNovo);
    }
    if (snap.connectionState != ConnectionState.done) {
      return const TabernaculoEsqueletoDeLeitura();
    }
    final capitulo = snap.data!;
    // Os 66 livros estão completos e a navegação só pede capítulos do canon:
    // capítulo vazio é asset que não carregou (na web, quase sempre a rede).
    if (capitulo.versiculos.isEmpty) {
      return TabernaculoAvisoDeErro(aoTentarDeNovo: _tentarDeNovo);
    }
    // Quem chegou por link, nota ou busca pediu um versículo exato; rolar até
    // ele precisa de um frame depois do capítulo montado.
    _controller.rolarAteOAlvoSePreciso(widget.destacar);
    // Arrastar na horizontal passa de capítulo (ver
    // [TabernaculoPaginaQueVira]). Vale na web também: arrasto
    // com o botão do mouse apertado dispara o mesmo reconhecedor. Só que
    // ninguém descobre isso sem um dedo na tela, e é por isso que os chevrons
    // continuam lá embaixo no computador. Ver [Estado.setasDoRodape].
    final leitor = Semantics(
      // Leitor de tela não faz o arrasto: o mesmo passo vira ação semântica. Só
      // no app: o Flutter não leva essas ações ao navegador, e ali ficam as
      // setas do rodapé, o "Próximo" no fim do texto e a escolha de capítulo.
      // Nas pontas do canon a ação fica de fora: sem vizinho, ela não faria
      // nada, e o leitor de tela anunciando uma ação que falha calada é
      // pior que não tê-la.
      container: true,
      customSemanticsActions: {
        if (_controller.proximoCapitulo(1) != null)
          const CustomSemanticsAction(label: 'Próximo capítulo'): () =>
              _passar(1),
        if (_controller.proximoCapitulo(-1) != null)
          const CustomSemanticsAction(label: 'Capítulo anterior'): () =>
              _passar(-1),
      },
      child: _comVigiaDoDia(
        estado,
        capitulo,
        TabernaculoLeitorDaBiblia(
          capitulo: capitulo,
          rolagem: _controller.rolagem,
          destacar: widget.destacar,
          alvoDeRolagem: widget.destacar?.$1,
          chaveDoAlvoDeRolagem: widget.destacar == null
              ? null
              : _controller.chaveDoAlvoDeRolagem,
          proximo: switch (_controller.proximoCapitulo(1)) {
            (final slug, final numero) => '${livroPorSlug(slug)!.nome} $numero',
            null => null,
          },
          aoAvancar: () => _passar(1),
          aoCarregarComentarios: widget.destacar == null
              ? null
              : () => _controller.rolarAteOAlvo(widget.destacar!.$1),
          selecionados: _controller.selecionados,
          aoAlternarSelecao: _controller.alternarSelecao,
        ),
      ),
    );
    // O texto não é selecionável (SelectionArea): no toque, o toque longo é a
    // entrada do modo de seleção de versículos, e a seleção de palavras
    // brigaria com ele. Copiar vive na folha do versículo e na barra da
    // seleção.
    return Column(
      children: [
        Expanded(child: leitor),
        // A barra nasce e some com altura, deslize curto e fade, em vez de
        // empurrar o capítulo de uma vez ao marcar o primeiro versículo.
        TabernaculoAltura(
          milissegundos: 220,
          alinhamento: Alignment.bottomCenter,
          child: _controller.selecionando
              // Fica com o arrasto que começa nela: virar o capítulo dali
              // apagaria a seleção.
              ? GestureDetector(
                  key: const ValueKey('barra-da-selecao'),
                  onHorizontalDragStart: (_) {},
                  excludeFromSemantics: true,
                  child: TabernaculoBarraDaSelecao(
                    capitulo: capitulo,
                    selecionados: _controller.selecionados,
                    aoFechar: _controller.limparSelecao,
                  ),
                )
              : const SizedBox.shrink(key: ValueKey('sem-selecao')),
        ),
      ],
    );
  }
}
