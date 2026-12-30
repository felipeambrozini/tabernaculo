import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';

import '../controladores/leitor_de_livro_controlador.dart';
import '../controladores/notas_controlador.dart';
import '../dados/aparelho.dart';
import '../dados/estado.dart';
import '../dados/modelos.dart';
import '../dados/nuvem.dart';
import '../dados/sons.dart';
import '../dados/voz.dart';
import '../estilo/espacamento.dart';
import '../funcoes/aviso.dart';
import '../funcoes/compartilhar_biblioteca.dart';
import '../funcoes/dialogos.dart';
import '../funcoes/marcar_dia_da_leitura.dart';
import '../funcoes/terminar_leitura.dart';
import 'alca_de_deslize.dart';
import 'ancora_de_foco.dart';
import 'app_bar.dart';
import 'area_de_selecao.dart';
import 'assinatura_de_spurgeon.dart';
import 'barra_de_capitulo.dart';
import 'barras_ao_rolar.dart';
import 'botao.dart';
import 'botao_de_voz.dart';
import 'filete.dart';
import 'layout_leitura.dart';
import 'marca_de_lido.dart';
import 'movimento.dart';
import 'pagina_que_vira.dart';
import 'paragrafo_de_livro.dart';
import 'vigia_do_fim.dart';

/// Um capítulo aberto do leitor de livros: o texto com os destaques e notas,
/// a troca de capítulo (deslize, setas e teclado) e o fim da leitura.
class TabernaculoCapituloAberto extends StatefulWidget {
  const TabernaculoCapituloAberto({
    super.key,
    required this.chaveDaPagina,
    required this.estado,
    required this.obra,
    required this.capitulos,
    required this.indice,
    this.consulta = false,
    this.paragrafo,
    this.voltarPara,
  });

  /// A chave da [TabernaculoPaginaQueVira]. Vem do pai, que continua na tela
  /// quando o deslize troca de capítulo: este widget é refeito, e a página que
  /// saiu por um lado precisa ser a mesma que entra pelo outro.
  final GlobalKey chaveDaPagina;

  /// Vem do pai porque o `initState` não pode ler o escopo herdado.
  final Estado estado;
  final ObraDaBiblioteca obra;
  final List<CapituloDoLivro> capitulos;
  final int indice;

  /// O capítulo aberto como consulta, pela rota `/consultar` (ver
  /// `LeitorDeLivroControlador.consulta`).
  final bool consulta;

  /// O parágrafo a mostrar ao abrir, a partir de 1; nulo abre no começo. Um
  /// número fora do capítulo (link velho ou digitado) não rola nada.
  final int? paragrafo;

  /// Para onde o voltar leva quando a tela chegou sozinha na pilha (F5 do link
  /// de consulta): o sumário do livro. Empilhada por cima da conversa, o
  /// voltar normal devolve à conversa.
  final String? voltarPara;

  @override
  State<TabernaculoCapituloAberto> createState() => _CapituloAbertoState();
}

class _CapituloAbertoState extends State<TabernaculoCapituloAberto> {
  late final LeitorDeLivroControlador _controlador;

  /// O parágrafo pedido em [TabernaculoCapituloAberto.paragrafo].
  final _chaveDoParagrafo = GlobalKey();
  final _focoDoParagrafo = FocusNode();

  CapituloDoLivro get _capitulo => widget.capitulos[widget.indice];

  /// Índice do último parágrafo quando ele é só a assinatura de Spurgeon, que
  /// aparece como imagem no fim do texto; nulo nos outros capítulos.
  int? get _indiceDaAssinatura {
    final paragrafos = _capitulo.paragrafos;
    return paragrafos.length > 1 && ehAssinaturaDeSpurgeon(paragrafos.last)
        ? paragrafos.length - 1
        : null;
  }

  String get _slug => widget.obra.slug;
  bool get _ehUltimo => widget.indice == widget.capitulos.length - 1;
  String get _chaveDaVoz => chaveDoCapituloDoLivro(_slug, widget.indice + 1);

  /// O controle de voz deste capítulo na AppBar: com ele no ar as barras ficam.
  TabernaculoIndicadorDeVozNaBarra get _vozNaBarra =>
      TabernaculoIndicadorDeVozNaBarra(chave: _chaveDaVoz);

  /// Quem começa a ouvir com as barras escondidas precisa dos controles.
  void _aoMudarVoz() {
    if (_vozNaBarra.noAr) EscopoDasBarras.talvezDe(context)?.mostrar();
  }

  @override
  void initState() {
    super.initState();
    Voz.instancia.addListener(_aoMudarVoz);
    _controlador = LeitorDeLivroControlador(
      estado: widget.estado,
      slug: _slug,
      capitulo: widget.indice,
      consulta: widget.consulta,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _controlador.iniciar();
      final pedido = _chaveDoParagrafo.currentContext;
      if (pedido == null) return;
      Scrollable.ensureVisible(pedido);
      // O foco vai junto: no teclado, o Tab seguiria do topo do capítulo e a
      // página voltaria para lá.
      _focoDoParagrafo.requestFocus();
    });
  }

  @override
  void dispose() {
    Voz.instancia.removeListener(_aoMudarVoz);
    _controlador.dispose();
    _focoDoParagrafo.dispose();
    _pararAVozDoCapitulo();
    super.dispose();
  }

  /// A leitura deste capítulo não continua depois que ele sai da tela: o
  /// botão de parar sai junto, e a regra é não deixar um áudio tocando sem
  /// ele à vista. Vale para toda saída (outro capítulo, sumário, voltar do
  /// sistema, fim do livro), por isso mora no dispose. O observador da voz em
  /// main.dart só vê os push opacos da raiz, e a troca de capítulo é um
  /// pushReplacement dentro da aba. Fica para o fim do quadro porque
  /// `parar()` avisa os ouvintes, e mexer na árvore durante a desmontagem
  /// dela é erro. Áudio de outra tela (o capítulo novo, uma introdução) fica.
  void _pararAVozDoCapitulo() {
    final chave = _chaveDaVoz;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final voz = Voz.instancia;
      if (voz.tocandoChave == chave &&
          (voz.tocando || voz.pausado || voz.carregando)) {
        voz.parar();
      }
    });
  }

  /// Troca de capítulo no lugar da tela atual, para o voltar continuar
  /// levando ao sumário e não ao capítulo anterior. Na consulta do chat,
  /// mantém a rota de consulta: passar de capítulo não pode virar leitura
  /// comum, gravando posição e marcando o capítulo como lido.
  String _rotaDoCapitulo(int indice) =>
      '${widget.consulta ? '/consultar' : '/biblioteca'}/$_slug/${indice + 1}';

  /// O link compartilhado reabre este capítulo, não o sumário nem o último
  /// ponto de leitura de quem recebeu.
  Future<void> _compartilharCapitulo() => compartilharBiblioteca(
    widget.obra,
    numeroCapitulo: widget.indice + 1,
    tituloCapitulo: _capitulo.titulo,
  );

  /// Passa [passo] capítulos (1 ou -1). Antes do primeiro não faz nada; depois
  /// do último, termina a leitura (ver [_terminarLeitura]). Avisa o leitor de
  /// tela do capítulo que entrou: quem troca pela ação semântica não vê a
  /// página virar, e o deslize tem o aviso do próprio capítulo (ver
  /// [_passarDeslizando]).
  void _passar(int passo) {
    final destino = widget.indice + passo;
    if (destino < 0) return;
    if (destino >= widget.capitulos.length) {
      _terminarLeitura();
      return;
    }
    // Guardado antes da troca: o replace abaixo tira este widget da árvore.
    final anunciar = MediaQuery.accessibleNavigationOf(context);
    final view = View.of(context);
    final direcao = Directionality.of(context);
    final titulo = widget.capitulos[destino].titulo;
    final roteador = GoRouter.of(context);
    final rota = _rotaDoCapitulo(destino);
    // A troca em si, no meio da virada: `replace`, e não o
    // `pushReplacement`, para a transição de rota não passar
    // por cima da página que vira (como no deslize). Terminar a leitura,
    // acima, continua sem virar: é confirmação, não capítulo seguinte.
    void trocar(int _) {
      roteador.replace<void>(rota);
      EscopoDasBarras.talvezDe(context)?.mostrar();
      if (anunciar) {
        SemanticsService.sendAnnouncement(view, titulo, direcao);
      }
    }

    final pagina =
        widget.chaveDaPagina.currentState as TabernaculoPaginaQueViraState?;
    if (pagina == null) {
      trocar(passo);
    } else {
      pagina.virar(passo, trocar);
    }
  }

  /// Do último capítulo para a frente: termina o livro, zera a leitura e volta
  /// à estante. Abrir o capítulo 1 aqui marcaria o livro como "em leitura" de
  /// novo (é o `iniciar` do capítulo que grava a posição), desfazendo o
  /// recomeço. Pede confirmação porque zera o progresso, e um deslize
  /// acidental não pode custar os capítulos marcados.
  Future<void> _terminarLeitura() async {
    // Consulta pelo chat: o fim do livro só devolve ao sumário, sem concluir
    // a obra nem apagar o progresso de quem já a estava lendo.
    if (widget.consulta) {
      _voltarAoSumario();
      return;
    }
    // Sem conta não há progresso a encerrar: o fim do livro só devolve ao
    // sumário, sem gravar nada.
    if (!Nuvem.instancia.logado) {
      _voltarAoSumario();
      return;
    }
    final roteador = GoRouter.of(context);
    final terminou = await terminarLeituraDoLivro(
      context,
      widget.estado,
      widget.obra,
      antesDeConcluir: _controlador.encerrar,
    );
    if (terminou) roteador.go('/biblioteca');
  }

  /// Quem chegou ao fim do capítulo leu: marca sozinho, sem aviso, porque o
  /// botão logo abaixo vira "Capítulo lido" à vista e desmarca num toque.
  /// `alternarLido` alterna, então só chama se ainda não estiver marcado.
  Future<void> _marcarLidoAoChegarAoFim() async {
    if (widget.consulta) return;
    if (!Nuvem.instancia.logado) return;
    final leitura = widget.estado.leituraDeLivros;
    if (leitura.foiLido(_slug, widget.indice)) return;
    try {
      await leitura.alternarLido(_slug, widget.indice);
    } catch (_) {
      if (mounted) {
        mostrarErro(context, 'Não foi possível salvar. Tente de novo');
      }
      return;
    }
    if (!mounted) return;
    await marcarDiasDaBibliotecaConcluidos(
      context,
      widget.estado,
      slug: _slug,
      capitulo: widget.indice,
    );
    // Quem enxerga vê o botão mudar; quem usa leitor de tela está com o foco
    // no texto, longe dele, e só saberia voltando lá.
    if (!mounted) return;
    if (MediaQuery.accessibleNavigationOf(context)) {
      SemanticsService.sendAnnouncement(
        View.of(context),
        'Capítulo marcado como lido',
        Directionality.of(context),
      );
    }
  }

  Future<void> _alternarLido() async {
    if (widget.consulta || !Nuvem.instancia.logado) return;
    final leitura = widget.estado.leituraDeLivros;
    final marcar = !leitura.foiLido(_slug, widget.indice);
    try {
      await leitura.alternarLido(_slug, widget.indice);
    } catch (_) {
      if (mounted) {
        mostrarErro(context, 'Não foi possível salvar. Tente de novo');
      }
      return;
    }
    if (!marcar || !mounted) return;
    await marcarDiasDaBibliotecaConcluidos(
      context,
      widget.estado,
      slug: _slug,
      capitulo: widget.indice,
    );
  }

  /// Se há capítulo [passo] adiante (1) ou atrás (-1).
  bool _temVizinho(int passo) {
    final destino = widget.indice + passo;
    return destino >= 0 && destino < widget.capitulos.length;
  }

  /// O deslize passou de capítulo (ver [TabernaculoPaginaQueVira]). Oferece
  /// "Desfazer": o deslize é o único jeito de trocar no toque, e um acidente
  /// não pode custar o lugar.
  void _passarDeslizando(int passo) {
    final estado = widget.estado;
    if (!estado.swipeTooltipDispensado) estado.dispensarSwipeTooltip();
    // A tela atual sai de cena na troca: o aviso e o desfazer usam o que foi
    // pego antes dela.
    final mensageiro = ScaffoldMessenger.of(context);
    final roteador = GoRouter.of(context);
    final rotaDoAnterior = _rotaDoCapitulo(widget.indice);
    final destino = widget.indice + passo;
    // `replace`, e não `pushReplacement`: a mesma tela com outro
    // capítulo, sem a transição de rota por cima da página que vira. Sem rota
    // nova, ninguém traz as barras de volta (ver [ObservadorDasBarras]).
    roteador.replace<void>(_rotaDoCapitulo(destino));
    EscopoDasBarras.talvezDe(context)?.mostrar();
    mostrarAvisoNo(
      mensageiro,
      widget.capitulos[destino].titulo,
      rotuloDeAcao: 'Desfazer',
      aoAgir: () => roteador.pushReplacement(rotaDoAnterior),
    );
  }

  /// O botão "Capítulos" promete o sumário. Empilhado por cima da conversa,
  /// um `pop` devolveria à conversa, então a consulta vai para o sumário de
  /// verdade; o voltar da barra continua levando à conversa.
  void _voltarAoSumario() {
    if (widget.consulta) {
      context.go('/biblioteca/$_slug');
    } else if (context.canPop()) {
      context.pop();
    } else {
      context.go('/biblioteca/$_slug');
    }
  }

  Future<void> _abrirAcoes(int paragrafo) async {
    final leitura = EscopoDoEstado.de(context).leituraDeLivros;
    final destaque = leitura.destaquesDe(_slug, widget.indice)[paragrafo];
    final temNota = destaque != null && destaque.nota.isNotEmpty;
    // Favoritos e notas são pessoais: sem conta a folha tem só o Copiar.
    final logado = Nuvem.instancia.logado;
    final cor = Theme.of(context).colorScheme;
    final mensageiro = ScaffoldMessenger.of(context);

    await showModalBottomSheet<void>(
      context: context,
      sheetAnimationStyle: estiloDoMovimento(context),
      // Em paisagem a alça mais as três ações passam dos 9/16 da tela: a
      // rolagem mantém a última ação alcançável em vez de cortá-la.
      builder: (folha) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            // A ordem de toda folha de ações de texto: Copiar, Compartilhar,
            // Anotar, Favoritar (ver `linha_de_versiculo.dart`); aqui sem
            // Compartilhar, que no parágrafo vem pelo menu da seleção.
            children: [
              ListTile(
                leading: FaIcon(FontAwesomeIcons.copy, color: cor.primary),
                title: const Text('Copiar'),
                onTap: () async {
                  await Clipboard.setData(
                    ClipboardData(text: _capitulo.paragrafos[paragrafo]),
                  );
                  if (folha.mounted) Navigator.pop(folha);
                  mostrarAvisoNo(mensageiro, 'Texto copiado');
                },
              ),
              if (logado)
                ListTile(
                  leading: FaIcon(
                    FontAwesomeIcons.penToSquare,
                    color: cor.primary,
                  ),
                  title: Text(temNota ? 'Editar anotação' : 'Anotar'),
                  onTap: () async {
                    final nota = await editarNota(
                      folha,
                      referencia:
                          '${_capitulo.titulo}, parágrafo ${paragrafo + 1}',
                      notaAtual: destaque?.nota ?? '',
                    );
                    if (nota != null) {
                      await leitura.definirNota(
                        _slug,
                        widget.indice,
                        paragrafo,
                        nota,
                      );
                    }
                    if (folha.mounted) Navigator.pop(folha);
                  },
                ),
              if (logado && !temNota)
                ListTile(
                  // Mesmo nome e ícone da Bíblia e do Devocional: é o mesmo
                  // gesto, e a tela de marcações o lista como favorito.
                  leading: FaIcon(
                    destaque == null
                        ? FontAwesomeIcons.bookmark
                        : FontAwesomeIcons.solidBookmark,
                    color: cor.primary,
                  ),
                  title: Text(
                    destaque == null ? 'Favoritar' : 'Remover dos favoritos',
                  ),
                  onTap: () async {
                    try {
                      await leitura.alternarDestaque(
                        _slug,
                        widget.indice,
                        paragrafo,
                      );
                    } catch (_) {
                      mostrarErroNo(
                        mensageiro,
                        'Não foi possível salvar. Tente de novo',
                      );
                    }
                    if (folha.mounted) Navigator.pop(folha);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final estado = EscopoDoEstado.de(context);
    final leitura = estado.leituraDeLivros;
    final cor = Theme.of(context).colorScheme;
    final tema = Theme.of(context).textTheme;
    final destaques = leitura.destaquesDe(_slug, widget.indice);
    final lido = leitura.foiLido(_slug, widget.indice);
    // Só em celular e tablet o texto vira selecionável (ver
    // [textoSelecionavelNoToque]); no computador, "Copiar" fica na folha do
    // parágrafo. A área de seleção envolve o detector de arrasto, e não o
    // contrário: o reconhecedor mais fundo da árvore ganha a disputa, como na
    // Bíblia.
    Widget comSelecao(Widget filho) => !textoSelecionavelNoToque
        ? filho
        : TabernaculoAreaDeSelecaoComCompartilhar(
            referencia: '${widget.obra.titulo}, ${_capitulo.titulo}',
            link: linkDaBiblioteca(_slug, capitulo: widget.indice + 1),
            child: filho,
          );

    // O voltar do sistema fecha o livro e cai no sumário, sempre: sem
    // isto, aberto pelo "Continuar leitura" da Hoje, o voltar devolvia
    // à Hoje e o livro continuava aberto na aba Biblioteca. Na consulta
    // empurrada por cima da conversa, o voltar continua devolvendo a
    // quem abriu; sozinha na pilha, cai no sumário como o botão da barra.
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (widget.consulta && context.canPop()) {
          context.pop();
        } else {
          context.go('/biblioteca/$_slug');
        }
      },
      child: CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.arrowRight): () =>
              _passar(1),
          const SingleActivator(LogicalKeyboardKey.arrowLeft): () =>
              _passar(-1),
        },
        child: TabernaculoAncoraDeFoco(
          child: Scaffold(
            appBar: TabernaculoAppBar(
              esconderAoRolar: true,
              // Com Capítulos, Notas, Ajustes e a voz, um título longo vira
              // reticências na barra: o tooltip dá o nome inteiro, e o corpo
              // repete o livro acima do capítulo.
              title: Tooltip(
                message: widget.obra.titulo,
                // O leitor de tela já lê o título: sem isto, lia duas vezes.
                excludeFromSemantics: true,
                child: Text(
                  widget.obra.titulo,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              voltarPara: widget.voltarPara,
              actions: [
                // Quem rolou para longe da pílula ainda pausa ou encerra a
                // leitura daqui, como na Bíblia.
                _vozNaBarra,
                IconButton(
                  tooltip: 'Capítulos',
                  icon: const FaIcon(FontAwesomeIcons.listUl),
                  onPressed: _voltarAoSumario,
                ),
                // Favoritos e notas da Biblioteca, como na Bíblia e no
                // Devocional: quem lê um livro não precisa voltar à estante.
                const TabernaculoBotaoDeNotas(
                  origem: OrigemDasNotas.biblioteca,
                ),
                TabernaculoBotaoDeAjustes(estado: estado),
              ],
            ),
            body: TabernaculoBarrasAoRolar(
              podeEsconder: () => !_vozNaBarra.noAr,
              child: TabernaculoLarguraDeLeitura(
                child: Focus(
                  autofocus: true,
                  child: Stack(
                    children: [
                      comSelecao(
                        Semantics(
                          // Leitor de tela não faz o arrasto: o mesmo passo vira
                          // ação semântica (só no app; ver `TelaBiblia`).
                          container: true,
                          label:
                              'Capítulo ${widget.indice + 1} de ${widget.capitulos.length}',
                          customSemanticsActions: {
                            // No último capítulo "próximo" terminaria a leitura, e no
                            // primeiro "anterior" não faria nada: ficam de fora.
                            if (!_ehUltimo)
                              const CustomSemanticsAction(
                                label: 'Próximo capítulo',
                              ): () =>
                                  _passar(1),
                            if (widget.indice > 0)
                              const CustomSemanticsAction(
                                label: 'Capítulo anterior',
                              ): () =>
                                  _passar(-1),
                          },
                          child: TabernaculoPaginaQueVira(
                            key: widget.chaveDaPagina,
                            pagina: widget.indice,
                            temVizinho: _temVizinho,
                            aoPassar: _passarDeslizando,
                            // Deslizar para fora da borda, no primeiro ou no
                            // último capítulo, fecha o livro: som de livro
                            // fechando (só aqui) e volta à Biblioteca, sem
                            // concluir nem zerar a leitura. Terminar continua
                            // no botão e no avançar além do último.
                            aoPassarDaBorda: (_) {
                              unawaited(Sons.livroFechando());
                              GoRouter.of(context).go('/biblioteca');
                            },
                            child: NotificationListener<ScrollEndNotification>(
                              // Cada capítulo com a própria rolagem.
                              key: ValueKey(widget.indice),
                              onNotification: (aviso) {
                                _controlador.guardarPosicao(
                                  folga:
                                      TabernaculoBarrasAoRolar.folgaEscondida(
                                        aviso.context,
                                      ),
                                );
                                return false;
                              },
                              // Chegou ao fim do capítulo: marca como lido.
                              child: TabernaculoVigiaDoFim(
                                chave: widget.indice,
                                rolagem: _controlador.rolagem,
                                aoChegarAoFim: _marcarLidoAoChegarAoFim,
                                child: SingleChildScrollView(
                                  controller: _controlador.rolagem,
                                  padding: const EdgeInsets.fromLTRB(
                                    TabernaculoEspacamento.sp16,
                                    TabernaculoEspacamento.sp8,
                                    TabernaculoEspacamento.sp16,
                                    TabernaculoEspacamento.sp32,
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      // O nome do livro na barra some em
                                      // reticências no celular: aqui ele cabe
                                      // inteiro, quebrando linha se precisar. Um
                                      // nó só para o leitor de tela, livro e
                                      // capítulo, antes do título do capítulo.
                                      Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Expanded(
                                            child: MergeSemantics(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    widget.obra.titulo,
                                                    style: tema.labelMedium,
                                                  ),
                                                  Text(
                                                    'Capítulo ${widget.indice + 1} de ${widget.capitulos.length}',
                                                    style: tema.labelMedium,
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                          IconButton(
                                            tooltip:
                                                'Compartilhar capítulo: ${_capitulo.titulo}',
                                            icon: FaIcon(
                                              FontAwesomeIcons.shareNodes,
                                              color: cor.primary,
                                            ),
                                            onPressed: _compartilharCapitulo,
                                          ),
                                        ],
                                      ),
                                      const SizedBox(
                                        height: TabernaculoEspacamento.sp4,
                                      ),
                                      // Container: sem ele, o leitor de tela
                                      // fundia o título com a pílula de ouvir
                                      // logo abaixo num nó só, como na Bíblia.
                                      Semantics(
                                        container: true,
                                        header: true,
                                        child: Text(
                                          _capitulo.titulo,
                                          style: tema.headlineMedium,
                                        ),
                                      ),
                                      const SizedBox(
                                        height: TabernaculoEspacamento.sp14,
                                      ),
                                      const TabernaculoFilete(),
                                      const SizedBox(
                                        height: TabernaculoEspacamento.sp16,
                                      ),
                                      // Só aparece quando o mp3 do capítulo já foi
                                      // publicado: os livros ganham áudio aos
                                      // poucos, livro a livro.
                                      TabernaculoBotaoDeVoz(
                                        chave: _chaveDaVoz,
                                        referencia:
                                            '${widget.obra.titulo}, ${_capitulo.titulo}',
                                      ),
                                      const SizedBox(
                                        height: TabernaculoEspacamento.sp16,
                                      ),
                                      // Sem conta, o que foi favoritado antes não
                                      // aparece destacado.
                                      ListenableBuilder(
                                        listenable: Nuvem.instancia,
                                        builder: (context, _) {
                                          // A assinatura no fim do texto vira a
                                          // imagem, como nos devocionais; o
                                          // parágrafo continua nos dados, e os
                                          // índices de favorito e nota não mudam.
                                          // Favoritada ou anotada antes, segue
                                          // texto, para a nota ainda abrir.
                                          final logado = Nuvem.instancia.logado;
                                          final assinatura =
                                              _indiceDaAssinatura;
                                          final comoImagem =
                                              assinatura != null &&
                                              !(logado &&
                                                  destaques[assinatura] !=
                                                      null);
                                          return Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              for (final (n, paragrafo)
                                                  in _capitulo
                                                      .paragrafos
                                                      .indexed)
                                                if (!comoImagem ||
                                                    n != assinatura)
                                                  TabernaculoParagrafoDeLivro(
                                                    key:
                                                        n + 1 ==
                                                            widget.paragrafo
                                                        ? _chaveDoParagrafo
                                                        : null,
                                                    foco:
                                                        n + 1 ==
                                                            widget.paragrafo
                                                        ? _focoDoParagrafo
                                                        : null,
                                                    texto: paragrafo,
                                                    destaque: logado
                                                        ? destaques[n]
                                                        : null,
                                                    aoTocar: () =>
                                                        _abrirAcoes(n),
                                                  ),
                                              if (comoImagem) ...[
                                                const SizedBox(
                                                  height: TabernaculoEspacamento
                                                      .sp8,
                                                ),
                                                const SizedBox(
                                                  width: double.infinity,
                                                  child:
                                                      TabernaculoAssinaturaDeSpurgeon(),
                                                ),
                                              ],
                                            ],
                                          );
                                        },
                                      ),
                                      const SizedBox(
                                        height: TabernaculoEspacamento.sp16,
                                      ),
                                      // Quem acaba de ler segue daqui, sem subir a mão
                                      // para a barra nem adivinhar o deslize.
                                      if (!_ehUltimo) ...[
                                        Center(
                                          child: TabernaculoBotaoPrimario.icon(
                                            onPressed: () => _passar(1),
                                            icon: const FaIcon(
                                              FontAwesomeIcons.chevronRight,
                                              size: 16,
                                            ),
                                            label: const Text(
                                              'Próximo capítulo',
                                            ),
                                          ),
                                        ),
                                        const SizedBox(
                                          height: TabernaculoEspacamento.sp8,
                                        ),
                                      ],
                                      // O progresso só existe com conta: sem ela, nem o
                                      // botão de lido nem o de terminar a leitura.
                                      ListenableBuilder(
                                        listenable: Nuvem.instancia,
                                        builder: (context, _) {
                                          if (!Nuvem.instancia.logado ||
                                              widget.consulta) {
                                            return const SizedBox.shrink();
                                          }
                                          return Column(
                                            children: [
                                              if (_ehUltimo) ...[
                                                Center(
                                                  child:
                                                      TabernaculoBotaoPrimario.icon(
                                                        onPressed:
                                                            _terminarLeitura,
                                                        icon: const FaIcon(
                                                          FontAwesomeIcons
                                                              .flagCheckered,
                                                          size: 16,
                                                        ),
                                                        label: const Text(
                                                          'Terminar a leitura',
                                                        ),
                                                      ),
                                                ),
                                                const SizedBox(
                                                  height: TabernaculoEspacamento
                                                      .sp8,
                                                ),
                                              ],
                                              Center(
                                                child:
                                                    TabernaculoBotaoTerciario.icon(
                                                      onPressed: _alternarLido,
                                                      // A chave é do capítulo:
                                                      // abrir um já lido não é
                                                      // marcá-lo.
                                                      icon:
                                                          TabernaculoMarcaDeLido(
                                                            key: ValueKey(
                                                              widget.indice,
                                                            ),
                                                            lido: lido,
                                                          ),
                                                      label: Text(
                                                        lido
                                                            ? 'Capítulo lido'
                                                            : 'Marcar como lido',
                                                      ),
                                                    ),
                                              ),
                                            ],
                                          );
                                        },
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      // A alça é um indício de que dá para deslizar, não um controle.
                      if (aparelhoDeToque)
                        TabernaculoAlcaDeDeslize(
                          primeiraVez: !estado.swipeTooltipDispensado,
                        ),
                    ],
                  ),
                ),
              ),
            ),
            // Como na Bíblia: a barra só existe na web, se a opção das setas
            // estiver ligada (no celular ela nasce desligada).
            bottomNavigationBar: TabernaculoAltura(
              milissegundos: 220,
              alinhamento: Alignment.bottomCenter,
              child: kIsWeb && estado.setasDoRodape
                  ? TabernaculoBarraDeCapitulo(
                      key: const ValueKey('barra-de-capitulo'),
                      podeVoltar: widget.indice > 0,
                      podeAvancar: true,
                      aoVoltar: () => _passar(-1),
                      aoAvancar: () => _passar(1),
                    )
                  : const SizedBox.shrink(
                      key: ValueKey('sem-barra-de-capitulo'),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
