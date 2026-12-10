import 'package:material_ui/material_ui.dart';

import '../dados/conteudo.dart';
import '../dados/estado.dart';
import '../dados/modelos.dart';
import '../dados/nuvem.dart';
import '../dados/recursos.dart';
import 'carrega_uma_vez.dart';
import 'cartao_leitura_progresso.dart';
import 'cartao_leitura_progresso_aviso.dart';

class TabernaculoLeituraDeHoje extends StatelessWidget {
  const TabernaculoLeituraDeHoje({super.key, required this.data});

  final DateTime data;

  @override
  Widget build(BuildContext context) {
    // Com o cronograma desligado no painel, o cartão some junto — mesmo
    // padrão do BotaoDeVoz com `ouvirTextos`. A Hoje já ouve o ConfigAdmin
    // (ver TelaHoje), então desligar reflete na hora, sem trocar de tela.
    if (!Recursos.cronograma) return const SizedBox.shrink();
    // A leitura do dia aparece com ou sem conta; só marcar e o progresso do
    // ano são pessoais. Na restauração da sessão o cartão já entra com as
    // leituras, e só a parte pessoal fica em espera (ver
    // [TabernaculoCartaoLeituraProgresso.verificandoConta]): esconder o
    // cartão inteiro deixava a Hoje sem a leitura do dia por até 10 s, e ele
    // entrava depois empurrando o resto.
    return ListenableBuilder(
      listenable: Nuvem.instancia,
      builder: (context, _) => _leitura(
        context,
        logado: Nuvem.instancia.logado,
        verificandoConta: Nuvem.instancia.carregandoConta,
      ),
    );
  }

  Widget _leitura(
    BuildContext context, {
    required bool logado,
    required bool verificandoConta,
  }) {
    final estado = EscopoDoEstado.de(context);
    return TabernaculoCarregaUmaVez<DiaDoPlano?>(
      chave: Conteudo.chaveDoDia(data),
      carregar: () => Conteudo.instancia.diaDoPlano(data),
      construir: (context, snap) {
        if (snap.hasError) {
          return const TabernaculoCartaoLeituraProgressoAviso(
            mensagem: 'Não foi possível carregar o cronograma',
          );
        }
        if (snap.connectionState != ConnectionState.done) {
          return const TabernaculoCartaoLeituraProgressoAviso(
            mensagem: 'Carregando...',
          );
        }
        final dia = snap.data!;
        return TabernaculoCartaoLeituraProgresso(
          dia: dia,
          estado: estado,
          ano: data.year,
          logado: logado,
          verificandoConta: verificandoConta,
        );
      },
    );
  }
}
