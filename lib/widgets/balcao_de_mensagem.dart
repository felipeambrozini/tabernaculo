import 'package:material_ui/material_ui.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../dados/modelos.dart';
import '../dados/personas.dart';
import '../estilo/espacamento.dart';
import '../estilo/toque.dart';
import '../funcoes/citacao_da_biblioteca.dart';
import 'fala_da_persona.dart';
import 'movimento.dart';

/// Uma mensagem da conversa: a resposta da persona entra como citação das
/// introduções (fundo chapado e fio do metal à esquerda), e a pergunta do
/// visitante recua em pergaminho com um fio mais discreto. Nada aqui é
/// elevado nem usa o metal como fundo: a palavra da persona é o elemento
/// mais alto da página, não a caixa do visitante.
class TabernaculoBalcaoDeMensagem extends StatefulWidget {
  const TabernaculoBalcaoDeMensagem({
    super.key,
    required this.mensagem,
    required this.persona,
    this.aoDenunciar,
    this.aoAbrirCitacao,
    this.nova = false,
  });

  final Mensagem mensagem;
  final Persona persona;

  /// Só as respostas da IA têm denúncia: a pergunta é do visitante e não é
  /// conteúdo gerado. null na tela que não oferece o caminho (a conversa é a
  /// mesma, mas o teste e a prévia não precisam do botão).
  final VoidCallback? aoDenunciar;

  /// Abre o capítulo da Biblioteca citado numa resposta. null deixa a menção
  /// como texto, sem prometer um link que a tela não sabe abrir.
  final void Function(ObraDaBiblioteca obra, int capitulo)? aoAbrirCitacao;

  /// A mensagem acabou de chegar nesta visita ao chat: ela entra com fade
  /// e subida curta e, sendo resposta, se revela como typewriter. O
  /// histórico nasce pronto ([nova] falso), sem repetir entrada nem
  /// revelação ao reabrir ou rolar.
  final bool nova;

  static const _larguraMaxima = 460.0;

  @override
  State<TabernaculoBalcaoDeMensagem> createState() => _BalcaoDeMensagemState();
}

class _BalcaoDeMensagemState extends State<TabernaculoBalcaoDeMensagem> {
  /// Respostas cuja revelação já começou nesta sessão: rolar para longe e
  /// voltar no meio do typewriter não o recomeça — a fala já foi vista
  /// chegando, e daí em diante é histórico.
  static final Set<String> _reveladas = {};

  late bool _revelando;
  late bool _completo;

  Mensagem get mensagem => widget.mensagem;
  Persona get persona => widget.persona;

  @override
  void initState() {
    super.initState();
    _preparar();
  }

  @override
  void didUpdateWidget(TabernaculoBalcaoDeMensagem antigo) {
    super.didUpdateWidget(antigo);
    if (antigo.mensagem.id != widget.mensagem.id) _preparar();
  }

  void _preparar() {
    _revelando =
        widget.nova && !mensagem.doUsuario && !_reveladas.contains(mensagem.id);
    if (_revelando) _reveladas.add(mensagem.id);
    _completo = !_revelando;
  }

  /// O typewriter avisa o fim dentro do próprio desenho; o botão de
  /// denunciar (que mora fora dele, para não sair da árvore de semântica)
  /// só pode aparecer no quadro seguinte.
  void _aoCompletar() {
    if (_completo) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_completo) setState(() => _completo = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final cor = Theme.of(context).colorScheme;
    final tema = Theme.of(context).textTheme;
    final usuario = mensagem.doUsuario;

    final estilo = tema.bodyMedium?.copyWith(color: cor.onSurface, height: 1.5);

    final bolha = usuario
        // A pergunta do visitante recua em pergaminho, com fio fechado e
        // discreto. Text puro: ela já está no campo de entrada, é só rolar.
        ? Container(
            constraints: const BoxConstraints(
              maxWidth: TabernaculoBalcaoDeMensagem._larguraMaxima,
            ),
            padding: const EdgeInsets.symmetric(
              horizontal: TabernaculoEspacamento.sp14,
              vertical: TabernaculoEspacamento.sp10,
            ),
            decoration: BoxDecoration(
              color: cor.surfaceContainer,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: cor.primary.withValues(alpha: 0.4),
                width: 1,
              ),
            ),
            child: Text(mensagem.texto, style: estilo),
          )
        // A resposta da persona é selecionável: copiar um trecho (ou
        // mandar para o app de Notas pela folha nativa do aparelho) é o
        // jeito de guardar o que ela disse, já que a conversa mora só
        // neste aparelho. As remissões aos livros da Biblioteca entram como
        // alvo de toque dentro do mesmo texto (ver `citacao_da_biblioteca`).
        : TabernaculoFalaDaPersona(
            persona: persona,
            larguraMaxima: TabernaculoBalcaoDeMensagem._larguraMaxima,
            // Altura mínima de alvo: o texto selecionável aceita toque
            // longo, e uma resposta de uma linha só ficava com 46.
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: TabernaculoToque.minimo,
              ),
              // Resposta recém-chegada se revela; tocar completa na hora e
              // o leitor de tela recebe o texto inteiro de uma vez (o
              // TabernaculoTypewriter cuida dos dois). Histórico, não: nasce
              // pronto e selecionável como sempre foi.
              child: _revelando
                  ? TabernaculoTypewriter(
                      texto: mensagem.texto,
                      construir: (context, visivel, completo) {
                        if (completo) _aoCompletar();
                        return _textoDaResposta(
                          visivel,
                          completo: completo,
                          estilo: estilo,
                          cor: cor,
                        );
                      },
                    )
                  : _textoDaResposta(
                      mensagem.texto,
                      completo: true,
                      estilo: estilo,
                      cor: cor,
                    ),
            ),
          );

    final conteudo = Padding(
      padding: const EdgeInsets.only(bottom: TabernaculoEspacamento.sp10),
      child: Align(
        alignment: usuario ? Alignment.centerRight : Alignment.centerLeft,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: usuario
              ? CrossAxisAlignment.end
              : CrossAxisAlignment.start,
          children: [
            bolha,
            if (!usuario && widget.aoDenunciar != null)
              // Denunciar só com a resposta inteira à vista: no meio da
              // revelação o botão esperaria por um texto que ainda não se
              // leu. A altura acompanha a chegada dele sem empurrar a fala.
              TabernaculoAltura(
                alinhamento: Alignment.topLeft,
                child: _completo
                    ? TextButton.icon(
                        key: const ValueKey('denunciar-resposta'),
                        onPressed: widget.aoDenunciar,
                        icon: const FaIcon(FontAwesomeIcons.flag, size: 12),
                        label: const Text('Denunciar resposta'),
                        style: TextButton.styleFrom(
                          foregroundColor: cor.onSurfaceVariant,
                          padding: const EdgeInsets.symmetric(
                            horizontal: TabernaculoEspacamento.sp4,
                          ),
                          minimumSize: const Size(0, TabernaculoToque.minimo),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          textStyle: tema.labelMedium,
                        ),
                      )
                    : const SizedBox.shrink(
                        key: ValueKey('sem-denunciar-resposta'),
                      ),
              ),
          ],
        ),
      ),
    );

    // Só a recém-chegada entra animando, uma vez por mensagem na sessão:
    // rolar para longe e voltar não repete a entrada, e o histórico nem
    // passa por aqui.
    if (!widget.nova) return conteudo;
    return TabernaculoEntrada(
      chaveDeEntrada: 'mensagem-do-chat:${mensagem.id}',
      milissegundos: 200,
      deslocamento: 8,
      child: conteudo,
    );
  }

  /// O texto da resposta, inteiro ou no meio da revelação. Incompleto, ele
  /// não é selecionável nem leva link: copiar e abrir citação são ações
  /// sobre a resposta pronta. O marcador de citação cortado pela revelação
  /// também não aparece cru na tela.
  Widget _textoDaResposta(
    String visivel, {
    required bool completo,
    required TextStyle? estilo,
    required ColorScheme cor,
  }) {
    var texto = visivel;
    if (!completo) {
      final abre = texto.lastIndexOf('[[');
      if (abre >= 0 && !texto.substring(abre).contains(']]')) {
        texto = texto.substring(0, abre);
      }
    }
    final desenhado = Text.rich(
      TextSpan(
        children: spansDaResposta(
          pedacosDaResposta(texto),
          estiloDoLink: estilo?.copyWith(color: cor.secondary),
          aoAbrir: completo ? widget.aoAbrirCitacao : null,
        ),
      ),
      style: estilo,
    );
    return completo ? SelectionArea(child: desenhado) : desenhado;
  }
}
