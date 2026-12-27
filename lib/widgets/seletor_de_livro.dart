import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:material_ui/material_ui.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../dados/audio_offline.dart';
import '../dados/canon.dart';
import '../dados/conteudo.dart';
import '../estilo/espacamento.dart';
import 'widgets.dart';

/// Seletor em duas etapas: escolhe o livro, depois o capítulo numa grade.
///
/// Abre já na grade do livro aberto, com "Todos os livros" para trocar de
/// livro: é o único seletor da Bíblia. Antes havia dois (o título da barra
/// trocava o livro, o título no corpo abria a grade de capítulos), e quem
/// chegava não sabia qual tocar.
class TabernaculoSeletorDeLivro extends StatefulWidget {
  const TabernaculoSeletorDeLivro({
    super.key,
    required this.livroAtual,
    this.capituloAtual,
  });

  final String livroAtual;

  /// O capítulo aberto, marcado na grade do livro atual como o chip
  /// escolhido.
  final int? capituloAtual;

  @override
  State<TabernaculoSeletorDeLivro> createState() => _SeletorDeLivroState();
}

class _SeletorDeLivroState extends State<TabernaculoSeletorDeLivro> {
  late Livro? _escolhido = livroPorSlug(widget.livroAtual);
  final _controle = TextEditingController();

  /// A rolagem de lado da fileira de grupos, para a barra que mostra que há
  /// mais chips fora da vista.
  final _rolagemDosGrupos = ScrollController();
  String _filtro = '';

  /// O grupo do cânon escolhido nos chips, ou `null` para todos. Mora aqui,
  /// e não na lista, para sobreviver à ida à grade de capítulos e à volta
  /// por "Todos os livros".
  GrupoDoCanon? _grupo;

  /// Se a aba (e a folha sobre ela) estava à frente no
  /// `didChangeDependencies` anterior: o shell mantém a aba viva e, no
  /// celular, a folha fica na pilha da aba, então a volta para a Bíblia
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
    _filtro = '';
    _grupo = null;
    _controle.clear();
  }

  @override
  void dispose() {
    _controle.dispose();
    _rolagemDosGrupos.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final altura = MediaQuery.sizeOf(context).height * 0.75;
    final escolhido = _escolhido;

    return SizedBox(
      height: altura,
      child: Column(
        children: [
          // Cabeçalho com altura própria: num Column, um Flexible (flex 1)
          // dividiria o espaço da folha ao meio com a lista embaixo, e o
          // vão não usado pelo cabeçalho sobraria em branco no fim da folha.
          // Fora do flex, ele ocupa só o que precisa e a lista fica com todo
          // o resto.
          SingleChildScrollView(
            child: Column(
              children: [
                const SizedBox(height: TabernaculoEspacamento.sp12),
                // liveRegion: trocar da grade para a lista (e de volta) muda
                // a folha inteira, e o leitor de tela precisa ouvir isso.
                Semantics(
                  header: true,
                  liveRegion: true,
                  child: Text(
                    escolhido == null ? 'Escolha o livro' : escolhido.nome,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                ),
                const SizedBox(height: TabernaculoEspacamento.sp8),
                const TabernaculoFilete(),
                // Busca só na etapa de livros: na grade de capítulos o texto
                // já é o que se procura.
                if (escolhido == null) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      TabernaculoEspacamento.sp16,
                      TabernaculoEspacamento.sp10,
                      TabernaculoEspacamento.sp16,
                      TabernaculoEspacamento.sp4,
                    ),
                    child: TabernaculoBusca(
                      controller: _controle,
                      hintText: 'Buscar livro',
                      // Na web, quem tocou "Todos os livros" pelo teclado perde
                      // o botão, que sai da tela; o foco vai para a busca em
                      // vez de cair no começo da folha. No celular abriria o
                      // teclado por cima da lista.
                      autofocus: kIsWeb,
                      onChanged: (v) => setState(() => _filtro = v.trim()),
                    ),
                  ),
                ],
                if (escolhido != null)
                  Padding(
                    padding: const EdgeInsets.all(TabernaculoEspacamento.sp8),
                    child: TabernaculoBotaoTerciario.icon(
                      onPressed: () => setState(() => _escolhido = null),
                      icon: const FaIcon(FontAwesomeIcons.arrowLeft),
                      label: const Text('Todos os livros'),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            // Lista e grade trocam com fade e deslize curto no sentido da
            // ida; o título acima já anuncia a troca ao leitor de tela.
            child: TabernaculoTroca(
              milissegundos: 180,
              deslocamento: Offset(escolhido == null ? -12 : 12, 0),
              child: escolhido == null
                  ? _ListaDeLivros(
                      key: const ValueKey('lista-de-livros'),
                      atual: widget.livroAtual,
                      filtro: _filtro,
                      grupo: _grupo,
                      rolagemDosGrupos: _rolagemDosGrupos,
                      aoEscolherGrupo: (g) => setState(() => _grupo = g),
                      ao: (l) => l.capitulos == 1
                          ? Navigator.pop(context, (l.slug, 1))
                          : setState(() => _escolhido = l),
                    )
                  : _GradeDeCapitulos(
                      key: ValueKey('grade-${escolhido.slug}'),
                      livro: escolhido,
                      atual: escolhido.slug == widget.livroAtual
                          ? widget.capituloAtual
                          : null,
                      ao: (c) => Navigator.pop(context, (escolhido.slug, c)),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ListaDeLivros extends StatelessWidget {
  const _ListaDeLivros({
    super.key,
    required this.atual,
    required this.ao,
    required this.aoEscolherGrupo,
    required this.rolagemDosGrupos,
    this.filtro = '',
    this.grupo,
  });

  final String atual;
  final ValueChanged<Livro> ao;
  final String filtro;
  final GrupoDoCanon? grupo;
  final ValueChanged<GrupoDoCanon?> aoEscolherGrupo;
  final ScrollController rolagemDosGrupos;

  @override
  Widget build(BuildContext context) {
    final grupo = this.grupo;
    final padding = const EdgeInsets.symmetric(
      horizontal: TabernaculoEspacamento.sp16,
    );

    if (filtro.isNotEmpty) {
      // A busca é a porta de entrada para quem não quer escanear 66 chips:
      // Miqueias e Hebreus deixam de pedir duas telas de varredura. Nome e
      // abreviação, sem acento e sem caixa, como a busca de versículos.
      final alvo = Conteudo.normalizar(filtro);
      final achados = (grupo?.livros ?? canon)
          .where(
            (l) =>
                Conteudo.normalizar(l.nome).contains(alvo) ||
                Conteudo.normalizar(l.abrev).contains(alvo),
          )
          .toList();
      return ListView(
        padding: padding,
        children: [
          _grupos(context),
          if (achados.isEmpty) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(
                TabernaculoEspacamento.sp4,
                TabernaculoEspacamento.sp24,
                TabernaculoEspacamento.sp4,
                TabernaculoEspacamento.sp8,
              ),
              // A busca que zera a lista precisa ser ouvida por quem digita.
              child: Semantics(
                liveRegion: true,
                child: Text(
                  grupo == null
                      ? 'Nenhum livro com "$filtro"'
                      : 'Nenhum livro com "$filtro" em ${grupo.nome}',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
            ),
            // O caminho de volta mora ao lado do aviso: o chip Todos, no
            // começo da fileira, pode estar fora da vista à esquerda.
            if (grupo != null)
              Align(
                alignment: Alignment.centerLeft,
                child: TabernaculoBotaoTerciario(
                  onPressed: () => aoEscolherGrupo(null),
                  child: const Text('Buscar na Bíblia inteira'),
                ),
              ),
          ] else ...[
            // Os achados são chips como os do filtro: o vão separa os dois
            // blocos, como o título de seção faz na lista inteira.
            const SizedBox(height: TabernaculoEspacamento.sp12),
            _grade(achados),
          ],
          const SizedBox(height: TabernaculoEspacamento.sp16),
        ],
      );
    }

    if (grupo != null) {
      return ListView(
        padding: padding,
        children: [
          _grupos(context),
          // O título separa os chips do filtro dos chips dos livros, que têm
          // a mesma forma, como os títulos dos testamentos na lista inteira.
          _tituloDeSecao(context, grupo.nome),
          _grade(grupo.livros),
          const SizedBox(height: TabernaculoEspacamento.sp16),
        ],
      );
    }

    final antigo = canon
        .where((l) => l.testamento == Testamento.antigo)
        .toList();
    final novo = canon.where((l) => l.testamento == Testamento.novo).toList();

    return ListView(
      padding: padding,
      children: [
        _grupos(context),
        _tituloDeSecao(context, 'Antigo Testamento'),
        _grade(antigo),
        _tituloDeSecao(context, 'Novo Testamento'),
        _grade(novo),
        const SizedBox(height: TabernaculoEspacamento.sp16),
      ],
    );
  }

  /// Os chips dos grupos do cânon, numa fileira que rola de lado, como os
  /// meses do cronograma. Em grade, os onze chips tomavam até cinco linhas e
  /// empurravam os livros para fora da folha numa tela baixa. A fileira mora
  /// na lista, e não no cabeçalho fixo: com letra a 2×, mais uma linha presa
  /// em cima tomava a folha. A chave guarda a rolagem de lado quando a lista
  /// é refeita ao escolher um grupo, para o chip escolhido no fim da fileira
  /// não sumir da vista.
  Widget _grupos(BuildContext context) => Padding(
    padding: const EdgeInsets.only(
      top: TabernaculoEspacamento.sp10,
      bottom: TabernaculoEspacamento.sp4,
    ),
    child: Semantics(
      container: true,
      label: 'Filtrar por grupo',
      // Na web o mouse não arrasta uma rolagem por padrão.
      child: ScrollConfiguration(
        behavior: ScrollConfiguration.of(
          context,
        ).copyWith(dragDevices: {...PointerDeviceKind.values}),
        // A barra sempre à vista é o que diz que há mais chips ao lado, como
        // nos planos em andamento da Hoje.
        child: Scrollbar(
          controller: rolagemDosGrupos,
          thumbVisibility: true,
          child: SingleChildScrollView(
            key: const PageStorageKey('grupos-do-canon'),
            controller: rolagemDosGrupos,
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.only(bottom: TabernaculoEspacamento.sp10),
            child: Row(
              children: [
                _chipDeGrupo('Todos', null),
                for (final g in GrupoDoCanon.values) _chipDeGrupo(g.nome, g),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Widget _chipDeGrupo(String nome, GrupoDoCanon? g) => Padding(
    padding: const EdgeInsets.only(right: TabernaculoEspacamento.sp8),
    child: ChoiceChip(
      label: Text(nome),
      selected: g == grupo,
      onSelected: (_) => aoEscolherGrupo(g),
    ),
  );

  Widget _tituloDeSecao(BuildContext context, String texto) => Padding(
    padding: const EdgeInsets.fromLTRB(
      TabernaculoEspacamento.sp4,
      TabernaculoEspacamento.sp12,
      TabernaculoEspacamento.sp4,
      TabernaculoEspacamento.sp8,
    ),
    child: Text(texto, style: Theme.of(context).textTheme.titleSmall),
  );

  Widget _grade(List<Livro> livros) => Wrap(
    spacing: TabernaculoEspacamento.sp8,
    runSpacing: TabernaculoEspacamento.sp8,
    children: [
      for (final l in livros)
        ChoiceChip(
          label: Text(l.nome),
          selected: l.slug == atual,
          onSelected: (_) => ao(l),
        ),
    ],
  );
}

class _GradeDeCapitulos extends StatelessWidget {
  const _GradeDeCapitulos({
    super.key,
    required this.livro,
    required this.ao,
    this.atual,
  });

  final Livro livro;
  final ValueChanged<int> ao;
  final int? atual;

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      slivers: [
        // O seletor é o que a Bíblia tem de página do livro: baixar o áudio
        // dele mora aqui, fora da leitura, e só aparece quando o áudio do
        // livro já está no Storage. Fica na área que rola, e não no cabeçalho
        // fixo: com o celular deitado ou letra a 2×, o cabeçalho com o botão
        // tomava a folha e a grade de capítulos sumia.
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              TabernaculoEspacamento.sp16,
              0,
              TabernaculoEspacamento.sp16,
              0,
            ),
            child: TabernaculoBaixarLivro(
              key: ValueKey(livro.slug),
              livro: LivroParaBaixar.daBiblia(livro),
              alinhamento: Alignment.center,
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.all(TabernaculoEspacamento.sp16),
          sliver: _grade(context),
        ),
      ],
    );
  }

  Widget _grade(BuildContext context) {
    return SliverGrid.builder(
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 64,
        childAspectRatio: 1,
        crossAxisSpacing: TabernaculoEspacamento.sp8,
        mainAxisSpacing: TabernaculoEspacamento.sp8,
      ),
      itemCount: livro.capitulos,
      itemBuilder: (context, i) {
        final cor = Theme.of(context).colorScheme;
        final numero = i + 1;
        // O capítulo aberto segue o chip escolhido: metal cheio com a letra
        // do contrário por cima.
        final eAtual = numero == atual;
        // O rótulo "Capítulo N" mora dentro do botão, que funde a semântica
        // do filho: assim o nó do botão leva o rótulo, o selecionado e as
        // marcas de foco e toque dele. O número desenhado sai da semântica.
        return OutlinedButton(
          onPressed: () => ao(numero),
          // Fundo tonal: o fio a 50% sozinho mal separava as células na folha.
          style: OutlinedButton.styleFrom(
            padding: EdgeInsets.zero,
            backgroundColor: eAtual ? cor.primary : cor.surfaceContainerHighest,
            foregroundColor: eAtual ? cor.onPrimary : null,
          ),
          child: Semantics(
            label: 'Capítulo $numero',
            selected: eAtual,
            child: ExcludeSemantics(
              // Na escala de leitura máxima o "150" de Salmos não cabia na
              // célula.
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '$numero',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: eAtual ? cor.onPrimary : null,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
