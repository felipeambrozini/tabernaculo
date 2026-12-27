import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart' show FirebaseAuthException;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';

import '../dados/estado.dart';
import '../dados/nuvem.dart';
import '../dados/registro.dart';
import '../widgets/consentimento_da_nuvem.dart';
import '../widgets/folha_de_entrar.dart';
import 'aviso.dart';
import '../widgets/movimento.dart';

/// Tenta o login e mostra o motivo quando não completa. Público porque os
/// botões de entrar chamam isto: o `TabernaculoBotaoDeEntrar` (cabeçalho da
/// Hoje, cartão de plano compartilhado e convite de acesso das Conversas) e
/// o entrar do plano aberto por link (`plano_controlador.dart`).
///
/// Abre primeiro a folha com Google e Apple ([TabernaculoFolhaDeEntrar]) e
/// devolve o Future do login escolhido: quem chama confere `Nuvem.logado`
/// depois de esperar. Na web o toque no provedor, dentro da folha, é o gesto
/// que abre a janela de login; qualquer espera antes dele consome o gesto e a
/// janela sai bloqueada.
///
/// Antes do primeiro login neste aparelho, pede o consentimento da LGPD
/// ([TabernaculoConsentimentoDaNuvem]); o "Concordar e entrar" do diálogo é o
/// gesto que abre a janela de login.
Future<void> entrarNaConta(BuildContext context, Nuvem nuvem) async {
  final estado = EscopoDoEstado.de(context);
  await mostrarFolhaDeEntrar(
    context,
    aoEscolher: (provedor) async {
      if (estado.consentimentoDaNuvem) {
        await _entrar(context, nuvem, provedor);
        return;
      }
      await _pedirConsentimento(context, estado, nuvem, provedor);
    },
  );
}

/// O consentimento e o login que ele destrava. O login começa no toque de
/// "Concordar e entrar", não depois que este Future resolve: é o toque que
/// abre a janela do provedor na web.
Future<void> _pedirConsentimento(
  BuildContext context,
  Estado estado,
  Nuvem nuvem,
  ProvedorDeEntrada provedor,
) async {
  final login = Completer<void>();
  var vaiEntrar = false;
  await showDialog<void>(
    context: context,
    animationStyle: estiloDoMovimento(context),
    builder: (_) => TabernaculoConsentimentoDaNuvem(
      rotuloDeConcordar: 'Concordar e entrar',
      rotuloDeRecusar: 'Cancelar',
      aoConcordar: () {
        if (vaiEntrar) return;
        vaiEntrar = true;
        unawaited(
          _entrar(context, nuvem, provedor).whenComplete(() {
            if (!login.isCompleted) login.complete();
          }),
        );
        unawaited(estado.registrarConsentimentoDaNuvem());
      },
    ),
  );
  if (vaiEntrar) await login.future;
}

Future<void> _entrar(
  BuildContext context,
  Nuvem nuvem,
  ProvedorDeEntrada provedor,
) async {
  try {
    await nuvem.entrar(provedor);
  } on FirebaseAuthException catch (erro, pilha) {
    // Fechar a janela é decisão do usuário, não falha: aviso quieto. A Apple
    // usa `canceled` no iOS e `web-context-canceled` na aba do Android.
    if (erro.code == 'popup-closed-by-user' ||
        erro.code == 'cancelled-popup-request' ||
        erro.code == 'canceled' ||
        erro.code == 'web-context-canceled') {
      if (context.mounted) mostrarAviso(context, 'Login cancelado');
      return;
    }
    Registro.erro('entrarNaConta', erro, pilha);
    if (!context.mounted) return;
    mostrarErro(
      context,
      kIsWeb
          ? 'Não foi possível entrar. Verifique se o navegador permite '
                'janelas deste site.'
          : _motivoDeLogin(erro, provedor),
    );
  } catch (erro, pilha) {
    // Qualquer outra falha (Firebase sem inicializar, sem rede, App Check
    // recusando o token) não pode deixar o botão "Entrar" sem reação
    // nenhuma: melhor um aviso de recuperação do que o toque parecer
    // ignorado. O detalhe técnico fica no registro, não na tela.
    Registro.erro('entrarNaConta', erro, pilha);
    if (!context.mounted) return;
    mostrarErro(context, 'Não foi possível entrar agora. Tente de novo.');
  }
}

/// Mensagem humana para o fracasso do login no aparelho. Mapeia os códigos
/// que acontecem de verdade em produção; o resto cai no texto genérico de
/// recuperação, e a causa técnica fica no registro.log para quem dá suporte.
String _motivoDeLogin(FirebaseAuthException erro, ProvedorDeEntrada provedor) {
  final nome = provedor == ProvedorDeEntrada.apple ? 'Apple' : 'Google';
  switch (erro.code) {
    case 'network-request-failed':
      return 'Sem conexão com a internet. Verifique a rede e tente de novo.';
    case 'too-many-requests':
      return 'Muitas tentativas seguidas. Espere um pouco e tente de novo.';
    case 'operation-not-allowed':
    case 'configuration-not-found':
      return 'Entrar com $nome não está disponível agora.';
    case 'account-exists-with-different-credential':
      return 'Este e-mail já está numa conta. Entre do mesmo jeito que você '
          'entrou antes.';
    case 'user-disabled':
      return 'Esta conta não pode entrar.';
    default:
      return 'Não foi possível entrar agora. Tente de novo.';
  }
}

/// Onde fica a cópia local, que o Apagar conta também apaga: o navegador na
/// web, o aparelho nas outras plataformas.
const ondeFicaACopiaLocal = kIsWeb ? 'neste navegador' : 'neste aparelho';

/// Confirma e apaga a conta. Público porque a seção Conta do perfil
/// (`TelaPerfil`) chama isto. O texto diz tudo o que `Nuvem.apagarDados` faz,
/// porque é a retirada do consentimento da LGPD: sai de todos os planos
/// compartilhados, remove o documento no Firestore (cópia, conversas,
/// leituras da Biblioteca) e a conta em si, o que também encerra a sessão. Com
/// login antigo, o Firebase exige reautenticar antes, e o provedor da conta
/// abre a janela.
///
/// Devolve se apagou de fato: `false` se a pessoa desistiu ou se falhou.
Future<bool> apagarContaDaNuvem(BuildContext context) async {
  final confirmou = await confirmar(
    context,
    titulo: 'Apagar conta e dados?',
    conteudo:
        'Sua conta no Tabernáculo será apagada, com tudo o que ela guarda na '
        'nuvem e $ondeFicaACopiaLocal: favoritos, anotações, progresso, '
        'leituras da Biblioteca e conversas. Você sai de todos os planos '
        'compartilhados e da conta. Sua conta do Google ou da Apple não é '
        'tocada. O provedor pode pedir que você entre de novo para confirmar. '
        'Essa ação não pode ser desfeita.',
    rotuloDaAcao: 'Apagar conta',
  );
  if (!confirmou || !context.mounted) return false;

  final mensageiro = ScaffoldMessenger.of(context);
  try {
    await Nuvem.instancia.apagarDados();
    mostrarAvisoNo(mensageiro, 'Conta e dados apagados');
    return true;
  } catch (erro, pilha) {
    Registro.erro('apagarContaDaNuvem', erro, pilha);
    mostrarErroNo(mensageiro, 'Não foi possível apagar agora. Tente de novo');
    return false;
  }
}
