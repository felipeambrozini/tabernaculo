import 'package:material_ui/material_ui.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';

import '../dados/audio_offline.dart';
import '../dados/estado.dart';
import '../dados/modelos.dart';
import '../dados/nuvem.dart';
import '../dados/revista.dart';
import '../dados/sermoes.dart';
import '../dados/texto_base.dart';
import '../estilo/espacamento.dart';
import '../funcoes/compartilhar_biblioteca.dart';
import '../funcoes/terminar_leitura.dart';
import 'baixar_livro.dart';
import 'cartao_da_linha_do_tempo.dart';
import 'botao.dart';
import 'busca.dart';
import 'cartao_da_obra.dart';
import 'filtro_da_revista.dart';
import 'filtro_por_livro_da_biblia.dart';
import 'linha_do_capitulo.dart';
import 'movimento.dart';

/// O corpo do sumário de um livro: o cartão da obra, o botão de começar ou
/// continuar a leitura e a lista de capítulos.
class TabernaculoSumarioDoLivro extends StatefulWidget {
  const TabernaculoSumarioDoLivro({
    super.key,
    required this.obra,
    required this.capitulos,
  });

  final ObraDaBiblioteca obra;
  final List<CapituloDoLivro> capitulos;

  @override
  State<TabernaculoSumarioDoLivro> createState() => _SumarioDoLivroState();
}

class _SumarioDoLivroState extends State<TabernaculoSumarioDoLivro>
    with SingleTickerProviderStateMixin {
  ObraDaBiblioteca get obra => widget.obra;
  List<CapituloDoLivro> get capitulos => widget.capitulos;

  /// Muda só quando a leitura termina aqui, para a celebração curta do
  /// metal disparar uma vez. Abrir o sumário já concluído não celebra.
  Object? _celebracao;

  /// Slug do livro da Bíblia filtrado no sumário de um livro de sermões, ou
  /// `null` para todos. Mora no estado: abrir um capítulo e voltar mantém o
  /// filtro, como a pessoa deixou.
  String? _livroFiltrado;

  /// Busca e filtros do sumário da revista: título, tema e ano combinam.
  /// Moram no estado pelo mesmo motivo do filtro dos sermões.
  final _buscaDaRevista = TextEditingController();
  String? _temaDaRevista;
  int? _anoDaRevista;

  /// Busca e filtros do sumário de um livro de sermões com metadados, como
  /// os púlpitos: nome ou número, tema e ano, combinando com o livro da
  /// Bíblia de [_livroFiltrado].
  final _buscaDosSermoes = TextEditingController();
  String? _temaDosSermoes;
  int? _anoDosSermoes;

  /// Fade curto da lista quando o filtro troca, como o [TabernaculoTroca]
  /// fazia com a coluna inteira. Começa pronto: abrir o sumário não anima.
  late final _fadeDaLista = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 200),
    value: 1,
  );
  String? _chaveDoFiltroVista;

  /// O recorte filtrado e as contagens dos filtros, calculados uma vez por
  /// combinação de busca e filtros. Sem isto, cada quadro varria os 3.225
  /// sermões do Metropolitano várias vezes para montar a mesma lista.
  List<CapituloDoLivro>? _capitulosDoRecorte;
  String? _chaveDoRecorte;
  List<int> _indicesFiltrados = const [];
  Map<String, int> _contagemPorLivro = const {};
  Map<String, int> _contagemPorTema = const {};
  Map<int, int> _contagemPorAno = const {};
  List<String> _temas = const [];
  List<int> _anos = const [];

  @override
  void dispose() {
    _buscaDaRevista.dispose();
    _buscaDosSermoes.dispose();
    _fadeDaLista.dispose();
    super.dispose();
  }

  String get _chaveDoFiltro =>
      '${_livroFiltrado ?? 'todos'}-${_temaDaRevista ?? 'todos'}-'
      '${_anoDaRevista ?? 'todos'}-${_buscaDaRevista.text}-'
      '${_temaDosSermoes ?? 'todos'}-${_anoDosSermoes ?? 'todos'}-'
      '${_buscaDosSermoes.text}';

  /// Recalcula o recorte só quando os capítulos ou o filtro mudam.
  void _atualizarRecorte() {
    final chave = _chaveDoFiltro;
    if (identical(_capitulosDoRecorte, capitulos) && _chaveDoRecorte == chave) {
      return;
    }
    _capitulosDoRecorte = capitulos;
    _chaveDoRecorte = chave;
    _indicesFiltrados = [
      for (final (indice, capitulo) in capitulos.indexed)
        if ((_sermoesComMetadados
                ? sermaoPassa(
                    capitulo,
                    busca: _buscaDosSermoes.text,
                    tema: _temaDosSermoes,
                    ano: _anoDosSermoes,
                    livroDaBiblia: _livroFiltrado,
                  )
                : _livroFiltrado == null ||
                      livroDoTextoBase(capitulo)?.slug == _livroFiltrado) &&
            (!_ehRevista ||
                textoDaRevistaPassa(
                  capitulo,
                  busca: _buscaDaRevista.text,
                  tema: _temaDaRevista,
                  ano: _anoDaRevista,
                )))
          indice,
    ];
    if (_sermoesComMetadados) {
      _contagemPorLivro = contagemDeSermoesPorLivroDaBiblia(
        capitulos,
        busca: _buscaDosSermoes.text,
        tema: _temaDosSermoes,
        ano: _anoDosSermoes,
      );
      _contagemPorTema = contagemDeSermoesPorTema(
        capitulos,
        busca: _buscaDosSermoes.text,
        ano: _anoDosSermoes,
        livroDaBiblia: _livroFiltrado,
      );
      _contagemPorAno = contagemDeSermoesPorAno(
        capitulos,
        busca: _buscaDosSermoes.text,
        tema: _temaDosSermoes,
        livroDaBiblia: _livroFiltrado,
      );
      _temas = temasDosSermoes(capitulos);
      _anos = anosDosSermoes(capitulos);
    } else if (obra.deSermoes) {
      _contagemPorLivro = contagemPorLivroDaBiblia(capitulos);
    }
    if (_ehRevista) {
      _contagemPorTema = contagemDaRevistaPorTema(
        capitulos,
        busca: _buscaDaRevista.text,
        ano: _anoDaRevista,
      );
      _contagemPorAno = contagemDaRevistaPorAno(
        capitulos,
        busca: _buscaDaRevista.text,
        tema: _temaDaRevista,
      );
      _temas = temasDaRevista(capitulos);
      _anos = anosDaRevista;
    }
  }

  /// Livro de sermões cujos capítulos trazem número, ano ou tema: ganha
  /// busca e filtros além do livro da Bíblia. Sem metadados, como os
  /// livros de sermões de hoje, fica só o filtro pelos 66.
  bool get _sermoesComMetadados =>
      obra.deSermoes && temMetadadosDeSermoes(capitulos);

  bool get _filtrandoSermoes =>
      _buscaDosSermoes.text.isNotEmpty ||
      _temaDosSermoes != null ||
      _anoDosSermoes != null ||
      _livroFiltrado != null;

  void _limparFiltrosDosSermoes() => setState(() {
    _buscaDosSermoes.clear();
    _temaDosSermoes = null;
    _anoDosSermoes = null;
    _livroFiltrado = null;
  });

  /// "Sermão 35 · 1855 · Oração" sob o título, com o que houver de
  /// metadado; sem nenhum, nenhuma linha menor.
  String? _detalheDoSermao(CapituloDoLivro capitulo) {
    final partes = [
      if (capitulo.numero != null) 'Sermão ${capitulo.numero}',
      if (capitulo.ano != null) '${capitulo.ano}',
      if (capitulo.tema != null && capitulo.tema!.isNotEmpty) capitulo.tema!,
    ];
    return partes.isEmpty ? null : partes.join(' · ');
  }

  bool get _ehRevista => obra.secaoEfetiva == SecaoDaBiblioteca.revistas;

  /// "1865 · Oração" sob o título do texto da revista, com o que houver
  /// de metadado; sem nenhum, nenhuma linha menor.
  String? _detalheDaRevista(CapituloDoLivro capitulo) {
    final partes = [
      if (capitulo.ano != null) '${capitulo.ano}',
      if (capitulo.tema != null && capitulo.tema!.isNotEmpty) capitulo.tema!,
    ];
    return partes.isEmpty ? null : partes.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Nuvem.instancia,
      builder: (context, _) => _corpo(context),
    );
  }

  Widget _corpo(BuildContext context) {
    // A revista ainda sem texto ocupa a seção com a capa e o "em
    // preparação", sem busca nem filtros vazios. Quando os textos
    // entrarem, o sumário de sempre assume, com busca e filtros.
    if (capitulos.isEmpty) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(
          TabernaculoEspacamento.sp16,
          TabernaculoEspacamento.sp8,
          TabernaculoEspacamento.sp16,
          TabernaculoEspacamento.sp32,
        ),
        children: [
          TabernaculoCartaoDaObra(
            obra: obra,
            aoAbrir: null,
            capaQueVoa: false,
            aoCompartilhar: null,
          ),
          const SizedBox(height: TabernaculoEspacamento.sp20),
          Text('Em preparação', style: Theme.of(context).textTheme.titleMedium),
        ],
      );
    }
    final estado = EscopoDoEstado.de(context);
    final leitura = estado.leituraDeLivros;
    // O progresso só existe com conta: sem ela, o livro abre sempre no começo
    // e nada do que ficou gravado antes aparece.
    final logado = Nuvem.instancia.logado;
    final posicao = logado ? leitura.posicaoDe(obra.slug) : null;
    final capituloAtual = (posicao?.capitulo ?? 0).clamp(
      0,
      capitulos.length - 1,
    );
    final emLeitura =
        posicao != null || (logado && leitura.quantosLidos(obra.slug) > 0);
    _atualizarRecorte();
    // Filtrar troca a lista com fade curto, como toda troca de conteúdo no
    // mesmo lugar; abrir o sumário não anima.
    if (_chaveDoFiltroVista != null &&
        _chaveDoFiltroVista != _chaveDoFiltro &&
        !MediaQuery.disableAnimationsOf(context)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _fadeDaLista.forward(from: 0);
      });
    }
    _chaveDoFiltroVista = _chaveDoFiltro;

    // CustomScrollView com a lista virtualizada: só as linhas à vista são
    // montadas. Antes era um ListView com uma Column de todos os capítulos,
    // e os 3.225 sermões do Metropolitano travavam a rolagem no PWA.
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            TabernaculoEspacamento.sp16,
            TabernaculoEspacamento.sp8,
            TabernaculoEspacamento.sp16,
            0,
          ),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TabernaculoCelebracao(
                  disparo: _celebracao,
                  child: TabernaculoCartaoDaObra(
                    obra: obra,
                    aoAbrir: null,
                    capaQueVoa: true,
                    aoCompartilhar: () => compartilharBiblioteca(obra),
                  ),
                ),
                const SizedBox(height: TabernaculoEspacamento.sp16),
                // Wrap: em tela estreita ou letra grande, os dois botões descem um
                // para cada linha em vez de estourar.
                // Terminar a leitura recolhe o botão com altura e fade, sem salto.
                TabernaculoAltura(
                  milissegundos: 200,
                  child: Wrap(
                    key: ValueKey('acoes-$emLeitura'),
                    spacing: TabernaculoEspacamento.sp8,
                    runSpacing: TabernaculoEspacamento.sp8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      TabernaculoBotaoPrimario.icon(
                        onPressed: () => context.push(
                          '/biblioteca/${obra.slug}/${capituloAtual + 1}',
                        ),
                        icon: const FaIcon(
                          FontAwesomeIcons.bookOpenReader,
                          size: 16,
                        ),
                        label: Text(
                          posicao == null
                              ? 'Começar a ler'
                              : 'Continuar de onde parei',
                        ),
                      ),
                      // Terminar sem precisar chegar ao último capítulo: quem já leu o
                      // livro em outro lugar, ou quer recomeçar. O mesmo fluxo do botão
                      // do último capítulo, com a mesma confirmação.
                      if (emLeitura)
                        TabernaculoBotaoTerciario.icon(
                          onPressed: () async {
                            // A confirmação mora no fluxo compartilhado; a
                            // celebração só vem depois dela, uma vez.
                            final terminou = await terminarLeituraDoLivro(
                              context,
                              estado,
                              obra,
                            );
                            if (terminou && mounted) {
                              setState(() => _celebracao = Object());
                            }
                          },
                          icon: const FaIcon(
                            FontAwesomeIcons.flagCheckered,
                            size: 16,
                          ),
                          label: const Text('Terminar a leitura'),
                        ),
                    ],
                  ),
                ),
                // Só aparece quando o áudio do livro já está no Storage.
                TabernaculoBaixarLivro(
                  livro: LivroParaBaixar.daBiblioteca(obra, capitulos.length),
                ),
                // A linha do tempo de Spurgeon mora só na Autobiografia, de onde
                // os marcos saem.
                if (obra.slug == 'autobiografia') ...[
                  const SizedBox(height: TabernaculoEspacamento.sp16),
                  TabernaculoCartaoDaLinhaDoTempo(
                    aoAbrir: () => context.push('/biblioteca/linha-do-tempo'),
                  ),
                ],
                const SizedBox(height: TabernaculoEspacamento.sp20),
                if (obra.deSermoes && !_sermoesComMetadados) ...[
                  TabernaculoFiltroPorLivroDaBiblia(
                    contagem: _contagemPorLivro,
                    escolhido: _livroFiltrado,
                    aoEscolher: (slug) => setState(() => _livroFiltrado = slug),
                  ),
                  const SizedBox(height: TabernaculoEspacamento.sp12),
                ],
                if (_sermoesComMetadados) ...[
                  TabernaculoBusca(
                    controller: _buscaDosSermoes,
                    hintText: 'Buscar pelo nome ou número',
                    onChanged: (_) => setState(() {}),
                    aoLimpar: () {
                      _buscaDosSermoes.clear();
                      setState(() {});
                    },
                  ),
                  const SizedBox(height: TabernaculoEspacamento.sp12),
                  Wrap(
                    spacing: TabernaculoEspacamento.sp8,
                    runSpacing: TabernaculoEspacamento.sp8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      TabernaculoFiltroPorLivroDaBiblia(
                        contagem: _contagemPorLivro,
                        escolhido: _livroFiltrado,
                        aoEscolher: (slug) =>
                            setState(() => _livroFiltrado = slug),
                        mostrarLimpar: false,
                      ),
                      TabernaculoFiltroPorTemaEAno(
                        temas: _temas,
                        anos: _anos,
                        contagemPorTema: _contagemPorTema,
                        contagemPorAno: _contagemPorAno,
                        temaEscolhido: _temaDosSermoes,
                        anoEscolhido: _anoDosSermoes,
                        aoEscolherTema: (tema) =>
                            setState(() => _temaDosSermoes = tema),
                        aoEscolherAno: (ano) =>
                            setState(() => _anoDosSermoes = ano),
                        aoLimpar: _limparFiltrosDosSermoes,
                        limparVisivel: _filtrandoSermoes,
                      ),
                    ],
                  ),
                  const SizedBox(height: TabernaculoEspacamento.sp12),
                ],
                if (_ehRevista) ...[
                  TabernaculoBusca(
                    controller: _buscaDaRevista,
                    hintText: 'Buscar pelo título',
                    onChanged: (_) => setState(() {}),
                    aoLimpar: () {
                      _buscaDaRevista.clear();
                      setState(() {});
                    },
                  ),
                  const SizedBox(height: TabernaculoEspacamento.sp12),
                  TabernaculoFiltroPorTemaEAno(
                    temas: _temas,
                    anos: _anos,
                    contagemPorTema: _contagemPorTema,
                    contagemPorAno: _contagemPorAno,
                    temaEscolhido: _temaDaRevista,
                    anoEscolhido: _anoDaRevista,
                    aoEscolherTema: (tema) =>
                        setState(() => _temaDaRevista = tema),
                    aoEscolherAno: (ano) => setState(() => _anoDaRevista = ano),
                    aoLimpar: () => setState(() {
                      _temaDaRevista = null;
                      _anoDaRevista = null;
                    }),
                  ),
                  const SizedBox(height: TabernaculoEspacamento.sp12),
                ],
              ],
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            TabernaculoEspacamento.sp16,
            0,
            TabernaculoEspacamento.sp16,
            TabernaculoEspacamento.sp32,
          ),
          sliver: SliverFadeTransition(
            opacity: CurvedAnimation(
              parent: _fadeDaLista,
              curve: Curves.easeOutCubic,
            ),
            sliver: SliverList.builder(
              itemCount: _indicesFiltrados.length,
              itemBuilder: (context, posicaoNaLista) {
                final indice = _indicesFiltrados[posicaoNaLista];
                final capitulo = capitulos[indice];
                return TabernaculoLinhaDoCapitulo(
                  numero: indice + 1,
                  titulo: capitulo.titulo,
                  detalhe: _ehRevista
                      ? _detalheDaRevista(capitulo)
                      : _sermoesComMetadados
                      ? _detalheDoSermao(capitulo)
                      : null,
                  lido: logado && leitura.foiLido(obra.slug, indice),
                  parouAqui: posicao?.capitulo == indice,
                  aoAbrir: () =>
                      context.push('/biblioteca/${obra.slug}/${indice + 1}'),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}
