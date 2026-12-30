import 'package:material_ui/material_ui.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';

import '../dados/biblioteca.dart';
import '../dados/canon.dart';
import '../dados/conteudo.dart';
import '../dados/modelos.dart';
import '../dados/recursos.dart';
import '../dados/voz.dart';
import '../funcoes/aviso.dart';
import '../funcoes/capa_biblia.dart';
import '../funcoes/datas.dart';
import '../estilo/espacamento.dart';
import 'area_de_selecao.dart';
import 'caixa_de_citacao.dart';
import 'botao_de_voz.dart';
import 'carrega_uma_vez.dart';
import 'filete.dart';
import 'link_no_texto.dart';
import 'movimento.dart';

/// Abertura de um livro: a introdução de Spurgeon, recolhida por padrão.
///
/// Recolhida porque o texto é longo e quem já leu a introdução quer chegar ao
/// texto sem rolar páginas. Expandida, lê inteira ali mesmo. Aparece tanto no
/// leitor da Bíblia quanto no devocional, por isso vive aqui e não numa tela só.
class TabernaculoAberturaDeLivro extends StatefulWidget {
  const TabernaculoAberturaDeLivro({super.key, required this.slug});

  final String slug;

  @override
  State<TabernaculoAberturaDeLivro> createState() => _AberturaDeLivroState();
}

class _AberturaDeLivroState extends State<TabernaculoAberturaDeLivro> {
  bool _aberta = false;

  @override
  Widget build(BuildContext context) {
    final cor = Theme.of(context).colorScheme;
    final tema = Theme.of(context).textTheme;

    return TabernaculoCarregaUmaVez<Introducao?>(
      chave: widget.slug,
      carregar: () => Conteudo.instancia.introducao(widget.slug),
      construir: (context, snap) {
        final introducao = snap.data;
        if (introducao == null) return const SizedBox.shrink();

        return Padding(
          padding: const EdgeInsets.only(bottom: TabernaculoEspacamento.sp24),
          child: Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Diz ao leitor de tela que o cartão abre e se está aberto: a
                // seta ao lado do título só mostra isso a quem vê.
                Semantics(
                  container: true,
                  button: true,
                  expanded: _aberta,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => setState(() => _aberta = !_aberta),
                    child: Padding(
                      padding: const EdgeInsets.all(
                        TabernaculoEspacamento.sp16,
                      ),
                      child: Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(3),
                            child: Image.asset(
                              capaBibliaSpurgeon(context),
                              height: alturaCapa(context, 104),
                              cacheWidth: larguraDeDecodificacao(
                                context,
                                alturaCapa(context, 104) * 0.75,
                              ),
                              fit: BoxFit.cover,
                              // Decorativa: o título ao lado já nomeia a obra.
                              excludeFromSemantics: true,
                              // Fade só quando a capa ainda não estava em
                              // cache; em cache nasce pronta.
                              frameBuilder:
                                  (
                                    context,
                                    child,
                                    frame,
                                    wasSynchronouslyLoaded,
                                  ) => wasSynchronouslyLoaded
                                  ? child
                                  : AnimatedOpacity(
                                      opacity: frame == null ? 0 : 1,
                                      duration: duracaoDoMovimento(
                                        context,
                                        200,
                                      ),
                                      curve: Curves.easeOutCubic,
                                      child: child,
                                    ),
                            ),
                          ),
                          const SizedBox(width: TabernaculoEspacamento.sp14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  tituloDaIntroducao(
                                    livroPorSlug(widget.slug)!,
                                  ),
                                  style: tema.titleLarge,
                                ),
                                const SizedBox(
                                  height: TabernaculoEspacamento.sp4,
                                ),
                                Text(
                                  'Bíblia de Estudo Charles Haddon Spurgeon',
                                  style: tema.labelMedium,
                                ),
                                const SizedBox(
                                  height: TabernaculoEspacamento.sp4,
                                ),
                                Text(
                                  avisoCurtoDaBibliaDeEstudo,
                                  style: tema.bodySmall?.copyWith(
                                    color: cor.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          AnimatedRotation(
                            turns: _aberta ? 0.5 : 0,
                            duration: duracaoDoMovimento(context, 220),
                            curve: Curves.easeOutCubic,
                            child: FaIcon(
                              FontAwesomeIcons.chevronDown,
                              color: cor.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                // A introdução abre e recolhe com altura e fade, sem
                // empurrar o capítulo de uma vez.
                TabernaculoAltura(
                  milissegundos: 250,
                  child: _aberta
                      ? _IntroducaoAberta(
                          key: const ValueKey('introducao-aberta'),
                          slug: widget.slug,
                          introducao: introducao,
                        )
                      : const SizedBox.shrink(
                          key: ValueKey('introducao-fechada'),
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

/// O corpo aberto do cartão de abertura: voz, seções e frase final, com o
/// texto selecionável para copiar. Se já há uma área de seleção acima (o
/// devocional), ela é reaproveitada — aninhar outra aqui truncaria a seleção
/// que cruza a borda do cartão. No leitor da Bíblia não há área acima: o
/// toque longo ali é a seleção de versículos, então o corpo carrega a própria
/// [TabernaculoAreaDeSelecaoComCompartilhar].
class _IntroducaoAberta extends StatelessWidget {
  const _IntroducaoAberta({
    super.key,
    required this.slug,
    required this.introducao,
  });

  final String slug;
  final Introducao introducao;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context).textTheme;
    final dentroDeAreaDeSelecao = SelectionContainer.maybeOf(context) != null;

    final conteudo = Padding(
      padding: const EdgeInsets.fromLTRB(
        TabernaculoEspacamento.sp16,
        0,
        TabernaculoEspacamento.sp16,
        TabernaculoEspacamento.sp16,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const TabernaculoFilete(),
          const SizedBox(height: TabernaculoEspacamento.sp16),
          TabernaculoBotaoDeVoz(
            chave: chaveDaIntroducao(slug),
            referencia: 'Introdução de ${introducao.livro}',
          ),
          const SizedBox(height: TabernaculoEspacamento.sp16),
          for (final (titulo, corpo) in introducao.secoes) ...[
            Text(titulo, style: tema.headlineSmall),
            const SizedBox(height: TabernaculoEspacamento.sp8),
            for (final paragrafo in corpo.split('\n\n')) ...[
              Text.rich(
                TextSpan(
                  children: _spansDoParagrafo(
                    context,
                    paragrafo,
                    tema.bodyMedium?.copyWith(height: 1.7),
                    destacarCitacoes: titulo.startsWith('Spurgeon em'),
                  ),
                ),
                style: tema.bodyMedium?.copyWith(height: 1.7),
              ),
              const SizedBox(height: TabernaculoEspacamento.sp10),
            ],
            const SizedBox(height: TabernaculoEspacamento.sp12),
          ],
          if (introducao.frase.isNotEmpty) _CartaoDaFrase(introducao),
        ],
      ),
    );

    if (dentroDeAreaDeSelecao) return conteudo;
    return TabernaculoAreaDeSelecaoComCompartilhar(
      referencia: 'Introdução de ${introducao.livro}',
      link: linkDoCapitulo(slug, 1),
      child: conteudo,
    );
  }
}

/// Uma citação resolvida dentro do texto da introdução: o trecho à vista,
/// para onde o toque leva e o que o leitor de tela anuncia.
class _CitacaoNoTexto {
  const _CitacaoNoTexto(this.inicio, this.fim, this.caminho, this.rotulo);

  final int inicio;
  final int fim;
  final String caminho;
  final String rotulo;
}

/// Capítulos de New Park Street que juntam mais de um número de sermão:
/// o capítulo é um só para a faixa inteira.
const _capitulosJuntosDeNewParkStreet = [
  (7, 8),
  (39, 40),
  (41, 42),
  (61, 62),
  (66, 67),
  (81, 82),
  (141, 142),
  (154, 155),
  (268, 270),
  (297, 298),
  (331, 332),
];

/// Números do Metropolitano que são dois sermões cada (1451A e 1451B), um
/// por capítulo: a citação pelo número abre o primeiro dos dois.
const _sermoesDivididosDoMetropolitano = [
  1451,
  1452,
  1454,
  1457,
  1459,
  1461,
  1463,
  1465,
  1467,
  1634,
];

/// O capítulo de um sermão citado pelo número, na obra do púlpito dele:
/// 1 a 347 em New Park Street, 348 a 3563 no Metropolitano. O número do
/// sermão não é o do capítulo, porque há capítulo que junta números e
/// número que se divide em dois capítulos; a conta confere com o destino
/// já registrado no cartão da frase das 66 introduções.
(String, int)? _capituloDoSermaoCitado(int numero) {
  if (numero >= 1 && numero <= 347) {
    var capitulo = numero;
    for (final (de, ate) in _capitulosJuntosDeNewParkStreet) {
      if (numero > de) capitulo -= (numero < ate ? numero : ate) - de;
    }
    return ('o_pulpito_de_new_park_street', capitulo);
  }
  if (numero >= 348 && numero <= 3563) {
    var capitulo = numero - 347;
    // 389 e 390 moram num capítulo só.
    if (numero >= 390) capitulo--;
    capitulo += _sermoesDivididosDoMetropolitano
        .where((dividido) => numero > dividido)
        .length;
    return ('o_pulpito_do_tabernaculo_metropolitano', capitulo);
  }
  return null;
}

/// As citações que o texto da introdução faz a obra ou sermão da Biblioteca,
/// já resolvidas: "Sermão N" leva ao capítulo do púlpito, em modo consulta,
/// e o título inteiro de uma obra da estante leva ao sumário dela. Sermão de
/// púlpito ainda em inglês só vira link nos recursos extras, como o cartão
/// da frase: fora deles o texto fica como está, sem prometer toque que não
/// leva a lugar nenhum. O título de *O Tabernáculo Metropolitano* fica de
/// fora da busca por título, porque nas introduções ele nomeia o prédio, e
/// não o livro de história.
List<_CitacaoNoTexto> _citacoesDoParagrafo(String paragrafo) {
  final citacoes = <_CitacaoNoTexto>[];
  for (final achado in RegExp(
    r'Sermão (\d+)(?:-(\d+))?',
  ).allMatches(paragrafo)) {
    final destino = _capituloDoSermaoCitado(int.parse(achado.group(1)!));
    if (destino == null) continue;
    final obra = obraParaAbrir(destino.$1);
    if (obra == null || (obra.textoEmIngles && !Recursos.recursosExtras)) {
      continue;
    }
    citacoes.add(
      _CitacaoNoTexto(
        achado.start,
        achado.end,
        '/consultar/${destino.$1}/${destino.$2}',
        'Abrir o ${achado.group(0)} na Biblioteca',
      ),
    );
  }
  final obras = [
    for (final obra in obrasDaBiblioteca)
      if (obra.slug != 'o_tabernaculo_metropolitano_sua_historia_e_obra') obra,
  ]..sort((a, b) => b.titulo.length.compareTo(a.titulo.length));
  for (final obra in obras) {
    for (final achado in RegExp(
      RegExp.escape(obra.titulo),
      caseSensitive: false,
    ).allMatches(paragrafo)) {
      final sobrepoe = citacoes.any(
        (c) => achado.start < c.fim && achado.end > c.inicio,
      );
      if (sobrepoe) continue;
      citacoes.add(
        _CitacaoNoTexto(
          achado.start,
          achado.end,
          '/biblioteca/${obra.slug}',
          'Abrir ${obra.titulo} na Biblioteca',
        ),
      );
    }
  }
  citacoes.sort((a, b) => a.inicio.compareTo(b.inicio));
  return citacoes;
}

/// O parágrafo da introdução com as citações sublinhadas e clicáveis, no
/// mesmo estilo da referência de versículo dos cards da Hoje
/// ([TabernaculoLinkNoTexto]): sublinhado, alvo de 48 dp e rótulo próprio
/// para o leitor de tela. Em "Spurgeon em", a citação usa a cor primária do
/// tema; nas outras seções, mantém a cor do texto. O resto do texto continua
/// selecionável para copiar.
List<InlineSpan> _spansDoParagrafo(
  BuildContext context,
  String paragrafo,
  TextStyle? estilo, {
  required bool destacarCitacoes,
}) {
  final spans = <InlineSpan>[];
  var cursor = 0;
  for (final citacao in _citacoesDoParagrafo(paragrafo)) {
    if (citacao.inicio > cursor) {
      spans.add(TextSpan(text: paragrafo.substring(cursor, citacao.inicio)));
    }
    spans.add(
      WidgetSpan(
        alignment: PlaceholderAlignment.baseline,
        baseline: TextBaseline.alphabetic,
        child: TabernaculoLinkNoTexto(
          texto: paragrafo.substring(citacao.inicio, citacao.fim),
          rotulo: citacao.rotulo,
          estilo: destacarCitacoes
              ? (estilo ?? const TextStyle()).copyWith(
                  color: Theme.of(context).colorScheme.primary,
                  decorationColor: Theme.of(context).colorScheme.primary,
                )
              : estilo,
          aoAbrir: () => context.push(citacao.caminho),
        ),
      ),
    );
    cursor = citacao.fim;
  }
  if (cursor < paragrafo.length) {
    spans.add(TextSpan(text: paragrafo.substring(cursor)));
  }
  return spans;
}

/// Para onde o toque no cartão da frase leva, já resolvido.
class _DestinoDaFrase {
  const _DestinoDaFrase({
    required this.caminho,
    required this.aviso,
    required this.rotulo,
  });

  final String caminho;
  final String aviso;
  final String rotulo;
}

/// O cartão da frase final. Quando a frase mora num livro da Biblioteca que o
/// app já traz, o cartão inteiro é o alvo de toque e abre o capítulo em modo
/// consulta (a mesma rota que o chat usa), sem contar como leitura iniciada.
/// Quando vem de uma leitura do devocional, abre essa leitura no dia. Sem
/// destino que exista, o cartão fica só texto: prometer um toque que não leva
/// a lugar nenhum seria pior que não prometer.
class _CartaoDaFrase extends StatelessWidget {
  const _CartaoDaFrase(this.introducao);

  final Introducao introducao;

  /// Para onde o cartão leva, se o asset declara um destino que existe: o
  /// capítulo de uma obra da estante, ou a leitura de um dia do devocional.
  _DestinoDaFrase? get _destino {
    // A frase pode morar numa obra ainda em inglês (os púlpitos): ela só
    // vira link atrás da Biblioteca dividida, como a obra mesma. Fora
    // dela, e no pacote publicado sem o `_en`, o cartão fica só texto.
    final encontrada = obraParaAbrir(introducao.obraDaFrase ?? '');
    final obra =
        encontrada != null &&
            (!encontrada.textoEmIngles || Recursos.recursosExtras)
        ? encontrada
        : null;
    final capitulo = introducao.capituloDaFrase;
    if (obra != null && capitulo != null && capitulo >= 1) {
      if (obra.totalDeCapitulos > 0 && capitulo > obra.totalDeCapitulos) {
        return null;
      }
      return _DestinoDaFrase(
        caminho: '/consultar/${obra.slug}/$capitulo',
        aviso: 'Abre ${obra.titulo}, capítulo $capitulo, na Biblioteca',
        rotulo: 'Abrir na Biblioteca',
      );
    }
    final tipo = TipoDeDevocional.values
        .where((t) => t.rota == introducao.leituraDaFrase)
        .firstOrNull;
    final partes = (introducao.diaDaFrase ?? '').split('-');
    final dia = partes.length == 2 ? int.tryParse(partes[0]) : null;
    final mes = partes.length == 2 ? int.tryParse(partes[1]) : null;
    if (tipo == null || dia == null || mes == null) return null;
    // 29 de fevereiro precisa de um ano bissexto; no ano corrente comum o
    // DateTime rolaria para 1º de março e abriria o dia errado.
    var ano = DateTime.now().year;
    while (DateTime(ano, mes, dia).month != mes) {
      ano++;
    }
    final data = DateTime(ano, mes, dia);
    return _DestinoDaFrase(
      caminho: '/devocional/${tipo.rota}?data=${parametroDeData(data)}',
      aviso:
          'Abre a leitura de $dia de ${meses[mes - 1].toLowerCase()} '
          '(${tipo.nome}), no Devocional',
      rotulo: 'Abrir no Devocional',
    );
  }

  @override
  Widget build(BuildContext context) {
    final cor = Theme.of(context).colorScheme;
    final tema = Theme.of(context).textTheme;
    final destino = _destino;

    final texto = Padding(
      padding: const EdgeInsets.all(TabernaculoEspacamento.sp14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '"${introducao.frase}"',
            style: tema.bodyMedium?.copyWith(
              fontStyle: FontStyle.italic,
              color: cor.secondary,
              height: 1.6,
            ),
          ),
          const SizedBox(height: TabernaculoEspacamento.sp8),
          Text(introducao.atribuicao, style: tema.labelMedium),
        ],
      ),
    );

    return TabernaculoCaixaDeCitacao(
      expandir: true,
      padding: EdgeInsets.zero,
      child: destino == null
          ? texto
          // O Material transparente fica dentro da caixa: ela pinta um fundo
          // opaco, e o ripple e o foco da web ficariam escondidos atrás dele.
          : Material(
              type: MaterialType.transparency,
              child: Semantics(
                container: true,
                button: true,
                // Sem linha de link visível: o cartão inteiro já abre o
                // destino. O rótulo fica só para o leitor de tela anunciar
                // a ação, junto do aviso de para onde ela leva.
                label: destino.rotulo,
                hint: destino.aviso,
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  // O foco padrão do tema (preto a 12%) some sobre o pergaminho
                  // e o couro; o dourado do tema deixa o Tab visível.
                  focusColor: cor.primary.withValues(alpha: 0.2),
                  hoverColor: cor.primary.withValues(alpha: 0.08),
                  onTap: () => context.push(destino.caminho),
                  // Um alvo de toque que cobre o cartão inteiro não convive com
                  // a seleção de texto: o primeiro clique já navegaria, e o
                  // duplo clique nunca selecionaria a palavra. A frase continua
                  // no capítulo que o cartão abre, de onde se copia.
                  child: SelectionContainer.disabled(child: texto),
                ),
              ),
            ),
    );
  }
}
