import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import 'botao.dart';

/// Pedido de consentimento para guardar os dados da conta na nuvem. A LGPD
/// trata favoritos, anotações e conversas de um app devocional como dado
/// sensível (convicção religiosa) e pede consentimento específico e em
/// destaque, não só uma linha perdida na política.
///
/// [aoConcordar] roda dentro do próprio toque do botão, sem `await` antes: na
/// web é ele que abre a janela de login do provedor, e o navegador só a deixa
/// abrir dentro do gesto do usuário (ver `entrarNaConta`).
class TabernaculoConsentimentoDaNuvem extends StatefulWidget {
  const TabernaculoConsentimentoDaNuvem({
    super.key,
    required this.rotuloDeConcordar,
    required this.rotuloDeRecusar,
    required this.aoConcordar,
    this.aoRecusar,
  });

  final String rotuloDeConcordar;
  final String rotuloDeRecusar;
  final VoidCallback aoConcordar;
  final VoidCallback? aoRecusar;

  @override
  State<TabernaculoConsentimentoDaNuvem> createState() =>
      _TabernaculoConsentimentoDaNuvemState();
}

class _TabernaculoConsentimentoDaNuvemState
    extends State<TabernaculoConsentimentoDaNuvem> {
  /// A primeira escolha vale. O toque duplo (dedo trêmulo, duplo toque do
  /// leitor de tela) não pode fechar de novo a rota de baixo nem disparar
  /// dois logins.
  var _decidiu = false;

  void _decidir(VoidCallback? acao) {
    if (_decidiu) return;
    _decidiu = true;
    Navigator.pop(context);
    acao?.call();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: const Text('Seus dados na nuvem'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Favoritos, anotações, dias de leitura e conversas do chat falam '
            'da sua fé, e a lei os trata como dados pessoais sensíveis.\n\n'
            'Com a sua conta, eles ficam guardados na nuvem do aplicativo '
            '(Firebase, do Google, que pode usar servidores fora do Brasil), '
            'só para sincronizar entre os seus aparelhos. Nada disso é vendido '
            'nem usado para anúncio. Ao concordar, você consente com esse '
            'uso.\n\n'
            'Você pode retirar o consentimento quando quiser, apagando a cópia '
            'da nuvem no seu perfil, aberto pelo seu avatar na Hoje.',
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TabernaculoBotaoTerciario(
              onPressed: () => context.push('/privacidade'),
              child: const Text('Ler a política de privacidade'),
            ),
          ),
        ],
      ),
      actions: [
        TabernaculoBotaoTerciario(
          onPressed: () => _decidir(widget.aoRecusar),
          child: Text(widget.rotuloDeRecusar),
        ),
        TabernaculoBotaoPrimario(
          onPressed: () => _decidir(widget.aoConcordar),
          child: Text(widget.rotuloDeConcordar),
        ),
      ],
    );
  }
}
