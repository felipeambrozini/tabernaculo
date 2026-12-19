import 'package:material_ui/material_ui.dart';

/// A assinatura de Spurgeon, a mesma do fim dos devocionais. A imagem é tinta
/// chapada num tom só, o próprio dourado claro do tema escuro, e sobre
/// pergaminho ela sumiria: como é de uma cor só, tingir o mesmo arquivo pelo
/// tema resolve, e evita ter duas versões do asset para manter em sincronia.
class TabernaculoAssinaturaDeSpurgeon extends StatelessWidget {
  const TabernaculoAssinaturaDeSpurgeon({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Image.asset(
        'assets/imagens/assinatura_spurgeon.webp',
        height: 40,
        semanticLabel: 'Assinatura de Charles Spurgeon',
        color: Theme.of(context).colorScheme.secondary,
        colorBlendMode: BlendMode.srcIn,
        errorBuilder: (_, _, _) => const SizedBox.shrink(),
      ),
    );
  }
}

/// Se o parágrafo é só a assinatura de Spurgeon ("C. H. Spurgeon", "C. H.
/// SPURGEON.", "Charles Haddon Spurgeon"). No último parágrafo do capítulo, o
/// leitor de livros troca o texto pela imagem, no fim da página, como nos
/// devocionais. A assinatura dentro de uma frase ("Seu afetuoso ministro, C.
/// H. Spurgeon") continua texto.
bool ehAssinaturaDeSpurgeon(String paragrafo) =>
    _assinatura.hasMatch(paragrafo.trim());

final _assinatura = RegExp(
  r'^(?:C\.\s*H\.\s*Spurgeon|Charles\s+(?:Haddon\s+|H\.\s*)?Spurgeon)\.?$',
  caseSensitive: false,
);
