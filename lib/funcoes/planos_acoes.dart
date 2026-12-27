import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../dados/estado.dart';
import '../dados/nuvem.dart';
import '../dados/planos.dart';
import '../dados/planos_nuvem.dart';
import '../telas/editar_plano.dart';
import '../widgets/botao.dart';
import 'aviso.dart';
import 'conta_acoes.dart';
import '../widgets/movimento.dart';

/// Ações de plano que tocam a nuvem antes do espelho local, com a confirmação
/// destrutiva na frente. Moram fora de `widgets/widgets.dart` para a biblioteca de
/// widgets não acumular regra de negócio.

/// O convite que acompanha o link do plano na folha de compartilhar.
String textoDoPlano(PlanoDoUsuario plano) =>
    'Venha ler comigo o plano ${plano.titulo} no Tabernáculo\n'
    '${linkDoPlano(plano.id, titulo: plano.titulo)}';

/// Permite aos testes conferir o texto sem falar com o plugin de compartilhar.
Future<void> Function(String texto)? compartilharTextoParaTeste;

/// Compartilha o plano: garante o documento na nuvem (o primeiro compartilhar
/// cria o link) e abre a folha de compartilhar com o convite de
/// [textoDoPlano]. Só quem criou o plano chega aqui (ver o cartão de Meus
/// Planos).
Future<void> compartilharPlano(
  BuildContext context,
  Estado estado,
  PlanoDoUsuario plano,
) async {
  final nuvem = Nuvem.instancia;
  if (!nuvem.logado) {
    await entrarNaConta(context, nuvem);
    if (!context.mounted || !nuvem.logado) return;
  }
  var atual = plano;
  if (!plano.compartilhado) {
    try {
      await PlanosNaNuvem.instancia.compartilhar(plano);
      await estado.marcarCompartilhado(plano.id);
      atual = estado.planoDoUsuario(plano.id) ?? plano;
    } on PlanosNaNuvemExcecao catch (erro) {
      if (context.mounted) mostrarErro(context, erro.mensagem);
      return;
    }
  }
  final texto = textoDoPlano(atual);
  final teste = compartilharTextoParaTeste;
  if (teste != null) {
    await teste(texto);
    return;
  }
  await SharePlus.instance.share(ShareParams(text: texto));
}

enum _EscolhaAoExcluirPlano { sair, paraTodos }

/// O criador de um plano compartilhado com outros participantes escolhe se
/// apaga o plano para todos ou sai só ele, deixando o plano para os demais.
Future<_EscolhaAoExcluirPlano?> _escolherAoExcluirPlano(
  BuildContext context,
) => showDialog<_EscolhaAoExcluirPlano>(
  context: context,
  animationStyle: estiloDoMovimento(context),
  builder: (context) => AlertDialog(
    scrollable: true,
    semanticLabel: 'Excluir plano?',
    title: const Text('Excluir plano?'),
    content: const Text(
      'Este plano tem outros participantes. Excluir para todos apaga o plano '
      'e o progresso de cada um. Essa ação não pode ser desfeita. Sair remove '
      'a sua participação e mantém o plano para os outros.',
    ),
    actions: [
      TabernaculoBotaoTerciario(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      TabernaculoBotaoTerciario(
        onPressed: () => Navigator.pop(context, _EscolhaAoExcluirPlano.sair),
        child: const Text('Sair do plano'),
      ),
      TabernaculoBotaoPrimario(
        onPressed: () =>
            Navigator.pop(context, _EscolhaAoExcluirPlano.paraTodos),
        child: const Text('Excluir para todos'),
      ),
    ],
  ),
);

/// Confirma e exclui um plano — o compartilhado some da nuvem para todos
/// antes do espelho local sumir, o local só sai do espelho. Devolve se
/// excluiu de fato, para quem chama (a tela do plano) saber se ainda pode
/// sair dela.
///
/// Com outros participantes no plano compartilhado, o criador escolhe entre
/// excluir para todos e sair só ele ([_sairDoPlano]); sem outros
/// participantes, a confirmação única já apaga o plano inteiro.
///
/// Público porque a lixeira do cartão de "Meus Planos" (`plano.dart`) e o
/// menu de opções dentro do plano (`meu_plano.dart`) levam à mesma exclusão.
///
/// [excluirNaNuvem] e [sairNaNuvem] existem para os testes trocarem as
/// chamadas ao Firestore.
Future<bool> excluirPlano(
  BuildContext context,
  Estado estado,
  String planoId, {
  required bool compartilhado,
  Future<void> Function(String planoId)? excluirNaNuvem,
  Future<void> Function(String planoId)? sairNaNuvem,
}) async {
  if (planoId == idDoPlanoDeJesus) return false;
  final plano = estado.planoDoUsuario(planoId);
  if (plano?.podeExcluir == false) return false;
  final temOutrosParticipantes =
      compartilhado && (plano?.outrosParticipantes ?? 0) > 0;
  if (temOutrosParticipantes) {
    final escolha = await _escolherAoExcluirPlano(context);
    if (!context.mounted || escolha == null) return false;
    if (escolha == _EscolhaAoExcluirPlano.sair) {
      return _sairDoPlano(context, estado, planoId, sairNaNuvem: sairNaNuvem);
    }
  } else {
    final confirmou = await confirmar(
      context,
      titulo: 'Excluir plano?',
      conteudo: compartilhado
          ? 'O plano será apagado para todos os participantes, junto com o '
                'progresso de cada um. Essa ação não pode ser desfeita.'
          : 'O plano e o progresso dele serão apagados. Essa ação não pode '
                'ser desfeita.',
      rotuloDaAcao: 'Excluir',
    );
    if (!confirmou) return false;
  }
  if (compartilhado) {
    try {
      await (excluirNaNuvem ?? PlanosNaNuvem.instancia.excluir)(planoId);
    } on PlanosNaNuvemExcecao catch (erro) {
      if (context.mounted) mostrarErro(context, erro.mensagem);
      return false;
    }
  }
  await estado.removerPlano(planoId);
  return true;
}

/// Tira a própria participação na nuvem e o plano do espelho local, sem
/// confirmação: quem chama já perguntou ([sairDoPlano] ou a escolha do
/// criador em [excluirPlano]).
Future<bool> _sairDoPlano(
  BuildContext context,
  Estado estado,
  String planoId, {
  Future<void> Function(String planoId)? sairNaNuvem,
}) async {
  try {
    await (sairNaNuvem ?? PlanosNaNuvem.instancia.sair)(planoId);
  } on PlanosNaNuvemExcecao catch (erro) {
    if (context.mounted) mostrarErro(context, erro.mensagem);
    return false;
  }
  await estado.removerPlano(planoId);
  return true;
}

/// Edita nome, livros, dias e devocionais de um plano: abre o formulário, e —
/// confirmado — grava no espelho local e, se compartilhado, também no
/// documento da nuvem (só o criador chega aqui; ver o menu de opções em
/// `lib/telas/meu_plano.dart` e a regra do Firestore). Devolve se salvou de
/// fato.
///
/// Mudar livros ou dias apaga o progresso deste aparelho (ver
/// `Estado.atualizarPlano`). Num plano compartilhado, grava uma revisão nova
/// no documento e zera a própria entrada já na revisão nova; a dos outros
/// participantes a regra do Firestore não deixa o criador tocar, então o app
/// de cada um zera a própria ao ver a revisão (`PlanosNaNuvem.alinharRevisao`).
Future<bool> editarPlano(
  BuildContext context,
  Estado estado,
  PlanoDoUsuario plano,
) async {
  if (!plano.podeEditar) return false;
  final edicao = await mostrarEditorDePlano(context, plano);
  if (edicao == null) return false;
  final mudouODiaADia =
      edicao.livros.length != plano.livros.length ||
      edicao.dias != plano.dias ||
      !edicao.livros.asMap().entries.every(
        (e) => e.value == plano.livros[e.key],
      );
  if (plano.compartilhado) {
    // Qualquer número diferente do anterior serve; o relógio evita ler o
    // documento só para somar 1.
    final revisao = mudouODiaADia
        ? DateTime.now().millisecondsSinceEpoch
        : null;
    try {
      await PlanosNaNuvem.instancia.atualizar(
        plano.id,
        titulo: edicao.titulo,
        livros: edicao.livros,
        dias: edicao.dias,
        incluirDevocionais: edicao.incluirDevocionais,
        devocionalAntes: edicao.devocionalAntes,
        revisao: revisao,
        // A revisão nova também apaga os dias escritos à mão: eles não
        // descrevem mais o plano, e cada participante remonta os dias da
        // receita nova ao alinhar a revisão.
        apagarDiasProprios: revisao != null,
      );
      if (revisao != null) {
        await PlanosNaNuvem.instancia.substituirDias(
          plano.id,
          const [],
          revisao: revisao,
        );
      }
    } on PlanosNaNuvemExcecao catch (erro) {
      if (context.mounted) mostrarErro(context, erro.mensagem);
      return false;
    }
  }
  await estado.atualizarPlano(
    plano.id,
    titulo: edicao.titulo,
    livros: edicao.livros,
    dias: edicao.dias,
    incluirDevocionais: edicao.incluirDevocionais,
    devocionalAntes: edicao.devocionalAntes,
  );
  return true;
}

/// Confirma e sai de um plano compartilhado: apaga só a própria participação
/// na nuvem, e o plano some do espelho local — mas continua existindo para
/// quem ficou. É o que a lixeira faz por quem não é o criador, que não tem o
/// poder de [excluirPlano] para todos; o criador também chega aqui pela
/// escolha dele quando há outros participantes.
Future<bool> sairDoPlano(
  BuildContext context,
  Estado estado,
  String planoId,
) async {
  final confirmou = await confirmar(
    context,
    titulo: 'Sair do plano?',
    conteudo:
        'Seu progresso deixa de aparecer para os outros; o plano continua '
        'para quem permaneceu.',
    rotuloDaAcao: 'Sair',
  );
  if (!confirmou || !context.mounted) return false;
  return _sairDoPlano(context, estado, planoId);
}

/// Confirma e refaz um plano concluído: o progresso da própria pessoa e a
/// data de conclusão voltam a zero, e o plano volta a Meus planos como não
/// iniciado. Num plano compartilhado só a entrada dela no documento zera; a
/// dos outros participantes fica como está.
///
/// Num plano compartilhado, a nuvem vem antes: o documento é a verdade e
/// devolveria os dias pelo espelho se o local zerasse primeiro. Se a nuvem
/// falhar, mostra o erro e devolve `false` sem tocar no local.
///
/// [zerarNaNuvem] existe para os testes trocarem a chamada ao Firestore.
Future<bool> fazerPlanoDeNovo(
  BuildContext context,
  Estado estado,
  PlanoDoUsuario plano, {
  Future<void> Function(String planoId)? zerarNaNuvem,
}) async {
  final confirmou = await confirmar(
    context,
    titulo: 'Fazer o plano de novo?',
    conteudo: 'Seu progresso volta a zero.',
    rotuloDaAcao: 'Fazer de novo',
  );
  if (!confirmou) return false;
  if (plano.compartilhado) {
    try {
      await (zerarNaNuvem ??
          (id) =>
              PlanosNaNuvem.instancia.substituirDias(id, const []))(plano.id);
    } on PlanosNaNuvemExcecao catch (erro) {
      if (context.mounted) mostrarErro(context, erro.mensagem);
      return false;
    }
  }
  await estado.recomecarPlano(plano.id);
  return true;
}
