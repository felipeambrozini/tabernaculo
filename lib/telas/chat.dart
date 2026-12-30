import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';

import '../controladores/chat_controlador.dart';
import '../dados/config_admin.dart';
import '../dados/conversas.dart';
import '../dados/estado.dart';
import '../dados/modelos.dart';
import '../dados/personas.dart';
import '../dados/recursos.dart';
import '../estilo/espacamento.dart';
import '../funcoes/aviso.dart';
import '../widgets/widgets.dart';

/// A conversa com uma persona, enquadrada como carta da Estante.
///
/// THESIS: a conversa recusa a casca de messenger: sem sombra, sem metal em
/// área grande, sem ponta de balão. É uma página do livro: abre-se pelo
/// TabernaculoFilete, a palavra da persona entra como citação das introduções e o texto
/// do visitante recua em pergaminho.
/// OWN-WORLD: chapado sobre chapado; fio do metal no lugar da sombra; citação
/// com fio esquerdo de 3 (a gramática das introduções em
/// `widgets/abertura_de_livro.dart`);
/// rostos recortados sempre pelo topo; Cinzel nos títulos, Montserrat no
/// corpo.
/// STORY: quem chega vê o retrato, o TabernaculoFilete e a primeira palavra da persona
/// como quem abre uma página; o erro tem o rosto de quem respondeu; uma
/// resposta interrompida espera com "Tentar de novo".
/// FIRST VIEWPORT: AppBar com o retrato e o título; a conversa abre com o
/// TabernaculoFilete de 64; respostas à esquerda na gramática da citação, perguntas à
/// direita recuadas; rodapé com o campo e a nota da IA — a única que
/// acompanha a conversa em todos os estados.
/// FORM: redesenho da superfície do chat no mundo estabelecido da Estante,
/// direção fixada pelo usuário (carta enquadrada pelo TabernaculoFilete); sem sorteio.

/// O aviso de que o teto de mensagens cortou as falas mais antigas. O mesmo
/// texto na snackbar do momento do corte e na nota quieta no topo da conversa:
/// ajustar num lugar ajusta nos dois.
const avisoDeCorte =
    'As falas mais antigas saíram quando esta conversa '
    'passou de ${Conversas.maxMensagensPorConversa} mensagens.';

/// O chat com uma persona: histórico da conversa, campo de mensagem e a
/// resposta da inteligência artificial.
///
/// [conversaId] é a conversa que este chat abre; null abre uma conversa nova,
/// que só nasce (com o próprio id) na primeira pergunta. É a abertura da
/// persona: a carta cai aqui, já com a caixa de texto, e a lista de
/// conversas fica em `lib/telas/historico.dart`, no botão de histórico da
/// barra, junto com a URL que o F5 e o link compartilhado reabrem.
class TelaChat extends StatefulWidget {
  const TelaChat({super.key, required this.persona, this.conversaId});

  final Persona persona;
  final String? conversaId;

  @override
  State<TelaChat> createState() => _TelaChatState();
}

class _TelaChatState extends State<TelaChat> {
  late final _controller = ChatControlador(
    persona: widget.persona,
    conversaId: widget.conversaId,
  );

  /// Se a conversa já existia ao abrir: a primeira lista dela é histórico e
  /// nasce pronta. Numa conversa nova, tudo o que aparece chegou agora.
  late final _abriuExistente = widget.conversaId != null;

  /// Ids do histórico (nascem prontos) e das falas que chegaram nesta
  /// visita (entram animando, e a resposta se revela). Uma vez classificada,
  /// a fala não muda de lado: reconstruir a tela não repete nem cancela a
  /// entrada de quem já chegou.
  final _idsDoHistorico = <String>{};
  final _idsNovas = <String>{};
  bool _historicoSemeado = false;

  /// A resposta em curso já apareceu em streaming: quando ela entrar no
  /// histórico, nasce pronta, sem o typewriter repetir o que já se leu.
  bool _viuFluxo = false;

  void _classificar(List<Mensagem> mensagens) {
    if (!_historicoSemeado) {
      _historicoSemeado = true;
      if (_abriuExistente) {
        _idsDoHistorico.addAll(mensagens.map((m) => m.id));
        return;
      }
    }
    final chegadas = [
      for (final m in mensagens)
        if (!_idsDoHistorico.contains(m.id) && !_idsNovas.contains(m.id)) m,
    ];
    if (chegadas.length == 1 &&
        mensagens.last.id == chegadas.single.id &&
        !(_viuFluxo && !chegadas.single.doUsuario)) {
      // Uma fala de cada vez, no fim da lista, é chegada: a pergunta
      // enviada ou a resposta que veio. Ela entra animando.
      _idsNovas.add(chegadas.single.id);
    } else {
      // Várias de uma vez é sincronização ou histórico que apareceu junto:
      // nasce pronto, sem cascata nem typewriter em lote.
      _idsDoHistorico.addAll(chegadas.map((m) => m.id));
      if (chegadas.any((m) => !m.doUsuario)) _viuFluxo = false;
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _controller.iniciar(context);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cor = Theme.of(context).colorScheme;
    final tema = Theme.of(context).textTheme;
    final estado = EscopoDoEstado.de(context);

    return ListenableBuilder(
      // O convite pode chegar com o chat aberto e tirar o limite.
      listenable: Listenable.merge([
        _controller,
        estado,
        ConfigAdmin.instancia,
      ]),
      builder: (context, _) {
        final conversador = _controller.conversador;
        final respondendo = conversador?.respondendo ?? false;
        final parcial = conversador?.respostaParcial ?? '';
        if (parcial.isNotEmpty) _viuFluxo = true;
        final comLimite = !Recursos.conversasSemLimite;
        final esgotada =
            comLimite && estado.usoDasConversas.gratisUsada(widget.persona.id);
        // A conversa aberta: a que veio na rota (existe antes do conversador
        // nascer) ou a que nasceu na primeira pergunta de uma conversa nova.
        final conversaId = conversador?.id ?? widget.conversaId;
        // O corte do teto de mensagens acontece no Estado; a tela só
        // pergunta se a conversa aberta foi cortada para mostrar o aviso
        // quieto no topo.
        final cortada =
            conversaId != null &&
            (estado.conversaDe(widget.persona.id, conversaId)?.cortada ??
                false);

        // O portão de idade vem antes de qualquer conteúdo: sem a
        // declaração, nem o histórico nem o campo de mensagem aparecem.
        if (estado.maiorDeIdade != true) {
          return Scaffold(
            appBar: TabernaculoAppBar(title: Text(widget.persona.nome)),
            body: TabernaculoPortaoDeIdade(
              // O `ListenableBuilder` externo escuta só o controlador; sem o
              // setState a resposta ficaria no Estado sem a tela trocar.
              aoConfirmar: () async {
                await estado.registrarMaiorDeIdade(true);
                if (mounted) setState(() {});
              },
              aoRecusar: () => context.go('/hoje'),
            ),
          );
        }

        return Scaffold(
          appBar: TabernaculoAppBar(
            title: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                TabernaculoRetratoDePersona(
                  persona: widget.persona,
                  tamanho: 34,
                  anel: false,
                  decorativo: true,
                ),
                const SizedBox(width: TabernaculoEspacamento.sp10),
                // Flexible com reticências, como na barra do leitor
                // (biblia.dart): o nome longo de uma persona em celular estreito
                // com escala 2x estouraria a linha da AppBar.
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.persona.nome,
                        style: tema.titleLarge,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        widget.persona.titulo,
                        style: tema.labelMedium,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            actions: [
              // O histórico no lugar do botão de iniciar conversa: a
              // abertura já é a conversa nova com a caixa de texto, e as
              // conversas antigas ficam atrás deste botão.
              IconButton(
                tooltip: 'Histórico de conversas',
                icon: const FaIcon(FontAwesomeIcons.clockRotateLeft),
                onPressed: () => context.push('/${widget.persona.slug}'),
              ),
              // Sem id a conversa ainda não existe (não tem mensagem nenhuma):
              // não há o que apagar. O botão nasce junto com a primeira pergunta.
              if (conversaId != null)
                IconButton(
                  tooltip: 'Apagar esta conversa',
                  icon: const FaIcon(FontAwesomeIcons.trash),
                  onPressed: () => _controller.limparConversa(context),
                ),
            ],
          ),
          body: TabernaculoLarguraDeLeitura(
            child: Column(
              children: [
                Expanded(
                  child: ListenableBuilder(
                    listenable: estado,
                    builder: (context, _) {
                      final mensagens = conversaId == null
                          ? const <Mensagem>[]
                          : estado.mensagensDe(widget.persona.id, conversaId);
                      _classificar(mensagens);
                      if (mensagens.isEmpty) {
                        return TabernaculoBoasVindas(persona: widget.persona);
                      }
                      // O cabeçalho (o TabernaculoFilete) é o índice 0; as mensagens vêm depois.
                      return ListView.builder(
                        controller: _controller.rolagem,
                        padding: const EdgeInsets.fromLTRB(
                          TabernaculoEspacamento.sp16,
                          TabernaculoEspacamento.sp16,
                          TabernaculoEspacamento.sp16,
                          TabernaculoEspacamento.sp8,
                        ),
                        itemCount:
                            mensagens.length +
                            1 +
                            (cortada ? 1 : 0) +
                            (parcial.isEmpty ? 0 : 1),
                        itemBuilder: (context, i) {
                          if (i == 0) {
                            // A conversa abre como página: o TabernaculoFilete que abre cada
                            // leitura da Estante sinaliza onde o fio começa.
                            return const Padding(
                              padding: EdgeInsets.only(
                                bottom: TabernaculoEspacamento.sp18,
                              ),
                              child: Center(
                                child: TabernaculoFilete(largura: 64),
                              ),
                            );
                          }
                          if (cortada && i == 1) {
                            // A conversa passou do teto e as falas mais antigas
                            // saíram do histórico: a nota quieta explica por que a
                            // conversa não começa na primeira pergunta.
                            return const TabernaculoAvisoDeCorte();
                          }
                          if (parcial.isNotEmpty &&
                              i == mensagens.length + 1 + (cortada ? 1 : 0)) {
                            // A resposta nascendo, na mesma fala da persona:
                            // texto puro, sem link nem seleção, como a
                            // revelação do balão. O marcador de citação
                            // cortado no meio não aparece cru.
                            var visivel = parcial;
                            final abre = visivel.lastIndexOf('[[');
                            if (abre >= 0 &&
                                !visivel.substring(abre).contains(']]')) {
                              visivel = visivel.substring(0, abre);
                            }
                            return Padding(
                              padding: const EdgeInsets.only(
                                bottom: TabernaculoEspacamento.sp10,
                              ),
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: TabernaculoFalaDaPersona(
                                  persona: widget.persona,
                                  larguraMaxima: 460,
                                  child: ExcludeSemantics(
                                    child: Text(
                                      visivel,
                                      style: tema.bodyMedium?.copyWith(
                                        color: cor.onSurface,
                                        height: 1.5,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }
                          final indice = i - 1 - (cortada ? 1 : 0);
                          final mensagem = mensagens[indice];
                          return TabernaculoBalcaoDeMensagem(
                            // A chave pelo id mantém o estado da fala (a
                            // revelação em curso) quando o cabeçalho ou o
                            // aviso de corte deslocam os índices.
                            key: ValueKey(mensagem.id),
                            mensagem: mensagem,
                            persona: widget.persona,
                            nova: _idsNovas.contains(mensagem.id),
                            // A resposta do Spurgeon pode remeter aos livros da
                            // Biblioteca: o toque abre o capítulo em modo
                            // consulta, que não conta como leitura iniciada.
                            aoAbrirCitacao: widget.persona.remeteABiblioteca
                                ? (obra, capitulo) => context.push(
                                    '/consultar/${obra.slug}/$capitulo',
                                  )
                                : null,
                            // Só a resposta da IA pode ser denunciada; a
                            // pergunta é de quem está lendo. A pergunta que
                            // antecedeu vai junto para dar contexto à revisão.
                            aoDenunciar: mensagem.doUsuario
                                ? null
                                : () => _controller.denunciar(
                                    context,
                                    mensagem,
                                    _perguntaAntes(mensagens, indice),
                                  ),
                          );
                        },
                      );
                    },
                  ),
                ),
                // O "pensando": os pontinhos na fala da persona, com a
                // altura acompanhando a chegada e a saída. O anúncio mora
                // fora da troca — dentro, a cópia que sai e a que entra
                // anunciariam a espera duas vezes.
                Semantics(
                  label: respondendo
                      ? '${widget.persona.nome} está respondendo'
                      : null,
                  liveRegion: respondendo,
                  child: TabernaculoAltura(
                    child: respondendo && parcial.isEmpty
                        ? Padding(
                            key: const ValueKey('pensando'),
                            padding: const EdgeInsets.fromLTRB(
                              TabernaculoEspacamento.sp16,
                              TabernaculoEspacamento.sp4,
                              TabernaculoEspacamento.sp16,
                              0,
                            ),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: TabernaculoFalaDaPersona(
                                persona: widget.persona,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: TabernaculoEspacamento.sp14,
                                  vertical: TabernaculoEspacamento.sp12,
                                ),
                                // Os pontinhos são só desenho aqui: quem
                                // anuncia a espera é o Semantics de fora.
                                child: const ExcludeSemantics(
                                  child: SizedBox(
                                    height: TabernaculoEspacamento.sp18,
                                    child: Align(
                                      alignment: Alignment.centerLeft,
                                      child: TabernaculoPontinhos(),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          )
                        : const SizedBox(
                            key: ValueKey('sem-pensando'),
                            width: double.infinity,
                            height: 0,
                          ),
                  ),
                ),
                // Flexível e rolável: com fonte grande ou teclado aberto, o
                // cartão não pode empurrar o campo de mensagem para fora.
                // Só fade, sem deslize nem altura animada: o cartão de crise
                // é interativo desde o primeiro quadro.
                if (conversador?.apoioEmCrise ?? false)
                  const Flexible(
                    child: SingleChildScrollView(
                      child: TabernaculoEntrada(
                        milissegundos: 200,
                        deslocamento: 0,
                        child: TabernaculoApoioEmCrise(),
                      ),
                    ),
                  ),
                // O erro entra com altura e fade; o anúncio fica fora da
                // animação, num nó só. Na saída o texto some na hora e só a
                // altura recolhe: um erro que já acabou não fica legível
                // (nem tocável) durante o esmaecimento.
                Semantics(
                  container: true,
                  liveRegion: conversador?.erro != null && !esgotada,
                  child: AnimatedSize(
                    duration: duracaoDoMovimento(context, 200),
                    curve: Curves.easeOutCubic,
                    alignment: Alignment.topCenter,
                    child: conversador?.erro != null && !esgotada
                        ? TabernaculoEntrada(
                            key: ValueKey('erro:${conversador!.erro}'),
                            milissegundos: 200,
                            deslocamento: 0,
                            child: TabernaculoErroDeResposta(
                              persona: widget.persona,
                              mensagem: conversador.erro!,
                              aoTentarDeNovo: conversador.repetir,
                            ),
                          )
                        : const SizedBox(
                            key: ValueKey('sem-erro'),
                            width: double.infinity,
                            height: 0,
                          ),
                  ),
                ),
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      TabernaculoEspacamento.sp12,
                      TabernaculoEspacamento.sp6,
                      TabernaculoEspacamento.sp12,
                      TabernaculoEspacamento.sp10,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(avisoDeIa, style: tema.labelMedium),
                        const SizedBox(height: TabernaculoEspacamento.sp6),
                        // Ao esgotar, o campo vira a fala da persona com
                        // altura e fade, em vez de trocar seco. O anúncio
                        // mora fora da troca: dentro, a fala que sai e o
                        // campo que volta disputariam o leitor de tela.
                        Semantics(
                          container: true,
                          explicitChildNodes: true,
                          liveRegion: esgotada,
                          child: TabernaculoAltura(
                            child: esgotada
                                ? SizedBox(
                                    key: const ValueKey('fala-do-limite'),
                                    width: double.infinity,
                                    // Com fonte grande o convite rola dentro
                                    // do próprio espaço, em vez de empurrar
                                    // a resposta da tela.
                                    child: ConstrainedBox(
                                      constraints: BoxConstraints(
                                        maxHeight:
                                            MediaQuery.sizeOf(context).height *
                                            0.4,
                                      ),
                                      child: SingleChildScrollView(
                                        child: TabernaculoMensagemGratisUsada(
                                          persona: widget.persona,
                                          anunciar: false,
                                        ),
                                      ),
                                    ),
                                  )
                                : SizedBox(
                                    key: const ValueKey('campo-de-mensagem'),
                                    width: double.infinity,
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        // O rótulo some enquanto a resposta
                                        // vem; a altura acompanha, sem o
                                        // campo pular.
                                        TabernaculoAltura(
                                          child: comLimite && !respondendo
                                              ? Padding(
                                                  key: const ValueKey(
                                                    'rotulo-da-gratis',
                                                  ),
                                                  padding: const EdgeInsets.only(
                                                    bottom:
                                                        TabernaculoEspacamento
                                                            .sp6,
                                                  ),
                                                  child: Text(
                                                    '1 mensagem grátis para '
                                                    '${widget.persona.nomeCurto}',
                                                    style: tema.labelLarge
                                                        ?.copyWith(
                                                          color: cor.secondary,
                                                        ),
                                                  ),
                                                )
                                              : const SizedBox.shrink(
                                                  key: ValueKey(
                                                    'sem-rotulo-da-gratis',
                                                  ),
                                                ),
                                        ),
                                        // Enter manda a mensagem, como no SvelteKit: o campo
                                        // é multilinha, então sem o atalho o Enter só quebrava
                                        // a linha. Shift+Enter continua quebrando a linha.
                                        CallbackShortcuts(
                                          bindings: {
                                            const SingleActivator(
                                              LogicalKeyboardKey.enter,
                                              includeRepeats: false,
                                            ): _controller.enviar,
                                            const SingleActivator(
                                              LogicalKeyboardKey.numpadEnter,
                                              includeRepeats: false,
                                            ): _controller.enviar,
                                          },
                                          child: TextField(
                                            controller: _controller.controle,
                                            minLines: 1,
                                            maxLines: 4,
                                            maxLength: widget
                                                .persona
                                                .maxCaracteresDaPergunta,
                                            // Sem contador até bater no teto: aí o aviso
                                            // aparece e o leitor de tela o anuncia, em vez de
                                            // o campo parar de aceitar texto em silêncio.
                                            buildCounter:
                                                (
                                                  context, {
                                                  required currentLength,
                                                  required isFocused,
                                                  required maxLength,
                                                }) =>
                                                    currentLength <
                                                        widget
                                                            .persona
                                                            .maxCaracteresDaPergunta
                                                    ? null
                                                    : Semantics(
                                                        liveRegion: true,
                                                        // Um texto colado acima do teto é
                                                        // cortado: o aviso diz que o resto
                                                        // não entrou, senão a transcrição
                                                        // segue incompleta sem ninguém saber.
                                                        child: Text(
                                                          'Limite de '
                                                          '${_comMilhar(widget.persona.maxCaracteresDaPergunta)} '
                                                          'caracteres atingido. O texto além '
                                                          'disso não entrou.',
                                                          style:
                                                              tema.labelMedium,
                                                        ),
                                                      ),
                                            textInputAction:
                                                TextInputAction.send,
                                            onSubmitted: (_) =>
                                                _controller.enviar(),
                                            decoration: InputDecoration(
                                              // Enquanto a resposta vem, o campo diz o estado em vez de
                                              // engolir o envio em silêncio; o rascunho continua lá.
                                              labelText:
                                                  'Mensagem para ${widget.persona.nome}',
                                              hintText: respondendo
                                                  ? 'aguarde a resposta...'
                                                  : 'Escreva para ${widget.persona.nome}...',
                                              // Parar no meio da geração: sem isto, a espera
                                              // (paga, por resposta) não tem saída, e o toque
                                              // ansioso reenvia ou abandona a tela. A pergunta
                                              // fica pendente para o "Tentar de novo". Um
                                              // botão só nos dois estados — o que cruza é o
                                              // ícone, para o alvo e o rótulo não duplicarem
                                              // durante a troca.
                                              suffixIcon: IconButton(
                                                tooltip: respondendo
                                                    ? 'Parar resposta'
                                                    : 'Enviar',
                                                icon: TabernaculoTroca(
                                                  milissegundos: 150,
                                                  deslocamento: Offset.zero,
                                                  child: FaIcon(
                                                    respondendo
                                                        ? FontAwesomeIcons.stop
                                                        : FontAwesomeIcons
                                                              .paperPlane,
                                                    key: ValueKey(
                                                      respondendo
                                                          ? 'parar'
                                                          : 'enviar',
                                                    ),
                                                    color: cor.primary,
                                                  ),
                                                ),
                                                onPressed: respondendo
                                                    ? _controller.interromper
                                                    : _controller.enviar,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// "20000" vira "20.000": número grande sem separador é difícil de ler de
/// relance no aviso de limite do campo.
String _comMilhar(int numero) => numero.toString().replaceAllMapped(
  RegExp(r'\B(?=(\d{3})+(?!\d))'),
  (_) => '.',
);

/// A última pergunta do visitante antes da resposta: é o par que dá sentido à
/// denúncia. Numa conversa cortada pelo teto a pergunta pode ter saído; aí a
/// denúncia vai só com a resposta (ver `denunciaDaResposta`).
Mensagem? _perguntaAntes(List<Mensagem> mensagens, int indice) {
  for (var i = indice - 1; i >= 0; i--) {
    if (mensagens[i].doUsuario) return mensagens[i];
  }
  return null;
}
