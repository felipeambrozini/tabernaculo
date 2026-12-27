import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../dados/estado.dart';
import '../dados/personas.dart';
import '../dados/recursos.dart';
import '../estilo/espacamento.dart';
import '../funcoes/aviso.dart';
import 'botao.dart';
import 'carta_de_conversa.dart';
import 'moldura.dart';
import 'movimento.dart';

/// As cartas das duas personas. A conta com limite vê em cada uma se ainda tem
/// a mensagem grátis e, com as duas usadas, pode tirar a aba do menu.
class TabernaculoCartasDeConversa extends StatelessWidget {
  const TabernaculoCartasDeConversa({super.key});

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context).textTheme;
    final cor = Theme.of(context).colorScheme;
    final uso = EscopoDoEstado.de(context).usoDasConversas;
    final comLimite = !Recursos.conversasSemLimite;

    String? situacao(Persona persona) => !comLimite
        ? null
        : uso.gratisUsada(persona.id)
        ? 'Mensagem grátis usada'
        : '1 mensagem grátis';

    return ListView(
      padding: const EdgeInsets.all(TabernaculoEspacamento.sp16),
      children: [
        // Cascata curta só na primeira aparição da aba: as chaves estáveis
        // fazem voltar, trocar de aba e reconstruir nascerem prontos.
        TabernaculoEntrada(
          chaveDeEntrada: 'conversas:abertura',
          child: Text(
            'Pergunte sobre a Palavra, peça uma aplicação, desabafe.',
            style: tema.bodyMedium?.copyWith(color: cor.onSurfaceVariant),
          ),
        ),
        const SizedBox(height: TabernaculoEspacamento.sp16),
        TabernaculoEntrada(
          chaveDeEntrada: 'conversas:carta:${personaSpurgeon.id}',
          indice: 1,
          child: TabernaculoCartaDeConversa(
            persona: personaSpurgeon,
            sobre: 'Sobre a Palavra e a vida',
            situacao: situacao(personaSpurgeon),
          ),
        ),
        const SizedBox(height: TabernaculoEspacamento.sp16),
        TabernaculoEntrada(
          chaveDeEntrada: 'conversas:carta:${personaFelipe.id}',
          indice: 2,
          child: TabernaculoCartaDeConversa(
            persona: personaFelipe,
            sobre: 'Sobre fé e criação de conteúdo',
            situacao: situacao(personaFelipe),
          ),
        ),
        if (comLimite && uso.todasUsadas) ...[
          const SizedBox(height: TabernaculoEspacamento.sp16),
          Align(
            alignment: Alignment.centerLeft,
            child: uso.foraDoMenu
                ? TabernaculoBotaoTerciario(
                    onPressed: () => uso.definirForaDoMenu(false),
                    child: const Text('Devolver Conversas ao menu'),
                  )
                : TabernaculoBotaoTerciario(
                    onPressed: () => _tirarDoMenu(context),
                    child: const Text('Tirar Conversas do menu'),
                  ),
          ),
        ],
      ],
    );
  }

  void _tirarDoMenu(BuildContext context) {
    final uso = EscopoDoEstado.de(context).usoDasConversas;
    final mensageiro = ScaffoldMessenger.of(context);
    final roteador = GoRouter.maybeOf(context);
    final shell = StatefulNavigationShell.maybeOf(context)?.widget;
    uso.definirForaDoMenu(true);
    // A barra mantém a aba enquanto ela está aberta (ver `main.dart`): sair
    // dela é o que a faz sumir.
    roteador?.go('/hoje');
    if (shell != null) focarAba(shell, 0);
    mostrarAvisoNo(
      mensageiro,
      'Conversas saiu do menu e volta pelos Ajustes',
      rotuloDeAcao: 'Desfazer',
      aoAgir: () => uso.definirForaDoMenu(false),
    );
  }
}
