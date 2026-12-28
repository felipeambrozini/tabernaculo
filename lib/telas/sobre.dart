import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb, visibleForTesting;
import 'package:material_ui/material_ui.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../controladores/sobre_controlador.dart';
import '../dados/config_admin.dart';
import '../dados/conteudo.dart';
import '../dados/estado.dart';
import '../dados/modelos.dart';
import '../dados/nuvem.dart';
import '../dados/personas.dart';
import '../dados/recursos.dart';
import '../dados/voz.dart';
import '../estilo/espacamento.dart';
import '../funcoes/abrir_whatsapp.dart';
import '../funcoes/aviso.dart';
import '../funcoes/linhas_de_ajuda.dart';
import '../widgets/widgets.dart';

/// Créditos das traduções, da fonte dos devocionais e o link dos canais.
class TelaSobre extends StatefulWidget {
  const TelaSobre({super.key});

  @override
  State<TelaSobre> createState() => _TelaSobreState();
}

class _TelaSobreState extends State<TelaSobre> {
  late final _controller = SobreControlador();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context).textTheme;
    final cor = Theme.of(context).colorScheme;
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) => Scaffold(
        appBar: TabernaculoAppBar(
          title: const Text('Sobre'),
          voltarPara: '/hoje',
          actions: [
            TabernaculoBotaoDeAjustes(estado: EscopoDoEstado.de(context)),
            // A demonstração vive dentro de "A voz de Spurgeon", uma seção
            // expansível aberta por padrão (ver TabernaculoSecaoExpansivel): quem rola
            // para longe dela, ou a fecha, não vê mais a pílula, e o trecho
            // não pode tocar sem o botão de parar à vista. O indicador também
            // cobre o trecho pausado (chamada).
            const TabernaculoIndicadorDeVozNaBarra(chave: 'trecho:salmos.1'),
          ],
        ),
        body: TabernaculoLarguraDeLeitura(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              TabernaculoEspacamento.sp20,
              TabernaculoEspacamento.sp16,
              TabernaculoEspacamento.sp20,
              TabernaculoEspacamento.sp40,
            ),
            children: [
              TabernaculoEntrada(
                chaveDeEntrada: 'sobre-titulo',
                child: Semantics(
                  header: true,
                  child: Text('Tabernáculo', style: tema.displayMedium),
                ),
              ),
              const SizedBox(height: TabernaculoEspacamento.sp8),
              const TabernaculoFilete(largura: 64),
              // No PWA a versão não aparece; no app nativo ela fica, porque
              // lá a atualização depende do build instalado.
              if (!kIsWeb) ...[
                const SizedBox(height: TabernaculoEspacamento.sp12),
                TabernaculoCarregaUmaVez<String>(
                  chave: 'versao',
                  carregar: () async =>
                      (await PackageInfo.fromPlatform()).version,
                  construir: (context, snap) => Text(
                    snap.data == null ? '' : 'Versão ${snap.data}',
                    style: tema.bodySmall?.copyWith(
                      color: cor.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: TabernaculoEspacamento.sp24),
              // Ajuda e Conta e privacidade vêm primeiro: são a razão mais
              // comum de abrir Sobre (ajuda, privacidade). O que é crédito/leitura de referência (fontes,
              // voz, biografia, canais) vem depois, colapsado.
              Semantics(
                header: true,
                child: Text('Ajuda', style: tema.headlineSmall),
              ),
              const SizedBox(height: TabernaculoEspacamento.sp10),
              // A ajuda não pode morar só no primeiro dia: quem dispensou o
              // cartão da Hoje não tem como vê-lo de novo, e Sobre é onde se
              // procura por ajuda quando se procura.
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: FaIcon(
                  FontAwesomeIcons.circleQuestion,
                  color: cor.primary,
                ),
                title: const Text('Como usar'),
                subtitle: const Text('O cartão da primeira visita, de novo'),
                onTap: () => _mostrarAjuda(context),
              ),
              if (temWhatsapp)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: FaIcon(
                    FontAwesomeIcons.whatsapp,
                    color: cor.primary,
                  ),
                  title: const Text('Relatar um problema'),
                  // No PWA não há versão; a mensagem vai sem ela (ver
                  // _relatarProblema).
                  subtitle: Text(
                    kIsWeb
                        ? 'Abre o WhatsApp para descrever o problema'
                        : 'Abre o WhatsApp com a versão do app já preenchida',
                  ),
                  onTap: () => _relatarProblema(context),
                ),
              // Só aparece na web, fora do app já instalado (ver o widget).
              const TabernaculoItemDeInstalar(),
              // Sem coleta remota neste app (sem Sentry, sem Analytics):
              // erro fica no console e em arquivo local. "Relatar um
              // problema" acima abre o WhatsApp já preenchido.
              const SizedBox(height: TabernaculoEspacamento.sp32),
              Semantics(
                header: true,
                child: Text('Conta e privacidade', style: tema.headlineSmall),
              ),
              const SizedBox(height: TabernaculoEspacamento.sp10),
              ListenableBuilder(
                listenable: ConfigAdmin.instancia,
                // Com o chat fora do ar no painel, o histórico dele não
                // entra na lista.
                builder: (context, _) => Text(
                  Recursos.conversasNoAr
                      ? 'Quem entra guarda na nuvem os favoritos, as '
                            'anotações, os dias lidos, os planos, o progresso '
                            'dos livros, o capítulo onde a Bíblia parou, os '
                            'horários dos lembretes e o histórico das '
                            'conversas do chat, para não perder nada ao trocar '
                            'de aparelho ou se o navegador limpar o '
                            'armazenamento. Sobem também o e-mail e o '
                            'identificador da conta, nunca o texto da Bíblia '
                            'ou do devocional que você lê; o tamanho da letra '
                            'e o tema continuam só no aparelho. Sem conta, a '
                            'leitura é livre e nada do que é seu sai daqui.'
                      : 'Quem entra guarda na nuvem os favoritos, as '
                            'anotações, os dias lidos, os planos, o progresso '
                            'dos livros, o capítulo onde a Bíblia parou e os '
                            'horários dos lembretes, para não perder nada ao '
                            'trocar de aparelho ou se o navegador limpar o '
                            'armazenamento. Sobem também o e-mail e o '
                            'identificador da conta, nunca o texto da Bíblia '
                            'ou do devocional que você lê; o tamanho da letra '
                            'e o tema continuam só no aparelho. Sem conta, a '
                            'leitura é livre e nada do que é seu sai daqui.',
                  style: tema.bodyLarge?.copyWith(height: 1.7),
                ),
              ),
              const SizedBox(height: TabernaculoEspacamento.sp10),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: FaIcon(
                  FontAwesomeIcons.shieldHalved,
                  color: cor.primary,
                ),
                title: const Text('Política de privacidade completa'),
                onTap: () => GoRouter.of(context).push('/privacidade'),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: FaIcon(FontAwesomeIcons.fileLines, color: cor.primary),
                title: const Text('Termos de serviço'),
                onTap: () => GoRouter.of(context).push('/termos'),
              ),
              // As licenças das fontes e dos pacotes usados: a OFL das fontes
              // e o CC BY dos ícones pedem o aviso junto do app (ver
              // lib/dados/licencas.dart). Rota própria, como Termos.
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: FaIcon(
                  FontAwesomeIcons.scaleBalanced,
                  color: cor.primary,
                ),
                title: const Text('Licenças de código aberto'),
                subtitle: const Text('Fontes, ícones e bibliotecas do app'),
                onTap: () => GoRouter.of(context).push('/licencas'),
              ),
              // A conta (Sair e Apagar conta) mora no perfil, aberto pela foto
              // no cabeçalho da Hoje; aqui fica só o caminho até ela.
              ListenableBuilder(
                listenable: Nuvem.instancia,
                builder: (context, _) => Nuvem.instancia.logado
                    ? Padding(
                        padding: const EdgeInsets.only(
                          top: TabernaculoEspacamento.sp8,
                        ),
                        child: Text(
                          'A conta fica no perfil, aberto pelo seu avatar na Hoje',
                          style: tema.bodyMedium?.copyWith(
                            color: cor.onSurfaceVariant,
                          ),
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
              const SizedBox(height: TabernaculoEspacamento.sp32),
              // As quatro seções abaixo são conteúdo de referência, lido uma
              // vez e raramente revisitado — colapsadas por padrão e depois
              // de Ajuda/Conta e privacidade, que são a razão mais comum de
              // abrir esta tela.
              TabernaculoSecaoExpansivel(
                icone: FontAwesomeIcons.bookBible,
                titulo: 'Fontes do texto',
                children: [
                  Text(
                    'A Bíblia daqui é uma tradução nova da King James 1611, '
                    'feita a partir do inglês. O app traz também traduções '
                    'próprias de dois devocionais de Charles H. Spurgeon: '
                    'Morning and Evening e Faith\'s Checkbook. Os originais '
                    'estão em domínio público.',
                    style: tema.bodyLarge?.copyWith(height: 1.7),
                  ),
                  const SizedBox(height: TabernaculoEspacamento.sp16),
                  Text(
                    avisoDaBibliaDeEstudo,
                    style: tema.bodyLarge?.copyWith(height: 1.7),
                  ),
                  const SizedBox(height: TabernaculoEspacamento.sp16),
                  // Atribuição exigida pela licença CC BY 4.0 dos dados.
                  Text(
                    'As palavras de Deus em vermelho seguem os dados de falas '
                    'e falantes do MACULA Quotation and Speaker Data, © 2023 '
                    'Clear Bible, Inc. (CC BY 4.0), com dados da SIL e da '
                    'Faith Comes By Hearing, adaptados ao texto em português.',
                    style: tema.bodyLarge?.copyWith(height: 1.7),
                  ),
                  const SizedBox(height: TabernaculoEspacamento.sp16),
                ],
              ),
              TabernaculoSecaoExpansivel(
                icone: FontAwesomeIcons.volumeHigh,
                titulo: 'A voz de Spurgeon',
                abertaPorPadrao: true,
                children: [
                  Text(
                    'Nas telas de leitura, toque em Ouvir, ao lado do retrato '
                    'de Spurgeon, para escutar o texto. O áudio vem gravado de antemão, numa voz '
                    'inspirada na de Spurgeon, e soa mais natural que uma voz '
                    'sintetizada na hora. Para ouvir sem internet, baixe a '
                    'Bíblia, as introduções e os devocionais nos Ajustes, e '
                    'cada livro da Biblioteca na página dele. A demonstração '
                    'abaixo toca o Salmo 23.',
                    style: tema.bodyLarge?.copyWith(height: 1.7),
                  ),
                  const SizedBox(height: TabernaculoEspacamento.sp16),
                  // A demonstração no próprio lugar da explicação: quem descobre a
                  // voz aqui ouve na hora, sem caçar um capítulo para testar.
                  Text(
                    'Ouça uma amostra:',
                    style: tema.labelLarge?.copyWith(
                      color: cor.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: TabernaculoEspacamento.sp10),
                  TabernaculoCarregaUmaVez<Capitulo>(
                    chave: 'voz-demo-salmos-23-${_controller.tentativasDaDemo}',
                    carregar: () => Conteudo.instancia.capitulo('salmos', 23),
                    construir: (context, snap) {
                      if (snap.hasError) {
                        // A demonstração não pode sumir em silêncio: quem a
                        // pediu precisa saber que ela não veio, e de um jeito
                        // de pedir de novo.
                        return Align(
                          alignment: Alignment.centerLeft,
                          child: TabernaculoBotaoTerciario.icon(
                            icon: const FaIcon(FontAwesomeIcons.arrowsRotate),
                            label: const Text('Tentar de novo'),
                            onPressed: _controller.tentarDeNovo,
                          ),
                        );
                      }
                      final capitulo = snap.data;
                      if (capitulo == null ||
                          snap.connectionState != ConnectionState.done) {
                        return const SizedBox.shrink();
                      }
                      // O Salmo 23 tem só seis versículos: curto o bastante
                      // para servir de amostra tocando o capítulo inteiro, com
                      // a mesma chave (e o mesmo arquivo) que o leitor usa.
                      return TabernaculoBotaoDeVoz(
                        chave: chaveDeCapitulo(capitulo.livro, capitulo.numero),
                        referencia: capitulo.referencia,
                      );
                    },
                  ),
                  const SizedBox(height: TabernaculoEspacamento.sp16),
                ],
              ),
              TabernaculoSecaoExpansivel(
                icone: FontAwesomeIcons.user,
                titulo: 'Sobre mim',
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      const TabernaculoRetratoDePersona(
                        persona: personaFelipe,
                        tamanho: 72,
                        folga: TabernaculoEspacamento.sp4,
                        // O nome está ao lado: a foto é enfeite.
                        decorativo: true,
                      ),
                      const SizedBox(width: TabernaculoEspacamento.sp14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Felipe Ambrozini', style: tema.titleMedium),
                            const SizedBox(height: TabernaculoEspacamento.sp2),
                            Text(
                              'Criador do app',
                              style: tema.labelMedium?.copyWith(
                                color: cor.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: TabernaculoEspacamento.sp12),
                  Text(
                    'Sou cristão, criador de conteúdo e desenvolvedor. Fiz este '
                    'app para ler a Bíblia e os devocionais de Spurgeon todo '
                    'dia, e depois abri para quem quiser usar também.',
                    style: tema.bodyLarge?.copyWith(height: 1.7),
                  ),
                  const SizedBox(height: TabernaculoEspacamento.sp16),
                ],
              ),
              TabernaculoSecaoExpansivel(
                icone: FontAwesomeIcons.shareNodes,
                titulo: 'Onde me encontrar',
                children: [
                  TabernaculoLinkDeCanal(
                    asset: 'assets/imagens/youtube.webp',
                    rotulo: 'YouTube',
                    url: 'https://www.youtube.com/@felipe_ambrozini',
                  ),
                  TabernaculoLinkDeCanal(
                    asset: 'assets/imagens/instagram.webp',
                    rotulo: 'Instagram',
                    url: 'https://www.instagram.com/felipe_ambrozini/',
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// As mesmas linhas do cartão "Como usar" da Hoje, num diálogo: a ajuda
/// sobrevive ao "Entendi" da primeira visita.
Future<void> _mostrarAjuda(BuildContext context) {
  final tema = Theme.of(context).textTheme;
  return showDialog<void>(
    context: context,
    animationStyle: estiloDoMovimento(context),
    builder: (dialogo) => AlertDialog(
      title: Text('Como usar', style: tema.headlineSmall),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const TabernaculoFilete(largura: 64),
            const SizedBox(height: TabernaculoEspacamento.sp12),
            for (final linha in linhasDeAjuda) ...[
              Text(linha, style: tema.bodyMedium?.copyWith(height: 1.5)),
              const SizedBox(height: TabernaculoEspacamento.sp8),
            ],
          ],
        ),
      ),
      actions: [
        TabernaculoBotaoTerciario(
          onPressed: () => Navigator.pop(dialogo),
          child: const Text('Entendi'),
        ),
      ],
    ),
  );
}

/// A mensagem pronta do relato: plataforma no PWA, onde não há versão, e
/// versão e plataforma no app nativo.
@visibleForTesting
String mensagemDoRelatoDeProblema({
  required String plataforma,
  String? versao,
}) {
  final cabecalho = versao == null ? plataforma : 'Versão $versao, $plataforma';
  return 'Tabernáculo: relatar um problema\n\n'
      '$cabecalho\n\n'
      'Descreva o que aconteceu:\n';
}

/// Abre o WhatsApp com a mensagem já preenchida, para o testador não
/// precisar descobrir e digitar versão e plataforma sozinho. Só é chamado
/// quando há número configurado (ver o `if` no `ListTile`).
Future<void> _relatarProblema(BuildContext context) async {
  final plataforma = kIsWeb
      ? 'Web'
      : switch (defaultTargetPlatform) {
          TargetPlatform.android => 'Android',
          TargetPlatform.iOS => 'iOS',
          final outra => outra.name,
        };
  String? versao;
  if (!kIsWeb) {
    final info = await PackageInfo.fromPlatform();
    versao = '${info.version}+${info.buildNumber}';
  }
  if (!context.mounted) return;
  await abrirWhatsapp(
    context,
    mensagemDoRelatoDeProblema(plataforma: plataforma, versao: versao),
  );
}
