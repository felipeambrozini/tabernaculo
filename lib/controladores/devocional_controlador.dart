import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../dados/canon.dart';
import '../dados/conteudo.dart';
import '../dados/modelos.dart';
import '../funcoes/datas.dart';
import '../telas/busca.dart';
import '../telas/devocional.dart';

/// Estado e ações da tela de devocional: data e leitura atuais, navegação
/// entre leituras e o carregamento do devocional do dia. A tela só monta a
/// UI e escuta este controller — toda decisão mora aqui.
class DevocionalControlador extends ChangeNotifier {
  DevocionalControlador({
    DateTime? dataInicial,
    Leitura? leituraInicial,
    LivroDoDevocional? livroInicial,
    this.daBusca = false,
  }) : data = dataInicial ?? DateTime.now(),
       leitura = leituraInicial ?? Leitura.pelaHora(DateTime.now().hour),
       // Data sem livro é link antigo, nota ou botão de plano: todos falam de
       // *Manhã e Noite*, que abre expandido. Sem data nem livro (o toque na
       // aba), os dois blocos ficam recolhidos.
       livro =
           livroInicial ??
           (dataInicial == null ? null : LivroDoDevocional.manhaENoite);

  DateTime data;
  Leitura leitura;

  /// Aberta por cima da busca, e não na aba Devocional: a tela não está na
  /// URL, então trocar de leitura ou de dia muda só ela. Um `go` mudaria a aba
  /// de baixo, com esta tela ainda na frente, e pareceria que nada aconteceu.
  final bool daBusca;

  /// O bloco aberto em Manhã e em Noite, quando *O Intérprete* está ligado:
  /// o último que a pessoa expandiu, ou o que veio na URL.
  LivroDoDevocional? livro;

  /// Aplica a data/leitura vindas de fora (a URL, via `didUpdateWidget`): o
  /// go_router chaveia a página pelo caminho, sem os parâmetros, então ir de
  /// `/manha` a `/manha?data=...` atualiza o widget no lugar, sem recriar o
  /// controller. Sem isto, o calendário escrevia a URL mas a tela não mudava.
  ///
  /// Devolve o livro que a URL pediu e que ainda não era o [livro] aberto,
  /// para a tela expandir o bloco dele.
  LivroDoDevocional? atualizarSeMudou({
    DateTime? dataInicial,
    Leitura? leituraInicial,
    LivroDoDevocional? livroInicial,
  }) {
    final novaData = dataInicial ?? DateTime.now();
    final novaLeitura = leituraInicial ?? leitura;
    final mudouDeDia = !_mesmoDia(novaData, data);
    final novoLivro =
        livroInicial ??
        (dataInicial != null && mudouDeDia
            ? LivroDoDevocional.manhaENoite
            : livro);
    final pedido = novoLivro == livro ? null : novoLivro;
    livro = novoLivro;
    if (novaLeitura == leitura && !mudouDeDia) return pedido;
    data = novaData;
    leitura = novaLeitura;
    notifyListeners();
    return pedido;
  }

  /// A pessoa abriu ou recolheu um bloco. A URL acompanha, sem entrada nova no
  /// histórico, para o F5 e o "Ler tudo" da Hoje encontrarem a tela certa: sem
  /// isto, recolher o bloco e tocar em "Ler tudo" de novo levava à mesma URL,
  /// e ele continuava recolhido.
  ///
  /// [abertos] são os blocos que ficaram abertos: recolhido o último que se
  /// expandiu, vale o outro, para a troca de dia não fechar o que se lê.
  void aoMudarBloco(
    BuildContext context,
    LivroDoDevocional qual, {
    required List<LivroDoDevocional> abertos,
  }) {
    final novo = abertos.contains(qual)
        ? qual
        : abertos.contains(livro)
        ? livro
        : abertos.firstOrNull;
    if (novo == livro) return;
    livro = novo;
    if (daBusca) return;
    final roteador = GoRouter.maybeOf(context);
    if (roteador == null) return;
    Router.neglect(
      context,
      () => roteador.go(caminhoDaLeitura(leitura, data, livro: livro)),
    );
  }

  Future<void> escolherData(BuildContext context) async {
    final escolhida = await showDatePicker(
      context: context,
      initialDate: data,
      // O devocional é anual e se repete, então a janela é só um intervalo
      // confortável para navegar, não um limite de conteúdo.
      firstDate: DateTime(data.year - 5),
      lastDate: DateTime(data.year + 5, 12, 31),
      helpText: 'Escolha a data do devocional',
    );
    if (escolhida != null && context.mounted) {
      irPara(context, leitura, escolhida);
    }
  }

  /// A busca abre na aba de devocionais: quem pesquisa daqui procura
  /// devocional, não versículo.
  void abrirBusca(BuildContext context) => Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => const TelaBusca(abaInicial: AbaDaBusca.devocionais),
    ),
  );

  /// Navega para a leitura com a data na URL (`/devocional/manha?data=dd-mm-aaaa`):
  /// o chip, o calendário e o "voltar para hoje" escrevem a URL, e a rota
  /// (main.dart) reconstrói a tela com `dataInicial`. A data de hoje não
  /// aparece na URL de propósito, para o link continuar limpo.
  void irPara(BuildContext context, Leitura novaLeitura, DateTime novaData) {
    if (novaLeitura == leitura && _mesmoDia(novaData, data)) return;
    if (daBusca) {
      data = novaData;
      leitura = novaLeitura;
      notifyListeners();
      return;
    }
    GoRouter.of(
      context,
    ).go(caminhoDaLeitura(novaLeitura, novaData, livro: livro));
  }

  /// O caminho da aba Devocional numa leitura e num dia
  /// (`/devocional/manha`, `/devocional/noite?data=dd-mm-aaaa`): o mesmo que
  /// main.dart declara, para quem leva até a leitura de fora da aba (a prévia
  /// da Hoje) cair na própria aba.
  ///
  /// O [livro] só entra na URL quando *O Intérprete* está ligado, e nunca em
  /// Promessas, que não tem blocos.
  static String caminhoDaLeitura(
    Leitura leitura,
    DateTime data, {
    LivroDoDevocional? livro,
  }) {
    final parametros = {
      if (!_mesmoDia(data, DateTime.now())) 'data': parametroDeData(data),
      if (livro != null && temBlocos(leitura)) 'livro': livro.parametro,
    };
    return Uri(
      path: '/devocional/${leitura.name}',
      queryParameters: parametros.isEmpty ? null : parametros,
    ).toString();
  }

  /// O mesmo caminho a partir do `?data=` cru de uma URL (os redirects de
  /// main.dart), normalizado no formato brasileiro: um link antigo
  /// (`aaaa-mm-dd`) chega aqui assim e sai daqui no padrão novo.
  static String caminhoDaLeituraPeloParametro(Leitura leitura, String? data) {
    final dia = dataDoParametro(data);
    return Uri(
      path: '/devocional/${leitura.name}',
      queryParameters: dia == null ? null : {'data': parametroDeData(dia)},
    ).toString();
  }

  /// Link absoluto da leitura atual, o mesmo caminho que main.dart declara
  /// para cada leitura (`/devocional/manha`, `/devocional/noite`,
  /// `/devocional/promessas`): quem abre o link cai direto nela. Vai no texto
  /// de Compartilhar do cartão.
  ///
  /// A data vai sempre, mesmo quando é hoje: quem recebe pode abrir o link no
  /// dia seguinte, e sem ela cairia no devocional do dia em que abriu, não no
  /// que foi mandado. A navegação ([irPara]) continua omitindo a data de hoje
  /// para a URL da tela ficar limpa. O livro só vai no link de *O Intérprete*:
  /// sem ele, a data já abre *Manhã e Noite*.
  String linkDaLeitura({LivroDoDevocional? livro}) =>
      '${enderecoDoSite}devocional/${leitura.name}?data=${parametroDeData(data)}'
      '${livro == null ? '' : '&livro=${livro.parametro}'}';

  /// O ano entra na comparação: a data da URL é completa, e "19 de agosto"
  /// de um ano não é o mesmo dia de outro. Sem ele, escolher no calendário o
  /// mesmo dia e mês de um ano diferente não navegava, e a tela ficava presa.
  static bool _mesmoDia(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  bool ehHoje(DateTime hoje) => _mesmoDia(data, hoje);

  Future<Devocional?> carregar() {
    final periodo = leitura.periodo;
    return periodo == null
        ? Conteudo.instancia.promessa(data)
        : Conteudo.instancia.devocional(data, periodo);
  }
}
