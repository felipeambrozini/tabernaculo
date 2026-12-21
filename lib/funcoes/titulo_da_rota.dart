import '../dados/biblioteca.dart';

/// Título do documento (a aba do navegador) para um caminho do app.
///
/// O Flutter web desenha tudo num canvas, e o `MaterialApp.title` vale para o
/// app inteiro: sem isto, depois do carregamento toda página ficaria só com
/// "Tabernáculo", e a aba perderia o nome da página que o buscador mostrou.
///
/// As quatro páginas de texto repetem, palavra por palavra, os títulos que
/// `tool/paginas_estaticas.mjs` grava no HTML de cada uma (o teste confere).
/// As abas seguem "Nome · Tabernáculo". Um livro da Biblioteca usa o próprio
/// nome ("Tesouro de Davi · Tabernáculo") e, no capítulo, o título dele
/// ("Tesouro de Davi, Salmo 23 · Tabernáculo"). Tela sem título próprio, como
/// os chats, fica com [tituloDoApp].
const tituloDoApp = 'Tabernáculo';

const _paginasDeTexto = {
  'sobre': 'Sobre o Tabernáculo',
  'faq': 'Perguntas frequentes sobre o Tabernáculo',
  'privacidade': 'Política de privacidade do Tabernáculo',
  'termos': 'Termos de serviço do Tabernáculo',
};

/// O primeiro segmento do caminho decide: `/biblioteca/livro/3` é Biblioteca,
/// `/ler/joao/3` é Bíblia. `/consultar/...` é a consulta de um livro da
/// Biblioteca aberta pelo chat; `/manha`, `/noite` e `/promessas` são links
/// antigos do Devocional.
const _secoes = {
  'hoje': 'Hoje',
  'biblia': 'Bíblia',
  'ler': 'Bíblia',
  'devocional': 'Devocional',
  'manha': 'Devocional',
  'noite': 'Devocional',
  'promessas': 'Devocional',
  'biblioteca': 'Biblioteca',
  'consultar': 'Biblioteca',
  'plano': 'Plano',
  'conversas': 'Conversas',
  'perfil': 'Perfil',
  'notas': 'Notas',
};

/// O livro da Biblioteca que o caminho abre (`/biblioteca/tesouro_de_davi/23`,
/// ou `/consultar/...`, a consulta aberta pelo chat) e o capítulo, a partir de
/// 1, quando o caminho traz um. `null` se não é um livro conhecido.
({String slug, int? capitulo})? livroNaRota(String caminho) {
  final segmentos = Uri.parse(caminho).pathSegments;
  if (segmentos.length < 2) return null;
  if (segmentos[0] != 'biblioteca' && segmentos[0] != 'consultar') return null;
  if (obraPorSlug(segmentos[1]) == null) return null;
  return (
    slug: segmentos[1],
    capitulo: segmentos.length > 2 ? int.tryParse(segmentos[2]) : null,
  );
}

String tituloDaRota(String caminho) {
  final livro = livroNaRota(caminho);
  if (livro != null) {
    final nome = obraPorSlug(livro.slug)!.titulo;
    final capitulo = livro.capitulo == null
        ? null
        : Biblioteca.instancia.tituloDoCapitulo(livro.slug, livro.capitulo!);
    return '${capitulo == null ? nome : '$nome, $capitulo'} · $tituloDoApp';
  }
  final primeiro = Uri.parse(caminho).pathSegments.firstOrNull;
  final pagina = _paginasDeTexto[primeiro];
  if (pagina != null) return pagina;
  final secao = _secoes[primeiro];
  return secao == null ? tituloDoApp : '$secao · $tituloDoApp';
}
