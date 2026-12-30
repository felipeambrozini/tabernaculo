import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../dados/config_admin.dart';
import '../dados/estado.dart';
import '../dados/lembretes.dart';
import '../dados/recursos.dart';
import '../telas/devocional.dart';

/// Minutos do dia (0..1439) como [TimeOfDay], para mostrar e escolher o
/// horário na folha de ajustes.
TimeOfDay horaDeMinutos(int minutos) =>
    TimeOfDay(hour: minutos ~/ 60, minute: minutos % 60);

/// Agenda os horários de lembrete com os minutos gravados no [Estado].
/// Um lugar só para saber quais horas são: quem liga, quem troca o horário e
/// quem rearma na abertura do app passam por aqui.
Future<void> _agendarLembretes(Estado estado) => Lembretes.instancia.agendar(
  manha: horaDeMinutos(estado.minutosLembreteManha),
  promessas: horaDeMinutos(estado.minutosLembretePromessas),
  leitura: horaDeMinutos(estado.minutosLembreteLeitura),
  noite: horaDeMinutos(estado.minutosLembreteNoite),
  interpreteManha: horaDeMinutos(estado.minutosLembreteInterpreteManha),
  interpreteNoite: horaDeMinutos(estado.minutosLembreteInterpreteNoite),
  planoAnual: estado.planoAnualDoAno(DateTime.now().year).chave,
);

/// Reagenda os lembretes com o que está no [Estado], se estiverem ligados.
/// Para quando algo que o cadastro guarda muda sem ser horário: a escolha do
/// plano anual, que decide a leitura anunciada.
Future<void> reagendarLembretes(Estado estado) async {
  if (!estado.lembretesAtivos) return;
  await _agendarLembretes(estado);
}

/// A rota da notificação tocada: Plano para "leitura" (que já abre no dia de
/// hoje sozinho) e Devocional, na leitura certa, para "manha", "promessas" e
/// "noite"; "interprete_manha" e "interprete_noite" abrem o bloco de
/// *O Intérprete*. Nula para chave desconhecida.
///
/// Respeita os interruptores do painel: tocar num lembrete de leitura
/// desligada não abre a tela desativada (que mostra o cartão de
/// "desativada temporariamente" em `TelaDevocional`), cai na Hoje, como se
/// o lembrete não existisse, em vez de levar a um beco sem conteúdo.
String? caminhoDoLembrete(String chave) {
  if (chave == 'leitura') return Recursos.cronograma ? '/plano' : '/hoje';
  final (nome, livro) = switch (chave) {
    'interprete_manha' => ('manha', LivroDoDevocional.interprete),
    'interprete_noite' => ('noite', LivroDoDevocional.interprete),
    _ => (chave, LivroDoDevocional.manhaENoite),
  };
  final leitura = Leitura.values.where((l) => l.name == nome).firstOrNull;
  if (leitura == null) return null;
  if (!leituraAtiva(leitura) ||
      (livro == LivroDoDevocional.interprete && !Recursos.interprete)) {
    return '/hoje';
  }
  final caminho = '/devocional/${leitura.name}';
  // O livro vai direto, sem [DevocionalControlador.caminhoDaLeitura]: na
  // abertura a frio a configuração ainda não chegou, e ele o tiraria da URL.
  return leitura.periodo == null
      ? caminho
      : '$caminho?livro=${livro.parametro}';
}

/// O aviso de quando a pessoa nega a permissão de notificação, igual nos
/// ajustes e no convite da Hoje.
const avisoDePermissaoNegada =
    'Permissão de notificação negada. Ative em Configurações do '
    'aparelho para usar os lembretes.';

/// Liga ou desliga os lembretes diários. Pede permissão antes de ligar;
/// devolve false sem mudar nada se ela for negada.
///
/// Pública, e não escondida na folha de ajustes: é a mesma regra que
/// `test/lembretes_test.dart` verifica com uma `Lembretes` falsa, sem precisar
/// desmontar a UI para chegar nela.
Future<bool> alternarLembretes(Estado estado, bool ligar) async {
  if (!ligar) {
    await estado.definirLembretesAtivos(false);
    await Lembretes.instancia.cancelar();
    return true;
  }
  final concedida = await Lembretes.instancia.pedirPermissao();
  if (!concedida) return false;
  await estado.definirLembretesAtivos(true);
  await _agendarLembretes(estado);
  return true;
}

/// Grava o novo horário e reagenda de verdade — só se os lembretes estiverem
/// ligados. O guard fica aqui, e não em quem chama: a folha de ajustes só
/// mostra os campos de hora com o interruptor já ligado, mas essa função não
/// deveria depender de a UI garantir isso por fora.
Future<void> aplicarHorarioDeLembrete(
  Estado estado, {
  int? minutosManha,
  int? minutosPromessas,
  int? minutosLeitura,
  int? minutosNoite,
  int? minutosInterpreteManha,
  int? minutosInterpreteNoite,
}) async {
  await estado.definirHorariosDeLembrete(
    minutosManha: minutosManha ?? estado.minutosLembreteManha,
    minutosPromessas: minutosPromessas ?? estado.minutosLembretePromessas,
    minutosLeitura: minutosLeitura ?? estado.minutosLembreteLeitura,
    minutosNoite: minutosNoite ?? estado.minutosLembreteNoite,
    minutosInterpreteManha:
        minutosInterpreteManha ?? estado.minutosLembreteInterpreteManha,
    minutosInterpreteNoite:
        minutosInterpreteNoite ?? estado.minutosLembreteInterpreteNoite,
  );
  if (!estado.lembretesAtivos) return;
  await _agendarLembretes(estado);
}

/// Rearma os lembretes no início do app, sempre que estiverem ligados.
///
/// O lembrete local de reserva é recorrente e sobrevive sozinho sem o app
/// abrir (ver `LembretesReais._armarReservas`), mas reagendar ainda confere o
/// documento do Firestore, que só é regravado se horário ou fuso mudaram (em
/// quem viaja o fuso ficaria preso ao da primeira gravação).
///
/// Arma já com os interruptores padrão (sem rede a config nunca chega, e o
/// lembrete não pode depender dela) e arma de novo quando a config do painel
/// chegar: só aí se sabe que leitura o admin desligou, e a reserva dela não
/// pode ficar armada.
Future<void> reagendarLembretesSeNecessario(Estado estado) async {
  if (!estado.lembretesAtivos) return;
  final config = ConfigAdmin.instancia;
  if (!config.carregado) {
    void aoCarregar() {
      if (!config.carregado) return;
      config.removeListener(aoCarregar);
      if (estado.lembretesAtivos) unawaited(_agendarLembretes(estado));
    }

    config.addListener(aoCarregar);
  }
  await _agendarLembretes(estado);
}
