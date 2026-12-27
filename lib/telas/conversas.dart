import 'package:material_ui/material_ui.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../dados/config_admin.dart';
import '../dados/estado.dart';
import '../dados/nuvem.dart';
import '../dados/recursos.dart';
import '../widgets/widgets.dart';

/// A aba Conversas: a porta de entrada do chat no celular e no computador.
///
/// Toda conta conversa: o dono e os convidados sem limite, as outras com uma
/// mensagem grátis por persona (ver [Recursos.conversasSemLimite]). Sem conta,
/// o convite de entrar, como em Meus Planos.
class TelaConversas extends StatelessWidget {
  const TelaConversas({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Ajustes em toda aba: o tema e o tamanho do texto valem aqui também, e
      // Conversas era a única sem o botão.
      appBar: TabernaculoAppBar(
        title: const Text('Conversas'),
        actions: [
          TabernaculoBotaoDeAjustes(estado: EscopoDoEstado.de(context)),
        ],
      ),
      body: TabernaculoLarguraDeLeitura(
        // O acesso depende da conta e do convite: sem ouvir os dois, entrar ou
        // sair com a aba aberta deixava o conteúdo errado até trocar de aba.
        child: ListenableBuilder(
          listenable: Listenable.merge([
            Nuvem.instancia,
            ConfigAdmin.instancia,
          ]),
          // A troca de estado (verificando, convite, cartas, indisponível)
          // cruza com fade curto; o conteúdo de cada estado já nasce pronto
          // por dentro, sem repetir cascata.
          builder: (context, _) => TabernaculoTroca(
            milissegundos: 200,
            deslocamento: Offset.zero,
            child: _conteudo(),
          ),
        ),
      ),
    );
  }

  Widget _conteudo() {
    if (!Recursos.conversasNoAr) {
      return const TabernaculoAvisoVazio(
        key: ValueKey('conversas-desligadas'),
        icone: FontAwesomeIcons.comments,
        titulo: 'Conversas indisponíveis',
        detalhe:
            'As conversas com Spurgeon e com Felipe estão desligadas no '
            'momento. Tente de novo mais tarde.',
      );
    }
    if (Recursos.conversas) {
      return const TabernaculoCartasDeConversa(
        key: ValueKey('conversas-cartas'),
      );
    }
    final nuvem = Nuvem.instancia;
    if (!nuvem.carregandoConta && !nuvem.logado) {
      return const TabernaculoCartaoDeEntrar(
        key: ValueKey('conversas-entrar'),
        titulo: 'Entre para conversar',
        descricao:
            'Cada conta tem uma mensagem grátis para Spurgeon e outra para '
            'Felipe.',
      );
    }
    // Sem Firebase ou com a configuração recusada, esperar não resolve.
    if (nuvem.emReserva || ConfigAdmin.instancia.falhou) {
      return const TabernaculoAvisoVazio(
        key: ValueKey('conversas-sem-conferir'),
        icone: FontAwesomeIcons.comments,
        titulo: 'Conversas indisponíveis',
        detalhe:
            'Não foi possível conferir sua conta. Verifique a conexão e abra '
            'o aplicativo de novo.',
      );
    }
    return const TabernaculoVerificandoConta(
      key: ValueKey('conversas-verificando'),
    );
  }
}
