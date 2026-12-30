import 'package:material_ui/material_ui.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';

import '../dados/personas.dart';
import '../estilo/espacamento.dart';
import 'movimento.dart';
import 'retrato_de_persona.dart';

/// Uma carta da aba Conversas: o retrato no anel, o nome em Cinzel e o que
/// aquela conversa é, tudo como um alvo só que abre uma conversa nova com
/// a persona, já com a caixa de texto. O histórico fica no botão do chat.
class TabernaculoCartaDeConversa extends StatelessWidget {
  const TabernaculoCartaDeConversa({
    super.key,
    required this.persona,
    required this.sobre,
    this.situacao,
  });

  final Persona persona;
  final String sobre;

  /// Se a mensagem grátis ainda está de pé. null para quem não tem limite.
  final String? situacao;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context).textTheme;
    final cor = Theme.of(context).colorScheme;
    // Hover do computador: fio do metal sobre o cartão tocável, sem sombra
    // nem zoom. No toque, nada muda.
    return TabernaculoHoverMetal(
      raio: 14,
      child: Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => context.push('/${persona.slug}/conversa'),
          child: Padding(
            padding: const EdgeInsets.all(TabernaculoEspacamento.sp16),
            child: Row(
              children: [
                TabernaculoRetratoDePersona(persona: persona, tamanho: 56),
                const SizedBox(width: TabernaculoEspacamento.sp16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(persona.nome, style: tema.titleLarge),
                      const SizedBox(height: TabernaculoEspacamento.sp4),
                      Text(
                        sobre,
                        style: tema.bodyMedium?.copyWith(
                          color: cor.onSurfaceVariant,
                        ),
                      ),
                      if (situacao != null) ...[
                        const SizedBox(height: TabernaculoEspacamento.sp4),
                        Text(
                          situacao!,
                          style: tema.labelLarge?.copyWith(
                            color: cor.secondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                FaIcon(FontAwesomeIcons.chevronRight, color: cor.primary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
