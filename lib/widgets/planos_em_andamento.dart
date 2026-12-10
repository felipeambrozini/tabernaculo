import 'dart:async';

import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:material_ui/material_ui.dart';

import '../dados/dia_da_leitura.dart';
import '../dados/conteudo.dart';
import '../dados/estado.dart';
import '../dados/modelos.dart';
import '../dados/planos.dart';
import '../estilo/espacamento.dart';
import '../funcoes/dia_do_plano.dart';
import 'ancora_de_foco.dart';
import 'botao.dart';
import 'cartao.dart';
import 'cartao_de_dia.dart';
import 'faixa.dart';
import 'filete.dart';
import 'progresso_fino.dart';

/// Os planos personalizados que o usuário já começou e ainda não terminou,
/// para a Hoje: cada um com o próximo dia por ler. Nenhum: não mostra nada.
/// Um só: o cartão. Mais de um: lista horizontal, como em
/// [TabernaculoLivrosEmLeitura].
class TabernaculoPlanosEmAndamento extends StatefulWidget {
  const TabernaculoPlanosEmAndamento({super.key, required this.estado});

  final Estado estado;

  @override
  State<TabernaculoPlanosEmAndamento> createState() =>
      _PlanosEmAndamentoState();
}

class _PlanosEmAndamentoState extends State<TabernaculoPlanosEmAndamento> {
  static const _larguraDoCartao = 320.0;

  final _rolagem = ScrollController();

  @override
  void initState() {
    super.initState();
    // Sem o índice, os devocionais dos planos que os incluem não aparecem.
    unawaited(
      Conteudo.instancia.aquecerIndiceDeDevocionais().then((_) {
        if (mounted) setState(() {});
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final planos = [
      for (final plano in widget.estado.planosParaExibir)
        if (_emAndamento(plano)) plano,
    ];
    if (planos.isEmpty) return const SizedBox.shrink();
    final cartoes = [
      for (final plano in planos)
        _CartaoDoPlanoDeHoje(plano: plano, estado: widget.estado),
    ];
    if (cartoes.length == 1) return cartoes.first;
    // Na web o mouse não arrasta uma rolagem por padrão, e sem a barra nada
    // indica que há mais cartões ao lado.
    return ScrollConfiguration(
      behavior: ScrollConfiguration.of(
        context,
      ).copyWith(dragDevices: {...PointerDeviceKind.values}),
      child: Scrollbar(
        controller: _rolagem,
        thumbVisibility: true,
        child: SingleChildScrollView(
          controller: _rolagem,
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.only(bottom: TabernaculoEspacamento.sp12),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (indice, cartao) in cartoes.indexed) ...[
                  if (indice > 0)
                    const SizedBox(width: TabernaculoEspacamento.sp8),
                  SizedBox(width: _larguraDoCartao, child: cartao),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _rolagem.dispose();
    super.dispose();
  }

  bool _emAndamento(PlanoDoUsuario plano) {
    final lidos = widget.estado.diasLidosDoPlano(plano.id);
    return lidos > 0 && lidos < plano.diasDoPlano.length;
  }
}

class _CartaoDoPlanoDeHoje extends StatelessWidget {
  const _CartaoDoPlanoDeHoje({required this.plano, required this.estado});

  final PlanoDoUsuario plano;
  final Estado estado;

  /// Marcar o último dia conclui o plano, e o cartão sai da Hoje levando o
  /// botão que tinha o foco. Quem navega pelo teclado ficava sem ponto de
  /// partida; o foco vai para a âncora da aba, e o próximo Tab recomeça
  /// pelo primeiro controle da tela.
  Future<void> _alternar(BuildContext context, int numero) async {
    final ancora = TabernaculoAncoraDeFoco.noDe(context);
    final focoAqui =
        FocusManager.instance.primaryFocus?.context
            ?.findAncestorWidgetOfExactType<_CartaoDoPlanoDeHoje>()
            ?.plano
            .id ==
        plano.id;
    await alternarDiaDoPlanoComDesfazer(context, estado, plano, numero);
    if (focoAqui && estado.planoEstaConcluido(plano)) ancora?.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final cor = Theme.of(context).colorScheme;
    final tema = Theme.of(context).textTheme;
    final dias = plano.diasDoPlano;
    final proximo = dias.firstWhere(
      (dia) => !estado.foiLidoNoPlano(plano.id, dia.numero),
      orElse: () => dias.last,
    );
    final lidos = estado.diasLidosDoPlano(plano.id);

    return TabernaculoCartao(
      padding: const EdgeInsets.all(TabernaculoEspacamento.sp20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const TabernaculoFilete(),
          const SizedBox(height: TabernaculoEspacamento.sp12),
          Text(plano.titulo, style: tema.titleLarge),
          const SizedBox(height: TabernaculoEspacamento.sp8),
          Text(proximo.rotulo, style: tema.bodyLarge),
          const SizedBox(height: TabernaculoEspacamento.sp12),
          Wrap(
            spacing: TabernaculoEspacamento.sp8,
            runSpacing: TabernaculoEspacamento.sp8,
            children: [
              for (final item in proximo.itens)
                switch (item) {
                  ItemDeCapitulo(:final faixa) => TabernaculoBotaoDeFaixa(
                    faixa: faixa,
                    dia: DiaDaLeitura.doPlano(
                      plano.id,
                      proximo.numero,
                      proximo.itens,
                    ),
                  ),
                  ItemDeDevocional(:final tipo, :final chaveDoDia) =>
                    TabernaculoBotaoDeDevocional(
                      tipo: tipo,
                      chaveDoDia: chaveDoDia,
                    ),
                  ItemDaBiblioteca(:final slug, :final capitulo) =>
                    TabernaculoBotaoDeCapituloDaBiblioteca(
                      slug: slug,
                      capitulo: capitulo,
                    ),
                },
            ],
          ),
          const SizedBox(height: TabernaculoEspacamento.sp10),
          // Embaixo das leituras, onde o polegar alcança e na ordem de quem
          // lê: primeiro o texto, depois a marca. Os planos são da conta, e
          // a Hoje só mostra este cartão a quem entrou.
          TabernaculoBotaoDeLido(
            lido: estado.foiLidoNoPlano(plano.id, proximo.numero),
            rotulo: proximo.rotulo,
            aoAlternar: () => _alternar(context, proximo.numero),
          ),
          const SizedBox(height: TabernaculoEspacamento.sp14),
          const TabernaculoFilete(),
          const SizedBox(height: TabernaculoEspacamento.sp14),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: TabernaculoEspacamento.sp8,
            runSpacing: TabernaculoEspacamento.sp4,
            children: [
              Text('Progresso do plano', style: tema.labelMedium),
              Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    '$lidos',
                    style: tema.titleMedium?.copyWith(color: cor.primary),
                  ),
                  const SizedBox(width: TabernaculoEspacamento.sp6),
                  Text('de ${dias.length} dias', style: tema.bodySmall),
                ],
              ),
            ],
          ),
          const SizedBox(height: TabernaculoEspacamento.sp8),
          TabernaculoProgressoFino(
            valor: dias.isEmpty ? 0 : (lidos / dias.length).clamp(0.0, 1.0),
          ),
        ],
      ),
    );
  }
}
