import 'dart:convert';

import 'ler_asset.dart';
import 'modelos.dart';
import 'registro.dart';

/// Os livros de Spurgeon que o app traz, na ordem em que foram publicados em
/// inglês (a estante mostra nesta ordem). Cada slug tem o texto em
/// `assets/biblioteca/<seção>/<slug>.json` (ver `tools/biblioteca/livro.py`).
/// Um livro só entra aqui depois de traduzido e auditado por inteiro: a
/// estante não mostra livro pela metade.
const obrasDaBiblioteca = [
  ObraDaBiblioteca(
    slug: 'um_catecismo_puritano',
    titulo: 'Um Catecismo Puritano',
    subtitulo: 'A fé cristã em 82 perguntas e respostas',
    capa: 'assets/imagens/capa_um_catecismo_puritano.webp',
    totalDeCapitulos: 82,
  ),
  ObraDaBiblioteca(
    slug: 'confissao_de_fe_batista_de_1689',
    titulo: 'A Confissão de Fé Batista de 1689',
    subtitulo: 'Os 32 capítulos, com o prefácio de Spurgeon',
    capa: 'assets/imagens/capa_confissao_de_fe_batista_de_1689.webp',
    totalDeCapitulos: 33,
  ),
  ObraDaBiblioteca(
    slug: 'o_santo_e_o_seu_salvador',
    titulo: 'O Santo e o Seu Salvador',
    subtitulo: 'O progresso da alma no conhecimento de Jesus',
    capa: 'assets/imagens/capa_o_santo_e_o_seu_salvador.webp',
    totalDeCapitulos: 14,
  ),
  ObraDaBiblioteca(
    slug: 'pedras_lisas_tiradas_de_antigos_riachos',
    titulo: 'Pedras Lisas Tiradas de Antigos Riachos',
    subtitulo: 'Sentenças escolhidas das obras de Thomas Brooks',
    capa: 'assets/imagens/capa_pedras_lisas_tiradas_de_antigos_riachos.webp',
    totalDeCapitulos: 41,
  ),
  ObraDaBiblioteca(
    slug: 'respigas_entre_os_feixes',
    titulo: 'Respigas entre os Feixes',
    subtitulo: '146 meditações curtas para a vida cristã',
    capa: 'assets/imagens/capa_respigas_entre_os_feixes.webp',
    totalDeCapitulos: 146,
  ),
  ObraDaBiblioteca(
    slug: 'nosso_proprio_hinario',
    titulo: 'Nosso Próprio Hinário',
    subtitulo: 'Os 29 salmos e hinos que Spurgeon escreveu, com o prefácio',
    capa: 'assets/imagens/capa_nosso_proprio_hinario.webp',
    totalDeCapitulos: 30,
  ),
  ObraDaBiblioteca(
    slug: 'conversas_de_joao_lavrador',
    titulo: 'Conversas de João Lavrador',
    subtitulo: 'Conselhos simples para gente simples',
    capa: 'assets/imagens/capa_conversas_de_joao_lavrador.webp',
    totalDeCapitulos: 25,
  ),
  ObraDaBiblioteca(
    slug: 'tesouro_de_davi',
    titulo: 'Tesouro de Davi',
    // 149 capítulos, não 150: o Salmo 119 é o Alfabeto de Ouro, um livro à
    // parte (ver `alfabeto_de_ouro` abaixo). O subtítulo avisa, para o sumário
    // não parecer ter um salmo faltando.
    subtitulo:
        'Spurgeon sobre os Salmos, menos o 119, que está no Alfabeto de Ouro',
    capa: 'assets/imagens/capa_tesouro_de_davi.webp',
    totalDeCapitulos: 149,
  ),
  ObraDaBiblioteca(
    slug: 'penas_para_flechas',
    titulo: 'Penas para Flechas',
    subtitulo: 'Ilustrações para pregadores e mestres, de A a Z',
    capa: 'assets/imagens/capa_penas_para_flechas.webp',
    totalDeCapitulos: 24,
  ),
  ObraDaBiblioteca(
    slug: 'licoes_aos_meus_alunos',
    titulo: 'Lições aos Meus Alunos',
    subtitulo: 'Para ministros e pregadores',
    capa: 'assets/imagens/capa_licoes_aos_meus_alunos.webp',
    totalDeCapitulos: 31,
  ),
  ObraDaBiblioteca(
    slug: 'tipos_e_emblemas',
    titulo: 'Tipos e Emblemas',
    subtitulo: 'Dezesseis sermões sobre figuras da Escritura',
    capa: 'assets/imagens/capa_tipos_e_emblemas.webp',
    totalDeCapitulos: 17,
    deSermoes: true,
    secao: SecaoDaBiblioteca.sermoes,
  ),
  ObraDaBiblioteca(
    slug: 'comentando_e_comentarios',
    titulo: 'Comentando e Comentários',
    subtitulo: 'Como expor a Escritura e quais comentários ler',
    capa: 'assets/imagens/capa_comentando_e_comentarios.webp',
    totalDeCapitulos: 9,
  ),
  ObraDaBiblioteca(
    slug: 'o_tabernaculo_metropolitano_sua_historia_e_obra',
    titulo: 'O Tabernáculo Metropolitano',
    subtitulo: 'Sua história e obra, de Keach a Spurgeon',
    capa:
        'assets/imagens/capa_o_tabernaculo_metropolitano_sua_historia_e_obra.webp',
    totalDeCapitulos: 16,
  ),
  ObraDaBiblioteca(
    slug: 'as_gloriosas_realizacoes_de_cristo',
    titulo: 'As Gloriosas Realizações de Cristo',
    subtitulo: 'O que Cristo realizou por nós',
    capa: 'assets/imagens/capa_as_gloriosas_realizacoes_de_cristo.webp',
    totalDeCapitulos: 8,
    deSermoes: true,
    secao: SecaoDaBiblioteca.sermoes,
  ),
  ObraDaBiblioteca(
    slug: 'a_biblia_e_o_jornal',
    titulo: 'A Bíblia e o Jornal',
    subtitulo: 'Notícias de 1878 lidas à luz da Escritura',
    capa: 'assets/imagens/capa_a_biblia_e_o_jornal.webp',
    totalDeCapitulos: 46,
  ),
  ObraDaBiblioteca(
    slug: 'o_consolador_dos_aflitos',
    titulo: 'O Consolador dos Aflitos',
    subtitulo: 'Sete discursos sobre Isaías 61 para os que choram',
    capa: 'assets/imagens/capa_o_consolador_dos_aflitos.webp',
    totalDeCapitulos: 8,
    deSermoes: true,
    secao: SecaoDaBiblioteca.sermoes,
  ),
  ObraDaBiblioteca(
    slug: 'pregadores_excentricos',
    titulo: 'Pregadores Excêntricos',
    subtitulo: 'Por que pregadores excêntricos merecem defesa',
    capa: 'assets/imagens/capa_pregadores_excentricos.webp',
    totalDeCapitulos: 5,
  ),
  ObraDaBiblioteca(
    slug: 'a_hora_livre',
    titulo: 'A Hora Livre',
    subtitulo: 'Ensaios sobre fé nas situações do dia a dia',
    capa: 'assets/imagens/capa_a_hora_livre.webp',
    totalDeCapitulos: 13,
  ),
  ObraDaBiblioteca(
    slug: 'retratos_de_joao_lavrador',
    titulo: 'Retratos de João Lavrador',
    subtitulo: 'Mais conselhos simples para gente simples',
    capa: 'assets/imagens/capa_retratos_de_joao_lavrador.webp',
    totalDeCapitulos: 39,
  ),
  ObraDaBiblioteca(
    slug: 'conversas_com_lavradores',
    titulo: 'Conversas com Lavradores',
    subtitulo: 'Sermões do campo: arado, semente, ceifa e celeiro',
    capa: 'assets/imagens/capa_conversas_com_lavradores.webp',
    totalDeCapitulos: 19,
    deSermoes: true,
    secao: SecaoDaBiblioteca.sermoes,
  ),
  ObraDaBiblioteca(
    slug: 'flores_de_um_jardim_puritano',
    titulo: 'Flores de um Jardim Puritano',
    subtitulo: 'Ilustrações de Thomas Manton, com meditações de Spurgeon',
    capa: 'assets/imagens/capa_flores_de_um_jardim_puritano.webp',
    totalDeCapitulos: 379,
  ),
  ObraDaBiblioteca(
    slug: 'esbocos_de_sermoes',
    titulo: 'Esboços de Sermões',
    subtitulo: '264 esboços sobre textos bíblicos',
    capa: 'assets/imagens/capa_esbocos_de_sermoes.webp',
    totalDeCapitulos: 264,
    deSermoes: true,
    secao: SecaoDaBiblioteca.sermoes,
  ),
  ObraDaBiblioteca(
    slug: 'somente_pela_graca',
    titulo: 'Somente pela Graça',
    subtitulo:
        'Uma palavra sincera a quem busca a salvação pelo Senhor Jesus Cristo',
    capa: 'assets/imagens/capa_somente_pela_graca.webp',
    totalDeCapitulos: 20,
  ),
  ObraDaBiblioteca(
    slug: 'alfabeto_de_ouro',
    titulo: 'Alfabeto de Ouro',
    subtitulo: 'Comentário devocional ao Salmo 119, letra por letra',
    capa: 'assets/imagens/capa_alfabeto_de_ouro.webp',
    totalDeCapitulos: 23,
  ),
  ObraDaBiblioteca(
    slug: 'segundo_a_promessa',
    titulo: 'Segundo a Promessa',
    subtitulo: 'O modo do Senhor tratar o seu povo escolhido',
    capa: 'assets/imagens/capa_segundo_a_promessa.webp',
    totalDeCapitulos: 20,
  ),
  ObraDaBiblioteca(
    slug: 'os_saleiros',
    titulo: 'Os Saleiros',
    subtitulo: 'Provérbios e sentenças curtas para a vida cristã',
    capa: 'assets/imagens/capa_os_saleiros.webp',
    totalDeCapitulos: 1,
  ),
  ObraDaBiblioteca(
    slug: 'ao_redor_do_portao_estreito',
    titulo: 'Ao Redor do Portão Estreito',
    subtitulo: 'Uma conversa amiga com quem busca a salvação',
    capa: 'assets/imagens/capa_ao_redor_do_portao_estreito.webp',
    totalDeCapitulos: 12,
  ),
  ObraDaBiblioteca(
    slug: 'sermoes_em_velas',
    titulo: 'Sermões em Velas',
    subtitulo: 'Duas conferências sobre as lições de uma vela comum',
    capa: 'assets/imagens/capa_sermoes_em_velas.webp',
    totalDeCapitulos: 2,
  ),
  ObraDaBiblioteca(
    slug: 'memorias_de_stambourne',
    titulo: 'Memórias de Stambourne',
    subtitulo: 'A aldeia da infância e a igreja do avô',
    capa: 'assets/imagens/capa_memorias_de_stambourne.webp',
    totalDeCapitulos: 13,
  ),
  ObraDaBiblioteca(
    slug: 'o_maior_combate_do_mundo',
    titulo: 'O Maior Combate do Mundo',
    subtitulo: 'A última conferência de Spurgeon aos pastores',
    capa: 'assets/imagens/capa_o_maior_combate_do_mundo.webp',
    totalDeCapitulos: 4,
  ),
  ObraDaBiblioteca(
    slug: 'mensagens_a_multidao',
    titulo: 'Mensagens à Multidão',
    subtitulo: 'Doze sermões escolhidos pelo próprio Spurgeon',
    capa: 'assets/imagens/capa_mensagens_a_multidao.webp',
    totalDeCapitulos: 14,
    deSermoes: true,
    secao: SecaoDaBiblioteca.sermoes,
  ),
  ObraDaBiblioteca(
    slug: 'o_fio_do_labirinto',
    titulo: 'O Fio do Labirinto',
    subtitulo: 'Uma voz em favor da fé honesta',
    capa: 'assets/imagens/capa_o_fio_do_labirinto.webp',
    totalDeCapitulos: 68,
  ),
  ObraDaBiblioteca(
    slug: 'o_evangelho_do_reino',
    titulo: 'O Evangelho do Reino',
    subtitulo: 'Uma exposição popular do Evangelho de Mateus',
    capa: 'assets/imagens/capa_o_evangelho_do_reino.webp',
    totalDeCapitulos: 28,
  ),
  ObraDaBiblioteca(
    slug: 'o_pastor_em_oracao',
    titulo: 'O Pastor em Oração',
    subtitulo: 'Vinte e seis orações públicas, de 1877 a 1887',
    capa: 'assets/imagens/capa_o_pastor_em_oracao.webp',
    totalDeCapitulos: 33,
  ),
  ObraDaBiblioteca(
    slug: 'a_arte_de_ilustrar',
    titulo: 'A Arte de Ilustrar',
    subtitulo: 'Cinco conferências sobre a arte de ilustrar',
    capa: 'assets/imagens/capa_a_arte_de_ilustrar.webp',
    totalDeCapitulos: 5,
  ),
  ObraDaBiblioteca(
    slug: 'o_ganhador_de_almas',
    titulo: 'O Ganhador de Almas',
    subtitulo: 'Como conduzir os pecadores ao Salvador',
    capa: 'assets/imagens/capa_o_ganhador_de_almas.webp',
    totalDeCapitulos: 15,
  ),
  ObraDaBiblioteca(
    slug: 'ate_que_ele_venha',
    titulo: 'Até que Ele Venha',
    subtitulo: 'Meditações e discursos para a Ceia do Senhor',
    capa: 'assets/imagens/capa_ate_que_ele_venha.webp',
    totalDeCapitulos: 21,
    deSermoes: true,
    secao: SecaoDaBiblioteca.sermoes,
  ),
  ObraDaBiblioteca(
    slug: 'conselhos_aos_obreiros_cristaos',
    titulo: 'Conselhos aos Obreiros Cristãos',
    subtitulo: 'Dezenove discursos para quem trabalha na seara',
    capa: 'assets/imagens/capa_conselhos_aos_obreiros_cristaos.webp',
    totalDeCapitulos: 19,
  ),
  ObraDaBiblioteca(
    slug: 'flechas_farpadas',
    titulo: 'Flechas Farpadas',
    subtitulo: 'Ilustrações e histórias dos sermões, em ordem alfabética',
    capa: 'assets/imagens/capa_flechas_farpadas.webp',
    totalDeCapitulos: 23,
  ),
  ObraDaBiblioteca(
    slug: 'nos_nos_esforcamos',
    titulo: 'Nós nos Esforçamos',
    subtitulo: 'Palavras aos jovens que servem a Cristo',
    capa: 'assets/imagens/capa_nos_nos_esforcamos.webp',
    totalDeCapitulos: 19,
  ),
  ObraDaBiblioteca(
    slug: 'autobiografia',
    titulo: 'Autobiografia',
    subtitulo: 'Diário, cartas e registros de C. H. Spurgeon',
    capa: 'assets/imagens/capa_autobiografia.webp',
    totalDeCapitulos: 106,
  ),
  ObraDaBiblioteca(
    slug: 'pescadores_de_criancas',
    titulo: 'Pescadores de Crianças',
    subtitulo: 'Para pais e mestres',
    capa: 'assets/imagens/capa_pescadores_de_criancas.webp',
    totalDeCapitulos: 23,
  ),
  ObraDaBiblioteca(
    slug: 'cristo_no_antigo_testamento',
    titulo: 'Cristo no Antigo Testamento',
    subtitulo: 'Sessenta sermões sobre os tipos e as profecias do Messias',
    capa: 'assets/imagens/capa_cristo_no_antigo_testamento.webp',
    totalDeCapitulos: 61,
    deSermoes: true,
    secao: SecaoDaBiblioteca.sermoes,
  ),
  ObraDaBiblioteca(
    slug: 'um_ministerio_completo',
    titulo: 'Um Ministério Completo',
    subtitulo: 'Doze discursos aos pastores nas conferências do Colégio',
    capa: 'assets/imagens/capa_um_ministerio_completo.webp',
    totalDeCapitulos: 12,
  ),
  ObraDaBiblioteca(
    slug: 'apenas_uma_reuniao_de_oracao',
    titulo: 'Apenas uma Reunião de Oração',
    subtitulo: 'Quarenta discursos nas reuniões de oração do Tabernáculo',
    capa: 'assets/imagens/capa_apenas_uma_reuniao_de_oracao.webp',
    totalDeCapitulos: 41,
  ),
  ObraDaBiblioteca(
    slug: 'quadros_do_peregrino',
    titulo: 'Quadros do Peregrino',
    subtitulo: 'Conferências sobre O Peregrino, de John Bunyan',
    capa: 'assets/imagens/capa_quadros_do_peregrino.webp',
    totalDeCapitulos: 21,
  ),
  ObraDaBiblioteca(
    slug: 'oracoes_de_spurgeon',
    titulo: 'As Orações de C. H. Spurgeon',
    subtitulo: 'Vinte e seis orações públicas e um sermão sobre a oração',
    capa: 'assets/imagens/capa_oracoes_de_spurgeon.webp',
    totalDeCapitulos: 28,
  ),
  ObraDaBiblioteca(
    slug: 'cartas_de_spurgeon',
    titulo: 'Cartas de Spurgeon',
    subtitulo: 'Cartas à família e aos amigos, de 1850 a 1892',
    capa: 'assets/imagens/capa_cartas_de_spurgeon.webp',
    totalDeCapitulos: 28,
  ),
];

/// A revista *A Espada e a Colher de Pedreiro*, ainda sem tradução: mora
/// fora de [obrasDaBiblioteca] para não entrar na estante de sempre, na
/// busca nem nos planos antes da hora. Na Biblioteca dividida ela ocupa a
/// seção Revistas e abre pelo original em inglês
/// (`assets/biblioteca/revista/a_espada_e_a_colher_de_pedreiro_en.json`,
/// arquivo local fora do git, ver [ObraDaBiblioteca.textoEmIngles]); quando
/// a tradução fechar, o `.json` final substitui o `_en` e ela passa para
/// [obrasDaBiblioteca] como as outras obras.
const obraDaRevista = ObraDaBiblioteca(
  slug: 'a_espada_e_a_colher_de_pedreiro',
  titulo: 'A Espada e a Colher de Pedreiro',
  subtitulo: 'A revista mensal de Spurgeon, desde 1865 · em inglês',
  capa: 'assets/imagens/capa_a_espada_e_a_colher_de_pedreiro.webp',
  totalDeCapitulos: 1046,
  secao: SecaoDaBiblioteca.revistas,
  textoEmIngles: true,
);

/// Os dois púlpitos, ainda sem tradução: como a revista, moram fora de
/// [obrasDaBiblioteca] e só ocupam a seção Sermões da Biblioteca dividida,
/// abrindo pelo original em inglês (arquivo local fora do git, ver
/// [ObraDaBiblioteca.textoEmIngles]), com busca por nome e número e filtros
/// por livro da Bíblia e ano derivados do próprio texto (ver
/// `sermoes.dart`); tema só quando a tradução o classificar. O de New Park
/// Street é um JSON só (`assets/biblioteca/sermoes/<slug>_en.json`); o do
/// Tabernáculo Metropolitano é dividido, um JSON por sermão na pasta dele
/// ([ObraDaBiblioteca.textoDividido]), porque inteiro ele passa do limite
/// de arquivo do GitHub. Quando cada tradução fechar, o texto final
/// substitui o `_en` e a obra passa para [obrasDaBiblioteca] como as
/// outras.
const obrasDosPulpitos = [
  ObraDaBiblioteca(
    slug: 'o_pulpito_de_new_park_street',
    titulo: 'O Púlpito de New Park Street',
    subtitulo: 'Sermões 1 a 347 · em inglês',
    capa: 'assets/imagens/capa_o_pulpito_de_new_park_street.webp',
    totalDeCapitulos: 335,
    deSermoes: true,
    secao: SecaoDaBiblioteca.sermoes,
    textoEmIngles: true,
  ),
  ObraDaBiblioteca(
    slug: 'o_pulpito_do_tabernaculo_metropolitano',
    titulo: 'O Púlpito do Tabernáculo Metropolitano',
    subtitulo: 'Sermões 348 a 3563 · em inglês',
    capa: 'assets/imagens/capa_o_pulpito_do_tabernaculo_metropolitano.webp',
    totalDeCapitulos: 3225,
    deSermoes: true,
    secao: SecaoDaBiblioteca.sermoes,
    textoEmIngles: true,
    textoDividido: true,
  ),
];

/// As obras ainda em inglês, fora do catálogo: a revista e os dois
/// púlpitos. Só a Biblioteca dividida as mostra e abre.
const obrasEmIngles = [obraDaRevista, ...obrasDosPulpitos];

/// A obra que a rota `/biblioteca/<slug>` abre: o catálogo e, atrás da
/// Biblioteca dividida, as obras ainda em inglês. Quem chama decide o
/// portão; planos, busca e o resto do app continuam só com [obraPorSlug].
ObraDaBiblioteca? obraParaAbrir(String slug) {
  for (final obra in [...obrasDaBiblioteca, ...obrasEmIngles]) {
    if (obra.slug == slug) return obra;
  }
  return null;
}

ObraDaBiblioteca? obraPorSlug(String slug) {
  for (final obra in obrasDaBiblioteca) {
    if (obra.slug == slug) return obra;
  }
  return null;
}

/// Carrega e guarda em memória os capítulos de cada livro, uma leitura do
/// asset por livro.
class Biblioteca {
  Biblioteca._();

  static final instancia = Biblioteca._();

  final Map<String, List<CapituloDoLivro>> _livros = {};

  /// Marcado só depois do `await`, no `finally`: uma segunda chamada
  /// concorrente paga outra leitura do asset em vez de receber `null` de um
  /// livro que ainda está carregando (mesma regra de `Conteudo`).
  final Map<String, bool> _tentou = {};

  /// Esquece o que se sabe de um livro, para o "Tentar de novo" poder ler o
  /// asset outra vez depois de uma falha. Só deve ser chamado por uma ação
  /// explícita do usuário: a falha fica guardada para não repetir a leitura a
  /// cada redesenho.
  void esquecer(String slug) {
    _livros.remove(slug);
    _tentou.remove(slug);
    _capitulosDivididos.removeWhere((chave, _) => chave.startsWith('$slug/'));
  }

  /// Capítulos inteiros já lidos de obra dividida, por `slug/índice`: o
  /// índice guarda só o início de cada um, e reler o arquivo a cada volta
  /// ao sermão seria pagar a leitura de novo à toa.
  final Map<String, CapituloDoLivro> _capitulosDivididos = {};

  /// Se o livro já foi lido do asset e está em memória.
  bool carregado(String slug) => _livros.containsKey(slug);

  /// O título do capítulo [capitulo] (a partir de 1, como na URL), sem ler o
  /// asset: `null` se o livro ainda não foi carregado ou o número não existe.
  /// Serve a quem precisa do título na hora, como o da aba do navegador.
  String? tituloDoCapitulo(String slug, int capitulo) {
    final capitulos = _livros[slug];
    if (capitulos == null || capitulo < 1 || capitulo > capitulos.length) {
      return null;
    }
    return capitulos[capitulo - 1].titulo;
  }

  /// Os capítulos do livro, ou `null` se o asset não existe ou está
  /// quebrado. Na obra dividida é o índice: título, metadados e os
  /// primeiros parágrafos de cada capítulo, sem o texto inteiro — quem
  /// abre um capítulo pede [capitulo].
  Future<List<CapituloDoLivro>?> capitulos(String slug) async {
    final guardado = _livros[slug];
    if (guardado != null) return guardado;
    if (_tentou[slug] == true) return null;
    try {
      return _livros[slug] = await _lerCapitulos(slug);
    } catch (erro, pilha) {
      Registro.erro('Biblioteca.capitulos($slug)', erro, pilha);
      return null;
    } finally {
      _tentou[slug] = true;
    }
  }

  /// Um capítulo inteiro, pelo índice a partir de 0. Na obra de um JSON só
  /// é o capítulo da lista de [capitulos]; na dividida, lê o arquivo dele
  /// (`<pastaDoAsset>/<slug>/<arquivo>` do índice) e guarda em memória.
  /// `null` se o livro ou o capítulo não existe ou o arquivo quebrou.
  Future<CapituloDoLivro?> capitulo(String slug, int indice) async {
    final capitulos = await this.capitulos(slug);
    if (capitulos == null || indice < 0 || indice >= capitulos.length) {
      return null;
    }
    final doIndice = capitulos[indice];
    final arquivo = doIndice.arquivo;
    if (arquivo == null) return doIndice;
    final guardado = _capitulosDivididos['$slug/$indice'];
    if (guardado != null) return guardado;
    try {
      final obra = obraParaAbrir(slug);
      final pasta = obra?.pastaDoAsset ?? 'assets/biblioteca/livros';
      final cru = await lerAsset('$pasta/$slug/$arquivo');
      var inteiro = CapituloDoLivro.doJson(
        json.decode(cru) as Map<String, dynamic>,
      );
      if (arquivo.endsWith('_en.json')) {
        inteiro = _comMetadadosDoIngles(inteiro);
      }
      // O índice manda no título e nos metadados (é ele que a tradução
      // classifica); o arquivo traz os parágrafos inteiros.
      inteiro = CapituloDoLivro(
        titulo: doIndice.titulo,
        paragrafos: inteiro.paragrafos,
        numero: doIndice.numero ?? inteiro.numero,
        ano: doIndice.ano ?? inteiro.ano,
        tema: doIndice.tema ?? inteiro.tema,
        arquivo: arquivo,
      );
      return _capitulosDivididos['$slug/$indice'] = inteiro;
    } catch (erro, pilha) {
      Registro.erro('Biblioteca.capitulo($slug, $indice)', erro, pilha);
      return null;
    }
  }

  /// Os capítulos do asset final (`<slug>.json`); sem ele, os do original
  /// em inglês (`<slug>_en.json`), que só existe na máquina de quem traduz
  /// e nunca vai para o git nem para o pacote publicado. É a troca que o
  /// fechamento da tradução faz: entra o `.json` final, o `_en` sai. Na
  /// obra dividida o mesmo vale para o índice (`indice.json` /
  /// `indice_en.json` na pasta da obra).
  Future<List<CapituloDoLivro>> _lerCapitulos(String slug) async {
    // A pasta é a da seção da obra (livros, revista ou sermões); slug fora
    // do catálogo e das obras em inglês cai em livros e falha como antes.
    final obra = obraParaAbrir(slug);
    final pasta = obra?.pastaDoAsset ?? 'assets/biblioteca/livros';
    if (obra?.textoDividido ?? false) {
      try {
        return _decodificar(await lerAsset('$pasta/$slug/indice.json'));
      } catch (_) {
        final capitulos = _decodificar(
          await lerAsset('$pasta/$slug/indice_en.json'),
        );
        return [for (final c in capitulos) _comMetadadosDoIngles(c)];
      }
    }
    try {
      return _decodificar(await lerAsset('$pasta/$slug.json'));
    } catch (_) {
      final capitulos = _decodificar(await lerAsset('$pasta/${slug}_en.json'));
      return [for (final c in capitulos) _comMetadadosDoIngles(c)];
    }
  }

  List<CapituloDoLivro> _decodificar(String cru) {
    final dados = json.decode(cru) as Map<String, dynamic>;
    return [
      for (final c in dados['capitulos'] as List)
        CapituloDoLivro.doJson(c as Map<String, dynamic>),
    ];
  }

  /// Número e ano derivados do próprio texto em inglês, sem inventar o
  /// que a fonte não tem: o número abre o título do sermão ("35. ...") e
  /// o ano mora na linha "Delivered on ..." dos púlpitos ou no título do
  /// texto da revista ("January 1865: ...", "Preface to the 1865
  /// Volume"). Tema a fonte não traz: fica nulo até a tradução classificar.
  CapituloDoLivro _comMetadadosDoIngles(CapituloDoLivro capitulo) {
    if (capitulo.numero != null && capitulo.ano != null) return capitulo;
    final numero =
        capitulo.numero ??
        int.tryParse(
          RegExp(r'^(\d+)').firstMatch(capitulo.titulo.trim())?[1] ?? '',
        );
    var ano = capitulo.ano;
    if (ano == null) {
      for (final trecho in [capitulo.titulo, ...capitulo.paragrafos.take(1)]) {
        final achado = RegExp(r'\b(18[0-9]{2})\b').firstMatch(trecho);
        if (achado != null) {
          ano = int.parse(achado[1]!);
          break;
        }
      }
    }
    if (numero == capitulo.numero && ano == capitulo.ano) return capitulo;
    return CapituloDoLivro(
      titulo: capitulo.titulo,
      paragrafos: capitulo.paragrafos,
      numero: numero,
      ano: ano,
      tema: capitulo.tema,
      arquivo: capitulo.arquivo,
    );
  }
}
