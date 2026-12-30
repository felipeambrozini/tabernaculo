import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../dados/estado.dart';
import '../dados/modelos.dart';
import '../estilo/espacamento.dart';
import '../funcoes/lembretes_acoes.dart';
import 'botao.dart';
import 'movimento.dart';

/// A escolha do plano anual: os três planos de ler a Bíblia inteira em um
/// ano, com o escolhido marcado.
///
/// Aparece só no primeiro login, ao criar a conta, e de novo na primeira vez
/// que a pessoa entra no app em 1º de janeiro. Não tem "Depois": a escolha é
/// feita ali e vale até 31 de dezembro daquele ano, sem troca no meio.
class TabernaculoEscolhaDoPlanoAnual extends StatefulWidget {
  const TabernaculoEscolhaDoPlanoAnual({
    super.key,
    required this.ano,
    required this.inicial,
  });

  final int ano;

  /// O plano já marcado ao abrir: o do ano passado, ou o cronograma de sempre
  /// no primeiro login.
  final PlanoAnual inicial;

  @override
  State<TabernaculoEscolhaDoPlanoAnual> createState() =>
      _EscolhaDoPlanoAnualState();
}

class _EscolhaDoPlanoAnualState extends State<TabernaculoEscolhaDoPlanoAnual> {
  late PlanoAnual _escolhido = widget.inicial;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    // Sem fechar pelo voltar do Android nem pelo gesto do leitor de tela:
    // a escolha é feita aqui, uma vez por ano.
    return PopScope(
      canPop: false,
      child: AlertDialog(
        scrollable: true,
        semanticLabel: 'Escolha seu plano de leitura de ${widget.ano}',
        title: Text('Seu plano de leitura de ${widget.ano}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Sua conta vem com três planos para ler a Bíblia inteira em um '
              'ano. Escolha o seu: ele aparece na Hoje e na aba Plano e fica '
              'valendo até 31 de dezembro.',
            ),
            const SizedBox(height: TabernaculoEspacamento.sp16),
            for (final plano in PlanoAnual.values) ...[
              _OpcaoDoPlano(
                plano: plano,
                selecionado: plano == _escolhido,
                aoTocar: () => setState(() => _escolhido = plano),
              ),
              if (plano != PlanoAnual.values.last)
                const SizedBox(height: TabernaculoEspacamento.sp10),
            ],
            const SizedBox(height: TabernaculoEspacamento.sp12),
            Text(
              'Em 1º de janeiro o app pergunta de novo qual plano você vai '
              'fazer no ano que começa.',
              style: tema.textTheme.bodySmall?.copyWith(
                color: tema.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        actions: [
          TabernaculoBotaoPrimario(
            onPressed: () => Navigator.pop(context, _escolhido),
            child: const Text('Escolher este'),
          ),
        ],
      ),
    );
  }
}

class _OpcaoDoPlano extends StatelessWidget {
  const _OpcaoDoPlano({
    required this.plano,
    required this.selecionado,
    required this.aoTocar,
  });

  final PlanoAnual plano;
  final bool selecionado;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final cor = tema.colorScheme;
    return Semantics(
      button: true,
      selected: selecionado,
      label: '${plano.titulo}. ${plano.descricao}',
      child: InkWell(
        onTap: aoTocar,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(TabernaculoEspacamento.sp12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selecionado ? cor.primary : cor.outlineVariant,
              width: selecionado ? 2 : 1,
            ),
            color: selecionado
                ? cor.primaryContainer.withValues(alpha: 0.35)
                : null,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FaIcon(
                selecionado
                    ? FontAwesomeIcons.circleCheck
                    : FontAwesomeIcons.circle,
                size: 20,
                color: selecionado ? cor.primary : cor.onSurfaceVariant,
              ),
              const SizedBox(width: TabernaculoEspacamento.sp12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(plano.titulo, style: tema.textTheme.titleSmall),
                    const SizedBox(height: TabernaculoEspacamento.sp4),
                    Text(
                      plano.descricao,
                      style: tema.textTheme.bodySmall?.copyWith(
                        color: cor.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Abre a escolha do plano de [ano] e grava o que a pessoa escolher,
/// reagendando o lembrete de leitura para ele anunciar o plano novo.
/// Devolve se houve escolha.
Future<bool> mostrarEscolhaDoPlanoAnual(
  BuildContext context,
  Estado estado, {
  required int ano,
}) async {
  final inicial = estado.temEscolhaDoPlanoAnual(ano)
      ? estado.planoAnualDoAno(ano)
      : estado.planoAnualDoAno(ano - 1);
  final escolhido = await showDialog<PlanoAnual>(
    context: context,
    barrierDismissible: false,
    animationStyle: estiloDoMovimento(context),
    builder: (_) => TabernaculoEscolhaDoPlanoAnual(ano: ano, inicial: inicial),
  );
  if (escolhido == null) return false;
  await estado.definirPlanoAnual(ano, escolhido);
  unawaited(reagendarLembretes(estado));
  return true;
}
