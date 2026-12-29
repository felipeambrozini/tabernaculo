import 'package:material_ui/material_ui.dart';

import '../widgets/layout_leitura.dart';

/// Capa da Bíblia de Estudo Charles Haddon Spurgeon, trocada conforme o tema claro/escuro.
String capaBibliaSpurgeon(BuildContext context) {
  final escuro = Theme.of(context).brightness == Brightness.dark;
  return escuro
      ? 'assets/imagens/capa_biblia_spurgeon_dark.webp'
      : 'assets/imagens/capa_biblia_spurgeon_light.webp';
}

/// A mesma altura em pixels lógicos ocupa bem menos da tela num monitor
/// (janela de navegador) do que num celular, então a capa parece pequena mesmo já
/// aumentada. Escala para cima quando a largura disponível passa de 600px.
double alturaCapa(BuildContext context, double base) {
  final largura = MediaQuery.sizeOf(context).width;
  return largura >= larguraDeTelaLarga ? base * 1.4 : base;
}

/// Largura para decodificar a capa (`cacheWidth` do `Image.asset`): a capa
/// tem 450 px e aparece com cerca de 80, então decodificar inteira gasta
/// memória e tempo de rolagem na estante sem mudar um pixel na tela. Na
/// densidade do aparelho, o desenho continua o mesmo.
int larguraDeDecodificacao(BuildContext context, double larguraLogica) =>
    (larguraLogica * MediaQuery.devicePixelRatioOf(context)).ceil();
