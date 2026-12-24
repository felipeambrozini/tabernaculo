import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Abre um capítulo da Biblioteca por cima da tela atual, como consulta: não
/// grava posição nem marca leitura, e o voltar devolve a quem abriu. Serve à
/// Bíblia, à busca e à linha do tempo; a rota mora em `main.dart`.
///
/// [capitulo] e [paragrafo] contam a partir de 1. Com [paragrafo], o capítulo
/// abre rolado até ele.
void abrirNaBiblioteca(
  BuildContext context,
  String slug,
  int capitulo, {
  int? paragrafo,
}) => context.push(
  '/consultar/$slug/$capitulo'
  '${paragrafo == null ? '' : '?paragrafo=$paragrafo'}',
);
