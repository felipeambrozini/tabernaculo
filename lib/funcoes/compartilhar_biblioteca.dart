import 'package:share_plus/share_plus.dart';

import '../dados/canon.dart';
import '../dados/modelos.dart';

/// Links e texto dos botões de compartilhar da Biblioteca.
///
/// O caminho é o mesmo da URL da aba (`/biblioteca/<slug>` e
/// `/biblioteca/<slug>/<capítulo>`), com o prefixo do site publicado: na web o
/// `base href` já o tira antes do go_router, e no Android o App Link
/// (`AndroidManifest.xml`) reconhece `/tabernaculo/biblioteca/...`. Assim o
/// mesmo link abre o sumário no navegador e no app instalado, sem rota nova.

/// Link absoluto de um livro, ou de um capítulo quando [capitulo] é dado.
String linkDaBiblioteca(String slug, {int? capitulo}) =>
    '${enderecoDoSite}biblioteca/$slug'
    '${capitulo == null ? '' : '/$capitulo'}';

/// O que vai na folha de compartilhar: o convite com o nome do livro (ou o
/// capítulo e o livro), e o link em uma linha própria para o rastreador de
/// prévia achar a URL.
String textoDaBiblioteca(
  ObraDaBiblioteca obra, {
  int? numeroCapitulo,
  String? tituloCapitulo,
}) {
  final link = linkDaBiblioteca(obra.slug, capitulo: numeroCapitulo);
  final convite = numeroCapitulo == null
      ? 'Venha ler ${obra.titulo} na Biblioteca do Tabernáculo'
      : 'Venha ler o capítulo $tituloCapitulo de ${obra.titulo} '
            'na Biblioteca do Tabernáculo';
  return '$convite\n$link';
}

/// Permite aos testes conferir o texto sem falar com o plugin de compartilhar.
Future<void> Function(String texto)? compartilharParaTeste;

/// Abre a folha de compartilhar com o nome da obra e o link que reabre o
/// sumário ([numeroCapitulo] nulo) ou aquele capítulo do livro.
Future<void> compartilharBiblioteca(
  ObraDaBiblioteca obra, {
  int? numeroCapitulo,
  String? tituloCapitulo,
}) async {
  final texto = textoDaBiblioteca(
    obra,
    numeroCapitulo: numeroCapitulo,
    tituloCapitulo: tituloCapitulo,
  );
  final teste = compartilharParaTeste;
  if (teste != null) {
    await teste(texto);
    return;
  }
  await SharePlus.instance.share(ShareParams(text: texto));
}
