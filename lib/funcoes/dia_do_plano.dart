import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../dados/estado.dart';
import '../dados/nuvem.dart';
import '../dados/planos.dart';
import '../dados/planos_nuvem.dart';
import '../dados/sons.dart';
import 'aviso.dart';
import 'conclusao_do_plano.dart';

/// Põe o dia [numero] de [plano] em [lido]. Devolve se gravou.
///
/// Num plano compartilhado o documento da nuvem é a verdade: o espelho local
/// muda primeiro e, se a gravação falhar (sem rede), volta ao que era, com o
/// erro no [mensageiro]. [lidosNaNuvem] é o conjunto de partida quando quem
/// chama já tem o que o documento diz (a tela do plano); sem ele, parte do
/// espelho local. A gravação só move este dia, então nada marcado noutro
/// aparelho se perde.
///
/// É o único caminho que grava um dia de plano: o toque na tela do plano, o
/// toque no cartão da Hoje e a marcação ao fim da leitura passam por aqui.
/// O [mensageiro] vem capturado antes de qualquer espera, porque marcar o
/// último dia tira o cartão da Hoje e o contexto dele deixa de existir.
Future<bool> gravarDiaDoPlano(
  ScaffoldMessengerState mensageiro,
  Estado estado,
  PlanoDoUsuario plano,
  int numero, {
  required bool lido,
  Set<int>? lidosNaNuvem,
}) async {
  // Os planos, locais ou compartilhados, são da conta: sem ela, nada grava.
  if (!Nuvem.instancia.logado) return false;
  if (!plano.compartilhado) {
    if (estado.foiLidoNoPlano(plano.id, numero) == lido) return false;
    try {
      await estado.alternarLidoNoPlano(plano.id, numero);
    } catch (_) {
      mostrarErroNo(mensageiro, 'Não foi possível salvar. Tente de novo');
      return false;
    }
    if (lido) unawaited(Sons.conclusao());
    return true;
  }
  final atual =
      lidosNaNuvem ??
      {
        for (final d in plano.diasDoPlano)
          if (estado.foiLidoNoPlano(plano.id, d.numero)) d.numero,
      };
  if (atual.contains(numero) == lido) return false;
  final novo = {...atual};
  if (lido) {
    novo.add(numero);
  } else {
    novo.remove(numero);
  }
  try {
    await estado.substituirLidosDoPlano(plano.id, novo);
  } catch (_) {
    mostrarErroNo(mensageiro, 'Não foi possível salvar. Tente de novo');
    return false;
  }
  try {
    await PlanosNaNuvem.instancia.gravarDias(plano.id, numero, lido);
    if (lido) unawaited(Sons.conclusao());
    return true;
  } on PlanosNaNuvemExcecao catch (erro) {
    await estado.substituirLidosDoPlano(plano.id, atual);
    mostrarErroNo(mensageiro, erro.mensagem);
    return false;
  }
}

/// O aviso de um dia de plano marcado: o fim do plano quando era o último
/// que faltava (ver conclusao_do_plano.dart), senão o dia e o plano.
String avisoDoDiaDoPlano(Estado estado, PlanoDoUsuario plano, int numero) =>
    planoConcluido(estado, plano)
    ? avisoDePlanoConcluido(plano)
    : 'Dia $numero de ${plano.titulo} marcado como lido';

/// O toque no botão de lido de um dia de plano: marca ou desmarca e avisa
/// com "Desfazer", como o dia do cronograma (`alternarLidoComDesfazer`).
///
/// No cartão da Hoje o aviso é o único sinal de que o toque valeu: o cartão
/// passa na hora para o dia seguinte, ainda por marcar, e sem o aviso parecia
/// que nada tinha acontecido, o que levava a um segundo toque no dia errado.
Future<void> alternarDiaDoPlanoComDesfazer(
  BuildContext context,
  Estado estado,
  PlanoDoUsuario plano,
  int numero, {
  Set<int>? lidosNaNuvem,
}) async {
  final mensageiro = ScaffoldMessenger.of(context);
  final marcar =
      !(lidosNaNuvem?.contains(numero) ??
          estado.foiLidoNoPlano(plano.id, numero));
  final gravou = await gravarDiaDoPlano(
    mensageiro,
    estado,
    plano,
    numero,
    lido: marcar,
    lidosNaNuvem: lidosNaNuvem,
  );
  if (!gravou) return;
  mostrarAvisoNo(
    mensageiro,
    marcar
        ? avisoDoDiaDoPlano(estado, plano, numero)
        : 'Dia $numero de ${plano.titulo} desmarcado',
    rotuloDeAcao: 'Desfazer',
    // Os 8 s dos avisos automáticos: com 3 s, quem usa leitor de tela não
    // chega ao "Desfazer" a tempo (WCAG 2.2.1).
    duracao: duracaoDeAvisoAutomatico,
    aoAgir: () =>
        gravarDiaDoPlano(mensageiro, estado, plano, numero, lido: !marcar),
  );
}
