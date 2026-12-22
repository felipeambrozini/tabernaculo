import 'package:material_ui/material_ui.dart';

import '../dados/conteudo.dart';
import '../dados/estado.dart';
import '../dados/modelos.dart';
import '../dados/nuvem.dart';
import '../dados/recursos.dart';
import 'aviso_vazio.dart';
import 'carrega_uma_vez.dart';
import 'cartao_leitura_progresso.dart';
import 'cartao_leitura_progresso_aviso.dart';

class TabernaculoLeituraDeHoje extends StatefulWidget {
  const TabernaculoLeituraDeHoje({super.key, required this.data});

  final DateTime data;

  @override
  State<TabernaculoLeituraDeHoje> createState() => _LeituraDeHojeState();
}

class _LeituraDeHojeState extends State<TabernaculoLeituraDeHoje> {
  /// Muda a chave do carregamento para refazer o pedido que falhou.
  int _tentativa = 0;

  void _tentarDeNovo() {
    Conteudo.instancia.esquecerFalhas();
    setState(() => _tentativa++);
  }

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
      chave: '${Conteudo.chaveDoDia(widget.data)}/$_tentativa',
      carregar: () => Conteudo.instancia.diaDoPlano(widget.data),
      construir: (context, snap) {
        // A espera antes do erro: na nova tentativa o snapshot ainda traz o
        // erro da anterior.
        if (snap.connectionState != ConnectionState.done) {
          return const TabernaculoCartaoLeituraProgressoAviso(
            child: Text('Carregando...'),
          );
        }
        if (snap.hasError) {
          return TabernaculoCartaoLeituraProgressoAviso(
            child: TabernaculoFalhaNoCartao(
              mensagem: 'Não foi possível carregar o cronograma',
              aoTentarDeNovo: _tentarDeNovo,
            ),
          );
        }
        final dia = snap.data!;
        return TabernaculoCartaoLeituraProgresso(
          dia: dia,
          estado: estado,
          ano: widget.data.year,
          logado: logado,
          verificandoConta: verificandoConta,
        );
      },
    );
  }
}
