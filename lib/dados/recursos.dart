import 'package:flutter/foundation.dart' show kIsWeb;

import 'config_admin.dart';
import 'nuvem.dart';

/// Interruptores de funcionalidades do app.
///
/// Os valores vivem no Firestore (`config/recursos`, ver `config_admin.dart`)
/// e o painel admin (`/admin`, só web e só o dono) os edita sem reimplantar.
/// Sem o documento (primeiro deploy, sem rede, teste), vale o padrão de cada
/// campo: ligado, exceto `loginApple`, que começa desligado até o provedor
/// Apple existir no Firebase, e `recursosExtras`, desligado até os áudios
/// existirem.
class Recursos {
  Recursos._();

  /// A conta do dono, a única que vê o painel admin. Minúsculas de propósito:
  /// a comparação abaixo normaliza o e-mail logado antes de comparar.
  static const emailDoAdmin = 'felipe.anegrini@gmail.com';

  /// Se a conta logada é a do dono. Só o e-mail decide — o portão da web
  /// fica em [adminNaWeb], para este getter continuar testável sem plataforma.
  static bool get ehAdmin {
    final email = Nuvem.instancia.email?.trim().toLowerCase();
    return email == emailDoAdmin;
  }

  /// O portão do painel admin: conta do dono E web. No celular não existe
  /// painel, mesmo para o dono — o admin é ferramenta de escritório, não de
  /// leitura diária.
  static bool get adminNaWeb => kIsWeb && ehAdmin;

  /// Aba "Meus planos", onde o usuário monta o próprio cronograma de leitura.
  static bool get planoPersonalizado =>
      planoPersonalizadoForcado ??
      ConfigAdmin.instancia.planoPersonalizadoAtivo;

  /// Override para teste, mesmo padrão de [conversasForcado].
  static bool? planoPersonalizadoForcado;

  /// Override para teste: mesmo motivo de [conversasForcado] — sem login de
  /// verdade, os planos ficariam fechados nos testes.
  static bool? planosForcado;

  /// Se a conta aberta pode criar planos próprios: basta estar logado (Google
  /// ou Apple) e o interruptor global [planoPersonalizado] ligado. Não há
  /// allowlist por e-mail — quem entra passa a ver a aba.
  static bool get planos {
    final forcado = planosForcado;
    if (forcado != null) return forcado;
    return planoPersonalizado && Nuvem.instancia.logado;
  }

  /// Botão "Ouvir" nos textos (Bíblia, devocional, introduções, notas e
  /// capítulos dos livros da Biblioteca).
  static bool get ouvirTextos =>
      ouvirTextosForcado ?? ConfigAdmin.instancia.ouvirTextosAtivo;

  /// Override para teste, mesmo padrão de [conversasForcado].
  static bool? ouvirTextosForcado;

  /// A Biblioteca: os livros de Spurgeon, lidos por capítulo.
  static bool get biblioteca =>
      bibliotecaForcado ?? ConfigAdmin.instancia.bibliotecaAtiva;

  /// Override para teste, mesmo padrão de [conversasForcado].
  static bool? bibliotecaForcado;

  /// Comentário de Spurgeon abaixo de cada versículo na leitura. Aparece para
  /// todos; só o admin o desliga.
  static bool get comentarioNoCapitulo =>
      comentarioNoCapituloForcado ??
      ConfigAdmin.instancia.comentarioNoCapituloAtivo;

  /// Override para teste, mesmo padrão de [conversasForcado].
  static bool? comentarioNoCapituloForcado;

  /// A opção "Entrar com Apple" na folha de entrar. Começa desligada, ao
  /// contrário dos outros interruptores: o provedor Apple exige a assinatura
  /// paga do Apple Developer Program e a configuração no Firebase (ver README,
  /// "Login com Apple"). Sem isso, o botão só daria erro.
  static bool get loginApple =>
      loginAppleForcado ?? ConfigAdmin.instancia.loginAppleAtivo;

  /// Override para teste, mesmo padrão de [conversasForcado].
  static bool? loginAppleForcado;

  /// *O Intérprete*: os blocos em Manhã e Noite, o cartão da Hoje, os dois
  /// lembretes e o áudio offline dele.
  static bool get interprete =>
      interpreteForcado ?? ConfigAdmin.instancia.interpreteAtivo;

  /// Override para teste, mesmo padrão de [conversasForcado].
  static bool? interpreteForcado;

  /// Os textos novos que ainda vão entrar no app: a revista *A Espada e a
  /// Colher de Pedreiro* e os sermões dos dois púlpitos. Um interruptor só,
  /// desligado por padrão: ele é ligado quando os mp3 estiverem publicados. A
  /// conta do dono vê os extras mesmo com ele desligado, para conferir antes de
  /// abrir a todos.
  static bool get recursosExtras =>
      recursosExtrasForcado ??
      (ConfigAdmin.instancia.recursosExtrasAtivo || ehAdmin);

  /// Override para teste, mesmo padrão de [conversasForcado].
  static bool? recursosExtrasForcado;

  /// A Biblioteca dividida em Livros e Sermões, aberta a todos em
  /// 28/12/2026: o padrão é ligado e o painel só a desliga de volta para a
  /// Biblioteca de sempre. A aba Revistas e os dois púlpitos continuam nos
  /// [recursosExtras], só para a conta do dono até a tradução fechar.
  static bool get bibliotecaDividida =>
      bibliotecaDivididaForcado ??
      (ConfigAdmin.instancia.bibliotecaDivididaAtivo || ehAdmin);

  /// Override para teste, mesmo padrão de [conversasForcado].
  static bool? bibliotecaDivididaForcado;

  /// Cronograma anual (aba "Cronograma" dentro do Plano).
  static bool get cronograma =>
      cronogramaForcado ?? ConfigAdmin.instancia.cronogramaAtivo;

  /// Override para teste, mesmo padrão de [conversasForcado].
  static bool? cronogramaForcado;

  /// Cada leitura do devocional desliga em separado: Manhã, Noite e Promessas
  /// de Deus têm públicos diferentes, e tirar uma do ar não tira as outras.
  static bool get devocionalManha =>
      devocionalManhaForcado ?? ConfigAdmin.instancia.manhaAtivo;

  /// Override para teste, mesmo padrão de [conversasForcado].
  static bool? devocionalManhaForcado;

  static bool get devocionalNoite =>
      devocionalNoiteForcado ?? ConfigAdmin.instancia.noiteAtivo;

  /// Override para teste, mesmo padrão de [conversasForcado].
  static bool? devocionalNoiteForcado;

  static bool get promessas =>
      promessasForcado ?? ConfigAdmin.instancia.promessasAtivo;

  /// Override para teste, mesmo padrão de [conversasForcado].
  static bool? promessasForcado;

  /// Override para teste: os testes do chat não fazem login de verdade
  /// (`Nuvem.iniciar` nunca roda neles), então sem isto nenhum deles veria o
  /// recurso. `true` abre o chat sem limite; para a conta com uma mensagem
  /// grátis, some [conversasSemLimiteForcado] `false`.
  static bool? conversasForcado;

  /// O interruptor geral do chat. É o que decide se os textos do app (FAQ,
  /// termos, privacidade, Sobre) falam dele: toda conta pode usá-lo, e quem
  /// ainda não entrou precisa ler as regras antes de entrar.
  static bool get conversasNoAr =>
      conversasForcado ?? ConfigAdmin.instancia.conversasAtivas;

  /// Se a conta aberta pode abrir o chat com as personas: basta estar logada.
  /// Quantas mensagens ela tem é com [conversasSemLimite].
  ///
  /// Antes de a configuração e o convite da conta carregarem ninguém entra: o
  /// router reavalia o redirect quando o ConfigAdmin notifica (ver
  /// `main.dart`).
  static bool get conversas {
    final forcado = conversasForcado;
    if (forcado != null) return forcado;
    final config = ConfigAdmin.instancia;
    return config.conversasAtivas &&
        config.carregado &&
        config.conviteConferido &&
        Nuvem.instancia.logado;
  }

  /// Se a conta aberta conversa sem limite: o dono e quem tem convite
  /// (`convidados/{email}`, editado no painel). As outras têm uma mensagem
  /// grátis por persona (ver `UsoDasConversas`), porque o chat chama a API
  /// Gemini, paga por uso.
  static bool get conversasSemLimite =>
      conversasSemLimiteForcado ??
      conversasForcado ??
      (ehAdmin || ConfigAdmin.instancia.souConvidado);

  /// Override para teste, mesmo padrão de [conversasForcado].
  static bool? conversasSemLimiteForcado;
}
