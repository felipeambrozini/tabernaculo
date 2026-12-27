import 'package:material_ui/material_ui.dart';

import '../widgets/botao.dart';
import '../widgets/movimento.dart';

/// Avisos e confirmações compartilhados: a snackbar com fechamento próprio e o
/// diálogo de confirmação destrutiva. Um lugar só para o comportamento ser o
/// mesmo em toda parte.

/// Divulgação de que o chat responde por inteligência artificial. O mesmo
/// texto em todo lugar em que uma IA fala: o rodapé do chat, que acompanha a
/// conversa em todos os estados, e o histórico vazio — repetir é o que o
/// torna um aviso, não um enfeite.
const avisoDeIa = 'Respostas geradas por inteligência artificial';

/// Divulgação de que introduções e comentários da Bíblia de Estudo não são
/// textos de Spurgeon: a versão curta vai sob o título da obra, em cada
/// abertura de livro; a longa, em Sobre. Sem ela, "Bíblia de Estudo Charles
/// Haddon Spurgeon" leva o leitor a crer que ele escreveu cada linha.
const avisoCurtoDaBibliaDeEstudo =
    'Obra imaginada, escrita com inteligência artificial no estilo de Spurgeon';
const avisoDaBibliaDeEstudo =
    'A Bíblia de Estudo Charles Haddon Spurgeon é uma obra imaginada: a Bíblia '
    'de Estudo que ele poderia ter preparado no fim do ministério. As '
    'introduções aos livros e os comentários dos versículos foram escritos com '
    'inteligência artificial a partir da obra pública de Spurgeon, na voz '
    'dele, e não são textos que ele escreveu. Só as frases dele com fonte '
    'comprovada aparecem como citação, com a obra de origem.';

/// Quanto tempo um aviso de snackbar fica na tela antes de fechar sozinho. Um
/// valor só em todo o projeto: se a duração mudar um dia, muda aqui.
const duracaoDeAviso = Duration(seconds: 3);

/// Quanto tempo um aviso de erro fica na tela. Erro pede mais tempo que
/// confirmação porque quem lê devagar precisa entender o problema (e ver o
/// "Tentar de novo") antes de decidir; três segundos era o mesmo teto de um
/// "Link copiado.".
const duracaoDeErro = Duration(seconds: 8);

/// Quanto tempo fica o aviso de algo que o app fez sozinho, com "Desfazer"
/// (o dia marcado como lido ao fim da leitura). A pessoa não tocou em nada:
/// precisa de tempo para notar, ouvir no leitor de tela e achar o botão.
const duracaoDeAvisoAutomatico = Duration(seconds: 8);

/// Mostra um aviso de confirmação (ação completada, link copiado, dia lido).
/// Para falhas, use [mostrarErro]: fica mais tempo na tela.
void mostrarAviso(
  BuildContext context,
  String texto, {
  String? rotuloDeAcao,
  VoidCallback? aoAgir,
  Duration duracao = duracaoDeAviso,
}) => mostrarAvisoNo(
  ScaffoldMessenger.of(context),
  texto,
  rotuloDeAcao: rotuloDeAcao,
  aoAgir: aoAgir,
  duracao: duracao,
);

/// O mesmo que [mostrarAviso], mas com o messenger já em mãos — o caso das
/// telas que capturam o messenger antes de um `await` e só mostram o aviso
/// depois, quando o contexto pode não estar mais montado.
void mostrarAvisoNo(
  ScaffoldMessengerState mensageiro,
  String texto, {
  String? rotuloDeAcao,
  VoidCallback? aoAgir,
  Duration duracao = duracaoDeAviso,
}) => _mostrarNo(
  mensageiro,
  texto,
  duracao: duracao,
  rotuloDeAcao: rotuloDeAcao,
  aoAgir: aoAgir,
);

/// Mostra um aviso de erro: fica na tela por [duracaoDeErro], não pelos 3s de
/// uma confirmação. Aceita [rotuloDeAcao] de recuperação ("Tentar de novo").
void mostrarErro(
  BuildContext context,
  String texto, {
  String? rotuloDeAcao,
  VoidCallback? aoAgir,
}) => mostrarErroNo(
  ScaffoldMessenger.of(context),
  texto,
  rotuloDeAcao: rotuloDeAcao,
  aoAgir: aoAgir,
);

/// O mesmo que [mostrarErro], mas com o messenger já em mãos (ver
/// [mostrarAvisoNo]).
void mostrarErroNo(
  ScaffoldMessengerState mensageiro,
  String texto, {
  String? rotuloDeAcao,
  VoidCallback? aoAgir,
}) => _mostrarNo(
  mensageiro,
  texto,
  duracao: duracaoDeErro,
  rotuloDeAcao: rotuloDeAcao,
  aoAgir: aoAgir,
);

/// O aviso com ação que ficou na tela para quem usa leitor de tela (ver
/// [_mostrarNo]), enquanto não fecha.
ScaffoldFeatureController<SnackBar, SnackBarClosedReason>? _avisoQueFica;

/// Fecha o aviso que ficou na tela para o leitor de tela, se houver. Sem
/// prazo, ele seguiria a pessoa para outra aba ou outra tela, com um
/// "Desfazer" que ali não diz respeito a nada. Os avisos com prazo fecham
/// sozinhos e não passam por aqui.
void fecharAvisoQueFica() {
  final aviso = _avisoQueFica;
  _avisoQueFica = null;
  aviso?.close();
}

/// Fecha o aviso que fica ([fecharAvisoQueFica]) quando uma tela inteira
/// entra por cima. Folhas e diálogos não contam, e voltar de uma tela também
/// não: o "Desfazer" de algo feito numa tela que fechou continua valendo.
/// Um por Navigator (o raiz e o de cada aba), como pede o [NavigatorObserver].
class ObservadorDoAviso extends NavigatorObserver {
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is PageRoute) fecharAvisoQueFica();
  }
}

/// O corpo comum dos avisos.
///
/// O ScaffoldMessenger tem um timer próprio para isso, mas ele nunca nasce
/// quando o SnackBar tem ação (bug do Flutter, reproduzido em teste):
/// um "Desfazer" ou um "Tentar de novo" deixava o aviso na tela para sempre.
/// Então o fechamento sai daqui, e o `closed` do aviso garante que um fechar
/// tardio não leva junto um aviso mais novo mostrado no meio do caminho.
///
/// A exceção é quem navega com leitor de tela ou acesso por botão
/// (`MediaQuery.accessibleNavigation`): ali o aviso com ação fica até a
/// pessoa fechar, com um X para isso, porque achar o "Desfazer" pelo leitor
/// leva mais que 8 segundos (WCAG 2.2.1, tempo ajustável). O próximo aviso
/// também o substitui.
void _mostrarNo(
  ScaffoldMessengerState mensageiro,
  String texto, {
  required Duration duracao,
  String? rotuloDeAcao,
  VoidCallback? aoAgir,
}) {
  // Sem registrar dependência: o messenger não precisa se reconstruir quando
  // a preferência muda, só ler o valor agora.
  final fica =
      rotuloDeAcao != null &&
      mensageiro.mounted &&
      (mensageiro.context
              .getInheritedWidgetOfExactType<MediaQuery>()
              ?.data
              .accessibleNavigation ??
          false);
  mensageiro.hideCurrentSnackBar();
  final aviso = mensageiro.showSnackBar(
    SnackBar(
      // Texto e ação na mesma linha, na altura de um aviso sem ação: o
      // layout padrão do Material empilha a ação embaixo do texto quando há
      // X de fechar, e o cartão fica com o dobro da altura.
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      content: Row(
        children: [
          Expanded(child: Text(texto)),
          if (rotuloDeAcao != null)
            TextButton(
              onPressed: () {
                aoAgir?.call();
                mensageiro.hideCurrentSnackBar();
              },
              child: Text(rotuloDeAcao),
            ),
          if (fica)
            IconButton(
              icon: const Icon(Icons.close),
              tooltip: 'Fechar',
              onPressed: mensageiro.hideCurrentSnackBar,
            ),
        ],
      ),
      // Quem fica (leitor de tela) não tem prazo: sem SnackBarAction, o
      // timer do messenger fecharia o aviso na duração mesmo assim.
      duration: fica ? const Duration(days: 365) : duracao,
    ),
    snackBarAnimationStyle: mensageiro.mounted
        ? estiloDoMovimento(mensageiro.context)
        : null,
  );
  if (fica) {
    _avisoQueFica = aviso;
    aviso.closed.whenComplete(() {
      if (identical(_avisoQueFica, aviso)) _avisoQueFica = null;
    });
    return;
  }
  var fechou = false;
  aviso.closed.whenComplete(() => fechou = true);
  Future<void>.delayed(duracao, () {
    if (!fechou) {
      mensageiro.hideCurrentSnackBar();
    }
  });
}

/// Diálogo de confirmação de ação destrutiva: "Cancelar" devolve false,
/// [rotuloDaAcao] devolve true. O esqueleto é um só para todas as confirmações
/// do app; os textos e o rótulo da ação são de quem chama.
Future<bool> confirmar(
  BuildContext context, {
  required String titulo,
  required String conteudo,
  required String rotuloDaAcao,
}) async {
  final confirmou = await showDialog<bool>(
    context: context,
    animationStyle: estiloDoMovimento(context),
    builder: (context) => AlertDialog(
      // Rolável: com fonte grande ou celular deitado, um texto longo (o de
      // apagar a conta tem sete linhas) seria cortado, e o "não pode ser
      // desfeita" do fim sumiria.
      scrollable: true,
      title: Text(titulo),
      content: Text(conteudo),
      actions: [
        TabernaculoBotaoTerciario(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancelar'),
        ),
        TabernaculoBotaoPrimario(
          onPressed: () => Navigator.pop(context, true),
          child: Text(rotuloDaAcao),
        ),
      ],
    ),
  );
  return confirmou ?? false;
}
