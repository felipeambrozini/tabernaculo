import 'dart:async';
import 'dart:ui';

import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/semantics.dart' show SemanticsBinding, SemanticsHandle;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
// Não `flutter_web_plugins.dart` (o barril): ele também exporta o registro de
// plugins, que importa `dart:ui_web` sem condicional e quebra a compilação
// para a VM — é o que `flutter test` usa. Este arquivo é condicional de
// propósito: no-op fora da web, implementação de verdade só nela.
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'controladores/devocional_controlador.dart';
import 'controladores/notas_controlador.dart';
import 'dados/biblioteca.dart';
import 'dados/config_admin.dart';
import 'dados/dia_da_leitura.dart';
import 'dados/estado.dart';
import 'dados/espelho_do_tema.dart';
import 'dados/lembretes.dart';
import 'dados/licencas.dart';
import 'dados/modelos.dart';
import 'dados/nuvem.dart';
import 'dados/personas.dart';
import 'dados/planos.dart';
import 'dados/planos_nuvem.dart';
import 'dados/recursos.dart';
import 'dados/registro.dart';
import 'dados/textos_offline.dart';
import 'dados/url_da_pagina.dart';
import 'dados/voz.dart';
import 'estilo/tema.dart';
import 'funcoes/aviso.dart';
import 'funcoes/abrir_na_biblia.dart';
import 'funcoes/datas.dart';
import 'funcoes/lembretes_acoes.dart';
import 'funcoes/link_do_site.dart';
import 'funcoes/movimento.dart';
import 'funcoes/sair_da_conta.dart';
import 'funcoes/titulo_da_rota.dart';
import 'telas/admin.dart';
import 'telas/biblia.dart';
import 'telas/biblioteca.dart';
import 'telas/chat.dart';
import 'telas/conversas.dart';
import 'telas/cronograma_do_ano.dart';
import 'telas/devocional.dart';
import 'telas/faq.dart';
import 'telas/historico.dart';
import 'telas/hoje.dart';
import 'telas/leitor_de_livro.dart';
import 'telas/linha_do_tempo.dart';
import 'telas/livro.dart';
import 'telas/meu_plano.dart';
import 'telas/notas.dart';
import 'telas/novo_plano.dart';
import 'telas/perfil.dart';
import 'telas/plano.dart';
import 'telas/privacidade.dart';
import 'telas/sobre.dart';
import 'telas/termos.dart';
import 'widgets/widgets.dart';

/// Ponto de entrada do app: sem coleta remota (sem Sentry, sem Analytics).
/// Erro vai para console e arquivo local (ver `Registro`), nunca para rede.

/// De módulo, e não de um State: o toque numa notificação chega por um
/// callback do plugin que não tem `BuildContext` de tela nenhuma, e pode
/// acontecer com o app em qualquer lugar da árvore. Também é o
/// `navigatorKey` do próprio GoRouter (abaixo), então continua sendo o
/// Navigator raiz para os dois casos.
final navigatorKey = GlobalKey<NavigatorState>();

/// Leva à leitura da notificação tocada (ver [caminhoDoLembrete]).
void _abrirLeituraDoLembrete(String chave) {
  final caminho = caminhoDoLembrete(chave);
  if (caminho != null) _router.go(caminho);
}

/// Tudo dentro de uma zona só, para [Registro] pegar também o que escapa de
/// um `try`/`catch` — inclusive o que os `unawaited(...)` abaixo derrubam
/// depois do primeiro quadro, já fora da pilha de chamada do `main`.
Future<void> main() async {
  runZonedGuarded(
    _iniciar,
    (erro, pilha) => Registro.erro('Zona', erro, pilha),
  );
}

/// O convite do chat é da conta aberta: cada mudança na [Nuvem] (entrar, sair,
/// trocar de conta) refaz a escuta, que ignora a chamada se o e-mail é o mesmo.
void _ouvirConviteDaConta() =>
    ConfigAdmin.instancia.ouvirConvite(Nuvem.instancia.email);

/// Mantém a semântica da web ligada (ver [_iniciar]).
// ignore: unused_element
SemanticsHandle? _semanticaDaWeb;

Future<void> _iniciar() async {
  WidgetsFlutterBinding.ensureInitialized();
  FlutterError.onError = (detalhes) {
    Registro.erro('Flutter', detalhes.exception, detalhes.stack);
    FlutterError.presentError(detalhes);
  };
  PlatformDispatcher.instance.onError = (erro, pilha) {
    Registro.erro('Dispatcher', erro, pilha);
    return true;
  };
  await Registro.inicializar();
  registrarLicencasDasFontes();

  // Sem isto a web usa "/#/biblia" (estratégia padrão do Flutter): o # nunca
  // vai ao servidor, então nunca dá 404, mas também não é o link limpo que se
  // quer compartilhar. Com o caminho limpo, quem abre "/biblia" direto cai no
  // rewrite do Firebase Hosting para o index.html (firebase.json) — por isso
  // nada disto tem efeito fora da web.
  if (kIsWeb) usePathUrlStrategy();

  // O Flutter web só monta a árvore de semântica (o que o leitor de tela lê)
  // depois que alguém acha o botão invisível "Enable accessibility". A web é
  // o canal principal do público, então liga desde a abertura; o handle vive
  // o app inteiro e nunca é descartado.
  if (kIsWeb) _semanticaDaWeb = SemanticsBinding.instance.ensureSemantics();

  final estado = await Estado.abrir();
  Voz.instancia
    ..restaurarVelocidade(estado.velocidadeDaVoz)
    ..aoMudarVelocidade = estado.definirVelocidadeDaVoz;

  // Awaited, ao contrário do resto da Nuvem abaixo: Auth e Firestore lançam
  // se chamados antes do app default do Firebase estar registrado. Sem
  // isto, a sincronia quebra com "FirebaseException" toda vez — não uma
  // corrida ocasional, já que ela roda sempre antes do unawaited abaixo
  // terminar.
  //
  // Com prazo: sem rede, a web pode não conseguir baixar o SDK do Firebase,
  // e o app não pode deixar de abrir por isso. Quem desiste aqui não pede a
  // inicialização de novo (ver `Nuvem.iniciarFirebase`), e a conta resolve
  // pela última sessão conhecida (ver `Nuvem.prazoDaSessao`).
  try {
    await Nuvem.instancia.iniciarFirebase().timeout(Nuvem.prazoDaSessao);
  } catch (erro, pilha) {
    Registro.erro('Nuvem.iniciar', erro, pilha);
  }
  // Sem await: o resto (App Check, listener de login, config remota) não
  // bloqueia nada que dependa só do núcleo já pronto acima, e poria uma ida
  // a mais à rede na frente do primeiro quadro. PlanosNaNuvem, ConfigAdmin
  // e o reagendamento dos lembretes só entram depois de Nuvem.iniciar
  // terminar (App Check incluso): sem isto, com uma sessão já em cache, o
  // listener de cada um — e a escrita anônima em `lembretes/{token}` —
  // dispara a consulta ao Firestore antes de o App Check ter o token
  // pronto, e o Firestore recusa com o mesmo PERMISSION_DENIED genérico de
  // uma regra, sem outra tentativa.
  unawaited(
    Nuvem.instancia.iniciar(estado).then((_) {
      unawaited(PlanosNaNuvem.instancia.iniciar(estado));
      unawaited(ConfigAdmin.instancia.iniciar());
      _ouvirConviteDaConta();
      Nuvem.instancia.addListener(_ouvirConviteDaConta);
      unawaited(reagendarLembretesSeNecessario(estado));
    }),
  );

  // Numa zona só (comentário acima de `main`) uma falha aqui não impediria
  // o `runApp` de rodar, mas o catch evita depender disso: mesma regra de
  // nunca deixar o Firebase travar a abertura do app.
  String? chaveDeAbertura;
  try {
    await Lembretes.instancia.inicializar(
      aoTocarNotificacao: _abrirLeituraDoLembrete,
    );
    // Precisa vir antes do runApp: depois dele o plugin já não sabe dizer que
    // toque abriu o app, só qual chegou com o app já aberto.
    chaveDeAbertura = await Lembretes.instancia.chaveQueAbriuOApp();
  } catch (erro, pilha) {
    Registro.erro('Lembretes.inicializar', erro, pilha);
  }

  runApp(AppTabernaculo(estado: estado));

  // Só na web faz algo: no app instalado os textos já vêm dentro.
  unawaited(
    TextosOffline.instancia.iniciar(
      querTudo: estado.todosOsTextosOffline,
      aoMudarQuerTudo: estado.definirTodosOsTextosOffline,
    ),
  );

  final chave = chaveDeAbertura;
  if (chave != null) {
    // O Navigator só existe depois do primeiro quadro.
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _abrirLeituraDoLembrete(chave),
    );
  } else {
    // `chaveDeAbertura` só cobre o toque na notificação local (Android); o
    // toque na notificação da web chega como parâmetro de URL, então cai
    // aqui. Os links compartilhados (`?plano`, `?ler`) não passam por aqui:
    // o redirect do go_router os traduz em rota ([rotaDoLinkDoSite]), na web
    // e no App Link do Android.
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _abrirLeituraDoLembreteDoLink(),
    );
  }
}

/// Abre a leitura do parâmetro `lembrete` da URL (`?lembrete=manha`) — como o
/// toque na notificação chega na web: o service worker
/// (`web/firebase-messaging-sw.js`) abre essa URL ao ser tocado. Mesmo
/// destino de [_abrirLeituraDoLembrete], só a origem muda.
void _abrirLeituraDoLembreteDoLink() {
  final chave = Uri.base.queryParameters['lembrete'];
  if (chave == null) return;
  _abrirLeituraDoLembrete(chave);
  // A barra de endereço ficaria com `?lembrete=` presa: o go_router não sabe
  // que o parâmetro já foi consumido — reabrir a mesma notificação de novo (o service
  // worker reaproveita a aba, `web/firebase-messaging-sw.js`) precisa achar
  // a URL limpa, não um link já consumido.
  removerParametroDaUrl('lembrete');
}

const _destinos = <DestinoDaMoldura>[
  DestinoDaMoldura(
    'Hoje',
    'hoje',
    FontAwesomeIcons.sun,
    FontAwesomeIcons.solidSun,
    TelaHoje(),
  ),
  DestinoDaMoldura(
    'Bíblia',
    'biblia',
    FontAwesomeIcons.bookBible,
    FontAwesomeIcons.bookBible,
    TelaBiblia(),
  ),
  DestinoDaMoldura(
    'Devocional',
    'devocional',
    FontAwesomeIcons.featherPointed,
    FontAwesomeIcons.featherPointed,
    TelaDevocional(),
  ),
  DestinoDaMoldura(
    'Biblioteca',
    'biblioteca',
    FontAwesomeIcons.bookBookmark,
    FontAwesomeIcons.bookBookmark,
    TelaBiblioteca(),
  ),
  DestinoDaMoldura(
    'Plano',
    'plano',
    FontAwesomeIcons.calendarDays,
    FontAwesomeIcons.solidCalendarDays,
    TelaPlano(),
  ),
  DestinoDaMoldura(
    'Conversas',
    'conversas',
    FontAwesomeIcons.comments,
    FontAwesomeIcons.solidComments,
    TelaConversas(),
  ),
];

/// As abas da barra. Conversas sai para quem a tirou do menu (ver
/// `TabernaculoCartasDeConversa`), menos enquanto está aberta (um link direto
/// ainda chega nela) e para quem ganhou convite depois. É a última, então os
/// índices das outras seguem iguais aos dos ramos do shell, que não mudam.
List<DestinoDaMoldura> _destinosNoMenu(Estado estado, int abaAtual) {
  final semConversas =
      estado.usoDasConversas.foraDoMenu &&
      !Recursos.conversasSemLimite &&
      abaAtual != _destinos.length - 1;
  return semConversas ? _destinos.sublist(0, _destinos.length - 1) : _destinos;
}

/// Um nó de foco por aba, criados uma vez para o app inteiro, não por
/// instância da TabernaculoMoldura: as rotas de cada aba são estáticas em [_router], e
/// tanto o `builder` da rota quanto o toque na barra de navegação (em
/// `TabernaculoMoldura._irParaAba`) precisam do mesmo nó.
///
/// Existem porque o shell mantém as abas vivas ao mesmo tempo (para
/// preservar rolagem e capítulo aberto ao trocar de aba) escondendo as
/// inativas com `Offstage`, que não exclui foco — o teclado não saberia a
/// quem obedecer sem um escopo por aba. Mesmo problema, mesma solução de
/// quando isto vivia dentro de `_MolduraState` com um `IndexedStack` cru.
final _escoposDasAbas = [
  for (final d in _destinos) FocusScopeNode(debugLabel: d.rotulo),
];

/// Cada aba com o próprio caminho (`/hoje`, `/biblia`, `/devocional`,
/// `/plano`, `/biblioteca`, `/conversas`), para abrir direto por link e sobreviver
/// a um F5 — o Firebase Hosting devolve o index.html para qualquer caminho sob
/// `/tabernaculo/` (rewrite em firebase.json). Sobre e as conversas também têm
/// URL própria, fora do shell: são telas empurradas por cima das abas, não
/// abas.
///
/// `StatefulShellRoute.indexedStack`, não rotas soltas: rotas soltas
/// trocariam de aba reconstruindo a TabernaculoMoldura do zero, perdendo a rolagem e o
/// capítulo aberto que o antigo `IndexedStack` preservava. O shell preserva
/// isso da mesma forma (por baixo, também é um `Offstage`+`IndexedStack`),
/// só que agora cada aba também tem URL própria.
///
/// Sem `GoRouter.optionURLReflectsImperativeAPIs` (ligada no initState de
/// [AppTabernaculo]), um `push` a partir de dentro do shell abria a tela por
/// dentro do GoRouter mas deixava a barra de endereço presa na aba — o
/// go_router só reflete na URL as navegações por `go`/`goBranch`; imperativas
/// (push, pushReplacement, replace) ficam de fora por padrão, para trás.
/// Com ela ligada, o push do chat também escreve a URL (e devolve
/// ao fechar), e as abas continuam no `goBranch` de sempre.
final _router = GoRouter(
  navigatorKey: navigatorKey,
  initialLocation: '/hoje',
  // Reavalia o redirect quando a configuração remota chega ou quando a
  // Nuvem fica pronta: sem a Nuvem aqui, um link de chat aberto antes do App
  // Check terminar (`Nuvem.email` some até `_pronta` virar true) seria
  // devolvido para /conversas mesmo com a conta aberta, e o `notifyListeners`
  // de `authStateChanges` que chega depois não reavaliaria a rota.
  refreshListenable: Listenable.merge([ConfigAdmin.instancia, Nuvem.instancia]),
  redirect: (context, state) {
    // Link do site (`/tabernaculo/...`, `?ler=`, `?plano=`): vira a rota
    // interna antes das outras regras, que rodam de novo sobre o resultado.
    final doSite = rotaDoLinkDoSite(state.uri);
    if (doSite != null) return doSite;
    if (state.uri.path == '/') return '/hoje';
    // O painel admin é só web e só do dono: link direto fora disso volta
    // para a Hoje em vez de mostrar o motivo (a tela também se defende).
    if (state.uri.path.startsWith('/admin') && !Recursos.adminNaWeb) {
      return '/hoje';
    }
    // Biblioteca desligada no painel: a aba mostra o aviso, e o link direto
    // para um livro volta para a estante. A consulta do chat (ver
    // `/consultar`) também é Biblioteca.
    if ((state.uri.path.startsWith('/biblioteca/') ||
            state.uri.path.startsWith('/consultar/')) &&
        !Recursos.biblioteca) {
      return '/biblioteca';
    }
    // O chat de cada persona pede conta: sem ela (ou antes de ela carregar),
    // o link direto cai na aba Conversas, que mostra o convite de entrar.
    if (!Recursos.conversas &&
        todasAsPersonas.any((p) => state.uri.path.startsWith('/${p.slug}'))) {
      return '/conversas';
    }
    return null;
  },
  observers: [_observadorDaVoz, ObservadorDoAviso(), _observadorDasBarras],
  errorBuilder: (context, state) {
    // Rota desconhecida (link velho, digitado ou com caminho corrompido):
    // voltar para a primeira aba em vez da tela de erro padrão do go_router.
    WidgetsBinding.instance.addPostFrameCallback((_) => context.go('/hoje'));
    return const SizedBox.shrink();
  },
  routes: [
    // Os chats não são abas: abrem por cima de tudo e merecem URL própria,
    // para sobreviver ao F5 e para um link compartilhado reabrir a conversa.
    // A carta empurra com `push`, não `go`: `go` trocaria a pilha inteira e
    // o chat ficaria sem o botão de voltar. A carta abre `conversa`, a
    // conversa nova já com a caixa de texto; a raiz é o histórico da
    // persona (ver `lib/telas/historico.dart`), atrás do botão de
    // histórico do chat, e `conversa/:id` abre uma específica.
    for (final persona in todasAsPersonas)
      GoRoute(
        path: '/${persona.slug}',
        builder: (context, state) => TelaHistorico(persona: persona),
        routes: [
          GoRoute(
            path: 'conversa',
            builder: (context, state) => TelaChat(persona: persona),
          ),
          GoRoute(
            path: 'conversa/:id',
            builder: (context, state) => TelaChat(
              persona: persona,
              conversaId: state.pathParameters['id'],
            ),
          ),
        ],
      ),
    GoRoute(
      path: '/sobre',
      // Sobre não é aba: a navegação inferior tem seis destinos, e o caminho
      // para os créditos fica no fim da folha de ajustes (ver
      // widgets/folha_de_ajustes.dart).
      // A URL própria continua valendo para F5 e link compartilhado.
      builder: (context, state) => const TelaSobre(),
    ),
    // O perfil também não é aba: abre por cima, pela foto do cabeçalho da
    // Hoje. Cada ano anterior do cronograma abre só para consulta; ano que
    // não é número, ou que ainda não passou, volta para o perfil (o ano
    // corrente vive na aba do cronograma).
    GoRoute(
      path: '/perfil',
      builder: (context, state) => const TelaPerfil(),
      routes: [
        GoRoute(
          path: 'cronograma/:ano',
          redirect: (context, state) {
            final ano = int.tryParse(state.pathParameters['ano'] ?? '');
            return ano == null || ano >= DateTime.now().year ? '/perfil' : null;
          },
          builder: (context, state) =>
              TelaCronogramaDoAno(ano: int.parse(state.pathParameters['ano']!)),
        ),
      ],
    ),
    GoRoute(path: '/faq', builder: (context, state) => const TelaFAQ()),
    // Até a versão 1.27 as leituras moravam na raiz (`/manha`, `/noite`,
    // `/promessas`): links compartilhados e lembretes antigos continuam
    // abrindo a leitura certa, com a data junto.
    for (final l in Leitura.values)
      GoRoute(
        path: '/${l.name}',
        redirect: (context, state) =>
            DevocionalControlador.caminhoDaLeituraPeloParametro(
              l,
              state.uri.queryParameters['data'],
            ),
      ),
    // Notas não é aba (a barra de baixo tem seis destinos): abre por cima, pelo
    // ícone de marcador da barra de cima do Devocional, da Bíblia e da
    // Biblioteca. `?aba=` diz de qual: cada aba só vê as próprias notas.
    GoRoute(
      path: '/notas',
      builder: (context, state) => TelaNotas(
        origem: OrigemDasNotas.doParametro(state.uri.queryParameters['aba']),
      ),
    ),
    GoRoute(path: '/admin', builder: (context, state) => const TelaAdmin()),
    GoRoute(
      path: '/privacidade',
      builder: (context, state) => const TelaPrivacidade(),
    ),
    GoRoute(path: '/termos', builder: (context, state) => const TelaTermos()),
    // Rota, e não o showLicensePage (push avulso fora do go_router): na web a
    // página ganha URL e o voltar do navegador fecha as licenças, em vez de
    // sair de Sobre (ver lib/dados/licencas.dart).
    GoRoute(
      path: '/licencas',
      builder: (context, state) =>
          const LicensePage(applicationName: 'Tabernáculo'),
    ),
    // A Bíblia aberta por cima de qualquer aba (epígrafe do devocional, faixa
    // da leitura do dia, busca, marcações), com voltar para onde se estava.
    // Rota, e não um Navigator.push avulso, para a URL dizer o capítulo e o F5
    // reabri-lo; por cima do shell, para a barra de baixo não seguir marcando
    // a aba de origem. Ver `lib/funcoes/abrir_na_biblia.dart`.
    GoRoute(
      path: '/ler/:livro/:capitulo',
      redirect: (context, state) =>
          _leituraDaRota(state) == null ? '/biblia' : null,
      builder: (context, state) {
        final (livro, capitulo, destacar) = _leituraDaRota(state)!;
        return TelaBiblia(
          livroInicial: livro,
          capituloInicial: capitulo,
          destacar: destacar,
          dia: DiaDaLeitura.doParametros(state.uri.queryParameters),
          voltarPara: '/hoje',
        );
      },
    ),
    // O capítulo da Biblioteca aberto por cima do shell, como `/ler`: pelo
    // link de uma resposta do chat, pelo fim de um capítulo da Bíblia, pela
    // busca (que leva a um `?paragrafo=`) e pela linha do tempo. O voltar
    // devolve a quem abriu, e no F5 cai no sumário. `consulta` desliga a gravação de posição e a marcação
    // automática de leitura; abrir por aqui não conta como livro iniciado.
    GoRoute(
      path: '/consultar/:slug/:capitulo',
      redirect: (context, state) {
        // Obra ainda em inglês só abre atrás da Biblioteca dividida, como
        // na estante; fora dela a consulta cai na Biblioteca.
        final obra = obraParaAbrir(state.pathParameters['slug'] ?? '');
        return obra == null || (obra.textoEmIngles && !Recursos.recursosExtras)
            ? '/biblioteca'
            : null;
      },
      builder: (context, state) => TelaLeitorDeLivro(
        slug: state.pathParameters['slug']!,
        capitulo: int.tryParse(state.pathParameters['capitulo'] ?? '') ?? 0,
        consulta: true,
        paragrafo: int.tryParse(state.uri.queryParameters['paragrafo'] ?? ''),
      ),
    ),
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) => ListenableBuilder(
        listenable: ConfigAdmin.instancia,
        builder: (context, _) => TabernaculoMoldura(
          navigationShell: navigationShell,
          destinos: _destinosNoMenu(
            EscopoDoEstado.de(context),
            navigationShell.currentIndex,
          ),
          escoposDasAbas: _escoposDasAbas,
        ),
      ),
      branches: [
        for (final (i, d) in _destinos.indexed)
          // O Devocional não é uma rota só: cada leitura tem a própria
          // (`/devocional/manha`, `/devocional/promessas`,
          // `/devocional/noite`), para a URL dizer o que está na tela e um
          // link compartilhado reabrir a leitura certa. A rota `/devocional`
          // (a da aba) só redireciona para a leitura do horário — sem ela,
          // tocar na aba na primeira vez não teria para onde ir. Irmãs, e não
          // filhas de `/devocional`: o redirect de uma rota-mãe também
          // rodaria para as filhas e as mandaria de volta para a do horário.
          if (d.caminho == 'devocional')
            StatefulShellBranch(
              observers: [ObservadorDoAviso()],
              routes: [
                GoRoute(
                  path: '/devocional',
                  redirect: (context, state) =>
                      DevocionalControlador.caminhoDaLeituraPeloParametro(
                        Leitura.pelaHora(DateTime.now().hour),
                        state.uri.queryParameters['data'],
                      ),
                ),
                // Sem transição entre as leituras: trocar a Manhã pelas
                // Promessas é mudar de conteúdo na mesma aba, não empilhar
                // uma tela sobre outra — a animação de push ficaria estranha.
                for (final l in Leitura.values)
                  GoRoute(
                    path: '/devocional/${l.name}',
                    pageBuilder: (context, state) => NoTransitionPage(
                      key: state.pageKey,
                      child: FocusScope(
                        node: _escoposDasAbas[i],
                        child: TabernaculoAncoraDeFoco(
                          child: TelaDevocional(
                            leituraInicial: l,
                            dataInicial: _dataDaRota(state),
                            livroInicial: LivroDoDevocional.doParametro(
                              state.uri.queryParameters['livro'],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            )
          else if (d.caminho == 'biblioteca')
            // O sumário e o capítulo moram dentro da aba, cada um com URL própria:
            // a barra de baixo continua à vista e o F5 reabre o capítulo.
            StatefulShellBranch(
              observers: [ObservadorDoAviso()],
              routes: [
                GoRoute(
                  path: '/${d.caminho}',
                  builder: (context, state) => FocusScope(
                    node: _escoposDasAbas[i],
                    child: TabernaculoAncoraDeFoco(child: d.tela),
                  ),
                  routes: [
                    GoRoute(
                      path: 'novo',
                      builder: (context, state) => TabernaculoAncoraDeFoco(
                        child: TelaNovoPlano(
                          estado: EscopoDoEstado.de(context),
                          origem: OrigemDoPlano.biblioteca,
                        ),
                      ),
                    ),
                    // Antes do `:slug`, que a tomaria por um livro.
                    GoRoute(
                      path: 'linha-do-tempo',
                      builder: (context, state) =>
                          const TabernaculoAncoraDeFoco(
                            child: TelaLinhaDoTempo(),
                          ),
                    ),
                    GoRoute(
                      path: ':slug',
                      builder: (context, state) => TabernaculoAncoraDeFoco(
                        child: TelaDoLivro(slug: state.pathParameters['slug']!),
                      ),
                      routes: [
                        GoRoute(
                          path: ':capitulo',
                          builder: (context, state) => TelaLeitorDeLivro(
                            slug: state.pathParameters['slug']!,
                            capitulo:
                                int.tryParse(
                                  state.pathParameters['capitulo']!,
                                ) ??
                                0,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            )
          else if (d.caminho == 'plano')
            // Novo plano e o detalhe de um plano viram rotas próprias (não um
            // Navigator.push avulso): é o que faz `goBranch(initialLocation:
            // true)` descartar o plano aberto ao voltar para esta aba (ver
            // `TabernaculoMoldura._irParaAba`) — uma rota empurrada por fora do
            // go_router sobrevive ao reset, porque o go_router não sabe que
            // ela existe.
            StatefulShellBranch(
              observers: [ObservadorDoAviso()],
              routes: [
                GoRoute(
                  path: '/${d.caminho}',
                  builder: (context, state) => FocusScope(
                    node: _escoposDasAbas[i],
                    child: TabernaculoAncoraDeFoco(child: d.tela),
                  ),
                  routes: [
                    GoRoute(
                      path: 'novo',
                      builder: (context, state) => TabernaculoAncoraDeFoco(
                        child: TelaNovoPlano(
                          estado: EscopoDoEstado.de(context),
                        ),
                      ),
                    ),
                    GoRoute(
                      path: ':id',
                      builder: (context, state) {
                        final id = state.pathParameters['id']!;
                        final estado = EscopoDoEstado.de(context);
                        return TabernaculoAncoraDeFoco(
                          child: TelaDeUmPlano(
                            estado: estado,
                            planoId: id,
                            plano: estado.planoDoUsuario(id),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ],
            )
          else
            StatefulShellBranch(
              observers: [ObservadorDoAviso()],
              routes: [
                GoRoute(
                  path: '/${d.caminho}',
                  builder: (context, state) => FocusScope(
                    node: _escoposDasAbas[i],
                    child: TabernaculoAncoraDeFoco(child: d.tela),
                  ),
                ),
              ],
            ),
      ],
    ),
  ],
);

/// Livro, capítulo e versículos a destacar da rota `/ler`, ou `null` se o
/// caminho não aponta para um capítulo que existe.
(String, int, (int, int)?)? _leituraDaRota(GoRouterState state) =>
    leituraDoCaminho(
      state.pathParameters['livro'] ?? '',
      state.pathParameters['capitulo'] ?? '',
      state.uri.queryParameters['versiculos'],
    );

/// A data escolhida no calendário vem na URL como `?data=dd-mm-aaaa` (ou no
/// antigo `aaaa-mm-dd`), para o F5 e um link compartilhado reabrirem o dia
/// certo. `null` (sem parâmetro ou valor inválido) deixa a tela cair no dia de
/// hoje.
DateTime? _dataDaRota(GoRouterState state) =>
    dataDoParametro(state.uri.queryParameters['data']);

class AppTabernaculo extends StatefulWidget {
  const AppTabernaculo({super.key, required this.estado});

  final Estado estado;

  @override
  State<AppTabernaculo> createState() => _AppDevocionalState();
}

class _AppDevocionalState extends State<AppTabernaculo>
    with WidgetsBindingObserver {
  late double _escala = widget.estado.escalaDeLeitura;
  late ModoDoTema _modo = widget.estado.modoDoTema;
  int _falhasDeSincroniaVistas = Nuvem.instancia.falhasDeSincronia;

  /// Título da aba do navegador, trocado a cada rota (ver [tituloDaRota]).
  String _titulo = tituloDoApp;

  @override
  void initState() {
    super.initState();
    // Opção estática do go_router, ligada aqui (e não na inicialização de
    // [_router], que seria preguiçosa): precisa valer desde o primeiro
    // reporte de rota, no app e nos testes. Ver o comentário de [_router].
    GoRouter.optionURLReflectsImperativeAPIs = true;
    widget.estado.addListener(_conferirTema);
    widget.estado.addListener(_conferirEscolhaDoPlanoAnual);
    _router.routeInformationProvider.addListener(_conferirTitulo);
    _conferirTitulo();
    Nuvem.instancia.addListener(_conferirBoasVindas);
    Nuvem.instancia.addListener(_conferirFalhaDeSincronia);
    // Sessão já em cache: o Nuvem pode ter avisado antes de esta tela existir.
    WidgetsBinding.instance.addPostFrameCallback((_) => _conferirBoasVindas());
    // Para [didChangePlatformBrightness]: no modo Automático, o sistema pode
    // virar o tema com o app aberto, e o espelho do ícone de notificação
    // (web) precisa acompanhar.
    WidgetsBinding.instance.addObserver(this);
    _espelharTema();
  }

  /// Uma fonte só para o título do documento: o `MaterialApp.title` abaixo. Um
  /// `Title` por tela perderia para as abas vivas fora de cena do shell, que
  /// também construíram o deles, e a página aberta não ganharia o nome dela.
  ///
  /// Lê o provedor de informação de rota, e não `currentConfiguration` do
  /// delegate: este não sai da rota de baixo quando algo é aberto por `push`
  /// (a Bíblia aberta pela epígrafe, por exemplo), e o título ficaria no da
  /// tela anterior. O provedor segue `go`, `push` e `pop`.
  void _conferirTitulo() {
    final caminho = _router.routeInformationProvider.value.uri.path;
    final titulo = tituloDaRota(caminho);
    // O título do capítulo de um livro mora no asset do livro. Com ele ainda
    // fora da memória, a aba fica com o nome do livro e ganha o capítulo
    // quando a carga termina. Só se re-confere quando o livro chegou: uma
    // falha de carga não pode virar um laço.
    final livro = livroNaRota(caminho);
    if (livro != null &&
        livro.capitulo != null &&
        !Biblioteca.instancia.carregado(livro.slug)) {
      unawaited(
        Biblioteca.instancia.capitulos(livro.slug).then((capitulos) {
          if (capitulos != null && mounted) _conferirTitulo();
        }),
      );
    }
    if (titulo == _titulo) return;
    // O delegate avisa no meio da navegação, às vezes durante o build.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && titulo != _titulo) setState(() => _titulo = titulo);
    });
  }

  @override
  void didChangePlatformBrightness() {
    _espelharTema();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState estado) {
    switch (estado) {
      // Sem forçar: o SDK só renova o token do App Check se ele expirou.
      case AppLifecycleState.resumed:
        // Voltar ao app no ano novo pede a escolha do plano do ano, mesmo sem
        // fechar e abrir: é a condição de 1º de janeiro.
        _conferirBoasVindas();
        unawaited(Nuvem.instancia.revalidarAppCheck(forcar: false));
        // O que não subiu numa tentativa anterior sobe agora.
        unawaited(Nuvem.instancia.reenviarPendentes());
      // O app pode ser fechado em seguida e levar junto o debounce de 2 s.
      case AppLifecycleState.paused || AppLifecycleState.hidden:
        unawaited(Nuvem.instancia.despejarSincronias());
      default:
    }
  }

  @override
  void dispose() {
    widget.estado.removeListener(_conferirTema);
    widget.estado.removeListener(_conferirEscolhaDoPlanoAnual);
    _router.routeInformationProvider.removeListener(_conferirTitulo);
    Nuvem.instancia.removeListener(_conferirBoasVindas);
    Nuvem.instancia.removeListener(_conferirFalhaDeSincronia);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Manda ao Cache Storage o tema efetivo da interface, para o service
  /// worker escolher o ícone da notificação (ver `espelho_do_tema.dart`).
  void _espelharTema() {
    unawaited(
      espelharTemaParaNotificacoes(
        escuro: switch (_modo) {
          ModoDoTema.sistema =>
            WidgetsBinding.instance.platformDispatcher.platformBrightness ==
                Brightness.dark,
          ModoDoTema.escuro => true,
          ModoDoTema.claro => false,
        },
      ),
    );
  }

  /// Na primeira vez que há conta aberta neste aparelho, dá as boas-vindas e
  /// apresenta o plano fixo "A Vida de Jesus em 30 dias". Marca como visto antes de
  /// mostrar: fechar o diálogo de qualquer jeito não o traz de volta.
  ///
  /// Antes delas, o consentimento da LGPD, se ainda não há um neste aparelho.
  void _conferirBoasVindas() {
    final estado = widget.estado;
    final contexto = navigatorKey.currentContext;
    if (!Nuvem.instancia.logado || contexto == null) return;
    if (!estado.consentimentoDaNuvem) return _pedirConsentimento(contexto);
    // A conta do dono ganha uma vez a série de sermões e o Carisma, como
    // planos comuns para poder compartilhá-los (ver
    // Estado.garantirPlanosDoDono).
    if (Recursos.ehAdmin) unawaited(estado.garantirPlanosDoDono());
    if (estado.boasVindasVistas) return _conferirEscolhaDoPlanoAnual();
    _mostrandoBoasVindas = true;
    unawaited(estado.marcarBoasVindasVistas());
    // Quem entrou na tela de um plano recebido por link veio para ele: as
    // boas-vindas não o levam para A Vida de Jesus.
    final caminho = _router.routerDelegate.currentConfiguration.uri.path;
    final noPlanoDoLink =
        caminho.startsWith('/plano/') && caminho != '/plano/$idDoPlanoDeJesus';
    showDialog<bool>(
      context: contexto,
      animationStyle: estiloDoMovimento(contexto),
      builder: (_) =>
          TabernaculoBoasVindasDialogo(noPlanoDoLink: noPlanoDoLink),
    ).then((verPlano) {
      _mostrandoBoasVindas = false;
      if (verPlano == true) {
        _router.go('/plano');
        _router.push('/plano/$idDoPlanoDeJesus');
        return;
      }
      // Depois das boas-vindas, a escolha do plano do ano: quem acabou de
      // entrar ganhou os três planos e escolhe o seu.
      _conferirEscolhaDoPlanoAnual();
    });
  }

  bool _mostrandoBoasVindas = false;
  bool _pedindoEscolhaDoPlanoAnual = false;

  /// A escolha do plano anual é só no primeiro login, ao criar a conta, e de
  /// novo na primeira vez que a pessoa entra no app em 1º de janeiro. Quem já
  /// escolheu fica com o plano até 31 de dezembro: com escolha para o ano
  /// corrente, o app não pergunta mais naquele ano.
  void _conferirEscolhaDoPlanoAnual() {
    final estado = widget.estado;
    final contexto = navigatorKey.currentContext;
    if (!Nuvem.instancia.logado || contexto == null) return;
    if (!estado.consentimentoDaNuvem || !estado.boasVindasVistas) return;
    // A escolha pode já estar na conta, feita em outro aparelho: só pergunta
    // depois que a cópia baixou e foi fundida. Sem isto, abrir no Chrome
    // depois de escolher no PWA pedia a escolha de novo, porque o diálogo
    // abria antes de a sincronia trazer a resposta. Quando a cópia baixa, a
    // Nuvem avisa e esta conferência roda outra vez.
    if (!Nuvem.instancia.copiaDaContaBaixada) return;
    if (_mostrandoBoasVindas || _pedindoEscolhaDoPlanoAnual) return;
    if (estado.temEscolhaDoPlanoAnual(DateTime.now().year)) return;
    _pedindoEscolhaDoPlanoAnual = true;
    // Fora do build/notify que chamou: diálogo não abre no meio de um aviso
    // do Estado.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        if (!mounted || !Nuvem.instancia.logado) return;
        if (estado.temEscolhaDoPlanoAnual(DateTime.now().year)) return;
        await mostrarEscolhaDoPlanoAnual(
          contexto,
          estado,
          ano: DateTime.now().year,
        );
      } finally {
        _pedindoEscolhaDoPlanoAnual = false;
      }
    });
  }

  void _conferirFalhaDeSincronia() {
    final falhas = Nuvem.instancia.falhasDeSincronia;
    if (falhas == _falhasDeSincroniaVistas) return;
    _falhasDeSincroniaVistas = falhas;
    final contexto = navigatorKey.currentContext;
    if (contexto == null) return;
    final mensageiro = ScaffoldMessenger.maybeOf(contexto);
    if (mensageiro == null) return;
    mostrarAvisoNo(
      mensageiro,
      'Não foi possível sincronizar agora. '
      'Suas alterações continuam neste aparelho',
    );
  }

  bool _pedindoConsentimento = false;

  /// Conta aberta sem consentimento registrado neste aparelho: quem entrou
  /// antes de o pedido existir, ou num aparelho onde a sessão já estava
  /// aberta. Quem recusa sai da conta, os dados pessoais saem do aparelho
  /// (ver `sairSemConsentimento`), e a cópia na nuvem continua apagável no
  /// perfil.
  void _pedirConsentimento(BuildContext contexto) {
    if (_pedindoConsentimento) return;
    _pedindoConsentimento = true;
    showDialog<void>(
      context: contexto,
      animationStyle: estiloDoMovimento(contexto),
      barrierDismissible: false,
      // Sem fechar pelo voltar do Android nem pelo gesto do leitor de tela:
      // a conta ficaria aberta sem consentimento e sem escolha feita.
      builder: (_) => PopScope(
        canPop: false,
        child: TabernaculoConsentimentoDaNuvem(
          rotuloDeConcordar: 'Concordar',
          rotuloDeRecusar: 'Sair da conta',
          aoConcordar: () {
            unawaited(widget.estado.registrarConsentimentoDaNuvem());
            Nuvem.instancia.aoConsentir();
            _conferirBoasVindas();
          },
          aoRecusar: () {
            final mensageiro = ScaffoldMessenger.maybeOf(contexto);
            if (mensageiro == null) {
              unawaited(Nuvem.instancia.sair().catchError((_) {}));
              return;
            }
            unawaited(sairAoRecusarConsentimento(mensageiro));
          },
        ),
      ),
    ).whenComplete(() => _pedindoConsentimento = false);
  }

  /// O tema precisa ser refeito quando o tamanho do texto ou o modo mudam, mas o
  /// [Estado] avisa a árvore inteira a cada favorito. Sem esta comparação, marcar
  /// um versículo reconstruiria os dois ThemeData e, com eles, toda tela que
  /// depende do tema. Aqui só se redesenha quando algo do tema muda de fato.
  void _conferirTema() {
    final estado = widget.estado;
    if (estado.escalaDeLeitura == _escala && estado.modoDoTema == _modo) return;
    setState(() {
      _escala = estado.escalaDeLeitura;
      _modo = estado.modoDoTema;
    });
    _espelharTema();
  }

  bool get _semAnimacoes =>
      prefereReduzirMovimento ||
      WidgetsBinding
          .instance
          .platformDispatcher
          .accessibilityFeatures
          .disableAnimations;

  @override
  Widget build(BuildContext context) {
    return EscopoDoEstado(
      estado: widget.estado,
      child: MaterialApp.router(
        routerConfig: _router,
        title: _titulo,
        debugShowCheckedModeBanner: false,
        builder: (context, child) =>
            TabernaculoEsconderMovimento(child: child!),
        // Os dois temas vão sempre montados, e o `themeMode` escolhe. Assim
        // "Automático" funciona de verdade: o sistema pode virar o modo com o
        // app aberto, e o MaterialApp troca sozinho, sem passar pelo Estado.
        // Tema e escala trocam em 250 ms na curva da casa; com animações
        // reduzidas (sistema ou prefers-reduced-motion na web), na hora.
        themeAnimationStyle: AnimationStyle(
          duration: _semAnimacoes
              ? Duration.zero
              : const Duration(milliseconds: 250),
          curve: Curves.easeOutCubic,
        ),
        theme: construirTema(
          brilho: Brightness.light,
          escalaDeLeitura: _escala,
          semAnimacoes: _semAnimacoes,
        ),
        darkTheme: construirTema(
          brilho: Brightness.dark,
          escalaDeLeitura: _escala,
          semAnimacoes: _semAnimacoes,
        ),
        themeMode: switch (_modo) {
          ModoDoTema.sistema => ThemeMode.system,
          ModoDoTema.claro => ThemeMode.light,
          ModoDoTema.escuro => ThemeMode.dark,
        },
        localizationsDelegates: [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: [const Locale('pt', 'BR')],
      ),
    );
  }
}

/// Para a voz de Spurgeon quando uma rota opaca cobre a leitura: busca, a
/// introdução, o chat, uma leitura aberta por link. O botão de parar fica
/// soterrado debaixo da tela nova, e a regra é não deixar um áudio tocando
/// sem o seu botão à vista.
///
/// Folha e diálogo (rotas transparentes) não passam por aqui: a tela de
/// leitura continua visível e o botão, alcançável.
class _ObservadorDaVoz extends NavigatorObserver {
  @override
  void didPush(Route route, Route? previousRoute) {
    if (route is ModalRoute && route.opaque) Voz.instancia.parar();
  }
}

final _observadorDaVoz = _ObservadorDaVoz();

/// Faz a moldura mostrar as barras quando uma tela inteira entra ou sai da
/// pilha, inclusive nos `push` e `pop` feitos direto no Navigator da aba (ver
/// [ObservadorDasBarras]).
final _observadorDasBarras = ObservadorDasBarras();
