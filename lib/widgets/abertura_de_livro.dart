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
              Text(paragrafo, style: tema.bodyMedium?.copyWith(height: 1.7)),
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
          if (destino != null) ...[
            const SizedBox(height: TabernaculoEspacamento.sp8),
            // Wrap, e não Row: com a fonte do sistema bem grande o rótulo não
            // cabe ao lado da seta e precisa quebrar em vez de estourar.
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: TabernaculoEspacamento.sp8,
              children: [
                Text(
                  destino.rotulo,
                  style: tema.labelMedium?.copyWith(
                    color: cor.secondary,
                    decoration: TextDecoration.underline,
                  ),
                ),
                FaIcon(
                  FontAwesomeIcons.arrowRight,
                  size: 12,
                  color: cor.secondary,
                ),
              ],
            ),
          ],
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
