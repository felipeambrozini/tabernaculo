import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../dados/canon.dart';
import '../dados/conteudo.dart';
import '../dados/estado.dart';
import '../dados/modelos.dart';
import '../dados/nuvem.dart';
import '../dados/voz.dart';
import '../estilo/espacamento.dart';
import '../estilo/tema.dart';
import '../funcoes/aviso.dart';
import '../funcoes/cartao_imagem.dart';
import '../funcoes/dialogos.dart';
import 'botao_de_voz.dart';
import 'comentario_no_capitulo.dart';
import 'comentarios_do_capitulo.dart';
import 'movimento.dart';

/// Um versículo: número, texto e, se houver, a nota. Usado tanto pelo leitor
/// de uma coluna quanto por cada lado do leitor duplo.
class TabernaculoLinhaDeVersiculo extends StatefulWidget {
  const TabernaculoLinhaDeVersiculo({
    super.key,
    required this.livro,
    required this.capituloNumero,
    required this.referencia,
    required this.numero,
    required this.texto,
    required this.comentario,
    required this.falasDivinas,
    required this.noRecorte,
    this.destacado = false,
    this.chaveDoDestaque,
    required this.selecionando,
    required this.selecionado,
    required this.aoAlternarSelecao,
  });

  final String livro;
  final int capituloNumero;
  final String referencia;
  final int numero;
  final String texto;
  final String? comentario;
  final List<(int, int)> falasDivinas;
  final bool noRecorte;

  /// Dentro da faixa que a referência aberta pediu: ganha um pulso único do
  /// metal ao chegar, para o olho achar onde caiu (DESIGN.md, Movimento).
  final bool destacado;

  /// Identifica a faixa pedida: trocar de referência pulsa de novo, redesenho
  /// da mesma faixa não.
  final Object? chaveDoDestaque;

  /// Há versículos marcados no capítulo: o toque marca em vez de abrir a folha.
  final bool selecionando;
  final bool selecionado;
  final VoidCallback aoAlternarSelecao;

  @override
  State<TabernaculoLinhaDeVersiculo> createState() => _LinhaDeVersiculoState();
}

class _LinhaDeVersiculoState extends State<TabernaculoLinhaDeVersiculo>
    with TickerProviderStateMixin {
  /// Como a marcação estava no quadro anterior: favorito e nota nascem com
  /// fade só ao salvar, e desfavoritar é na hora. Abrir o capítulo já
  /// marcado nasce pronto, sem repetir a entrada (DESIGN.md, Movimento).
  bool? _tinhaMarcacao;
  bool? _tinhaNota;

  /// A nota que acabou de nascer abre com altura e fade. Sem AnimatedSize:
  /// dentro da coluna do versículo, na lista do capítulo, ele se mutava no
  /// próprio layout quando a seleção mudava a altura da linha.
  late final AnimationController _controleDaNota =
      AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 220),
      )..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted) {
          setState(() => _animandoNota = false);
        }
      });
  bool _animandoNota = false;

  /// O pulso do destaque: o metal clareia o fundo e assenta no estado
  /// normal, uma vez só por faixa pedida.
  late final AnimationController _controleDoPulso = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 350),
    value: 1,
  );

  @override
  void initState() {
    super.initState();
    if (widget.destacado) _pulsar();
  }

  @override
  void didUpdateWidget(TabernaculoLinhaDeVersiculo antiga) {
    super.didUpdateWidget(antiga);
    if (widget.destacado &&
        (!antiga.destacado ||
            antiga.chaveDoDestaque != widget.chaveDoDestaque)) {
      _pulsar();
    }
  }

  void _pulsar() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || MediaQuery.disableAnimationsOf(context)) return;
      _controleDoPulso.forward(from: 0);
    });
  }

  @override
  void dispose() {
    _controleDaNota.dispose();
    _controleDoPulso.dispose();
    super.dispose();
  }

  String get livro => widget.livro;
  int get capituloNumero => widget.capituloNumero;
  String get referencia => widget.referencia;
  int get numero => widget.numero;
  String get texto => widget.texto;
  String? get comentario => widget.comentario;
  List<(int, int)> get falasDivinas => widget.falasDivinas;
  bool get noRecorte => widget.noRecorte;
  bool get selecionando => widget.selecionando;
  bool get selecionado => widget.selecionado;
  VoidCallback get aoAlternarSelecao => widget.aoAlternarSelecao;

  /// Fora da faixa pedida pelo cronograma o texto continua legível, apenas
  /// recuado, para o contexto não se perder.
  ///
  /// onSurface a 0.75 e não onSurfaceVariant a 0.7: este dava cerca de 3,1:1
  /// no tema claro, abaixo do 4,5:1 que a WCAG AA pede para texto corrido, e
  /// isto aqui é Escritura, não legenda. A fala divina recua menos: a 0.8 o
  /// vermelho dá 4,8:1 sobre a página, e com o versículo marcado ou selecionado
  /// ([comFundo]) fica em 0.9, porque a 0.8 cairia para 4,3:1.
  TextStyle? _estiloDoTrecho(
    BuildContext context, {
    required bool divino,
    required bool comFundo,
  }) {
    final cor = Theme.of(context).colorScheme;
    final base = divino ? cor.tertiary : cor.onSurface;
    final recuo = !divino
        ? 0.75
        : comFundo
        ? 0.9
        : 0.8;
    return Theme.of(context).textTheme.bodyLarge?.copyWith(
      height: 1.6,
      color: noRecorte ? base : base.withValues(alpha: recuo),
    );
  }

  Widget _nota(BuildContext context, String nota) {
    final cor = Theme.of(context).colorScheme;
    final tema = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(top: TabernaculoEspacamento.sp6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FaIcon(FontAwesomeIcons.penToSquare, size: 15, color: cor.primary),
          const SizedBox(width: TabernaculoEspacamento.sp6),
          Expanded(
            child: Text(
              nota,
              style: tema.bodySmall?.copyWith(fontStyle: FontStyle.italic),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Nuvem.instancia,
    builder: (context, _) => _linha(context),
  );

  Widget _linha(BuildContext context) {
    final cor = Theme.of(context).colorScheme;
    final tema = Theme.of(context).textTheme;
    final estado = EscopoDoEstado.de(context);
    // Favoritos e notas são pessoais: sem conta, o que foi marcado antes não
    // aparece (nem o destaque, nem o ícone, nem a nota).
    final marcacao = Nuvem.instancia.logado
        ? estado.marcacaoDe(livro, capituloNumero, numero)
        : null;
    final temNota = marcacao != null && marcacao.nota.trim().isNotEmpty;
    final favoritoNasceu = _tinhaMarcacao == false && marcacao != null;
    final notaNasceu = _tinhaNota == false && temNota;
    final marcacaoSaiu = _tinhaMarcacao == true && marcacao == null;
    // O registro é para o próximo quadro: atualizar aqui dentro faria um
    // segundo build no mesmo quadro perder o nascimento.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _tinhaMarcacao = marcacao != null;
      _tinhaNota = temNota;
    });
    if (notaNasceu &&
        !_animandoNota &&
        !MediaQuery.disableAnimationsOf(context)) {
      _animandoNota = true;
      _controleDaNota.value = 0;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _animandoNota) _controleDaNota.forward();
      });
    }

    // A marcação era só visual (fundo a 18%): quem usa leitor de tela não
    // sabia o que já marcou. O estado vai no rótulo, não só na cor.
    return Semantics(
      label:
          '$referencia:$numero'
          '${marcacao == null ? '' : ', favoritado'}'
          '${temNota ? ', com anotação' : ''}',
      selected: selecionando ? selecionado : marcacao != null,
      hint: selecionando
          ? 'Toque para marcar ou desmarcar'
          : Nuvem.instancia.logado
          ? 'Toque para favoritar, anotar ou copiar; toque longo para '
                'selecionar vários'
          : 'Toque para copiar ou compartilhar; toque longo para '
                'selecionar vários',
      child: InkWell(
        // Toque longo é a entrada do modo de seleção; dentro dele, marcar e
        // desmarcar é o toque simples.
        onLongPress: selecionando ? null : aoAlternarSelecao,
        onTap: selecionando
            ? aoAlternarSelecao
            : () => _abrirAcoesDoVersiculo(
                context,
                estado,
                livro: livro,
                capituloNumero: capituloNumero,
                referencia: referencia,
                numero: numero,
                texto: texto,
                comentarioConhecido: comentario,
              ),
        borderRadius: BorderRadius.circular(12),
        hoverColor: cor.primary.withValues(alpha: 0.04),
        // Fundo e fio do selecionado (e do favoritado ao salvar) chegam
        // com tween curto; desfavoritar apaga na hora.
        child: AnimatedBuilder(
          animation: _controleDoPulso,
          builder: (context, _) => AnimatedContainer(
            duration: marcacaoSaiu
                ? Duration.zero
                : duracaoDoMovimento(context, 180),
            curve: Curves.easeOutCubic,
            // 12 e não 7: com bodyLarge em 17 e altura 1.6, um versículo de uma
            // linha ficava em cerca de 41 dp de alvo, abaixo dos 48 dp mínimos.
            // Os curtos são justamente os mais marcados.
            padding: const EdgeInsets.symmetric(
              vertical: TabernaculoEspacamento.sp12,
              horizontal: TabernaculoEspacamento.sp6,
            ),
            // Selecionado = tom mais alto e fio do metal cheio (estado, na Regra
            // do Fio). O fio é o que se vê: contra a página e contra o tom dá
            // cerca de 5:1 nos dois temas. Com o fio a 50% o selecionado ficava
            // a 1,1:1 do fundo, igual ao marcado, e no modo de seleção não dava
            // para ver o que tinha entrado. O fundo deixou de ser o metal a 18%
            // (Regra do Metal: o metal não pinta área).
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              color: selecionado
                  ? cor.surfaceContainerHighest
                  : marcacao != null
                  ? cor.outline.withValues(alpha: 0.18)
                  : cor.primary.withValues(
                      alpha:
                          0.16 *
                          (1 -
                              Curves.easeOutCubic.transform(
                                _controleDoPulso.value,
                              )),
                    ),
              border: Border.all(
                color: selecionado ? cor.primary : Colors.transparent,
                width: selecionado ? 1.5 : 0,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: '$numero ',
                        // O número só leva o metal dentro da faixa pedida: numa
                        // página toda em vermelho, o recuo do texto sozinho mal
                        // mostrava qual versículo o link abriu.
                        style: tema.labelMedium
                            ?.copyWith(
                              color: noRecorte
                                  ? cor.primary
                                  : cor.onSurfaceVariant,
                            )
                            .comPeso(FontWeight.w700),
                      ),
                      if (marcacao != null)
                        WidgetSpan(
                          alignment: PlaceholderAlignment.middle,
                          child: Padding(
                            padding: const EdgeInsets.only(
                              right: TabernaculoEspacamento.sp6,
                            ),
                            child: favoritoNasceu
                                ? TweenAnimationBuilder<double>(
                                    tween: Tween(begin: 0, end: 1),
                                    duration: duracaoDoMovimento(context, 180),
                                    curve: Curves.easeOutCubic,
                                    builder: (context, opacidade, icone) =>
                                        Opacity(
                                          opacity: opacidade,
                                          child: icone,
                                        ),
                                    child: FaIcon(
                                      FontAwesomeIcons.solidBookmark,
                                      size: 11,
                                      color: cor.primary,
                                    ),
                                  )
                                : FaIcon(
                                    FontAwesomeIcons.solidBookmark,
                                    size: 11,
                                    color: cor.primary,
                                  ),
                          ),
                        ),
                      for (final (pedaco, divino) in partesDoVersiculo(
                        texto,
                        estado.letraVermelha ? falasDivinas : const [],
                      ))
                        TextSpan(
                          text: pedaco,
                          style: _estiloDoTrecho(
                            context,
                            divino: divino,
                            comFundo: selecionado || marcacao != null,
                          ),
                        ),
                    ],
                  ),
                ),
                TabernaculoComentarioNoCapitulo(
                  texto: comentario,
                  chaveDeVoz: comentario == null
                      ? null
                      : chaveDoComentario(livro, capituloNumero, numero),
                  referencia: '$referencia:$numero',
                ),
                // A nota nasce com altura e fade só ao salvar; apagar a nota
                // (ou desfavoritar) recolhe na hora.
                if (marcacao != null && marcacao.nota.isNotEmpty)
                  _animandoNota
                      ? AnimatedBuilder(
                          animation: _controleDaNota,
                          builder: (context, filho) {
                            final t = Curves.easeOutCubic.transform(
                              _controleDaNota.value,
                            );
                            return ClipRect(
                              child: Align(
                                alignment: Alignment.topLeft,
                                heightFactor: t,
                                child: Opacity(opacity: t, child: filho),
                              ),
                            );
                          },
                          child: _nota(context, marcacao.nota),
                        )
                      : _nota(context, marcacao.nota),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A folha de ações de um versículo: favoritar (com desfazer), copiar,
/// compartilhar e anotar, mais o "Tela cheia" no cabeçalho. Um objeto por
/// abertura: os closures das ações leem o snapshot da marcação feito antes da
/// folha abrir — recalcular dentro dos itens mudaria o que se vê ao tocar.
class _AcoesDoVersiculo {
  const _AcoesDoVersiculo({
    required this.estado,
    required this.livro,
    required this.capituloNumero,
    required this.referencia,
    required this.numero,
    required this.texto,
    required this.marcacao,
    required this.comentario,
    required this.comentarioNoTexto,
  });

  final Estado estado;
  final String livro;
  final int capituloNumero;

  /// Referência do capítulo ("João 3"), sem o número do versículo.
  final String referencia;
  final int numero;
  final String texto;

  /// A marcação como estava na hora em que a folha abriu.
  final Marcacao? marcacao;

  /// Comentário de Spurgeon sobre este versículo, se já escrito. Criado uma
  /// vez antes da folha abrir, para os redesenhos não refazerem o pedido.
  final Future<String?> comentario;

  /// O comentário já aparece embaixo do versículo, no capítulo, com o player
  /// antes dele: a folha não repete nem o texto nem o botão.
  final bool comentarioNoTexto;

  Widget folha(BuildContext contextoDaFolha) {
    final cor = Theme.of(contextoDaFolha).colorScheme;
    final cabecalho = Padding(
      padding: const EdgeInsets.fromLTRB(
        TabernaculoEspacamento.sp20,
        TabernaculoEspacamento.sp20,
        TabernaculoEspacamento.sp8,
        TabernaculoEspacamento.sp20,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$referencia:$numero',
            style: Theme.of(contextoDaFolha).textTheme.headlineSmall,
          ),
          const SizedBox(height: TabernaculoEspacamento.sp8),
          Text(texto, style: Theme.of(contextoDaFolha).textTheme.bodyMedium),
          FutureBuilder<String?>(
            future: comentario,
            builder: (context, snap) => _comentario(context, cor, snap),
          ),
        ],
      ),
    );
    // A mesma ordem em toda folha de ações de texto (versículo, devocional,
    // parágrafo da Biblioteca): Copiar, Compartilhar, Anotar, Favoritar.
    final acoes = [
      const Divider(height: 1),
      _itemCopiar(contextoDaFolha, cor),
      _itemCompartilhar(contextoDaFolha, cor),
      // Favoritar e anotar são pessoais: só com conta.
      if (Nuvem.instancia.logado) ...[
        _itemAnotar(contextoDaFolha),
        // Com nota a marcação não sai por aqui (a nota manda, ver
        // `alternarFavorito`): o item não teria efeito.
        if (marcacao == null || marcacao!.nota.trim().isEmpty)
          _itemFavoritar(contextoDaFolha, cor),
      ],
    ];
    return SafeArea(
      child: LayoutBuilder(
        builder: (context, limites) {
          // As ações ficam fixas embaixo e só o versículo e o comentário
          // rolam: com o comentário longo de Spurgeon em cima, a última ação
          // (Favoritar) caía abaixo da folha sem nada indicando que havia
          // mais. Com pouca altura (paisagem com fonte grande), as quatro
          // ações sozinhas podem não caber: aí tudo rola junto, como antes.
          final escala = MediaQuery.textScalerOf(context).scale(1);
          final cabemFixas = limites.maxHeight >= (4 * 56 + 160) * escala;
          if (!cabemFixas) {
            return SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [cabecalho, ...acoes],
              ),
            );
          }
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(child: SingleChildScrollView(child: cabecalho)),
              ...acoes,
            ],
          );
        },
      ),
    );
  }

  Widget _comentario(
    BuildContext context,
    ColorScheme cor,
    AsyncSnapshot<String?> snap,
  ) {
    // Com o comentário junto do texto, tanto o texto quanto o player estão no
    // capítulo; a folha não tem o que mostrar aqui.
    if (comentarioNoTexto) return const SizedBox.shrink();
    if (snap.connectionState != ConnectionState.done) {
      return Padding(
        padding: const EdgeInsets.only(top: TabernaculoEspacamento.sp16),
        child: Semantics(
          label: 'Carregando',
          child: TabernaculoEsqueleto(linhas: 3),
        ),
      );
    }
    final texto = snap.data;
    if (texto == null || texto.isEmpty) return const SizedBox.shrink();
    final ouvir = TabernaculoBotaoDeVoz(
      chave: chaveDoComentario(livro, capituloNumero, numero),
      referencia: '$referencia:$numero, comentário',
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: TabernaculoEspacamento.sp16),
        Text(
          'Comentário no estilo de Spurgeon',
          style: Theme.of(context).textTheme.labelMedium
              ?.copyWith(color: cor.primary)
              .comPeso(FontWeight.w700),
        ),
        const SizedBox(height: TabernaculoEspacamento.sp8),
        ouvir,
        const SizedBox(height: TabernaculoEspacamento.sp8),
        Text(
          texto,
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(fontStyle: FontStyle.italic),
        ),
      ],
    );
  }

  ListTile _itemFavoritar(BuildContext folha, ColorScheme cor) {
    return ListTile(
      leading: FaIcon(
        marcacao != null
            ? FontAwesomeIcons.solidBookmark
            : FontAwesomeIcons.bookmark,
        color: cor.primary,
      ),
      title: Text(marcacao != null ? 'Remover dos favoritos' : 'Favoritar'),
      onTap: () {
        final eraFavorito = marcacao != null;
        final mensageiro = ScaffoldMessenger.of(folha);
        estado.alternarFavorito(livro, capituloNumero, numero).catchError((_) {
          mostrarErroNo(mensageiro, 'Não foi possível salvar. Tente de novo');
        });
        Navigator.pop(folha);
        // Remover é a única ação da folha sem volta, e o mesmo toque que
        // remove oferece o "Desfazer" (o padrão do deslize de capítulo).
        if (eraFavorito && !estado.ehFavorito(livro, capituloNumero, numero)) {
          mostrarAvisoNo(
            mensageiro,
            'Removido dos favoritos',
            rotuloDeAcao: 'Desfazer',
            aoAgir: () => estado
                .alternarFavorito(livro, capituloNumero, numero)
                .catchError((_) {
                  mostrarErroNo(
                    mensageiro,
                    'Não foi possível salvar. Tente de novo',
                  );
                }),
          );
        }
      },
    );
  }

  /// O comentário pronto para sair: o que a folha já carregou, ou o que
  /// estava junto do texto no capítulo. Com o comentário no texto e ele
  /// ainda não carregado na linha, busca agora: copiar e compartilhar
  /// precisam saber se há comentário para oferecer as três partes.
  Future<String?> _comentarioParaSair() async {
    final carregado = await comentario;
    if (carregado != null && carregado.isNotEmpty) return carregado;
    if (!comentarioNoTexto) return null;
    final buscado = await Conteudo.instancia.comentario(
      livro,
      capituloNumero,
      numero,
    );
    return buscado == null || buscado.isEmpty ? null : buscado;
  }

  /// Versículo com comentário pergunta o que sai: só o versículo, só o
  /// comentário, ou os dois. Sem comentário, sai o versículo direto, como
  /// sempre. Devolve a parte e o comentário, ou nulo se a pessoa desistiu
  /// na folha de escolha e volta para a folha do versículo.
  Future<(ParteDoVersiculo, String?)?> _escolherParte(
    BuildContext folha,
    String acao,
  ) async {
    final textoDoComentario = await _comentarioParaSair();
    if (textoDoComentario == null) {
      return (ParteDoVersiculo.versiculo, null);
    }
    if (!folha.mounted) return null;
    final cor = Theme.of(folha).colorScheme;
    final parte = await showModalBottomSheet<ParteDoVersiculo>(
      context: folha,
      sheetAnimationStyle: estiloDoMovimento(folha),
      useSafeArea: true,
      builder: (escolha) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                TabernaculoEspacamento.sp20,
                TabernaculoEspacamento.sp20,
                TabernaculoEspacamento.sp20,
                TabernaculoEspacamento.sp8,
              ),
              child: Text(
                acao,
                style: Theme.of(escolha).textTheme.headlineSmall,
              ),
            ),
            ListTile(
              leading: FaIcon(FontAwesomeIcons.bookBible, color: cor.primary),
              title: const Text('Só o versículo'),
              onTap: () => Navigator.pop(escolha, ParteDoVersiculo.versiculo),
            ),
            ListTile(
              leading: FaIcon(FontAwesomeIcons.commentDots, color: cor.primary),
              title: const Text('Só o comentário'),
              onTap: () => Navigator.pop(escolha, ParteDoVersiculo.comentario),
            ),
            ListTile(
              leading: FaIcon(FontAwesomeIcons.bookOpen, color: cor.primary),
              title: const Text('Versículo e comentário'),
              onTap: () => Navigator.pop(escolha, ParteDoVersiculo.osDois),
            ),
          ],
        ),
      ),
    );
    if (parte == null) return null;
    return (parte, textoDoComentario);
  }

  String _textoDaParte(ParteDoVersiculo parte, String? textoDoComentario) =>
      textoDoVersiculoComComentario(
        parte: parte,
        texto: texto,
        comentario: textoDoComentario ?? '',
        referencia: '$referencia:$numero',
        link: linkDoVersiculo(livro, capituloNumero, numero),
      );

  ListTile _itemCopiar(BuildContext folha, ColorScheme cor) {
    return ListTile(
      leading: FaIcon(FontAwesomeIcons.copy, color: cor.primary),
      title: const Text('Copiar'),
      onTap: () async {
        final mensageiro = ScaffoldMessenger.of(folha);
        final navegador = Navigator.of(folha);
        final escolha = await _escolherParte(folha, 'Copiar');
        if (escolha == null) return;
        final (parte, textoDoComentario) = escolha;
        await Clipboard.setData(
          ClipboardData(text: _textoDaParte(parte, textoDoComentario)),
        );
        navegador.pop();
        mostrarAvisoNo(mensageiro, switch (parte) {
          ParteDoVersiculo.versiculo => 'Versículo copiado',
          ParteDoVersiculo.comentario => 'Comentário copiado',
          ParteDoVersiculo.osDois => 'Versículo e comentário copiados',
        });
      },
    );
  }

  ListTile _itemCompartilhar(BuildContext folha, ColorScheme cor) {
    return ListTile(
      leading: FaIcon(FontAwesomeIcons.arrowUpFromBracket, color: cor.primary),
      title: const Text('Compartilhar'),
      onTap: () async {
        final navegador = Navigator.of(folha);
        final mensageiro = ScaffoldMessenger.of(folha);
        final escolha = await _escolherParte(folha, 'Compartilhar');
        if (escolha == null) return;
        final (parte, textoDoComentario) = escolha;
        try {
          // Cartão-imagem com o texto junto: rende no WhatsApp e no
          // Instagram, onde texto puro morre sem rosto. O texto que acompanha
          // é o mesmo de Copiar, na parte escolhida, com o link que reabre o
          // versículo. Na imagem vai o versículo; só com o comentário, vai o
          // rótulo dele, porque o comentário inteiro viraria um cartaz
          // ilegível e ele já viaja no texto que acompanha.
          await compartilharCartao(
            texto: parte == ParteDoVersiculo.comentario
                ? 'Comentário no estilo de Spurgeon'
                : '"$texto"',
            referencia: '$referencia:$numero',
            link: linkDoVersiculo(livro, capituloNumero, numero),
            textoParaAcompanhar: _textoDaParte(parte, textoDoComentario),
          );
        } catch (_) {
          mostrarErroNo(mensageiro, 'Não foi possível compartilhar');
        }
        navegador.pop();
      },
    );
  }

  ListTile _itemAnotar(BuildContext folha) {
    return ListTile(
      leading: FaIcon(
        FontAwesomeIcons.penToSquare,
        color: Theme.of(folha).colorScheme.primary,
      ),
      title: Text(
        marcacao?.nota.isNotEmpty == true ? 'Editar anotação' : 'Anotar',
      ),
      onTap: () async {
        final nota = await editarNota(
          folha,
          referencia: '$referencia:$numero',
          notaAtual: marcacao?.nota ?? '',
        );
        if (nota != null) {
          await estado.definirNota(livro, capituloNumero, numero, nota);
        }
        if (folha.mounted) Navigator.pop(folha);
      },
    );
  }
}

Future<void> _abrirAcoesDoVersiculo(
  BuildContext context,
  Estado estado, {
  required String livro,
  required int capituloNumero,
  required String referencia,
  required int numero,
  required String texto,
  required String? comentarioConhecido,
}) async {
  final marcacao = estado.marcacaoDe(livro, capituloNumero, numero);
  // A folha abre já e o comentário chega dentro dela: o primeiro toque num
  // livro baixa o arquivo de comentários inteiro (1 MB em Salmos), e esperar
  // por ele antes de abrir deixava o toque sem resposta na web.
  // Com o comentário junto do texto, ele e o player já estão no capítulo: a
  // folha não repete nenhum dos dois, mas guarda o texto para Copiar e
  // Compartilhar oferecerem versículo, comentário ou os dois.
  final noTexto = comentarioNoTextoAtivo(estado);
  final comentario = noTexto
      ? Future<String?>.value(comentarioConhecido)
      : Conteudo.instancia.comentario(livro, capituloNumero, numero);
  final acoes = _AcoesDoVersiculo(
    estado: estado,
    livro: livro,
    capituloNumero: capituloNumero,
    referencia: referencia,
    numero: numero,
    texto: texto,
    marcacao: marcacao,
    comentario: comentario,
    comentarioNoTexto: noTexto,
  );
  await showModalBottomSheet<void>(
    context: context,
    sheetAnimationStyle: estiloDoMovimento(context),
    // Quatro ações mais o cabeçalho passam da altura em telas baixas ou em
    // paisagem — mesmo motivo e mesma solução de ajustesDeLeitura, em
    // widgets/folha_de_ajustes.dart: isScrollControlled deixa a folha crescer, e o
    // SingleChildScrollView rola o que não couber em vez de estourar.
    isScrollControlled: true,
    useSafeArea: true,
    builder: acoes.folha,
  );

  // Com o comentário junto do texto, o player vive no capítulo: fechar a
  // folha não encerra a leitura. Sem ele, a folha é o único lugar com o botão,
  // e fechá-la tiraria o botão da tela — a regra é não deixar áudio tocando
  // sem ele à vista, vale também para preparo em curso e sessão pausada. Só
  // encerra a leitura deste comentário: um capítulo ou outro áudio que por
  // acaso esteja tocando tem o próprio botão na própria tela.
  if (noTexto) return;
  final voz = Voz.instancia;
  final chave = chaveDoComentario(livro, capituloNumero, numero);
  if (voz.tocandoChave == chave &&
      (voz.tocando || voz.carregando || voz.pausado)) {
    await voz.parar();
  }
}
