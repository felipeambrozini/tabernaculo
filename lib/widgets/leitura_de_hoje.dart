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
import 'movimento.dart';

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
    // A leitura do dia aparece com ou sem conta, no cartão do mesmo
    // tamanho; marcar e o progresso do ano são pessoais, e sem conta o
    // cartão espalha os blocos pela mesma altura, sem o progresso. Na
    // restauração da sessão o cartão já entra com as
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
    // O plano escolhido para o ano é a leitura de hoje; sem conta (ou antes
    // da escolha) vale o cronograma de sempre. A chave leva o plano: trocar
    // de plano refaz o carregamento na hora.
    final planoAnual = estado.planoAnualDoAno(widget.data.year);
    return TabernaculoCarregaUmaVez<DiaDoPlano?>(
      chave:
          '${Conteudo.chaveDoDia(widget.data)}/${planoAnual.chave}/$_tentativa',
      carregar: () =>
          Conteudo.instancia.diaDoPlano(widget.data, planoAnual: planoAnual),
      construir: (context, snap) {
        // Espera, erro e conteúdo trocam com fade e altura animada, para a
        // Hoje não pular quando o cronograma chega.
        final (estadoDoCartao, filho) = switch (snap) {
          // A espera antes do erro: na nova tentativa o snapshot ainda traz
          // o erro da anterior.
          _ when snap.connectionState != ConnectionState.done => (
            'espera',
            const TabernaculoCartaoLeituraProgressoAviso(
              child: Text('Carregando...'),
            ),
          ),
          _ when snap.hasError => (
            'erro',
            TabernaculoCartaoLeituraProgressoAviso(
              child: TabernaculoFalhaNoCartao(
                mensagem: 'Não foi possível carregar o cronograma',
                aoTentarDeNovo: _tentarDeNovo,
              ),
            ),
          ),
          _ => (
            'pronto',
            TabernaculoCartaoLeituraProgresso(
              dia: snap.data!,
              estado: estado,
              ano: widget.data.year,
              logado: logado,
              verificandoConta: verificandoConta,
            ),
          ),
        };
        return TabernaculoAltura(
          milissegundos: 250,
          alinhamento: Alignment.topCenter,
          child: KeyedSubtree(key: ValueKey(estadoDoCartao), child: filho),
        );
      },
    );
  }
}
