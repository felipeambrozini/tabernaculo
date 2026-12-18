/// Título do documento (a aba do navegador) para um caminho do app.
///
/// O Flutter web desenha tudo num canvas, e o `MaterialApp.title` vale para o
/// app inteiro: sem isto, depois do carregamento toda página ficaria só com
/// "Tabernáculo", e a aba perderia o nome da página que o buscador mostrou.
///
/// As quatro páginas de texto repetem, palavra por palavra, os títulos que
/// `tool/paginas_estaticas.mjs` grava no HTML de cada uma (o teste confere).
/// As abas seguem "Nome · Tabernáculo". Tela sem título próprio, como os chats,
/// fica com [tituloDoApp].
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

String tituloDaRota(String caminho) {
  final primeiro = Uri.parse(caminho).pathSegments.firstOrNull;
  final pagina = _paginasDeTexto[primeiro];
  if (pagina != null) return pagina;
  final secao = _secoes[primeiro];
  return secao == null ? tituloDoApp : '$secao · $tituloDoApp';
}
