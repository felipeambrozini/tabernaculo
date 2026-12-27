import 'package:material_ui/material_ui.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../controladores/devocional_controlador.dart';
import '../controladores/notas_controlador.dart';
import '../dados/canon.dart';
import '../dados/config_admin.dart';
import '../dados/conteudo.dart';
import '../dados/estado.dart';
import '../dados/leitura_de_livros.dart';
import '../dados/modelos.dart';
import '../dados/nuvem.dart';
import '../dados/recursos.dart';
import '../dados/voz.dart';
import '../estilo/espacamento.dart';
import '../funcoes/datas.dart';
import '../widgets/widgets.dart';

/// As três leituras diárias, na ordem em que aparecem no alternador do topo.
///
/// Manhã e Noite vêm do devocional de mesmo nome; Promessas de Deus é obra
/// separada, e por isso a aba do meio busca em outro asset.
enum Leitura {
  manha('Manhã'),
  promessas('Promessas de Deus'),
  noite('Noite');

  const Leitura(this.rotulo);

  final String rotulo;

  /// O nome completo da leitura, para títulos de cartão: "Devocional da
  /// manhã" em vez do rótulo curto de chip "Manhã". Chips e títulos falam do
  /// mesmo conceito com o mesmo substantivo; a diferença é só a forma.
  String get tituloCompleto => switch (this) {
    Leitura.manha => 'Devocional da manhã',
    Leitura.noite => 'Devocional da noite',
    Leitura.promessas => 'Promessas de Deus',
  };

  FaIconData get icone => switch (this) {
    Leitura.manha => FontAwesomeIcons.sun,
    Leitura.noite => FontAwesomeIcons.moon,
    Leitura.promessas => FontAwesomeIcons.dove,
  };

  /// Manhã e Noite têm período; Promessas não, por ser leitura única do dia.
  Periodo? get periodo => switch (this) {
    Leitura.manha => Periodo.manha,
    Leitura.noite => Periodo.noite,
    Leitura.promessas => null,
  };

  String get capa => this == Leitura.promessas
      ? 'assets/imagens/capa_promessas_de_deus.webp'
      : 'assets/imagens/capa_manha_e_noite.webp';

  static Leitura pelaHora(int hora) =>
      Periodo.pelaHora(hora) == Periodo.manha ? Leitura.manha : Leitura.noite;
}

/// Os livros que dividem Manhã e Noite quando *O Intérprete* está ligado, um
/// bloco expansível para cada, na ordem da tela.
enum LivroDoDevocional {
  manhaENoite('Manhã e Noite', 'manha-e-noite', FontAwesomeIcons.sun),
  interprete('O Intérprete', 'interprete', FontAwesomeIcons.bookOpen);

  const LivroDoDevocional(this.titulo, this.parametro, this.icone);

  final String titulo;

  /// O valor de `?livro=` na URL.
  final String parametro;
  final FaIconData icone;

  /// Nulo para parâmetro ausente ou desconhecido (link digitado errado).
  static LivroDoDevocional? doParametro(String? valor) =>
      values.where((l) => l.parametro == valor).firstOrNull;
}

/// Se a leitura mostra os blocos de [LivroDoDevocional]: só Manhã e Noite, e
/// só com *O Intérprete* ligado no painel. Sem ele a tela é a de sempre.
bool temBlocos(Leitura leitura) =>
    Recursos.interprete && leitura.periodo != null;

/// Se a leitura está ligada no painel admin. Manhã, Noite e Promessas
/// desligam em separado — tirar uma do ar não tira as outras.
bool leituraAtiva(Leitura leitura) => switch (leitura) {
  Leitura.manha => Recursos.devocionalManha,
  Leitura.noite => Recursos.devocionalNoite,
  Leitura.promessas => Recursos.promessas,
};

/// Manhã e Noite e Promessas de Deus, com calendário para escolher a data.
class TelaDevocional extends StatefulWidget {
  const TelaDevocional({
    super.key,
    this.dataInicial,
    this.leituraInicial,
    this.livroInicial,
    this.daBusca = false,
  });

  final DateTime? dataInicial;
  final Leitura? leituraInicial;

  /// O bloco que abre expandido (`?livro=` na URL).
  final LivroDoDevocional? livroInicial;

  /// Aberta por um resultado da busca: em vez de "Voltar para hoje", a tela
  /// oferece voltar aos resultados.
  final bool daBusca;

  @override
  State<TelaDevocional> createState() => _TelaDevocionalState();
}

class _TelaDevocionalState extends State<TelaDevocional> {
  late final _controller = DevocionalControlador(
    dataInicial: widget.dataInicial,
    leituraInicial: widget.leituraInicial,
    livroInicial: widget.livroInicial,
    daBusca: widget.daBusca,
  );

  late final _blocos = {
    for (final livro in LivroDoDevocional.values)
      livro: _blocoAberto(livro == _controller.livro),
  };

  static ExpansibleController _blocoAberto(bool aberto) {
    final controlador = ExpansibleController();
    if (aberto) controlador.expand();
    return controlador;
  }

  /// Muda a chave do carregamento para refazer o pedido que falhou.
  int _tentativa = 0;

  void _tentarDeNovo() {
    Conteudo.instancia.esquecerFalhas();
    setState(() => _tentativa++);
  }

  @override
  void dispose() {
    _controller.dispose();
    for (final bloco in _blocos.values) {
      bloco.dispose();
    }
    super.dispose();
  }

  @override
  void didUpdateWidget(TelaDevocional anterior) {
    super.didUpdateWidget(anterior);
    // Aberta pela busca, quem manda é o controller: não há URL a seguir.
    if (widget.daBusca) return;
    // O go_router chaveia a página de uma rota pelo caminho, sem os
    // parâmetros: ir de /manha a /manha?data=... atualiza o widget no lugar,
    // e o initState não roda de novo. Quem recolhe a data nova da URL é o
    // controller — sem isto, o calendário escrevia a URL mas a tela não mudava.
    final pedido = _controller.atualizarSeMudou(
      dataInicial: widget.dataInicial,
      leituraInicial: widget.leituraInicial,
      livroInicial: widget.livroInicial,
    );
    if (pedido == null) return;
    // Depois do quadro: abrir um bloco avisa o ExpansionTile, que não pode ser
    // redesenhado no meio deste build.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      for (final MapEntry(key: livro, value: bloco) in _blocos.entries) {
        livro == pedido ? bloco.expand() : bloco.collapse();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final estado = EscopoDoEstado.de(context);

    return ListenableBuilder(
      listenable: Listenable.merge([
        _controller,
        ConfigAdmin.instancia,
        // A conta do dono vê os recursos extras, e o login pode chegar depois.
        Nuvem.instancia,
      ]),
      builder: (context, _) {
        final hoje = DateTime.now();
        final ehHoje = _controller.ehHoje(hoje);
        final data = _controller.data;
        final leitura = _controller.leitura;

        // Aberta por um resultado da busca, a tela é uma rota por cima das
        // abas, e não a aba Devocional: as barras ficam fixas, como nas outras
        // rotas empurradas (a leitura de um versículo, a própria busca).
        final escondeAoRolar = !widget.daBusca;

        if (!leituraAtiva(leitura)) {
          final corpo = TabernaculoLarguraDeLeitura(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                TabernaculoEspacamento.sp16,
                TabernaculoEspacamento.sp8,
                TabernaculoEspacamento.sp16,
                TabernaculoEspacamento.sp32,
              ),
              children: [
                TabernaculoAlternadorDeLeitura(
                  atual: leitura,
                  ao: (l) => _controller.irPara(context, l, data),
                ),
                const SizedBox(height: TabernaculoEspacamento.sp16),
                TabernaculoTroca(
                  milissegundos: 150,
                  deslocamento: Offset.zero,
                  child: TabernaculoAvisoVazio(
                    key: ValueKey('desativada-${leitura.name}'),
                    icone: leitura.icone,
                    titulo: leitura.tituloCompleto,
                    detalhe:
                        'Esta leitura está desativada temporariamente. As outras continuam no alternador acima.',
                  ),
                ),
              ],
            ),
          );
          return Scaffold(
            appBar: TabernaculoAppBar(
              esconderAoRolar: escondeAoRolar,
              title: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  ehHoje ? 'Hoje, ${dataLonga(data)}' : dataLonga(data),
                ),
              ),
              actions: [
                const TabernaculoBotaoDeNotas(
                  origem: OrigemDasNotas.devocional,
                ),
                TabernaculoBotaoDeAjustes(estado: estado),
              ],
            ),
            body: escondeAoRolar
                ? TabernaculoBarrasAoRolar(child: corpo)
                : corpo,
          );
        }

        final corpo = TabernaculoLarguraDeLeitura(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              TabernaculoEspacamento.sp16,
              TabernaculoEspacamento.sp8,
              TabernaculoEspacamento.sp16,
              TabernaculoEspacamento.sp32,
            ),
            children: [
              if (widget.daBusca || !ehHoje)
                Padding(
                  padding: const EdgeInsets.only(
                    bottom: TabernaculoEspacamento.sp12,
                  ),
                  child: Center(
                    child: TabernaculoBotaoTerciario.icon(
                      onPressed: widget.daBusca
                          ? () => Navigator.maybePop(context)
                          : () => _controller.irPara(context, leitura, hoje),
                      icon: FaIcon(
                        widget.daBusca
                            ? FontAwesomeIcons.magnifyingGlass
                            : FontAwesomeIcons.calendarCheck,
                        size: 14,
                      ),
                      label: Text(
                        widget.daBusca
                            ? 'Voltar para a busca'
                            : 'Voltar para hoje',
                      ),
                    ),
                  ),
                ),
              TabernaculoAlternadorDeLeitura(
                atual: leitura,
                ao: (l) => _controller.irPara(context, l, data),
              ),
              const SizedBox(height: TabernaculoEspacamento.sp16),
              // Só o conteúdo abaixo dos chips troca, com fade curto: os
              // chips ficam, e o foco de quem tocou neles não se perde. A
              // chave daqui é só com/sem blocos: Manhã e Noite com blocos
              // trocam dentro de cada bloco (ver [_devocional]), para os
              // controladores dos blocos nunca estarem em duas árvores ao
              // mesmo tempo durante o fade.
              TabernaculoTroca(
                milissegundos: 150,
                deslocamento: Offset.zero,
                child: KeyedSubtree(
                  key: ValueKey(
                    temBlocos(leitura)
                        ? 'devocional-com-blocos'
                        : 'devocional-sem-blocos',
                  ),
                  child: temBlocos(leitura)
                      // Uma coluna só, e não dois filhos da lista: rolar um
                      // bloco longo não pode desmontar o outro.
                      ? Column(
                          children: [
                            for (final (indice, livro)
                                in LivroDoDevocional.values.indexed)
                              TabernaculoEntrada(
                                chaveDeEntrada:
                                    'devocional-bloco-${livro.name}',
                                indice: indice,
                                child: TabernaculoSecaoExpansivel(
                                  icone: livro.icone,
                                  titulo: livro.titulo,
                                  controlador: _blocos[livro],
                                  aoMudar: (_) => _controller.aoMudarBloco(
                                    context,
                                    livro,
                                    abertos: [
                                      for (final MapEntry(:key, :value)
                                          in _blocos.entries)
                                        if (value.isExpanded) key,
                                    ],
                                  ),
                                  children: [
                                    switch (livro) {
                                      LivroDoDevocional.manhaENoite =>
                                        _devocional(),
                                      LivroDoDevocional.interprete =>
                                        _interprete(),
                                    },
                                  ],
                                ),
                              ),
                          ],
                        )
                      : _devocional(),
                ),
              ),
            ],
          ),
        );
        return Scaffold(
          appBar: TabernaculoAppBar(
            esconderAoRolar: escondeAoRolar,
            title: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                ehHoje ? 'Hoje, ${dataLonga(data)}' : dataLonga(data),
              ),
            ),
            actions: [
              TabernaculoBotaoDeBusca(
                aoBuscar: () => _controller.abrirBusca(context),
              ),
              const TabernaculoBotaoDeNotas(origem: OrigemDasNotas.devocional),
              // Sem menu de uma opção só: com a volta para hoje no banner, a
              // única ação do canto é escolher a data, e ela vai direto.
              TabernaculoBotaoDeData(
                aoEscolher: () => _controller.escolherData(context),
              ),
              TabernaculoBotaoDeAjustes(estado: estado),
            ],
          ),
          body: escondeAoRolar ? TabernaculoBarrasAoRolar(child: corpo) : corpo,
        );
      },
    );
  }

  /// *Manhã e Noite* ou Promessas de Deus, conforme a leitura do alternador.
  Widget _devocional() {
    final data = _controller.data;
    final leitura = _controller.leitura;
    return TabernaculoTroca(
      milissegundos: 150,
      deslocamento: Offset.zero,
      child: KeyedSubtree(
        key: ValueKey(
          'devocional-${leitura.name}-${data.year}-${data.month}-${data.day}',
        ),
        child: TabernaculoCarregaUmaVez<Devocional?>(
          chave: '${leitura.name}/${data.month}/${data.day}/$_tentativa',
          carregar: _controller.carregar,
          construir: (context, snap) {
            if (snap.hasError) {
              return Padding(
                padding: const EdgeInsets.all(TabernaculoEspacamento.sp32),
                child: TabernaculoAvisoDeErro(aoTentarDeNovo: _tentarDeNovo),
              );
            }
            if (snap.connectionState != ConnectionState.done) {
              // Bloco principal de leitura: a candeia, não o anel.
              return const Padding(
                padding: EdgeInsets.all(TabernaculoEspacamento.sp32),
                child: Center(child: TabernaculoCandeia()),
              );
            }
            final dev = snap.data;
            if (dev == null) {
              // Os três corpora cobrem 366/366 dias (verificado pelos
              // testes de conteúdo) e falha de carga já virou o hasError
              // acima. Chegar aqui é asset corrompido ou incompleto:
              // falha de conteúdo, não dia vazio.
              return Padding(
                padding: const EdgeInsets.all(TabernaculoEspacamento.sp32),
                child: TabernaculoAvisoDeErro(aoTentarDeNovo: _tentarDeNovo),
              );
            }
            final referencias = [
              dev.referencia,
              for (final (referencia, _) in dev.outrosVersiculos) referencia,
            ].join(', ');
            final livros = livrosDaReferencia(referencias);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final (indice, livro) in livros.indexed)
                  TabernaculoEntrada(
                    chaveDeEntrada:
                        'devocional-${leitura.name}-abertura-${livro.slug}',
                    indice: indice,
                    // Parallax leve só no cabeçalho com a capa; o texto da
                    // leitura não se mexe.
                    child: TabernaculoParallax(
                      fator: 0.12,
                      teto: 14,
                      child: TabernaculoAberturaDeLivro(slug: livro.slug),
                    ),
                  ),
                TabernaculoEntrada(
                  chaveDeEntrada: 'devocional-${leitura.name}-cartao',
                  indice: livros.length,
                  child: TabernaculoCartaoDeLeitura(
                    titulo: dev.titulo.isNotEmpty
                        ? dev.titulo
                        : '${leitura.tituloCompleto}, ${dataLonga(data)}',
                    nomeDaLeitura: leitura.tituloCompleto,
                    data: data,
                    dev: dev,
                    texto: dev.texto,
                    capa: leitura.capa,
                    // A chave leva a leitura junto: Manhã e Noite do mesmo
                    // dia são leituras diferentes, e a cache não pode
                    // confundi-las numa só.
                    vozChave: chaveDeDevocional(
                      leitura.name,
                      data.day,
                      data.month,
                    ),
                    vozReferencia: dev.referencia.isNotEmpty
                        ? dev.referencia
                        : leitura.rotulo,
                    link: _controller.linkDaLeitura(),
                    slugDeNota: slugDoDevocional(leitura.name),
                    diaDeNota: diaDoDevocional(data),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _interprete() {
    final data = _controller.data;
    final leitura = _controller.leitura;
    const livro = LivroDoDevocional.interprete;
    return TabernaculoTroca(
      milissegundos: 150,
      deslocamento: Offset.zero,
      child: KeyedSubtree(
        key: ValueKey(
          'interprete-${leitura.name}-${data.year}-${data.month}-${data.day}',
        ),
        child: TabernaculoCarregaUmaVez<LeituraDoInterprete?>(
          chave:
              '${livro.name}/${leitura.name}/${data.month}/${data.day}/$_tentativa',
          carregar: () => Conteudo.instancia.interprete(data, leitura.periodo!),
          construir: (context, snap) {
            if (snap.connectionState != ConnectionState.done) {
              // Bloco principal de leitura: a candeia, não o anel.
              return const Padding(
                padding: EdgeInsets.all(TabernaculoEspacamento.sp32),
                child: Center(child: TabernaculoCandeia()),
              );
            }
            final texto = snap.data;
            if (texto == null) {
              return Padding(
                padding: const EdgeInsets.all(TabernaculoEspacamento.sp32),
                child: TabernaculoAvisoDeErro(aoTentarDeNovo: _tentarDeNovo),
              );
            }
            final livros = livrosDaReferencia(texto.referencia);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final (indice, livroDaBiblia) in livros.indexed)
                  TabernaculoEntrada(
                    chaveDeEntrada:
                        'interprete-${leitura.name}-abertura-${livroDaBiblia.slug}',
                    indice: indice,
                    child: TabernaculoParallax(
                      fator: 0.12,
                      teto: 14,
                      child: TabernaculoAberturaDeLivro(
                        slug: livroDaBiblia.slug,
                      ),
                    ),
                  ),
                TabernaculoEntrada(
                  chaveDeEntrada: 'interprete-${leitura.name}-cartao',
                  indice: livros.length,
                  child: TabernaculoCartaoDoInterprete(
                    leitura: texto,
                    nomeDaLeitura:
                        '${livro.titulo}, ${leitura.rotulo.toLowerCase()}',
                    data: data,
                    vozChave: chaveDeDevocional(
                      'interprete_${leitura.name}',
                      data.day,
                      data.month,
                    ),
                    link: _controller.linkDaLeitura(livro: livro),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
