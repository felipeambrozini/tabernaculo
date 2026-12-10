import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:material_ui/material_ui.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../dados/estado.dart';
import '../dados/instalacao.dart';
import '../dados/lembretes.dart';
import '../estilo/espacamento.dart';
import '../funcoes/aviso.dart';
import '../funcoes/lembretes_acoes.dart';
import 'botao.dart';
import 'cartao.dart';

/// Convite para ligar o lembrete diário, na Hoje. Aparece uma vez, depois do
/// primeiro dia marcado como lido (quem marcou começou a ler), e só até
/// "Agora não" (ver `Estado.conviteDeLembreteDispensado`); os lembretes
/// continuam nos ajustes. Sem cobrança: não volta, não conta dias perdidos.
///
/// Fica de fora onde não há lembrete (iOS nativo), com eles já ligados, no
/// iPhone pela aba do navegador (lá o lembrete pede o app instalado, e o
/// caminho é o convite de instalar) e enquanto o convite de instalar estiver
/// na tela, para dois convites não se empilharem antes da leitura.
class TabernaculoCartaoDeLembrete extends StatelessWidget {
  const TabernaculoCartaoDeLembrete({
    super.key,
    required this.estado,
    this.instalacao,
  });

  final Estado estado;

  /// Nulo usa [InstalacaoDoApp.instancia]; os testes passam uma falsa.
  final InstalacaoDoApp? instalacao;

  Future<void> _ligar(BuildContext context) async {
    final mensageiro = ScaffoldMessenger.of(context);
    final concedida = await alternarLembretes(estado, true);
    if (concedida) {
      mostrarAvisoNo(mensageiro, 'Lembretes ligados');
    } else {
      mostrarErroNo(mensageiro, avisoDePermissaoNegada);
    }
  }

  @override
  Widget build(BuildContext context) {
    final instalacao = this.instalacao ?? InstalacaoDoApp.instancia;
    final cor = Theme.of(context).colorScheme;
    final tema = Theme.of(context).textTheme;
    return ListenableBuilder(
      listenable: instalacao,
      builder: (context, _) {
        final conviteDeInstalarNaTela =
            instalacao.disponivel && !estado.conviteDeInstalarDispensado;
        if (!lembretesSuportados ||
            estado.lembretesAtivos ||
            estado.conviteDeLembreteDispensado ||
            !estado.temDiaLido ||
            conviteDeInstalarNaTela ||
            lembretesPedemInstalar(instalacao, defaultTargetPlatform)) {
          return const SizedBox.shrink();
        }
        return Padding(
          padding: const EdgeInsets.only(bottom: TabernaculoEspacamento.sp16),
          child: TabernaculoCartao(
            titulo: 'Lembrete diário',
            acessorio: FaIcon(
              FontAwesomeIcons.bell,
              color: cor.primary,
              size: 20,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Receba um aviso no horário da leitura do dia e de cada '
                  'devocional. Para mudar os horários ou desligar, toque em '
                  'Ajustes e ajuda.',
                  style: tema.bodyMedium,
                ),
                const SizedBox(height: TabernaculoEspacamento.sp8),
                Wrap(
                  alignment: WrapAlignment.end,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: TabernaculoEspacamento.sp8,
                  runSpacing: TabernaculoEspacamento.sp8,
                  children: [
                    Semantics(
                      hint:
                          'Esconde este convite; os lembretes continuam em '
                          'Ajustes e ajuda',
                      child: TabernaculoBotaoTerciario(
                        onPressed: () {
                          // O botão some junto com o cartão: o foco do
                          // teclado segue para a leitura do dia em vez de
                          // voltar ao começo da tela.
                          FocusScope.of(context).nextFocus();
                          estado.dispensarConviteDeLembrete();
                        },
                        child: const Text('Agora não'),
                      ),
                    ),
                    Semantics(
                      hint: 'Pede a permissão de notificação e liga os avisos',
                      child: TabernaculoBotaoSecundario(
                        onPressed: () => _ligar(context),
                        child: const Text('Ligar lembretes'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
