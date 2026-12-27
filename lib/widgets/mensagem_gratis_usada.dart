import 'package:material_ui/material_ui.dart';

import '../dados/personas.dart';
import '../funcoes/abrir_whatsapp.dart';
import 'fala_da_persona.dart';
import 'link_no_texto.dart';

/// A última fala da persona depois da mensagem grátis, no lugar do campo de
/// escrever: diz que ela acabou e abre o WhatsApp do Felipe com o pedido
/// pronto.
///
/// É desenhada pela tela, não gravada na conversa: não é resposta da IA (não
/// tem denúncia nem volta ao modelo) e some sozinha se a conta ganhar convite.
class TabernaculoMensagemGratisUsada extends StatelessWidget {
  const TabernaculoMensagemGratisUsada({
    super.key,
    required this.persona,
    this.anunciar = true,
  });

  final Persona persona;

  /// Se a fala se anuncia sozinha ao leitor de tela. No chat ela entra
  /// trocando de lugar com o campo, e o anúncio mora fora da troca para não
  /// duplicar; aqui dentro ele fica desligado nesse caso.
  final bool anunciar;

  @override
  Widget build(BuildContext context) {
    final cor = Theme.of(context).colorScheme;
    final estilo = Theme.of(
      context,
    ).textTheme.bodyMedium?.copyWith(color: cor.onSurface, height: 1.5);
    final comQuem = persona.id == personaFelipe.id ? 'comigo' : 'com o Felipe';
    return Semantics(
      container: true,
      explicitChildNodes: true,
      liveRegion: anunciar,
      child: TabernaculoFalaDaPersona(
        persona: persona,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Sua mensagem grátis foi usada. Para continuar, fale $comQuem.',
              style: estilo,
            ),
            if (temWhatsapp)
              TabernaculoLinkNoTexto(
                texto: 'Falar no WhatsApp',
                rotulo: 'Falar com o Felipe no WhatsApp',
                estilo: estilo?.copyWith(color: cor.secondary),
                aoAbrir: () => abrirWhatsapp(
                  context,
                  'Oi Felipe, quero habilitar as conversas',
                ),
              ),
          ],
        ),
      ),
    );
  }
}
