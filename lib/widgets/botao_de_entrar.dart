import 'package:material_ui/material_ui.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../dados/nuvem.dart';
import '../estilo/espacamento.dart';
import '../funcoes/conta_acoes.dart';
import 'botao.dart';
import 'movimento.dart';

/// O botão de entrar, com o giro no lugar do ícone enquanto o login está no ar
/// (e desabilitado, para um segundo toque não abrir outra janela). Ouve a
/// [Nuvem] por conta própria: quem o usa costuma construí-lo dentro de um
/// cartão que o pai não redesenha.
///
/// O toque abre a folha com Google e Apple (`entrarNaConta`). Chama direto,
/// sem `await` antes: na web, a janela do login só abre dentro do gesto do
/// usuário, que aqui é o toque no provedor dentro da folha.
class TabernaculoBotaoDeEntrar extends StatelessWidget {
  const TabernaculoBotaoDeEntrar({
    super.key,
    this.rotulo = 'Entrar',
    this.discreto = false,
    this.aoEntrar,
  });

  final String rotulo;

  /// Secundário em vez de primário: no cabeçalho da Hoje, o entrar divide a
  /// linha com a saudação e não pode ser a maior mancha de metal da tela.
  final bool discreto;

  /// Roda depois do login. Quem só depende da [Nuvem] para reconstruir a
  /// tela não precisa dele.
  final VoidCallback? aoEntrar;

  @override
  Widget build(BuildContext context) {
    final nuvem = Nuvem.instancia;
    return ListenableBuilder(
      listenable: nuvem,
      builder: (context, _) {
        final onPressed = nuvem.entrando
            ? null
            : () async {
                await entrarNaConta(context, nuvem);
                aoEntrar?.call();
              };
        // Seta e giro trocam com fade curto, sem o botão mudar de largura
        // de uma vez.
        final icone = AnimatedSize(
          duration: duracaoDoMovimento(context, 150),
          curve: Curves.easeOutCubic,
          child: TabernaculoTroca(
            milissegundos: 150,
            deslocamento: Offset.zero,
            child: nuvem.entrando
                ? const SizedBox(
                    key: ValueKey('entrando'),
                    width: TabernaculoEspacamento.sp18,
                    height: TabernaculoEspacamento.sp18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      semanticsLabel: 'Carregando',
                    ),
                  )
                : const FaIcon(
                    key: ValueKey('entrar'),
                    FontAwesomeIcons.rightToBracket,
                    size: 16,
                  ),
          ),
        );
        return discreto
            ? TabernaculoBotaoSecundario.icon(
                onPressed: onPressed,
                icon: icone,
                label: Text(rotulo),
              )
            : TabernaculoBotaoPrimario.icon(
                onPressed: onPressed,
                icon: icone,
                label: Text(rotulo),
              );
      },
    );
  }
}
