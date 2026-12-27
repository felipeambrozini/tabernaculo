import 'package:material_ui/material_ui.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../dados/nuvem.dart';
import 'botao_de_entrar.dart';
import 'movimento.dart';

/// Entrar ou esperar, no fim do cabeçalho da Hoje: a espera enquanto a sessão
/// pode estar restaurando (sem ela, o "Entrar" aparecia e sumia sozinho
/// segundos depois, parecendo que o app tinha deslogado sozinho ao fechar) ou
/// o convite para entrar. Quem já entrou não vê nada aqui: o Sair mora no
/// perfil (`TelaPerfil`), aberto pela foto ao lado da saudação.
class TabernaculoBotaoDeConta extends StatelessWidget {
  const TabernaculoBotaoDeConta({super.key});

  @override
  Widget build(BuildContext context) {
    final nuvem = Nuvem.instancia;
    return ListenableBuilder(
      listenable: nuvem,
      builder: (context, _) {
        // Ampulheta, Entrar e nada trocam com fade e largura animada: o
        // cabeçalho não pula quando a conta resolve.
        final Widget filho;
        if (nuvem.logado) {
          filho = const SizedBox.shrink(key: ValueKey('logado'));
        } else if (nuvem.carregandoConta) {
          // Espera estática, sem animação: a restauração leva 20-30s no
          // Android, e um giro indeterminado queimaria bateria à toa no
          // cabeçalho de toda abertura (além de nunca assentar em teste).
          filho = Tooltip(
            key: const ValueKey('verificando'),
            message: 'Verificando conta…',
            child: Semantics(
              label: 'Verificando conta',
              liveRegion: true,
              child: FaIcon(
                FontAwesomeIcons.hourglassStart,
                size: 16,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
          );
        } else {
          filho = const TabernaculoBotaoDeEntrar(
            key: ValueKey('entrar'),
            rotulo: 'Entrar',
            discreto: true,
          );
        }
        return AnimatedSize(
          duration: duracaoDoMovimento(context, 200),
          curve: Curves.easeOutCubic,
          alignment: Alignment.centerRight,
          child: TabernaculoTroca(
            milissegundos: 200,
            deslocamento: Offset.zero,
            child: filho,
          ),
        );
      },
    );
  }
}
