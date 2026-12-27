import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform;
import 'package:material_ui/material_ui.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../dados/instalacao.dart';
import '../dados/registro.dart';
import '../estilo/espacamento.dart';
import '../funcoes/aviso.dart';
import 'botao.dart';
import 'filete.dart';
import 'movimento.dart';

/// "Instalar como app" em Sobre: só na web, e só fora do app instalado.
///
/// Com o convite do navegador (Chrome, Edge), o toque abre a janela de
/// instalação dele. Sem convite (Safari no iPhone e no Mac, Firefox, ou o
/// Chrome ainda não mandou), abre um diálogo com o caminho pelo menu para o
/// sistema em que a pessoa está.
class TabernaculoItemDeInstalar extends StatefulWidget {
  const TabernaculoItemDeInstalar({super.key, this.instalacao});

  /// Nulo usa [InstalacaoDoApp.instancia]; os testes passam uma falsa.
  final InstalacaoDoApp? instalacao;

  @override
  State<TabernaculoItemDeInstalar> createState() =>
      _TabernaculoItemDeInstalarState();
}

class _TabernaculoItemDeInstalarState extends State<TabernaculoItemDeInstalar> {
  @override
  void initState() {
    super.initState();
    agendarReaberturaDaInstalacao(
      context,
      widget.instalacao ?? InstalacaoDoApp.instancia,
    );
  }

  @override
  Widget build(BuildContext context) {
    final instalacao = widget.instalacao ?? InstalacaoDoApp.instancia;
    final cor = Theme.of(context).colorScheme;
    return ListenableBuilder(
      listenable: instalacao,
      builder: (context, _) {
        // Altura animada quando o sinal do navegador chega ou some.
        if (!instalacao.disponivel) {
          return const TabernaculoAltura(
            milissegundos: 220,
            alinhamento: Alignment.topCenter,
            child: SizedBox.shrink(key: ValueKey('sem-instalar')),
          );
        }
        return TabernaculoAltura(
          milissegundos: 220,
          alinhamento: Alignment.topCenter,
          child: ListTile(
            key: const ValueKey('instalar'),
            contentPadding: EdgeInsets.zero,
            leading: FaIcon(FontAwesomeIcons.mobileScreen, color: cor.primary),
            title: const Text('Instalar como app'),
            subtitle: const Text(
              'Abre em janela própria, com ícone como os outros apps, sem '
              'passar por loja.',
            ),
            onTap: () => instalarComoApp(context, instalacao),
          ),
        );
      },
    );
  }
}

/// Reabre o passo de instalação depois da recarga da escolha do ícone, uma
/// vez só por carregamento da página. Chamado pelo cartão da Hoje e pelo
/// item de Sobre, o que aparecer primeiro.
bool _reaberturaAgendada = false;

void agendarReaberturaDaInstalacao(
  BuildContext context,
  InstalacaoDoApp instalacao,
) {
  if (_reaberturaAgendada ||
      !instalacao.disponivel ||
      !instalacao.querContinuarInstalacao) {
    return;
  }
  _reaberturaAgendada = true;
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!context.mounted) return;
    instalacao.limparContinuacao();
    instalarComoApp(context, instalacao);
  });
}

/// O toque em "Instalar": primeiro a escolha do ícone, porque a janela do
/// Chrome não tem seletor; depois a janela do navegador, se ele mandou
/// convite, senão (ou se ela falhar) os passos pelo menu. Usado pelo item
/// de Sobre, pelo cartão da Hoje e pelos convites da folha de ajustes.
Future<void> instalarComoApp(
  BuildContext context,
  InstalacaoDoApp instalacao,
) async {
  final icone = await _escolherIcone(context, instalacao);
  if (icone == null || !context.mounted) return;
  if (icone != instalacao.iconeAtual) {
    // O manifesto da página ainda é o do outro ícone: guarda a escolha e
    // recarrega já com ele, voltando para este passo (?instalar=1).
    instalacao.aplicarIcone(icone);
    return;
  }
  if (!instalacao.temConviteDoNavegador) {
    return _mostrarPassos(context);
  }
  final mensageiro = ScaffoldMessenger.of(context);
  try {
    final aceitou = await instalacao.pedir();
    if (aceitou) mostrarAvisoNo(mensageiro, 'Tabernáculo instalado');
  } catch (erro, pilha) {
    // A janela do navegador não abriu: o toque não pode ficar sem resposta,
    // então cai no caminho pelo menu, que funciona igual.
    Registro.erro('Instalacao.pedir', erro, pilha);
    if (context.mounted) await _mostrarPassos(context);
  }
}

/// O caminho pelo menu do navegador em cada sistema. Na web,
/// [defaultTargetPlatform] é o sistema do aparelho (o Flutter tira do
/// navegador), não "web".
List<String> passosParaInstalar(TargetPlatform plataforma) =>
    switch (plataforma) {
      TargetPlatform.iOS => const [
        '1. Toque em Compartilhar (o quadrado com a seta para cima). Se ele '
            'não estiver na barra do navegador, fica no botão de três '
            'pontinhos. Vale no Safari, no Chrome e no Edge.',
        '2. Role as opções e toque em Adicionar à Tela de Início.',
        '3. Toque em Adicionar. O Tabernáculo aparece entre os seus apps.',
        '4. Para receber os lembretes, abra o Tabernáculo pelo ícone novo, '
            'toque no botão de ajustes dele (os controles deslizantes, no '
            'alto da tela) e ligue os lembretes. No iPhone, eles só chegam '
            'assim.',
      ],
      TargetPlatform.android => const [
        '1. Abra o menu do navegador (os três pontinhos no canto).',
        '2. Toque em Instalar app ou Adicionar à tela inicial.',
        '3. Confirme. O Tabernáculo aparece entre os seus apps.',
      ],
      TargetPlatform.macOS => const [
        'No Chrome ou no Edge, clique no ícone de instalar no fim da barra '
            'de endereço, ou procure Instalar Tabernáculo no menu do '
            'navegador.',
        'No Safari, abra o menu Arquivo e escolha Adicionar ao Dock.',
      ],
      _ => const [
        'No Chrome ou no Edge, clique no ícone de instalar no fim da barra '
            'de endereço, ou procure Instalar Tabernáculo no menu do '
            'navegador.',
        'O Firefox no computador não instala sites como app.',
      ],
    };

/// A escolha do ícone, com prévia dos dois. Pré-seleciona a escolha salva
/// ou, sem ela, o tema atual do aplicativo.
Future<String?> _escolherIcone(
  BuildContext context,
  InstalacaoDoApp instalacao,
) {
  final tema = Theme.of(context);
  var escolhido =
      instalacao.iconeSalvo ??
      (tema.brightness == Brightness.light ? 'claro' : 'escuro');
  return showDialog<String>(
    context: context,
    animationStyle: estiloDoMovimento(context),
    builder: (dialogo) => StatefulBuilder(
      builder: (dialogo, atualizar) => AlertDialog(
        title: Text(
          'Instalar como app',
          style: tema.textTheme.headlineSmall?.copyWith(
            color: tema.colorScheme.onSurface,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const TabernaculoFilete(largura: 64),
            const SizedBox(height: TabernaculoEspacamento.sp12),
            Text(
              'Escolha o ícone que fica na tela inicial.',
              style: tema.textTheme.bodyMedium?.copyWith(
                color: tema.colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: TabernaculoEspacamento.sp16),
            Row(
              children: [
                Expanded(
                  child: _OpcaoDeIcone(
                    rotulo: 'Claro',
                    imagem: 'icons/Icon-claro-192.png',
                    fundo: const Color(0xFFF7F1E3),
                    selecionado: escolhido == 'claro',
                    aoTocar: () => atualizar(() => escolhido = 'claro'),
                  ),
                ),
                const SizedBox(width: TabernaculoEspacamento.sp12),
                Expanded(
                  child: _OpcaoDeIcone(
                    rotulo: 'Escuro',
                    imagem: 'icons/Icon-192.png',
                    fundo: const Color(0xFF2E1B10),
                    selecionado: escolhido == 'escuro',
                    aoTocar: () => atualizar(() => escolhido = 'escuro'),
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          TabernaculoBotaoTerciario(
            onPressed: () => Navigator.pop(dialogo),
            child: const Text('Cancelar'),
          ),
          TabernaculoBotaoPrimario(
            onPressed: () => Navigator.pop(dialogo, escolhido),
            child: const Text('Continuar'),
          ),
        ],
      ),
    ),
  );
}

/// Uma prévia de ícone tocável, com o estado de seleção dito por borda,
/// marca e semântica, não só pela cor.
class _OpcaoDeIcone extends StatelessWidget {
  const _OpcaoDeIcone({
    required this.rotulo,
    required this.imagem,
    required this.fundo,
    required this.selecionado,
    required this.aoTocar,
  });

  final String rotulo;
  final String imagem;
  final Color fundo;
  final bool selecionado;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) {
    final cor = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      selected: selecionado,
      label: 'Ícone ${rotulo.toLowerCase()}',
      child: InkWell(
        onTap: aoTocar,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.all(TabernaculoEspacamento.sp12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selecionado ? cor.primary : cor.outlineVariant,
              width: selecionado ? 2 : 1,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Image.network(
                  imagem,
                  width: 72,
                  height: 72,
                  fit: BoxFit.cover,
                  // Fora da web (testes) a prévia é só o fundo da cor dele.
                  errorBuilder: (_, _, _) =>
                      Container(width: 72, height: 72, color: fundo),
                ),
              ),
              const SizedBox(height: TabernaculoEspacamento.sp8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (selecionado) ...[
                    Icon(Icons.check, size: 18, color: cor.primary),
                    const SizedBox(width: TabernaculoEspacamento.sp4),
                  ],
                  Text(
                    rotulo,
                    style: Theme.of(
                      context,
                    ).textTheme.labelLarge?.copyWith(color: cor.onSurface),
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

Future<void> _mostrarPassos(BuildContext context) {
  final tema = Theme.of(context).textTheme;
  final passos = passosParaInstalar(defaultTargetPlatform);
  return showDialog<void>(
    context: context,
    animationStyle: estiloDoMovimento(context),
    builder: (dialogo) => AlertDialog(
      title: Text('Instalar como app', style: tema.headlineSmall),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const TabernaculoFilete(largura: 64),
            const SizedBox(height: TabernaculoEspacamento.sp12),
            for (final passo in passos) ...[
              Text(passo, style: tema.bodyMedium?.copyWith(height: 1.5)),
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
