import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../dados/conteudo.dart';
import '../dados/dia_da_leitura.dart';
import '../dados/estado.dart';
import '../dados/modelos.dart';
import '../dados/nuvem.dart';
import '../dados/planos.dart';
import '../dados/sons.dart';
import 'aviso.dart';
import 'dia_do_plano.dart';
import 'convite_para_marcar.dart';

/// A pessoa chegou ao fim do capítulo [numero] de [livro], aberto pela
/// leitura de [dia]: guarda o capítulo como lido no dia e, se era o último que
/// faltava, marca o dia. As leituras de um dia podem ser feitas em momentos
/// diferentes (Gênesis de manhã, Salmos à noite), por isso o andamento fica
/// guardado em `Estado.progressoDosDias`.
Future<void> registrarCapituloLidoDoDia(
  BuildContext context,
  Estado estado,
  DiaDaLeitura dia,
  String livro,
  int numero,
) async {
  if (!dia.temCapitulo(livro, numero)) return;
  // O andamento do dia é pessoal como o cronograma e os planos: sem conta,
  // nada é guardado. No cronograma, que aparece sem conta, o fim da leitura
  // convida a entrar para guardá-la.
  if (!Nuvem.instancia.logado) {
    if (dia is DiaDoCronograma && !Nuvem.instancia.carregandoConta) {
      await _terminouSemConta(context, estado, dia, livro, numero);
    }
    return;
  }
  final progresso = estado.progressoDosDias;
  final chave = dia.chaveDoProgresso;
  await progresso.registrar(chave, DiaDaLeitura.capitulo(livro, numero));
  final lidos = progresso.lidosDoDia(chave);
  if (!dia.capitulos.every(lidos.contains)) return;
  if (!context.mounted) return;
  await marcarDiaDaLeituraAoTerminar(context, estado, dia);
  // Marcado (ou já estava): o andamento não serve mais. Quem desfizer a marca
  // marca de novo à mão, ou relê o dia.
  await progresso.esquecer(chave);
}

/// Os capítulos lidos até o fim, por dia do cronograma, enquanto não há
/// conta. Só na memória: sem conta nada é gravado, e o convite sai uma vez
/// por leitura terminada, não a cada capítulo de um dia com várias leituras.
final _lidosSemConta = <String, Set<String>>{};

Future<void> _terminouSemConta(
  BuildContext context,
  Estado estado,
  DiaDoCronograma dia,
  String livro,
  int numero,
) async {
  final chave = dia.chaveDoProgresso;
  final lidos = _lidosSemConta.putIfAbsent(chave, () => {})
    ..add(DiaDaLeitura.capitulo(livro, numero));
  if (!dia.capitulos.every(lidos.contains)) return;
  _lidosSemConta.remove(chave);
  if (!context.mounted) return;
  await marcarDiaDaLeituraAoTerminar(context, estado, dia);
}

/// Marca [dia] como lido porque a pessoa chegou ao fim de todos os capítulos
/// dele, e avisa com "Desfazer": ela não tocou em nada, então a marcação
/// precisa aparecer e ter saída de um toque.
///
/// Só marca, nunca desmarca: os métodos do [Estado] alternam, e chamar num
/// dia já lido o desmarcaria. Um plano que não existe mais (apagado, link
/// velho) é ignorado em silêncio.
Future<void> marcarDiaDaLeituraAoTerminar(
  BuildContext context,
  Estado estado,
  DiaDaLeitura dia,
) async {
  switch (dia) {
    case DiaDoCronograma(:final chave):
      if (!Nuvem.instancia.logado) {
        // Sem conta nada é gravado: o aviso convida a entrar e, se der
        // certo, marca o dia.
        if (Nuvem.instancia.carregandoConta) return;
        avisarParaEntrar(
          context,
          'Entre para guardar a leitura do dia',
          depoisDeEntrar: (contexto) =>
              marcarDiaDaLeituraAoTerminar(contexto, estado, dia),
        );
        return;
      }
      if (estado.foiLido(chave)) return;
      try {
        await estado.alternarLido(chave);
      } catch (_) {
        if (context.mounted) {
          mostrarErro(context, 'Não foi possível salvar. Tente de novo');
        }
        return;
      }
      unawaited(Sons.conclusao());
      if (!context.mounted) return;
      mostrarAviso(
        context,
        avisoDaLeituraDoDia(proximaLeituraDoCronograma(chave)),
        rotuloDeAcao: 'Desfazer',
        duracao: duracaoDeAvisoAutomatico,
        aoAgir: () {
          if (estado.foiLido(chave)) estado.alternarLido(chave);
        },
      );
    case DiaDePlano(:final planoId, :final numero):
      // Os planos, locais ou compartilhados, são da conta: sem ela, não
      // marca nem avisa.
      if (!Nuvem.instancia.logado) return;
      final plano = estado.planoDoUsuario(planoId);
      if (plano == null || estado.foiLidoNoPlano(planoId, numero)) return;
      final mensageiro = ScaffoldMessenger.of(context);
      final marcou = await gravarDiaDoPlano(
        mensageiro,
        estado,
        plano,
        numero,
        lido: true,
      );
      if (!marcou) return;
      // O último dia que faltava fecha o plano: o aviso diz isso, e não só o
      // número do dia (ver conclusao_do_plano.dart).
      mostrarAvisoNo(
        mensageiro,
        avisoDoDiaDoPlano(estado, plano, numero),
        rotuloDeAcao: 'Desfazer',
        duracao: duracaoDeAvisoAutomatico,
        aoAgir: () =>
            gravarDiaDoPlano(mensageiro, estado, plano, numero, lido: false),
      );
  }
}

/// O aviso do dia do cronograma marcado ao fim da leitura. Com a leitura de
/// amanhã à mão, ela vai junto: o fim da leitura aponta o próximo passo, sem
/// comemoração nem cobrança (PRODUCT.md, princípio 1).
String avisoDaLeituraDoDia(String? amanha) => amanha == null
    ? 'Leitura do dia marcada como lida'
    : 'Leitura do dia marcada como lida. Amanhã: $amanha';

/// O rótulo da leitura do dia seguinte a [chave] ('AAAA-MM-DD', com o prefixo
/// do plano anual quando ele não é o cronograma de sempre), quando o plano já
/// está carregado (quem abriu a leitura pela Hoje ou pelo cronograma já o
/// carregou). Sem ele, `null`, e o aviso sai sem o amanhã.
String? proximaLeituraDoCronograma(String chave) {
  final partes = chave.split(':');
  final plano = partes.length > 1
      ? PlanoAnual.pelaChave(partes.first) ?? PlanoAnual.tabernaculo
      : PlanoAnual.tabernaculo;
  final data = DateTime.tryParse(partes.last);
  if (data == null) return null;
  // Dia + 1 pelo calendário, não por 24 horas: atravessa a virada do ano
  // e não tropeça em horário de verão.
  final amanha = DateTime(data.year, data.month, data.day + 1);
  return Conteudo.instancia
      .diaDoPlanoEmCache(amanha, planoAnual: plano)
      ?.rotulo;
}

/// Marca os dias da Biblioteca cujos capítulos acabaram de ficar todos lidos.
Future<void> marcarDiasDaBibliotecaConcluidos(
  BuildContext context,
  Estado estado, {
  required String slug,
  required int capitulo,
}) async {
  if (!Nuvem.instancia.logado) return;
  final leitura = estado.leituraDeLivros;
  final capituloNoDia = capitulo + 1;
  for (final plano in estado.planosDoUsuario) {
    if (plano.origem != OrigemDoPlano.biblioteca) continue;
    for (final dia in plano.diasDoPlano) {
      if (estado.foiLidoNoPlano(plano.id, dia.numero)) continue;
      final itens = dia.capitulosDaBiblioteca;
      if (itens.isEmpty) continue;
      if (!itens.any(
        (item) => item.slug == slug && item.capitulo == capituloNoDia,
      )) {
        continue;
      }
      bool lido(ItemDaBiblioteca item) =>
          leitura.foiLido(item.slug, item.capitulo - 1);
      if (!itens.every(lido)) continue;
      if (!context.mounted) return;
      final mensageiro = ScaffoldMessenger.of(context);
      final marcou = await gravarDiaDoPlano(
        mensageiro,
        estado,
        plano,
        dia.numero,
        lido: true,
      );
      if (!marcou) continue;
      mostrarAvisoNo(
        mensageiro,
        avisoDoDiaDoPlano(estado, plano, dia.numero),
        rotuloDeAcao: 'Desfazer',
        duracao: duracaoDeAvisoAutomatico,
        aoAgir: () => gravarDiaDoPlano(
          mensageiro,
          estado,
          plano,
          dia.numero,
          lido: false,
        ),
      );
    }
  }
}
