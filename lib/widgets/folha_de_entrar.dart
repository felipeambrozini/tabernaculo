import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../dados/nuvem.dart';
import '../dados/recursos.dart';
import '../estilo/espacamento.dart';
import 'botao.dart';
import 'movimento.dart';

/// A escolha de como entrar: Google ou Apple. Abre quando o botão Entrar é
/// tocado e devolve o provedor por [aoEscolher], dentro do mesmo gesto.
///
/// Fecha a folha e só então chama [aoEscolher], sem `await` no caminho: na
/// web é o toque no provedor que abre a janela de login, e esperar a animação
/// da folha consumiria o gesto do usuário.
Future<void> mostrarFolhaDeEntrar(
  BuildContext context, {
  required Future<void> Function(ProvedorDeEntrada) aoEscolher,
}) async {
  final login = Completer<void>();
  var escolheu = false;
  await showModalBottomSheet<void>(
    context: context,
    sheetAnimationStyle: estiloDoMovimento(context),
    // A folha cresce com o conteúdo e rola com fonte grande, em vez de
    // estourar os 9/16 de tela do padrão.
    isScrollControlled: true,
    useSafeArea: true,
    // O padrão anuncia a barreira como "Scrim", nome que não diz nada a quem
    // usa leitor de tela. Aqui ela tem o nome da própria ação.
    barrierLabel: 'Fechar a folha de entrar',
    builder: (folha) => TabernaculoFolhaDeEntrar(
      aoEscolher: (provedor) {
        // O toque duplo (dedo trêmulo, duplo toque do leitor de tela) não
        // pode fechar de novo a rota de baixo nem abrir dois logins: a
        // primeira escolha vale.
        if (escolheu) return;
        escolheu = true;
        Navigator.pop(folha);
        unawaited(
          aoEscolher(provedor).whenComplete(() {
            if (!login.isCompleted) login.complete();
          }),
        );
      },
    ),
  );
  // Quem fecha a folha sem escolher não tem login para esperar. Quem escolheu
  // espera aqui o fim dele: quem chamou (compartilhar um plano, marcar um
  // dia) confere `Nuvem.logado` logo depois.
  if (escolheu) await login.future;
}

/// O conteúdo da folha de entrar. Fica separado de [mostrarFolhaDeEntrar] para
/// o teste montar os dois botões sem abrir a folha.
class TabernaculoFolhaDeEntrar extends StatelessWidget {
  const TabernaculoFolhaDeEntrar({super.key, required this.aoEscolher});

  final ValueChanged<ProvedorDeEntrada> aoEscolher;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context).textTheme;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          TabernaculoEspacamento.sp20,
          TabernaculoEspacamento.sp8,
          TabernaculoEspacamento.sp20,
          TabernaculoEspacamento.sp20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              container: true,
              header: true,
              liveRegion: true,
              child: Text(
                'Entrar na conta',
                style: tema.headlineSmall,
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: TabernaculoEspacamento.sp8),
            Text(
              'Sua conta guarda favoritos, notas e progresso para abrir em '
              'outros aparelhos.',
              style: tema.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: TabernaculoEspacamento.sp20),
            TabernaculoBotaoSecundario.icon(
              onPressed: () => aoEscolher(ProvedorDeEntrada.google),
              icon: const FaIcon(FontAwesomeIcons.google, size: 16),
              label: const Text('Entrar com Google'),
            ),
            // Desligada por padrão no painel: o provedor Apple ainda não
            // existe no Firebase, e o botão só daria erro (ver
            // `Recursos.loginApple`).
            if (Recursos.loginApple) ...[
              const SizedBox(height: TabernaculoEspacamento.sp12),
              TabernaculoBotaoSecundario.icon(
                onPressed: () => aoEscolher(ProvedorDeEntrada.apple),
                icon: const FaIcon(FontAwesomeIcons.apple, size: 16),
                label: const Text('Entrar com Apple'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
