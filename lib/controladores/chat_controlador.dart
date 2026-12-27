import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../dados/conversador.dart';
import '../dados/denuncias.dart';
import '../dados/estado.dart';
import '../dados/ia.dart';
import '../dados/modelos.dart';
import '../dados/nuvem.dart';
import '../dados/personas.dart';
import '../dados/recursos.dart';
import '../dados/registro.dart';
import '../funcoes/aviso.dart';
import '../telas/chat.dart';
import '../widgets/denuncia_de_resposta.dart';

/// Estado e ações da tela de chat: o conversador (pergunta/resposta com a
/// IA), o campo de mensagem, a rolagem e o aviso de corte da conversa. A tela
/// só monta a UI e escuta este controller — toda decisão mora aqui.
class ChatControlador extends ChangeNotifier {
  ChatControlador({required this.persona, this.conversaId}) {
    rolagem.addListener(_aoRolar);
  }

  final Persona persona;
  final String? conversaId;

  final controle = TextEditingController();
  final rolagem = ScrollController();

  /// A conversa nova recebe o id só na primeira mensagem (o [Conversador]
  /// chama o Estado); quando isso acontece, a URL ganha o id no lugar de
  /// `/conversa`, para um F5 ou um link reabrirem a conversa de verdade.
  bool rotaAtualizada = false;

  /// O turno da conversa: registra a pergunta, chama a IA e grava a resposta.
  ///
  /// Nasce em [iniciar] (precisa do [EscopoDoEstado], que não pode ser
  /// consultado no initState) e morre com o controller.
  Conversador? conversador;

  /// Estado de corte da conversa na abertura: o snackbar de corte é só para
  /// o momento em que ele acontece, não para a conversa que já abriu cortada
  /// (essa mostra a nota quieta no topo).
  bool cortadaAnterior = false;

  void Function()? _ouvinteConversador;

  /// Se a conversa estava perto do fim na última rolagem de verdade. É o que
  /// decide a rolagem automática: quem subiu para reler o histórico não é
  /// puxado de volta quando a resposta chega. Guardado à parte porque a
  /// chegada da mensagem estica o fim da lista antes de qualquer rolagem —
  /// medir na hora diria "longe do fim" para quem estava colado nele.
  bool _pertoDoFim = true;

  /// O "respondendo" anterior, para a rolagem também valer na volta dele:
  /// é nessa virada que a resposta (ou o erro) acabou de nascer no fim da
  /// lista, fora da tela se ninguém rolar.
  bool _respondendoAnterior = false;

  /// A preferência de animações reduzidas, lida do contexto a cada aviso do
  /// conversador: sem ela, a rolagem automática viraria salto seco para
  /// quem pediu menos movimento — ou animação para quem pediu nenhuma.
  bool _reduzirMovimento = false;

  /// A tela foi fechada antes de a resposta chegar; não notificar nem mexer
  /// em campo nenhum depois do dispose.
  bool _descartado = false;

  /// Cria o [conversador] e retoma uma resposta interrompida. Chamado do
  /// initState da tela, depois do primeiro frame — é aqui, e não no
  /// construtor, porque depende do [EscopoDoEstado] via [context].
  void iniciar(BuildContext context) {
    _reduzirMovimento = MediaQuery.disableAnimationsOf(context);
    final conversadorNovo = Conversador(
      persona: persona,
      estado: EscopoDoEstado.de(context),
      chamar: perguntar,
      conversaId: conversaId,
      semLimite: () => Recursos.conversasSemLimite,
      conferirUso: () => Nuvem.instancia.conferirUsoDasConversas(),
    );
    conversador = conversadorNovo;
    _ouvinteConversador = () => aoMudarConversador(context);
    conversadorNovo.addListener(_ouvinteConversador!);
    // Reabrir depois de uma resposta interrompida: a última pergunta ficou
    // pendente, e a tela oferece "Tentar de novo" em vez de deixar a
    // pergunta respondida pelo silêncio.
    cortadaAnterior =
        conversaId != null &&
        (EscopoDoEstado.de(
              context,
            ).conversaDe(persona.id, conversaId!)?.cortada ??
            false);
    conversadorNovo.retomarInterrompida();
    // Reabrir cai na última fala, não no topo: cada retomada começava com
    // uma rolagem cheia manual. A segunda passada, agendada dentro do
    // primeiro callback, roda no frame seguinte, quando a lista já mede os
    // extents de verdade (a primeira medida é por estimativa).
    final id = conversadorNovo.id ?? conversaId;
    if (id != null &&
        EscopoDoEstado.de(context).mensagensDe(persona.id, id).isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!rolagem.hasClients) return;
        rolagem.jumpTo(rolagem.position.maxScrollExtent);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!rolagem.hasClients) return;
          rolagem.jumpTo(rolagem.position.maxScrollExtent);
        });
      });
    }
    notifyListeners();
  }

  /// O conversador notificou (resposta chegou, erro, interrupção): redesenhar
  /// o rodapé e rolar para o fim quando uma resposta começa a vir.
  void aoMudarConversador(BuildContext context) {
    if (_descartado) return;
    _reduzirMovimento = MediaQuery.disableAnimationsOf(context);
    notifyListeners();
    // Rola nas duas viradas do turno: quando a pergunta entra e o
    // "pensando" nasce, e quando a resposta chega e o "respondendo" cai —
    // sem a segunda, a resposta nascia abaixo da tela e só aparecia com
    // uma rolagem manual. Quem está longe do fim não é puxado (ver
    // [_pertoDoFim]).
    final respondendo = conversador?.respondendo ?? false;
    if (respondendo || _respondendoAnterior) rolarParaOFim();
    _respondendoAnterior = respondendo;
    // O corte do teto acontece no Estado, em silêncio; o aviso quieto no
    // topo só aparece na próxima visita. Anunciar na hora em que as falas
    // saem, uma única vez por sessão de tela.
    final id = conversador?.id;
    final cortadaAgora =
        id != null &&
        (EscopoDoEstado.de(context).conversaDe(persona.id, id)?.cortada ??
            false);
    if (cortadaAgora && !cortadaAnterior) {
      mostrarAviso(context, avisoDeCorte);
    }
    cortadaAnterior = cortadaAgora;
    // A conversa nova acabou de ganhar o id; a URL precisa acompanhar, para
    // um F5 ou um link compartilhado reabrirem esta conversa e não outra.
    final idDaRota = conversador?.id;
    if (idDaRota != null && conversaId == null && !rotaAtualizada) {
      rotaAtualizada = true;
      final router = GoRouter.maybeOf(context);
      if (router != null) {
        router.replace('/${persona.slug}/conversa/$idDaRota');
      }
    }
  }

  Future<void> enviar() async {
    final texto = controle.text.trim();
    final conversadorAtual = conversador;
    if (texto.isEmpty ||
        conversadorAtual == null ||
        conversadorAtual.respondendo) {
      return;
    }
    controle.clear();
    await conversadorAtual.enviar(texto);
  }

  /// Para a resposta em andamento: a pergunta fica pendente e a tela oferece
  /// "Tentar de novo" (ver [Conversador.interromper]).
  void interromper() => conversador?.interromper();

  /// Abre o diálogo de denúncia da resposta e grava a escolha em
  /// `denuncias` (ver [Denuncias]). O aviso é dado aqui, não no diálogo: é
  /// o resultado da escrita que interessa a quem denunciou.
  Future<void> denunciar(
    BuildContext context,
    Mensagem resposta,
    Mensagem? pergunta,
  ) async {
    final denuncia = await mostrarDenunciaDeResposta(
      context,
      persona: persona,
      resposta: resposta,
      pergunta: pergunta,
      conversaId: conversador?.id ?? conversaId,
    );
    if (denuncia == null || !context.mounted) return;
    try {
      await Denuncias.registrar(denuncia);
      if (!context.mounted) return;
      mostrarAviso(context, 'Denúncia enviada. Obrigado por avisar.');
    } on DenunciaSemConta {
      if (!context.mounted) return;
      mostrarErro(context, 'Entre na sua conta para denunciar uma resposta.');
    } catch (erro, pilha) {
      // A falha não pode sumir em silêncio: sem isto, o botão parecia não
      // funcionar e a denúncia nunca chegava. O Registro também alimenta o
      // monitoramento remoto da web.
      Registro.erro('Denuncias.registrar', erro, pilha);
      if (!context.mounted) return;
      mostrarErro(
        context,
        'Não foi possível enviar a denúncia agora. Tente de novo.',
      );
    }
  }

  Future<void> limparConversa(BuildContext context) async {
    final id = conversador?.id;
    if (id == null) return;
    final estado = EscopoDoEstado.de(context);
    // Capturado antes dos awaits: o aviso aparece depois do pop, na tela de
    // baixo, quando este contexto já não está montado.
    final mensageiro = ScaffoldMessenger.of(context);
    Conversa? apagada;
    for (final c in estado.conversasDe(persona.id)) {
      if (c.id == id) apagada = c;
    }
    final confirmou = await confirmar(
      context,
      titulo: 'Apagar esta conversa?',
      conteudo:
          'Só esta conversa será apagada deste aparelho, e da cópia na nuvem '
          'se houver. As outras conversas ficam.',
      rotuloDaAcao: 'Apagar',
    );
    if (!confirmou || !context.mounted) return;
    await estado.limparConversa(persona.id, id);
    if (!context.mounted) return;
    Navigator.of(context).pop();
    // Mesmo "Desfazer" do histórico (historico.dart): apagar pelo chat ou
    // pela lista tem a mesma volta.
    final restaurar = apagada;
    mostrarAvisoNo(
      mensageiro,
      'Conversa apagada',
      rotuloDeAcao: restaurar == null ? null : 'Desfazer',
      aoAgir: restaurar == null
          ? null
          : () => estado.restaurarConversa(persona.id, restaurar),
    );
  }

  /// A última rolagem de verdade diz se a conversa estava perto do fim.
  /// O crescimento da lista não dispara isto (a posição não anda), e é
  /// justamente o que preserva o "estava no fim" até a resposta chegar.
  void _aoRolar() {
    if (!rolagem.hasClients) return;
    final posicao = rolagem.position;
    _pertoDoFim = posicao.maxScrollExtent - posicao.pixels <= 160;
  }

  /// Acompanha o fim da conversa com uma rolagem curta, só para quem já
  /// estava perto dele. Com animações reduzidas, salta direto: o destino é
  /// o mesmo, sem o deslize.
  void rolarParaOFim() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_descartado || !rolagem.hasClients || !_pertoDoFim) return;
      final fim = rolagem.position.maxScrollExtent;
      if (_reduzirMovimento) {
        rolagem.jumpTo(fim);
      } else {
        rolagem.animateTo(
          fim,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  @override
  void dispose() {
    _descartado = true;
    final ouvinte = _ouvinteConversador;
    if (ouvinte != null) conversador?.removeListener(ouvinte);
    conversador?.dispose();
    controle.dispose();
    rolagem.removeListener(_aoRolar);
    rolagem.dispose();
    super.dispose();
  }
}
