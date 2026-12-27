import 'package:material_ui/material_ui.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';

import '../dados/estado.dart';
import '../dados/config_admin.dart';
import '../dados/nuvem.dart';
import '../dados/planos.dart';
import '../dados/recursos.dart';
import '../estilo/espacamento.dart';
import '../widgets/widgets.dart';

/// A aba Meus Planos: a lista dos planos do usuário e o caminho para criar
/// um novo.
///
/// A aba fica visível para todo mundo, mas os planos só existem para quem tem
/// conta: sem ela, um aviso com o botão de entrar ocupa o lugar da lista. O
/// interruptor [Recursos.planoPersonalizado] desliga a aba inteira.
class TabernaculoAbaDosMeusPlanos extends StatelessWidget {
  const TabernaculoAbaDosMeusPlanos({
    super.key,
    this.origem = OrigemDoPlano.biblia,
  });

  final OrigemDoPlano origem;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([Nuvem.instancia, ConfigAdmin.instancia]),
      builder: (context, _) {
        // Indisponível, convite e lista trocam com fade por estado.
        final Widget filho;
        if (!Recursos.planoPersonalizado) {
          filho = const TabernaculoAvisoVazio(
            key: ValueKey('indisponivel'),
            icone: FontAwesomeIcons.calendarPlus,
            titulo: 'Planos indisponíveis',
            detalhe:
                'Os planos de leitura personalizados estão desligados no '
                'momento. Tente de novo mais tarde.',
          );
        } else if (!Nuvem.instancia.logado) {
          filho = TabernaculoCartaoDeEntrar(
            key: const ValueKey('entrar'),
            titulo: 'Entre para ver seus planos',
            descricao: origem == OrigemDoPlano.biblioteca
                ? 'Os planos de leitura ficam guardados na sua conta. Entre '
                      'para criar os seus.'
                : 'Os planos de leitura ficam guardados na sua conta. Entre '
                      'para ler "A Vida de Jesus em 30 dias" e criar os seus.',
          );
        } else {
          filho = _ListaDePlanos(
            key: const ValueKey('lista'),
            estado: EscopoDoEstado.de(context),
            origem: origem,
          );
        }
        return TabernaculoTroca(
          milissegundos: 200,
          deslocamento: Offset.zero,
          child: filho,
        );
      },
    );
  }
}

class _ListaDePlanos extends StatelessWidget {
  const _ListaDePlanos({super.key, required this.estado, required this.origem});

  final Estado estado;
  final OrigemDoPlano origem;

  @override
  Widget build(BuildContext context) {
    // Plano concluído sai daqui e vai para o perfil; "Fazer de novo" o traz
    // de volta como não iniciado.
    final daOrigem = [
      for (final plano in estado.planosParaExibir)
        if (plano.origem == origem) plano,
    ];
    final planos = [
      for (final plano in daOrigem)
        if (!estado.planoEstaConcluido(plano)) plano,
    ];

    return TabernaculoVoltarAoTopo(
      child: TabernaculoLarguraDeLeitura(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            TabernaculoEspacamento.sp16,
            TabernaculoEspacamento.sp12,
            TabernaculoEspacamento.sp16,
            TabernaculoEspacamento.sp32,
          ),
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Seus planos',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
                TabernaculoBotaoPrimario.icon(
                  icon: const FaIcon(FontAwesomeIcons.plus),
                  label: const Text('Criar plano'),
                  onPressed: () => _abrirNovoPlano(context),
                ),
              ],
            ),
            const SizedBox(height: TabernaculoEspacamento.sp12),
            // Na Bíblia o plano fixo está sempre na lista, então vazia é porque
            // todos foram concluídos e moram no perfil. Na Biblioteca não há
            // plano fixo: vazia pode ser só quem ainda não criou nenhum, e dizer
            // "concluídos" a essa pessoa falaria de planos que ela nunca teve.
            if (planos.isEmpty)
              Text(
                daOrigem.isEmpty
                    ? 'Nenhum plano ainda: toque em Criar plano para escolher os '
                          'livros'
                    : 'Os planos concluídos ficam no seu perfil',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            for (final (indice, plano) in planos.indexed) ...[
              TabernaculoEntrada(
                chaveDeEntrada: 'meus-planos:${plano.id}',
                indice: indice,
                child: TabernaculoCartaoDePlano(plano: plano),
              ),
              const SizedBox(height: TabernaculoEspacamento.sp10),
            ],
          ],
        ),
      ),
    );
  }

  // Rotas próprias sob /plano (ver main.dart), não Navigator.push avulso: é o
  // que faz a aba resetar para esta lista ao voltar de outra aba com um
  // plano aberto (TabernaculoMoldura._irParaAba).
  Future<void> _abrirNovoPlano(BuildContext context) async {
    final rotaNovo = origem == OrigemDoPlano.biblioteca
        ? '/biblioteca/novo'
        : '/plano/novo';
    final criado = await context.push<PlanoDoUsuario>(rotaNovo);
    if (criado == null || !context.mounted) return;
    context.push('/plano/${criado.id}');
  }
}
