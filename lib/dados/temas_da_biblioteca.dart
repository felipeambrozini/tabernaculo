import 'biblioteca.dart';
import 'modelos.dart';

/// Os temas do filtro da Biblioteca, na ordem em que aparecem na folha.
enum TemaDaBiblioteca {
  sermoes('Sermões'),
  pregacao('Pregação e ministério'),
  vidaCrista('Vida cristã'),
  salvacao('Salvação'),
  biografia('Biografia e história'),
  estudoBiblico('Estudo bíblico'),
  puritanos('Puritanos');

  const TemaDaBiblioteca(this.nome);

  final String nome;
}

/// O tema de cada livro, um só por livro. Mora fora de `obrasDaBiblioteca`
/// para o cadastro de um livro novo não esbarrar no filtro; o teste
/// `temas_da_biblioteca_test.dart` falha se algum livro da estante ficar sem
/// tema. Já traz os livros que estão sendo traduzidos (os que ainda não estão
/// na estante não aparecem, porque o filtro parte de `obrasDaBiblioteca`).
const temaDaObra = <String, TemaDaBiblioteca>{
  // Sermões.
  'tipos_e_emblemas': TemaDaBiblioteca.sermoes,
  'as_gloriosas_realizacoes_de_cristo': TemaDaBiblioteca.sermoes,
  'o_consolador_dos_aflitos': TemaDaBiblioteca.sermoes,
  'conversas_com_lavradores': TemaDaBiblioteca.sermoes,
  'sermoes_em_velas': TemaDaBiblioteca.sermoes,
  'ate_que_ele_venha': TemaDaBiblioteca.sermoes,
  'apenas_uma_reuniao_de_oracao': TemaDaBiblioteca.sermoes,
  'mensagens_a_multidao': TemaDaBiblioteca.sermoes,
  'cristo_no_antigo_testamento': TemaDaBiblioteca.sermoes,
  // Pregação e ministério.
  'penas_para_flechas': TemaDaBiblioteca.pregacao,
  'licoes_aos_meus_alunos': TemaDaBiblioteca.pregacao,
  'comentando_e_comentarios': TemaDaBiblioteca.pregacao,
  'esbocos_de_sermoes': TemaDaBiblioteca.pregacao,
  'o_maior_combate_do_mundo': TemaDaBiblioteca.pregacao,
  'a_arte_de_ilustrar': TemaDaBiblioteca.pregacao,
  'o_ganhador_de_almas': TemaDaBiblioteca.pregacao,
  'pescadores_de_criancas': TemaDaBiblioteca.pregacao,
  'um_ministerio_completo': TemaDaBiblioteca.pregacao,
  'conselhos_aos_obreiros_cristaos': TemaDaBiblioteca.pregacao,
  'flechas_farpadas': TemaDaBiblioteca.pregacao,
  'nos_nos_esforcamos': TemaDaBiblioteca.pregacao,
  // Vida cristã.
  'o_santo_e_o_seu_salvador': TemaDaBiblioteca.vidaCrista,
  'respigas_entre_os_feixes': TemaDaBiblioteca.vidaCrista,
  'nosso_proprio_hinario': TemaDaBiblioteca.vidaCrista,
  'conversas_de_joao_lavrador': TemaDaBiblioteca.vidaCrista,
  'retratos_de_joao_lavrador': TemaDaBiblioteca.vidaCrista,
  'a_biblia_e_o_jornal': TemaDaBiblioteca.vidaCrista,
  'a_hora_livre': TemaDaBiblioteca.vidaCrista,
  'os_saleiros': TemaDaBiblioteca.vidaCrista,
  'oracoes_de_spurgeon': TemaDaBiblioteca.vidaCrista,
  'o_pastor_em_oracao': TemaDaBiblioteca.vidaCrista,
  // Salvação.
  'somente_pela_graca': TemaDaBiblioteca.salvacao,
  'ao_redor_do_portao_estreito': TemaDaBiblioteca.salvacao,
  'o_fio_do_labirinto': TemaDaBiblioteca.salvacao,
  'segundo_a_promessa': TemaDaBiblioteca.salvacao,
  // Biografia e história.
  'autobiografia': TemaDaBiblioteca.biografia,
  'cartas_de_spurgeon': TemaDaBiblioteca.biografia,
  'o_tabernaculo_metropolitano_sua_historia_e_obra': TemaDaBiblioteca.biografia,
  'pregadores_excentricos': TemaDaBiblioteca.biografia,
  'memorias_de_stambourne': TemaDaBiblioteca.biografia,
  // Estudo bíblico.
  'tesouro_de_davi': TemaDaBiblioteca.estudoBiblico,
  'alfabeto_de_ouro': TemaDaBiblioteca.estudoBiblico,
  'o_evangelho_do_reino': TemaDaBiblioteca.estudoBiblico,
  // Puritanos.
  'um_catecismo_puritano': TemaDaBiblioteca.puritanos,
  'confissao_de_fe_batista_de_1689': TemaDaBiblioteca.puritanos,
  'pedras_lisas_tiradas_de_antigos_riachos': TemaDaBiblioteca.puritanos,
  'flores_de_um_jardim_puritano': TemaDaBiblioteca.puritanos,
  'quadros_do_peregrino': TemaDaBiblioteca.puritanos,
};

/// Os livros da estante com o [tema], na ordem da estante; com `null`, todos.
List<ObraDaBiblioteca> obrasDoTema(TemaDaBiblioteca? tema) => [
  for (final obra in obrasDaBiblioteca)
    if (tema == null || temaDaObra[obra.slug] == tema) obra,
];

/// Os temas que a folha do funil oferece. O funil é da seção Livros, então
/// com a Biblioteca [dividida] só entra tema com obra nessa seção: o tema
/// Sermões, cujas obras moram todas na seção Sermões desde 28/12/2026,
/// sai da folha em vez de abrir uma estante vazia. Sem a dividida, a
/// estante é uma só e vale qualquer obra do catálogo. Um tema cujos livros
/// ainda estão todos em tradução também não abre uma estante vazia.
List<TemaDaBiblioteca> temasDaFolha({required bool dividida}) => [
  for (final tema in TemaDaBiblioteca.values)
    if (obrasDaBiblioteca.any(
      (o) =>
          temaDaObra[o.slug] == tema &&
          (!dividida || o.secaoEfetiva == SecaoDaBiblioteca.livros),
    ))
      tema,
];

/// Os temas da folha com a Biblioteca dividida, o desenho de hoje.
List<TemaDaBiblioteca> get temasComObras => temasDaFolha(dividida: true);
