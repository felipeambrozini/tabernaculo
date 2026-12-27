import 'package:material_ui/material_ui.dart';

import '../dados/dia_da_leitura.dart';
import '../dados/conteudo.dart';
import '../dados/estado.dart';
import '../dados/modelos.dart';
import '../estilo/espacamento.dart';
import '../funcoes/convite_para_marcar.dart';
import 'cartao.dart';
import 'botao.dart';
import 'faixa.dart';
import 'filete.dart';
import 'movimento.dart';
import 'progresso_fino.dart';

class TabernaculoCartaoLeituraProgresso extends StatelessWidget {
  const TabernaculoCartaoLeituraProgresso({
    super.key,
    required this.dia,
    required this.estado,
    required this.ano,
    this.logado = true,
    this.verificandoConta = false,
  });

  final DiaDoPlano dia;
  final Estado estado;
  final int ano;

  /// Sem conta, o dia nunca aparece como lido, o botão de marcar abre o
  /// convite para entrar e o progresso do ano não aparece, porque ele vem
  /// da conta. O cartão mantém a altura de quem tem conta, com os blocos
  /// visíveis espalhados por ela em vez de um vazio embaixo.
  final bool logado;

  /// A sessão ainda está voltando (`Nuvem.carregandoConta`, até 10 s no
  /// Android): as leituras do dia já aparecem e abrem, porque não dependem da
  /// conta, e só o que é pessoal (o botão de marcar e o progresso do ano)
  /// fica em espera, num bloco do tamanho dele ([_EmEspera]), para nada
  /// pular quando a conta chegar.
  final bool verificandoConta;

  @override
  Widget build(BuildContext context) {
    final cor = Theme.of(context).colorScheme;
    final tema = Theme.of(context).textTheme;
    final chave = Estado.chaveDeLeitura(ano, dia.data);
    final lido = logado && estado.foiLido(chave);
    final total = Conteudo.diasDoAno(ano);
    // O progresso vem da conta: sem ela confirmada ele não aparece, e o
    // bloco só guarda a altura. Na espera da sessão ele fica atrás dos
    // blocos de espera, como o botão de marcar.
    final mostraProgresso = logado || verificandoConta;
    final diasLidos = mostraProgresso ? estado.diasLidosNoAno(ano) : 0;
    final progressoValor = mostraProgresso
        ? estado.progressoDoAno(ano, total)
        : 0.0;

    // Sem conta confirmada o progresso não aparece, mas o cartão mantém a
    // altura de quem tem conta: em vez de um vazio morto embaixo, os blocos
    // visíveis se espalham pela altura inteira (ver [_semConta]).
    final semConta = !logado && !verificandoConta;

    Widget cabecalho() => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const TabernaculoFilete(),
        const SizedBox(height: TabernaculoEspacamento.sp12),
        // Cabeçalho, como o título de TabernaculoCartao: o leitor de tela
        // pula entre as seções da Hoje por eles. `container`: sem ele o
        // título se fundia ao nó do cartão e o cartão todo virava o
        // cabeçalho.
        Semantics(
          container: true,
          header: true,
          child: Text('Leitura de hoje', style: tema.titleLarge),
        ),
        const SizedBox(height: TabernaculoEspacamento.sp8),
        // Um nó por bloco de texto: os que sobram no nó do cartão são lidos
        // antes do cabeçalho.
        Semantics(
          container: true,
          child: Text(dia.rotulo, style: tema.bodyLarge),
        ),
      ],
    );

    Widget faixas() => Wrap(
      spacing: TabernaculoEspacamento.sp8,
      runSpacing: TabernaculoEspacamento.sp8,
      children: [
        for (final f in dia.faixas)
          TabernaculoBotaoDeFaixa(
            faixa: f,
            dia: DiaDaLeitura.doCronograma(chave, [
              for (final f in dia.faixas) ItemDeCapitulo(f),
            ]),
          ),
      ],
    );

    // Embaixo das leituras, onde o polegar alcança e na ordem de quem
    // lê: primeiro o texto, depois a marca.
    Widget marcar() => _EmEspera(
      esperando: verificandoConta,
      // O bloco fica com a altura do rótulo, não com a do alvo de 48.
      recuo: const EdgeInsets.symmetric(vertical: TabernaculoEspacamento.sp14),
      child: TabernaculoBotaoDeLido(
        lido: lido,
        rotulo: dia.rotulo,
        pedeConta: !logado,
        aoAlternar: () => alternarLidoOuConvidar(context, estado, chave),
      ),
    );

    // Sem conta, invisível mas com o tamanho guardado: nada se anuncia,
    // nada recebe toque ou foco, e o cartão não encolhe.
    Widget progresso() => Visibility(
      visible: mostraProgresso,
      maintainSize: true,
      maintainAnimation: true,
      maintainState: true,
      child: ExcludeSemantics(
        excluding: !mostraProgresso,
        child: IgnorePointer(
          ignoring: !mostraProgresso,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: TabernaculoEspacamento.sp14),
              const TabernaculoFilete(),
              const SizedBox(height: TabernaculoEspacamento.sp14),
              // Progresso do ano. Wrap, não Row com Spacer: em largura
              // curta (ou fonte grande, ver a escala de leitura) o contador
              // cai para a linha de baixo em vez de estourar a linha.
              // Na espera, fora da semântica por inteiro: anunciar "de 366
              // dias" sem o número que o acompanha não diria nada.
              Semantics(
                container: true,
                child: ExcludeSemantics(
                  excluding: verificandoConta,
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: TabernaculoEspacamento.sp8,
                    runSpacing: TabernaculoEspacamento.sp4,
                    children: [
                      Text('Progresso do ano', style: tema.labelMedium),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          _EmEspera(
                            esperando: verificandoConta,
                            child: TabernaculoNumeroQueConta(
                              valor: diasLidos,
                              estilo: tema.titleMedium?.copyWith(
                                color: cor.primary,
                              ),
                            ),
                          ),
                          const SizedBox(width: TabernaculoEspacamento.sp6),
                          Text('de $total dias', style: tema.bodySmall),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: TabernaculoEspacamento.sp8),
              // Trilho do tema, fio do metal por cima: o mesmo
              // TabernaculoProgressoFino do plano e do cronograma. Na
              // espera, só o trilho.
              _EmEspera(
                esperando: verificandoConta,
                child: TabernaculoProgressoFino(
                  valor: progressoValor.clamp(0.0, 1.0),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    // A coluna do cartão. Sem conta, a altura que o progresso ocuparia
    // ([respiro], medida em [_alturaDoProgresso]) se reparte entre os
    // blocos, metade antes das leituras e metade antes da marca: mesma
    // altura de quem tem conta, sem vazio morto embaixo e sem duplicar
    // bloco nenhum.
    Widget coluna(double respiro) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        cabecalho(),
        SizedBox(
          height: TabernaculoEspacamento.sp12 + (semConta ? respiro / 2 : 0),
        ),
        faixas(),
        SizedBox(
          height: TabernaculoEspacamento.sp10 + (semConta ? respiro / 2 : 0),
        ),
        marcar(),
        if (!semConta) progresso(),
      ],
    );

    // Concluir o dia celebra uma vez, no gesto de marcar; abrir a Hoje com
    // o dia já lido não celebra.
    return TabernaculoCelebracaoAoConcluir(
      identidade: chave,
      concluido: lido,
      child: TabernaculoHoverMetal(
        child: TabernaculoCartao(
          padding: const EdgeInsets.all(TabernaculoEspacamento.sp20),
          child: LayoutBuilder(
            builder: (context, limites) => coluna(
              semConta
                  ? _alturaDoProgresso(
                      context,
                      limites.maxWidth - TabernaculoEspacamento.sp20 * 2,
                      total,
                    )
                  : 0,
            ),
          ),
        ),
      ),
    );
  }
}

/// A altura que o bloco do progresso do ano ocuparia na [largura] dada,
/// para repartir esse respiro entre os blocos de quem não tem conta. A
/// conta espelha o bloco: respiros, filete, a linha do contador (que cai
/// para duas linhas em largura curta ou fonte grande, como o Wrap dela)
/// e a faixa fina.
double _alturaDoProgresso(BuildContext context, double largura, int total) {
  final tema = Theme.of(context).textTheme;
  final escala = MediaQuery.textScalerOf(context);
  Size medir(String texto, TextStyle? estilo) {
    final pintor = TextPainter(
      text: TextSpan(text: texto, style: estilo),
      textDirection: Directionality.of(context),
      textScaler: escala,
    )..layout();
    return pintor.size;
  }

  final rotulo = medir('Progresso do ano', tema.labelMedium);
  final numero = medir('0', tema.titleMedium);
  final dias = medir('de $total dias', tema.bodySmall);
  final contadorLargura =
      numero.width + TabernaculoEspacamento.sp6 + dias.width;
  final contadorAltura = numero.height > dias.height
      ? numero.height
      : dias.height;
  final linha =
      rotulo.width + TabernaculoEspacamento.sp8 + contadorLargura <= largura
      ? (rotulo.height > contadorAltura ? rotulo.height : contadorAltura)
      : rotulo.height + TabernaculoEspacamento.sp4 + contadorAltura;
  return TabernaculoEspacamento.sp14 +
      2 +
      TabernaculoEspacamento.sp14 +
      linha +
      TabernaculoEspacamento.sp8 +
      6;
}

/// Na espera da conta, [child] fica invisível e só guarda o lugar, e um bloco
/// no tom mais alto da superfície ocupa o tamanho dele (menos o [recuo]).
///
/// O lugar é o do próprio widget, e não uma altura fixa: com a fonte do
/// sistema grande o botão passa dos 48, e uma altura escrita à mão fazia o
/// cartão pular justo quando a conta chegava. O baseline também é o dele, e a
/// linha do progresso não muda de altura. Invisível, sai da semântica e do
/// foco.
///
/// O bloco é estático, sem brilho correndo, como a ampulheta de
/// `TabernaculoVerificandoConta`: a restauração pode levar segundos todo dia,
/// e um brilho em loop cansaria.
class _EmEspera extends StatefulWidget {
  const _EmEspera({
    required this.esperando,
    required this.child,
    this.recuo = EdgeInsets.zero,
  });

  final bool esperando;
  final Widget child;
  final EdgeInsets recuo;

  @override
  State<_EmEspera> createState() => _EmEsperaState();
}

class _EmEsperaState extends State<_EmEspera> {
  /// Quantas vezes a espera já resolveu neste cartão: o conteúdo só esmaece
  /// na chegada da conta, não a cada redesenho nem na abertura já logada.
  int _chegadas = 0;

  @override
  void didUpdateWidget(_EmEspera antigo) {
    super.didUpdateWidget(antigo);
    if (antigo.esperando && !widget.esperando) _chegadas++;
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.esperando) {
      if (_chegadas == 0) return widget.child;
      return TweenAnimationBuilder<double>(
        key: ValueKey(_chegadas),
        tween: Tween(begin: 0, end: 1),
        duration: duracaoDoMovimento(context, 200),
        curve: Curves.easeOutCubic,
        builder: (context, opacidade, filho) =>
            Opacity(opacity: opacidade, child: filho),
        child: widget.child,
      );
    }
    return Stack(
      children: [
        Visibility(
          visible: false,
          maintainSize: true,
          maintainAnimation: true,
          maintainState: true,
          child: widget.child,
        ),
        Positioned.fill(
          child: Padding(
            padding: widget.recuo,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
