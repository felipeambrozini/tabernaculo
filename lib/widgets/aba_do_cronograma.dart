import 'package:material_ui/material_ui.dart';
// ScrollCacheExtent ainda não é reexportado por material.dart nesta versão.

import '../dados/dia_da_leitura.dart';
import '../dados/conteudo.dart';
import '../dados/estado.dart';
import '../dados/modelos.dart';
import '../dados/nuvem.dart';
import '../estilo/espacamento.dart';
import '../funcoes/datas.dart';
import '../funcoes/convite_para_marcar.dart';
import '../widgets/widgets.dart';

/// O cronograma anual: os meses recolhidos e, no mês aberto, os dias.
///
/// A lista abre com os 12 meses fechados, só o mês corrente aberto, e cada
/// dia recolhido no resumo: os capítulos com faixa e botão só entram ao
/// abrir o dia. Montar os 365 dias com todos os capítulos de uma vez
/// pesava a navegação.
///
/// Vive com `AutomaticKeepAliveClientMixin` porque o TabBarView desmonta a
/// aba que sai da tela: sem isto, trocar para Meus Planos e voltar
/// perderia os meses abertos e a rolagem.
class TabernaculoAbaDoCronograma extends StatefulWidget {
  const TabernaculoAbaDoCronograma({
    super.key,
    required this.hoje,
    this.ano,
    this.somenteLeitura = false,
  });

  final DateTime? hoje;

  /// Ano a exibir; sem ele, o ano corrente. Um ano passado carrega a variante
  /// pelo bissexto dele e usa as chaves de leitura daquele ano.
  final int? ano;

  /// Registro de um ano que passou: nenhum toque marca, e não há desfazer.
  final bool somenteLeitura;

  @override
  State<TabernaculoAbaDoCronograma> createState() =>
      _TabernaculoAbaDoCronogramaState();
}

class _TabernaculoAbaDoCronogramaState extends State<TabernaculoAbaDoCronograma>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  // Getter, não `late final`: o IndexedStack da moldura mantém esta tela viva
  // indefinidamente (ver main.dart), e um valor fixado na primeira leitura
  // travaria "hoje" no dia em que a tela foi aberta, inclusive na virada do
  // ano.
  DateTime get _hoje => widget.hoje ?? DateTime.now();
  int get _ano => widget.ano ?? _hoje.year;

  /// Um ano passado não tem "hoje": abre em janeiro.
  int get _mesAberto => widget.ano == null ? _hoje.month : 1;

  final _chaveDeHoje = GlobalKey();

  /// Muda a chave do carregamento para refazer o pedido que falhou.
  int _tentativa = 0;

  void _tentarDeNovo() {
    Conteudo.instancia.esquecerFalhas();
    setState(() => _tentativa++);
  }

  /// Se a rolagem automática já aconteceu, para não refazê-la a cada
  /// redesenho nem roubar a posição de quem já rolou a lista com a mão.
  bool _jaRolouAteHoje = false;

  /// A borda dourada acha o dia de hoje de relance, mas no dia 28 ainda são
  /// vinte e sete resumos de rolagem até chegar nele. Aqui a lista abre já
  /// mostrando o dia.
  ///
  /// Salto, não animação: na primeira carga da web algo da inicialização
  /// interrompia a animação uns 50 ms depois de começar, e a lista ficava
  /// parada perto do dia 5.
  void _rolarAteHoje() {
    if (widget.ano != null || _jaRolouAteHoje) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final alvo = _chaveDeHoje.currentContext;
      if (!mounted || alvo == null) return;
      _jaRolouAteHoje = true;
      Scrollable.ensureVisible(alvo, alignment: 0.15);
    });
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    // O calendário aparece com ou sem conta; só marcar dias exige conta. Sem
    // ela nenhum dia aparece como lido, mesmo com marcas antigas no aparelho.
    // Durante a restauração da sessão não mostra nada, para as marcas não
    // piscarem para quem já está logado.
    return ListenableBuilder(
      listenable: Nuvem.instancia,
      builder: (context, _) {
        // A verificação sai com fade quando a conta resolve.
        return TabernaculoTroca(
          milissegundos: 200,
          deslocamento: Offset.zero,
          child: Nuvem.instancia.carregandoConta
              ? const TabernaculoVerificandoConta(key: ValueKey('verificando'))
              : KeyedSubtree(
                  key: const ValueKey('cronograma'),
                  child: _cronograma(context, logado: Nuvem.instancia.logado),
                ),
        );
      },
    );
  }

  Widget _cronograma(BuildContext context, {required bool logado}) {
    final estado = EscopoDoEstado.de(context);
    final hoje = _hoje;
    final ano = _ano;
    // O plano escolhido para o ano é o cronograma da aba; num ano passado, o
    // que foi escolhido nele. Sem conta vale o cronograma de sempre.
    final planoAnual = estado.planoAnualDoAno(ano);
    final tema = Theme.of(context);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            TabernaculoEspacamento.sp16,
            TabernaculoEspacamento.sp12,
            TabernaculoEspacamento.sp16,
            TabernaculoEspacamento.sp8,
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(planoAnual.titulo, style: tema.textTheme.titleSmall),
                    Text(
                      planoAnual.descricao,
                      style: tema.textTheme.bodySmall?.copyWith(
                        color: tema.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: TabernaculoVoltarAoTopo(
            child: TabernaculoLarguraDeLeitura(
              child: TabernaculoCarregaUmaVez<List<DiaDoPlano>>(
                // A tela mostra o cronograma do ano corrente, então segue a mesma variante
                // que o resto do app: em ano bissexto, a de 366 dias, com 29 de fevereiro
                // como dia próprio. Sem isto, esta tela mostrava sempre a de 365 e
                // discordava de Hoje e do Devocional a partir de março de um ano bissexto.
                //
                // A chave leva o ano porque é ele que escolhe o arquivo.
                chave: 'plano/$ano/${planoAnual.chave}/$_tentativa',
                carregar: () => Conteudo.instancia.plano(
                  bissexto: Conteudo.ehBissexto(ano),
                  planoAnual: planoAnual,
                ),
                construir: (context, snap) {
                  if (snap.hasError) {
                    return TabernaculoAvisoDeErro(
                      aoTentarDeNovo: _tentarDeNovo,
                    );
                  }
                  if (snap.connectionState != ConnectionState.done) {
                    // Espera de página inteira: a candeia, não o anel.
                    return const Center(child: TabernaculoCandeia());
                  }
                  final todos = snap.data!;
                  String chaveDe(DiaDoPlano dia) =>
                      Estado.chaveDeLeitura(ano, dia.data, plano: planoAnual);
                  bool lidoNoDia(DiaDoPlano dia) =>
                      logado && estado.foiLido(chaveDe(dia));
                  _rolarAteHoje();

                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(
                      TabernaculoEspacamento.sp16,
                      TabernaculoEspacamento.sp12,
                      TabernaculoEspacamento.sp16,
                      TabernaculoEspacamento.sp32,
                    ),
                    // Só os resumos do mês aberto e os cabeçalhos dos meses
                    // fechados entram na árvore; o alcance abaixo monta
                    // esses resumos todos para o cartão de hoje já existir
                    // quando _rolarAteHoje procura por ele. Os capítulos de
                    // um dia recolhido não são montados.
                    scrollCacheExtent: const ScrollCacheExtent.pixels(8000),
                    itemCount: 12,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: TabernaculoEspacamento.sp10),
                    itemBuilder: (context, i) {
                      final mes = i + 1;
                      final dias = todos.where((d) => d.mes == mes).toList();
                      final lidosNoMes = dias.where(lidoNoDia).length;
                      return TabernaculoSecaoRecolhidaDoPlano(
                        key: ValueKey('mes-$mes'),
                        titulo: meses[i],
                        subtitulo:
                            '$lidosNoMes de ${dias.length} dias concluídos em '
                            '${meses[i]}',
                        abertaPorPadrao: mes == _mesAberto,
                        children: [
                          for (final dia in dias)
                            Builder(
                              builder: (context) {
                                final ehHoje =
                                    widget.ano == null &&
                                    dia.mes == hoje.month &&
                                    dia.dia == hoje.day;
                                return TabernaculoCartaoDeDia(
                                  key: ehHoje ? _chaveDeHoje : null,
                                  numero: dia.dia,
                                  rotulo: dia.rotulo,
                                  itens: [
                                    for (final f in dia.faixas)
                                      ItemDeCapitulo(f),
                                  ],
                                  // Sem o dia, abrir a leitura não registra nem marca nada.
                                  dia: widget.somenteLeitura
                                      ? null
                                      : DiaDaLeitura.doCronograma(
                                          chaveDe(dia),
                                          [
                                            for (final f in dia.faixas)
                                              ItemDeCapitulo(f),
                                          ],
                                        ),
                                  lido: lidoNoDia(dia),
                                  destacar: ehHoje,
                                  expansivel: true,
                                  // Hoje já aberto; num ano passado, o
                                  // primeiro dia de janeiro.
                                  abertoPorPadrao:
                                      ehHoje ||
                                      (widget.ano != null &&
                                          mes == 1 &&
                                          dia.dia == 1),
                                  // O mesmo "Desfazer" da Hoje: um toque errado num
                                  // dia lido não pode custar o registro sem aviso.
                                  somenteLeitura: widget.somenteLeitura,
                                  pedeConta: !logado,
                                  aoAlternar: widget.somenteLeitura
                                      ? () {}
                                      : () => alternarLidoOuConvidar(
                                          context,
                                          estado,
                                          chaveDe(dia),
                                        ),
                                );
                              },
                            ),
                        ],
                      );
                    },
                  );
                },
              ),
            ),
          ),
        ),
      ],
    );
  }
}
