import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';

import '../controladores/notas_controlador.dart';
import '../dados/biblioteca.dart';
import '../dados/config_admin.dart';
import '../dados/conteudo.dart';
import '../dados/estado.dart';
import '../dados/modelos.dart';
import '../dados/recursos.dart';
import '../dados/temas_da_biblioteca.dart';
import '../dados/planos.dart';
import '../estilo/espacamento.dart';
import '../funcoes/compartilhar_biblioteca.dart';
import '../widgets/widgets.dart';
import 'busca.dart';

/// A aba Biblioteca: a estante com os livros de Spurgeon que o app traz,
/// com a busca no texto na barra de cima, a busca no topo da lista, o
/// filtro por tema ao lado dela só na seção Livros e os planos próprios.
///
/// Com a Biblioteca dividida (ver `Recursos.bibliotecaDividida`, aberta a
/// todos), a estante ganha as abas Livros e Sermões antes de Meus planos;
/// a aba Revistas e os dois púlpitos só aparecem nos recursos extras, para
/// a conta do dono. Sem a dividida, é a Biblioteca de sempre.
class TelaBiblioteca extends StatefulWidget {
  const TelaBiblioteca({super.key});

  @override
  State<TelaBiblioteca> createState() => _TelaBibliotecaState();
}

class _TelaBibliotecaState extends State<TelaBiblioteca> {
  TemaDaBiblioteca? _tema;

  /// O texto da busca na estante: filtra a lista de livros enquanto se digita,
  /// junto do tema escolhido.
  final _busca = TextEditingController();

  /// O termo já aplicado à estante. Digitar agenda a aplicação para um
  /// instante depois da última tecla (debounce): refiltrar e redesenhar a
  /// lista a cada letra disputa o quadro com o teclado, e o termo do meio
  /// não interessa a ninguém. O campo mostra o texto na hora; só o filtro
  /// espera.
  String _termoAplicado = '';
  Timer? _debounceDaBusca;

  String get _termo => _termoAplicado;

  void _aoDigitarNaEstante() {
    _debounceDaBusca?.cancel();
    _debounceDaBusca = Timer(const Duration(milliseconds: 250), () {
      if (mounted) setState(() => _termoAplicado = _busca.text.trim());
    });
  }

  /// Se a aba estava à frente no `didChangeDependencies` anterior: o shell
  /// mantém a aba viva (Offstage + TickerMode), e a volta para a Biblioteca
  /// precisa começar sem filtro, como uma abertura nova.
  bool _ativaAnterior = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // O go_router desliga o TickerMode da aba escondida e liga ao voltar;
    // a troca de aba acorda este método.
    final ativa = TickerMode.valuesOf(context).enabled;
    if (ativa && !_ativaAnterior) _limparFiltros();
    _ativaAnterior = ativa;
  }

  void _limparFiltros() {
    _tema = null;
    _debounceDaBusca?.cancel();
    _termoAplicado = '';
    _busca.clear();
  }

  /// Uma aba da Biblioteca, na largura natural do rótulo: é o respiro igual
  /// dos dois lados, na [TabBar], que dá o mesmo espaço entre as seções.
  Tab _aba(String rotulo) => Tab(text: rotulo);

  @override
  void dispose() {
    _debounceDaBusca?.cancel();
    _busca.dispose();
    super.dispose();
  }

  /// A estante de uma [secao] da Biblioteca dividida, ou a de sempre com
  /// [secao] nula. A revista e os púlpitos só entram nos recursos extras:
  /// para o público a dividida é Livros e Sermões das obras já traduzidas.
  Widget _estante(BuildContext context, SecaoDaBiblioteca? secao) {
    // O filtro por tema é da seção Livros (ou da estante única, sem a
    // dividida) e fica ao lado da busca dela, não com os botões da barra
    // da Biblioteca: nas outras seções ele não aparece nem filtra a
    // lista, mesmo com um tema escolhido em Livros.
    final comFiltro = secao == null || secao == SecaoDaBiblioteca.livros;
    final tema = comFiltro ? _tema : null;
    final termo = _termo;
    // A busca procura no título sem acento e sem caixa, como a dos livros da
    // Bíblia, e dentro do tema escolhido.
    final alvo = Conteudo.normalizar(termo);
    final daSecao = [
      for (final obra in [
        ...obrasDaBiblioteca,
        if (secao != null && Recursos.recursosExtras) obraDaRevista,
        if (secao != null && Recursos.recursosExtras) ...obrasDosPulpitos,
      ])
        if (secao == null || obra.secaoEfetiva == secao) obra,
    ];
    final doTema = [
      for (final obra in daSecao)
        if (tema == null || temaDaObra[obra.slug] == tema) obra,
    ];
    final obras = [
      for (final obra in doTema)
        if (alvo.isEmpty || Conteudo.normalizar(obra.titulo).contains(alvo))
          obra,
    ];
    final semResultados = obras.isEmpty && termo.isNotEmpty;
    // A primeira linha da lista diz o tema escolhido, quando há um.
    final cabeca = tema != null ? 1 : 0;
    // Lista vertical ou blocos: uma escolha só, guardada no Estado,
    // valendo em Livros, Revistas e Sermões.
    final estado = EscopoDoEstado.de(context);
    final emBlocos = estado.bibliotecaEmBlocos;
    final nomeDaBusca = switch (secao) {
      SecaoDaBiblioteca.revistas => 'Buscar revista',
      SecaoDaBiblioteca.sermoes => 'Buscar sermão',
      _ => 'Buscar livro',
    };

    return TabernaculoLarguraDeLeitura(
      child: Column(
        children: [
          // A busca fica logo acima da estante; o filtro entra um instante
          // depois da última tecla (ver [_aoDigitarNaEstante]). Em Livros, o
          // funil do tema fica ao lado dela.
          Padding(
            padding: const EdgeInsets.fromLTRB(
              TabernaculoEspacamento.sp16,
              TabernaculoEspacamento.sp12,
              TabernaculoEspacamento.sp16,
              TabernaculoEspacamento.sp4,
            ),
            child: Row(
              children: [
                Expanded(
                  child: TabernaculoBusca(
                    controller: _busca,
                    hintText: nomeDaBusca,
                    onChanged: (_) => _aoDigitarNaEstante(),
                    aoLimpar: () {
                      _debounceDaBusca?.cancel();
                      _busca.clear();
                      setState(() => _termoAplicado = '');
                    },
                  ),
                ),
                if (comFiltro) ...[
                  const SizedBox(width: TabernaculoEspacamento.sp4),
                  TabernaculoBotaoDeTema(
                    tema: tema,
                    aoEscolher: (t) => setState(() => _tema = t),
                  ),
                ],
              ],
            ),
          ),
          Expanded(
            // A estante que zera na busca (e a que volta) troca com fade;
            // digitar com resultados não refaz a lista nem repete a cascata.
            child: TabernaculoTroca(
              milissegundos: 180,
              child: emBlocos && obras.isNotEmpty
                  ? _gradeDeBlocos(context, obras, tema, doTema.length)
                  : ListView.separated(
                  key: ValueKey(
                    '${secao?.name ?? 'todas'}-'
                    '${semResultados ? 'estante-vazia' : 'estante-lista'}',
                  ),
                  padding: const EdgeInsets.fromLTRB(
                    TabernaculoEspacamento.sp16,
                    TabernaculoEspacamento.sp8,
                    TabernaculoEspacamento.sp16,
                    TabernaculoEspacamento.sp32,
                  ),
                  itemCount: obras.length + cabeca + (semResultados ? 1 : 0),
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: TabernaculoEspacamento.sp12),
                  itemBuilder: (context, indice) {
                    if (tema != null && indice == 0) {
                      return TabernaculoTemaEscolhido(
                        tema: tema,
                        // O total do tema, não o que sobrou da busca: a linha é
                        // uma região viva, e a contagem filtrada a faria
                        // reanunciar a cada tecla digitada.
                        quantos: doTema.length,
                        aoVerTodos: () => setState(() => _tema = null),
                      );
                    }
                    if (semResultados && indice == cabeca) {
                      // A busca que zera a estante precisa ser ouvida por quem
                      // digita, mas o rótulo é fixo: com o termo dentro dele, a
                      // região viva repetiria a frase a cada letra.
                      return Semantics(
                        liveRegion: true,
                        label: 'Nenhum livro encontrado',
                        excludeSemantics: true,
                        child: Text(
                          tema == null
                              ? 'Nenhum livro com "$termo"'
                              : 'Nenhum livro com "$termo" em ${tema.nome}',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      );
                    }
                    final posicao = indice - cabeca;
                    final obra = obras[posicao];
                    // Obra sem capítulos declarados ocupa a seção sem
                    // abrir sumário nem compartilhar link que não existe. A
                    // revista e os púlpitos abrem pelo original em inglês,
                    // só nesta estante dividida.
                    final semTexto = obra.totalDeCapitulos == 0;
                    // Cascata só na primeira aparição de cada cartão, com o
                    // atraso limitado à primeira tela: voltar, rolar, filtrar e
                    // buscar não repetem.
                    return TabernaculoEntrada(
                      chaveDeEntrada: 'biblioteca-${obra.slug}',
                      indice: posicao > 6 ? 0 : posicao,
                      child: TabernaculoCartaoDaObra(
                        obra: obra,
                        capaQueVoa: !semTexto,
                        aoAbrir: semTexto
                            ? null
                            : () => context.push('/biblioteca/${obra.slug}'),
                        aoCompartilhar: semTexto
                            ? null
                            : () => compartilharBiblioteca(obra),
                      ),
                    );
                  },
                ),
            ),
          ),
        ],
      ),
    );
  }

  /// A estante em blocos: grade de capas, duas colunas no celular e mais
  /// em tela larga, com a cabeça do tema acima quando há um escolhido.
  Widget _gradeDeBlocos(
    BuildContext context,
    List<ObraDaBiblioteca> obras,
    TemaDaBiblioteca? tema,
    int quantosDoTema,
  ) {
    final grade = GridView.builder(
      key: const ValueKey('estante-blocos'),
      padding: const EdgeInsets.fromLTRB(
        TabernaculoEspacamento.sp16,
        TabernaculoEspacamento.sp8,
        TabernaculoEspacamento.sp16,
        TabernaculoEspacamento.sp32,
      ),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 240,
        mainAxisExtent: 340,
        mainAxisSpacing: TabernaculoEspacamento.sp12,
        crossAxisSpacing: TabernaculoEspacamento.sp12,
      ),
      itemCount: obras.length,
      itemBuilder: (context, posicao) {
        final obra = obras[posicao];
        final semTexto = obra.totalDeCapitulos == 0;
        return TabernaculoEntrada(
          chaveDeEntrada: 'biblioteca-${obra.slug}',
          indice: posicao > 6 ? 0 : posicao,
          child: TabernaculoCartaoDaObra(
            obra: obra,
            emBlocos: true,
            capaQueVoa: !semTexto,
            aoAbrir: semTexto
                ? null
                : () => context.push('/biblioteca/${obra.slug}'),
            aoCompartilhar: semTexto
                ? null
                : () => compartilharBiblioteca(obra),
          ),
        );
      },
    );
    if (tema == null) return grade;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            TabernaculoEspacamento.sp16,
            TabernaculoEspacamento.sp8,
            TabernaculoEspacamento.sp16,
            0,
          ),
          child: TabernaculoTemaEscolhido(
            tema: tema,
            quantos: quantosDoTema,
            aoVerTodos: () => setState(() => _tema = null),
          ),
        ),
        Expanded(child: grade),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final estado = EscopoDoEstado.de(context);
    final emBlocos = estado.bibliotecaEmBlocos;

    return ListenableBuilder(
      listenable: ConfigAdmin.instancia,
      builder: (context, _) {
        final dividida = Recursos.bibliotecaDividida;
        final extras = Recursos.recursosExtras;
        return DefaultTabController(
          // Trocar de desenho recomeça na primeira aba, sem índice herdado
          // de um número de abas diferente.
          key: ValueKey((dividida, extras)),
          length: dividida ? (extras ? 4 : 3) : 2,
          animationDuration: duracaoDoMovimento(context, 220),
          child: Scaffold(
            appBar: TabernaculoAppBar(
              esconderAoRolar: true,
              // Com conta são três ações, e num celular estreito o título
              // não cabe inteiro: encolhe, como o do Devocional.
              title: const FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text('Biblioteca'),
              ),
              actions: [
                // Lista ou blocos mora no topo, ao lado da lupa, e vale
                // para todas as seções da Biblioteca: na linha da busca
                // da estante ele parecia valer só para aquela seção.
                IconButton(
                  tooltip: emBlocos ? 'Ver em lista' : 'Ver em blocos',
                  icon: FaIcon(
                    emBlocos
                        ? FontAwesomeIcons.listUl
                        : FontAwesomeIcons.tableCellsLarge,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  onPressed: () =>
                      estado.definirBibliotecaEmBlocos(!emBlocos),
                ),
                if (Recursos.biblioteca) ...[
                  // Procura no texto dos livros; o campo da estante, no
                  // título.
                  TabernaculoBotaoDeBusca(
                    aoBuscar: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            const TelaBusca(abaInicial: AbaDaBusca.biblioteca),
                      ),
                    ),
                  ),
                ],
                const TabernaculoBotaoDeNotas(
                  origem: OrigemDasNotas.biblioteca,
                ),
                TabernaculoBotaoDeAjustes(estado: estado),
              ],
              bottom: Recursos.biblioteca
                  ? TabBar(
                      // Rolável, com cada aba na largura do rótulo e o mesmo
                      // respiro dos dois lados: o espaço entre uma seção e
                      // outra é sempre igual, sem depender do tamanho do
                      // nome. Quando o conjunto passa da largura da tela,
                      // rola na horizontal em vez de cortar "Meus planos";
                      // quando cabe, fica centrado.
                      isScrollable: true,
                      tabAlignment: TabAlignment.center,
                      labelPadding: const EdgeInsets.symmetric(
                        horizontal: TabernaculoEspacamento.sp16,
                      ),
                      tabs: [
                        _aba('Livros'),
                        if (dividida && extras) _aba('Revistas'),
                        if (dividida) _aba('Sermões'),
                        _aba('Meus planos'),
                      ],
                    )
                  : null,
            ),
            body: TabernaculoBarrasAoRolar(
              child: !Recursos.biblioteca
                  ? const TabernaculoAvisoVazio(
                      icone: FontAwesomeIcons.bookBookmark,
                      titulo: 'Biblioteca desativada',
                      detalhe: 'A Biblioteca está desativada temporariamente',
                    )
                  : TabBarView(
                      children: [
                        _estante(
                          context,
                          dividida ? SecaoDaBiblioteca.livros : null,
                        ),
                        if (dividida && extras)
                          _estante(context, SecaoDaBiblioteca.revistas),
                        if (dividida)
                          _estante(context, SecaoDaBiblioteca.sermoes),
                        const TabernaculoAbaDosMeusPlanos(
                          origem: OrigemDoPlano.biblioteca,
                        ),
                      ],
                    ),
            ),
          ),
        );
      },
    );
  }
}
