import 'package:material_ui/material_ui.dart';
// ScrollCacheExtent ainda não é reexportado por material.dart nesta versão.
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../controladores/plano_controlador.dart';
import '../dados/dia_da_leitura.dart';
import '../dados/estado.dart';
import '../dados/nuvem.dart';
import '../dados/planos.dart';
import '../estilo/espacamento.dart';
import '../funcoes/aviso.dart';
import '../widgets/widgets.dart';

/// A tela de um plano do usuário: o que se lê dia a dia, o progresso
/// próprio e, num plano compartilhado, o progresso de cada participante.
///
/// Funciona em dois modos:
/// - plano local: tudo vem do [Estado], e marcar um dia só grava ali;
/// - plano compartilhado: o documento `planos/{id}` do Firestore é a
///   verdade — participantes e dias lidos de cada um — e esta tela assina o
///   stream dele. O espelho local continua sendo atualizado, para a lista de
///   Meus Planos mostrar o progresso sem depender da rede.
///
/// Aberta por link (sem [plano]), a tela primeiro entra no plano — escreve a
/// própria participação — e só então lê o documento. Sem conta, mostra o
/// caminho para entrar, em qualquer plano: os planos são da conta, e a tela
/// também abre pela barra de endereço, por favorito ou pelo Voltar depois do
/// Sair.
class TelaDeUmPlano extends StatefulWidget {
  const TelaDeUmPlano({
    super.key,
    required this.estado,
    required this.planoId,
    this.plano,
  });

  final Estado estado;
  final String planoId;

  /// A cópia local do plano, quando a tela veio da lista de Meus Planos.
  /// Nula quando veio de um link: aí o plano só existe na nuvem.
  final PlanoDoUsuario? plano;

  @override
  State<TelaDeUmPlano> createState() => _TelaDeUmPlanoState();
}

class _TelaDeUmPlanoState extends State<TelaDeUmPlano> {
  late final _controller = PlanoControlador(
    estado: widget.estado,
    planoId: widget.planoId,
    plano: widget.plano,
  );

  /// Marca o primeiro dia ainda não lido, para poder rolar até ele.
  final _chaveDoProximoDia = GlobalKey();

  /// Se a rolagem automática já aconteceu, para não refazê-la a cada
  /// redesenho nem roubar a posição de quem já rolou a lista com a mão.
  bool _jaRolouAteProximoDia = false;

  @override
  void initState() {
    super.initState();
    _controller.aoAvisar = (texto) {
      // Chega sem gesto da pessoa, com a tela carregando: o tempo dos
      // avisos automáticos, para dar tempo de ler e de o leitor anunciar.
      if (mounted) {
        mostrarAviso(context, texto, duracao: duracaoDeAvisoAutomatico);
      }
    };
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Num plano de muitos dias, rolar manualmente até onde se parou é
  /// cansativo — o cronograma anual já resolve isso para o dia de hoje
  /// (`_rolarAteHoje` em aba_do_cronograma.dart); aqui o equivalente é o
  /// primeiro dia ainda não marcado como lido.
  void _rolarAteProximoDia() {
    if (_jaRolouAteProximoDia) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final alvo = _chaveDoProximoDia.currentContext;
      if (!mounted || alvo == null) return;
      _jaRolouAteProximoDia = true;
      Scrollable.ensureVisible(
        alvo,
        alignment: 0.15,
        duration: duracaoDoMovimento(alvo, 350),
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Nuvem.instancia,
      builder: (context, _) {
        if (Nuvem.instancia.logado) return _tela(context);
        // Plano compartilhado (ou aberto por link) mantém o convite de
        // participar; o local e A Vida de Jesus dizem onde os planos ficam.
        final local = widget.plano != null && !widget.plano!.compartilhado;
        return Scaffold(
          appBar: TabernaculoAppBar(
            title: Text(widget.plano?.titulo ?? 'Plano compartilhado'),
          ),
          // A verificação sai com fade quando a conta resolve.
          body: TabernaculoTroca(
            milissegundos: 200,
            deslocamento: Offset.zero,
            child: Nuvem.instancia.carregandoConta
                ? const TabernaculoVerificandoConta(
                    key: ValueKey('verificando'),
                  )
                : local
                ? const TabernaculoCartaoDeEntrar(
                    key: ValueKey('entrar-local'),
                    titulo: 'Entre para ver seus planos',
                    descricao:
                        'Os planos de leitura ficam guardados na sua conta.',
                  )
                : const TabernaculoCartaoDeEntrar(
                    key: ValueKey('entrar-convite'),
                  ),
          ),
        );
      },
    );
  }

  Widget _tela(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final plano = _controller.plano;
        final dados = _controller.doc?.data();
        final uid = _controller.uid;
        final criador = dados?['criadoPor'] as String?;
        final souCriador =
            _controller.compartilhado && criador != null && criador == uid;
        final diaCount = plano?.diasDoPlano.length ?? 0;
        final lidos = _controller.meusLidos().length;

        return Scaffold(
          appBar: TabernaculoAppBar(
            title: Text(plano?.titulo ?? 'Plano'),
            actions: [
              if (_controller.compartilhado && dados != null) ...[
                PopupMenuButton<String>(
                  tooltip: 'Opções do plano',
                  onSelected: (opcao) {
                    switch (opcao) {
                      case 'copiar':
                        _controller.copiarLink(context);
                      case 'editar':
                        _controller.editar(context);
                      case 'sair':
                        _controller.sair(context);
                      case 'excluir':
                        _controller.excluir(context, compartilhado: true);
                    }
                  },
                  itemBuilder: (context) => [
                    const PopupMenuItem(
                      value: 'copiar',
                      child: TabernaculoItemDeMenu(
                        icone: FontAwesomeIcons.link,
                        rotulo: 'Copiar link do plano',
                      ),
                    ),
                    // Só o criador edita, e plano fixo não deixa ninguém
                    // editar: os demais participantes veem o mesmo título e
                    // a mesma escolha de devocionais.
                    if (souCriador && plano?.podeEditar == true)
                      const PopupMenuItem(
                        value: 'editar',
                        child: TabernaculoItemDeMenu(
                          icone: FontAwesomeIcons.penToSquare,
                          rotulo: 'Editar plano',
                        ),
                      ),
                    if (!souCriador)
                      const PopupMenuItem(
                        value: 'sair',
                        child: TabernaculoItemDeMenu(
                          icone: FontAwesomeIcons.rightFromBracket,
                          rotulo: 'Sair do plano',
                        ),
                      )
                    else if (plano?.podeExcluir ?? true)
                      const PopupMenuItem(
                        value: 'excluir',
                        child: TabernaculoItemDeMenu(
                          icone: FontAwesomeIcons.trash,
                          rotulo: 'Excluir plano',
                        ),
                      ),
                  ],
                ),
              ] else if (!_controller.compartilhado &&
                  plano?.fixo != true &&
                  (plano?.podeEditar != false || plano?.podeExcluir != false))
                PopupMenuButton<String>(
                  tooltip: 'Opções do plano',
                  onSelected: (opcao) {
                    switch (opcao) {
                      case 'editar':
                        _controller.editar(context);
                      case 'excluir':
                        _controller.excluir(context, compartilhado: false);
                    }
                  },
                  itemBuilder: (context) => [
                    if (plano?.podeEditar != false)
                      const PopupMenuItem(
                        value: 'editar',
                        child: TabernaculoItemDeMenu(
                          icone: FontAwesomeIcons.penToSquare,
                          rotulo: 'Editar plano',
                        ),
                      ),
                    if (plano?.podeExcluir ?? true)
                      const PopupMenuItem(
                        value: 'excluir',
                        child: TabernaculoItemDeMenu(
                          icone: FontAwesomeIcons.trash,
                          rotulo: 'Excluir plano',
                        ),
                      ),
                  ],
                ),
            ],
          ),
          // Carregando, erro, convite e lista trocam com fade por estado.
          body: TabernaculoTroca(
            milissegundos: 200,
            deslocamento: Offset.zero,
            child: KeyedSubtree(
              key: ValueKey(
                _controller.carregando
                    ? 'carregando'
                    : _controller.erro != null
                    ? 'erro'
                    : plano == null
                    ? 'sem-plano'
                    : 'lista',
              ),
              child: _corpo(context, dados, plano, diaCount, lidos),
            ),
          ),
        );
      },
    );
  }

  Widget _corpo(
    BuildContext context,
    Map<String, dynamic>? dados,
    PlanoDoUsuario? plano,
    int diaCount,
    int lidos,
  ) {
    if (_controller.carregando) {
      // Espera de página inteira: a candeia, não o anel.
      return const Center(child: TabernaculoCandeia());
    }
    final erro = _controller.erro;
    if (erro != null) {
      return TabernaculoAvisoVazio(
        icone: FontAwesomeIcons.triangleExclamation,
        titulo: erro,
        acao: TabernaculoBotaoPrimario.icon(
          icon: const FaIcon(FontAwesomeIcons.arrowsRotate),
          label: const Text('Tentar de novo'),
          onPressed: _controller.tentarDeNovo,
        ),
      );
    }
    final planoLocal = _controller.plano;
    if (planoLocal == null) {
      // Link aberto sem conta: o plano não pôde ser lido.
      return TabernaculoCartaoDeEntrar(onEntrar: _controller.iniciar);
    }

    final dias = planoLocal.diasDoPlano;
    final meusLidos = _controller.meusLidos();
    var proximoIndice = -1;
    for (var i = 0; i < dias.length; i++) {
      if (!meusLidos.contains(dias[i].numero)) {
        proximoIndice = i;
        break;
      }
    }
    if (proximoIndice != -1) _rolarAteProximoDia();

    // As linhas depois do cabeçalho: cada dia e, num plano por semanas, o
    // título da semana antes do primeiro dia dela (semana não nula).
    final porSemanas = planoLocal.porSemanas;
    final linhas = <({int indice, int? semana})>[
      for (var i = 0; i < dias.length; i++) ...[
        if (porSemanas && i % diasPorSemana == 0)
          (indice: i, semana: semanaDoDia(dias[i].numero)),
        (indice: i, semana: null),
      ],
    ];

    // Plano longo (os anuais de 365 dias na conta do dono, o Carisma de
    // 266): os dias vão em blocos recolhidos do tamanho de um mês, só o
    // bloco do próximo dia aberto, e cada dia recolhido no resumo.
    // Montar todos os cartões com todos os capítulos pesava a navegação.
    final agrupado = dias.length > 62;
    final blocos = <({String titulo, int inicio, int fim})>[];
    if (agrupado) {
      if (porSemanas) {
        for (var inicio = 0; inicio < dias.length; inicio += 28) {
          final fim = (inicio + 28).clamp(0, dias.length);
          blocos.add((
            titulo:
                'Semanas ${semanaDoDia(dias[inicio].numero)} a '
                '${semanaDoDia(dias[fim - 1].numero)}',
            inicio: inicio,
            fim: fim,
          ));
        }
      } else {
        const diasPorMes = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31];
        var inicio = 0;
        for (final tamanho in diasPorMes) {
          if (inicio >= dias.length) break;
          final fim = (inicio + tamanho).clamp(0, dias.length);
          blocos.add((
            titulo: 'Dias ${dias[inicio].numero} a ${dias[fim - 1].numero}',
            inicio: inicio,
            fim: fim,
          ));
          inicio = fim;
        }
        if (inicio < dias.length) {
          final ultimo = blocos.removeLast();
          blocos.add((
            titulo:
                'Dias ${dias[ultimo.inicio].numero} a '
                '${dias.last.numero}',
            inicio: ultimo.inicio,
            fim: dias.length,
          ));
        }
      }
    }
    int blocoDoProximoDia() {
      if (proximoIndice == -1) return blocos.length - 1;
      return blocos.indexWhere(
        (b) => proximoIndice >= b.inicio && proximoIndice < b.fim,
      );
    }

    return TabernaculoVoltarAoTopo(
      child: TabernaculoLarguraDeLeitura(
        child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(
            TabernaculoEspacamento.sp16,
            TabernaculoEspacamento.sp12,
            TabernaculoEspacamento.sp16,
            TabernaculoEspacamento.sp32,
          ),
          // Monta o plano inteiro (como aba_do_cronograma.dart monta o mês
          // inteiro), dimensionado ao tamanho real do plano — sem isto o GlobalKey do
          // próximo dia não lido ainda não tem contexto quando _rolarAteProximoDia
          // procura por ele, em qualquer plano além de poucos dias. 240px/dia é uma
          // superestimativa deliberada: com `incluirDevocionais` cada dia intercala
          // até 2-3 devocionais por capítulo (ver planos.dart) e o Wrap de chips do
          // cartão cresce em altura — superestimar só gasta memória de widgets
          // construídos a mais, subestimar quebra a rolagem em silêncio. Se planos
          // crescerem para milhares de dias, o caminho é scrollable_positioned_list
          // (mesmo próximo passo já anotado no cronograma).
          scrollCacheExtent: ScrollCacheExtent.pixels(
            agrupado ? 8000.0 : dias.length * 240.0,
          ),
          itemCount: (agrupado ? blocos.length : linhas.length) + 1,
          separatorBuilder: (_, _) =>
              const SizedBox(height: TabernaculoEspacamento.sp10),
          itemBuilder: (context, i) {
            if (i == 0) {
              // Concluir o plano celebra uma vez, no gesto de marcar o último
              // dia; abrir o plano já concluído não celebra. O "Fazer de novo"
              // entra com a altura animada.
              return TabernaculoCelebracaoAoConcluir(
                identidade: widget.planoId,
                concluido: diaCount > 0 && lidos == diaCount,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TabernaculoAltura(
                      milissegundos: 220,
                      alinhamento: Alignment.topLeft,
                      child: diaCount > 0 && lidos == diaCount
                          ? Column(
                              key: const ValueKey('fazer-de-novo'),
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Align(
                                  alignment: Alignment.centerLeft,
                                  child: TabernaculoBotaoSecundario.icon(
                                    icon: const FaIcon(
                                      FontAwesomeIcons.arrowRotateLeft,
                                    ),
                                    label: const Text('Fazer de novo'),
                                    onPressed: () =>
                                        _controller.fazerDeNovo(context),
                                  ),
                                ),
                                const SizedBox(
                                  height: TabernaculoEspacamento.sp10,
                                ),
                              ],
                            )
                          : const SizedBox.shrink(
                              key: ValueKey('sem-fazer-de-novo'),
                            ),
                    ),
                    TabernaculoCabecalhoDoPlano(
                      plano: planoLocal,
                      lidos: lidos,
                      totalDeDias: diaCount,
                      semanasLidas: porSemanas
                          ? semanasCompletas(meusLidos, diaCount)
                          : null,
                    ),
                    if (_controller.compartilhado && dados != null) ...[
                      const SizedBox(height: TabernaculoEspacamento.sp10),
                      TabernaculoSecaoDeParticipantes(
                        dados: dados,
                        meuUid: _controller.uid,
                        totalDeDias: diaCount,
                      ),
                    ],
                  ],
                ),
              );
            }
            if (agrupado) {
              final bloco = blocos[i - 1];
              final diasDoBloco = dias.sublist(bloco.inicio, bloco.fim);
              final lidosNoBloco = diasDoBloco
                  .where((dia) => meusLidos.contains(dia.numero))
                  .length;
              return TabernaculoSecaoRecolhidaDoPlano(
                key: ValueKey('bloco-${bloco.inicio}'),
                titulo: bloco.titulo,
                subtitulo:
                    '$lidosNoBloco de ${diasDoBloco.length} dias concluídos',
                abertaPorPadrao: i - 1 == blocoDoProximoDia(),
                children: [
                  for (var j = bloco.inicio; j < bloco.fim; j++) ...[
                    if (porSemanas && j % diasPorSemana == 0)
                      TabernaculoCabecalhoDaSemana(
                        semana: semanaDoDia(dias[j].numero),
                        diasLidos: dias
                            .skip(j)
                            .take(diasPorSemana)
                            .where((dia) => meusLidos.contains(dia.numero))
                            .length,
                        diasNaSemana: dias.skip(j).take(diasPorSemana).length,
                      ),
                    TabernaculoCartaoDeDia(
                      key: j == proximoIndice ? _chaveDoProximoDia : null,
                      numero: dias[j].numero,
                      rotulo: dias[j].rotulo,
                      titulo: dias[j].titulo,
                      descricao: dias[j].descricao,
                      itens: dias[j].itens,
                      dia: DiaDaLeitura.doPlano(
                        widget.planoId,
                        dias[j].numero,
                        dias[j].itens,
                      ),
                      lido: meusLidos.contains(dias[j].numero),
                      expansivel: true,
                      abertoPorPadrao: j == proximoIndice,
                      aoAlternar: () =>
                          _controller.alternarDia(context, dias[j].numero),
                    ),
                  ],
                ],
              );
            }
            final linha = linhas[i - 1];
            final semana = linha.semana;
            if (semana != null) {
              final diasDaSemana = dias.skip(linha.indice).take(diasPorSemana);
              return TabernaculoEntrada(
                chaveDeEntrada: 'plano:${widget.planoId}:semana:$semana',
                indice: linha.indice,
                child: TabernaculoCabecalhoDaSemana(
                  semana: semana,
                  diasLidos: diasDaSemana
                      .where((dia) => meusLidos.contains(dia.numero))
                      .length,
                  diasNaSemana: diasDaSemana.length,
                ),
              );
            }
            final dia = dias[linha.indice];
            return TabernaculoEntrada(
              chaveDeEntrada: 'plano:${widget.planoId}:dia:${dia.numero}',
              indice: linha.indice,
              child: TabernaculoCartaoDeDia(
                key: linha.indice == proximoIndice ? _chaveDoProximoDia : null,
                numero: dia.numero,
                rotulo: dia.rotulo,
                titulo: dia.titulo,
                descricao: dia.descricao,
                itens: dia.itens,
                dia: DiaDaLeitura.doPlano(
                  widget.planoId,
                  dia.numero,
                  dia.itens,
                ),
                lido: _controller.meusLidos().contains(dia.numero),
                aoAlternar: () => _controller.alternarDia(context, dia.numero),
              ),
            );
          },
        ),
      ),
    );
  }
}
