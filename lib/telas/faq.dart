import 'package:material_ui/material_ui.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';

import '../dados/nuvem.dart';
import '../dados/config_admin.dart';
import '../dados/recursos.dart';
import '../estilo/espacamento.dart';
import '../widgets/widgets.dart';

/// Perguntas frequentes: dúvidas reais de quem ainda decide se fica, não um
/// roteiro de vendas. Nada aqui é exclusivo desta tela, é o que já está
/// espalhado em Sobre e no código, reunido num só lugar com URL própria.
class TelaFAQ extends StatelessWidget {
  const TelaFAQ({super.key});

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context).textTheme;
    return Scaffold(
      appBar: TabernaculoAppBar(
        title: const Text('Perguntas frequentes'),
        voltarPara: '/hoje',
      ),
      body: TabernaculoLarguraDeLeitura(
        // Com o chat fora do ar no painel (ver Recursos.conversasNoAr), as
        // perguntas sobre ele saem.
        child: ListenableBuilder(
          listenable: Listenable.merge([
            Nuvem.instancia,
            ConfigAdmin.instancia,
          ]),
          builder: (context, _) => ListView(
            padding: const EdgeInsets.fromLTRB(
              TabernaculoEspacamento.sp20,
              TabernaculoEspacamento.sp16,
              TabernaculoEspacamento.sp20,
              TabernaculoEspacamento.sp40,
            ),
            children: [
              Semantics(
                header: true,
                child: Text('Perguntas frequentes', style: tema.displayMedium),
              ),
              const SizedBox(height: TabernaculoEspacamento.sp8),
              const TabernaculoFilete(largura: 64),
              const SizedBox(height: TabernaculoEspacamento.sp16),
              for (final (i, pergunta) in _perguntas(
                Recursos.conversasNoAr,
              ).indexed)
                TabernaculoEntrada(
                  chaveDeEntrada: 'faq-${pergunta.$1}',
                  indice: i,
                  child: TabernaculoPergunta(pergunta),
                ),
              const SizedBox(height: TabernaculoEspacamento.sp16),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: FaIcon(
                  FontAwesomeIcons.shieldHalved,
                  color: Theme.of(context).colorScheme.primary,
                ),
                title: const Text('Política de privacidade completa'),
                subtitle: const Text('O que é guardado, onde e por quê'),
                onTap: () => context.push('/privacidade'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// O que abre sem internet muda com a plataforma: no Android o texto vem nos
/// assets do app; na web ele fica guardado no navegador (ver `TextosOffline`).
/// O áudio toca offline o que foi baixado, inclusive na web (ver
/// `AudioOffline`).
const _semInternet =
    'No Android, a Bíblia, os devocionais e os livros da Biblioteca vêm '
    'dentro do aplicativo e abrem sem internet. No site, a Bíblia, as '
    'introduções e os devocionais ficam guardados no navegador logo depois da '
    'primeira visita. '
    'Os comentários e os livros você baixa nos Ajustes, em Textos offline. A '
    'leitura em voz alta toca sem internet o que você baixar: a Bíblia, as '
    'introduções e os devocionais nos Ajustes, e cada livro da Biblioteca na '
    'página dele.';

/// [chat] é [Recursos.conversasNoAr]: com o chat desligado no painel, saem as
/// perguntas que falam dele.
List<(String, String)> _perguntas(bool chat) => [
  (
    'O aplicativo é gratuito?',
    chat
        ? 'Sim. A Bíblia, os dois devocionais de Spurgeon, a Biblioteca, o '
              'cronograma de leitura e a leitura em voz alta não têm custo '
              'nem anúncio. O chat com IA dá a cada conta uma mensagem '
              'grátis para cada persona.'
        : 'Sim, por completo. A Bíblia, os dois devocionais de Spurgeon, a '
              'Biblioteca, o cronograma de leitura e a leitura em voz alta '
              'não têm custo nem anúncio.',
  ),
  (
    'Por que essa tradução da Bíblia?',
    'É uma tradução própria da King James 1611, feita a partir do inglês, '
        'que está em domínio público. Ela mantém os 31.102 versículos do '
        'original e só existe neste aplicativo.',
  ),
  (
    'Funciona sem internet?',
    chat
        ? '$_semInternet O chat com IA e a sincronização da conta precisam '
              'de conexão.'
        : '$_semInternet A sincronização da conta precisa de conexão.',
  ),
  (
    'Preciso de uma conta para usar?',
    chat
        ? 'Para ler, não. A Bíblia, os devocionais, a Biblioteca e a leitura '
              'do dia no cronograma abrem sem conta. Para guardar, sim: '
              'marcar os dias lidos, criar ou participar de um plano, '
              'guardar o progresso dos livros, os favoritos e as notas e '
              'conversar no chat exigem uma conta, que guarda tudo isso na '
              'nuvem.'
        : 'Para ler, não. A Bíblia, os devocionais, a Biblioteca e a leitura '
              'do dia no cronograma abrem sem conta. Para guardar, sim: '
              'marcar os dias lidos, criar ou participar de um plano, '
              'guardar o progresso dos livros, os favoritos e as notas '
              'exigem uma conta, que guarda tudo isso na nuvem.',
  ),
  (
    'Quais são os planos de leitura de um ano?',
    'São três, para ler a Bíblia inteira em um ano: o Cronograma do '
        'Tabernáculo, a Bíblia Em Ordem Cronológica, na ordem dos '
        'acontecimentos, e Gênesis a Apocalipse em Um Ano, na ordem dos '
        'livros. A escolha é feita no primeiro login, ao criar a conta, e de '
        'novo na primeira vez que você entra no app em 1º de janeiro. O '
        'plano escolhido aparece na Hoje e na aba Plano e fica valendo até '
        '31 de dezembro. Em ano bissexto cada plano tem a versão de 366 '
        'dias.',
  ),
  (
    'O aplicativo tem anúncio ou rastreia meu uso?',
    'Não. Não há anúncio, não há ferramenta de análise de uso e nenhum '
        'dado é vendido ou compartilhado com terceiros para fins de '
        'publicidade. Os detalhes completos estão na política de '
        'privacidade.',
  ),
  (
    'Em quais aparelhos o aplicativo funciona?',
    'Em qualquer navegador, no celular, no tablet ou no computador. Para '
        'abrir direto da tela inicial, entre em Sobre pelo navegador e toque '
        'em Instalar como app. O aplicativo para Android ainda está em teste, '
        'com um grupo de convidados.',
  ),
  if (chat)
    (
      'Como funciona o chat com inteligência artificial?',
      'São duas personas: Charles Spurgeon e Felipe Ambrozini, o criador do '
          'aplicativo. As respostas são geradas por inteligência artificial, '
          'e o histórico fica salvo para reler depois. Cada conta tem uma '
          'mensagem grátis para cada persona. Para continuar, fale com o '
          'Felipe pelo link que aparece no fim da conversa. O chat é só para '
          'maiores de 18 anos.',
    ),
  (
    'Posso apagar meus dados?',
    'Sim. Quem tem conta abre o perfil pelo seu avatar na Hoje e toca em '
        'Apagar conta e dados: saem a conta, a cópia na nuvem e a cópia deste '
        'aparelho. Sem conta, o que fica no aparelho ou no navegador sai '
        'limpando os dados do aplicativo ou do site.',
  ),
];
