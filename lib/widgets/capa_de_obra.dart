import 'package:material_ui/material_ui.dart';

import '../estilo/espacamento.dart';
import '../funcoes/capa_biblia.dart';
import 'movimento.dart';

/// Capa de um livro da biblioteca, na mesma proporção das outras capas do app
/// (3:4). Sem o arquivo da capa ainda, desenha uma capa tipográfica: o título
/// em Cinzel sobre o tom do tema, com a borda dourada.
class TabernaculoCapaDeObra extends StatelessWidget {
  const TabernaculoCapaDeObra({
    super.key,
    required this.titulo,
    required this.capa,
    this.alturaBase = 104,
    this.tagHero,
  });

  final String titulo;

  /// Caminho da imagem da capa; se o arquivo não existir, desenha a tipográfica.
  final String capa;
  final double alturaBase;

  /// Quando passada, a capa voa da estante para o sumário (Hero só da capa,
  /// o título não voa). Nula fora desse caminho: a mesma obra pode estar na
  /// Hoje e na Biblioteca ao mesmo tempo, e tag repetida quebra o voo.
  final Object? tagHero;

  @override
  Widget build(BuildContext context) {
    final altura = alturaCapa(context, alturaBase);
    final largura = altura * 0.75;

    final imagem = Semantics(
      image: true,
      label: 'Capa de $titulo',
      excludeSemantics: true,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: Image.asset(
          capa,
          height: altura,
          width: largura,
          cacheWidth: larguraDeDecodificacao(context, largura),
          fit: BoxFit.cover,
          // Fade só quando a capa baixou agora; em cache nasce pronta.
          frameBuilder: (context, child, frame, wasSynchronouslyLoaded) =>
              wasSynchronouslyLoaded
              ? child
              : AnimatedOpacity(
                  opacity: frame == null ? 0 : 1,
                  duration: duracaoDoMovimento(context, 200),
                  curve: Curves.easeOutCubic,
                  child: child,
                ),
          errorBuilder: (_, _, _) => _CapaTipografica(
            titulo: titulo,
            altura: altura,
            largura: largura,
          ),
        ),
      ),
    );
    // No computador a capa inclina de leve e ganha o fio do metal no hover;
    // o Hero fica por dentro da inclinação, para o voo levar só a capa.
    return TabernaculoInclinaNoHover(
      child: tagHero == null
          ? TabernaculoHoverMetal(raio: 4, child: imagem)
          : Hero(
              tag: tagHero!,
              child: TabernaculoHoverMetal(raio: 4, child: imagem),
            ),
    );
  }
}

class _CapaTipografica extends StatelessWidget {
  const _CapaTipografica({
    required this.titulo,
    required this.altura,
    required this.largura,
  });

  final String titulo;
  final double altura;
  final double largura;

  @override
  Widget build(BuildContext context) {
    final cor = Theme.of(context).colorScheme;

    return Container(
      height: altura,
      width: largura,
      padding: const EdgeInsets.all(TabernaculoEspacamento.sp8),
      decoration: BoxDecoration(
        color: cor.surfaceContainerHighest,
        border: Border.all(
          color: cor.secondary.withValues(alpha: 0.5),
          width: 1.5,
        ),
      ),
      child: Center(
        child: Text(
          titulo,
          textAlign: TextAlign.center,
          maxLines: 5,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(
            context,
          ).textTheme.titleSmall?.copyWith(color: cor.primary),
        ),
      ),
    );
  }
}
