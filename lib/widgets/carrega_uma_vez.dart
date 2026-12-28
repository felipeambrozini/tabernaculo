import 'package:material_ui/material_ui.dart';

import 'movimento.dart';

/// FutureBuilder que cria o future uma vez e só o refaz quando [chave] muda.
///
/// Escrever `FutureBuilder(future: Conteudo.instancia.algo(...))` dentro do `build`
/// entrega um future novo a cada redesenho, porque função `async` devolve outro
/// objeto Future a cada chamada, ainda que os dados já estejam em memória. O
/// FutureBuilder compara por identidade, vê um future diferente e volta ao estado de
/// carregando. Como toda tela lê o Estado, e o Estado notifica a árvore inteira,
/// favoritar um versículo redesenhava a tela da Bíblia e o capítulo inteiro virava
/// um spinner por um frame. Aqui o future nasce no initState e sobrevive aos
/// redesenhos.
///
/// [chave] é o que identifica o pedido: mudou a chave, mudou o pedido, e só então o
/// future é refeito. É a mesma ideia dos ValueKey que já marcavam esses
/// FutureBuilder, agora decidindo o que importa em vez de só trocar o State.
///
/// Não memoizar dentro do [Conteudo]: guardar o Future amarra ele à zona de quem
/// chamou primeiro, e um future criado no `tester.runAsync` nunca entrega o valor
/// para quem se inscreve pela zona de tempo falso do teste.
class TabernaculoCarregaUmaVez<T> extends StatefulWidget {
  const TabernaculoCarregaUmaVez({
    super.key,
    required this.chave,
    required this.carregar,
    required this.construir,
  });

  final String chave;
  final Future<T> Function() carregar;
  final AsyncWidgetBuilder<T> construir;

  @override
  State<TabernaculoCarregaUmaVez<T>> createState() => _CarregaUmaVezState<T>();
}

class _CarregaUmaVezState<T> extends State<TabernaculoCarregaUmaVez<T>> {
  late Future<T> _futuro;

  /// Quando o pedido da chave atual começou, para saber se a espera foi
  /// perceptível. Conteúdo em cache ou síncrono nasce pronto, sem fade: só
  /// quem esperou de verdade vê o conteúdo entrar (DESIGN.md, Movimento).
  DateTime _inicio = DateTime.now();

  /// A decisão do fade, tomada uma vez quando o pedido termina. Sem guardar,
  /// um redesenho minutos depois mediria a espera de novo e esmaeceria um
  /// conteúdo que já estava na tela.
  bool? _comFade;

  /// O último quadro da espera (esqueleto, candeia), guardado para ficar
  /// atrás do conteúdo enquanto ele esmaece para dentro. Sem isto, o fade
  /// começava do zero sobre fundo vazio: no sumário do Metropolitano, o
  /// shimmer sumia, a tela ficava vazia e só depois filtro e lista
  /// apareciam. Com a espera atrás, ela só sai quando o conteúdo já está
  /// opaco por cima dela.
  Widget? _espera;

  @override
  void initState() {
    super.initState();
    _futuro = widget.carregar();
  }

  @override
  void didUpdateWidget(TabernaculoCarregaUmaVez<T> anterior) {
    super.didUpdateWidget(anterior);
    if (widget.chave != anterior.chave) {
      _futuro = widget.carregar();
      _inicio = DateTime.now();
      _comFade = null;
      _espera = null;
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<T>(
    future: _futuro,
    builder: (context, snap) {
      final filho = widget.construir(context, snap);
      if (snap.connectionState != ConnectionState.done) {
        _espera = filho;
        return filho;
      }
      _comFade ??=
          DateTime.now().difference(_inicio) >
          const Duration(milliseconds: 300);
      if (!_comFade! || _espera == null) return filho;
      // O conteúdo esmaece para dentro por cima da espera, que continua
      // visível até ele ficar opaco: nenhum quadro vazio no meio. A espera
      // sai da árvore quando o fade termina. HeroMode desligado nela para
      // a capa do esqueleto não duplicar a tag da capa do conteúdo.
      return TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: duracaoDoMovimento(context, 180),
        curve: Curves.easeOutCubic,
        onEnd: () {
          if (mounted && _espera != null) setState(() => _espera = null);
        },
        builder: (context, opacidade, filho) => Stack(
          children: [
            if (_espera != null)
              Positioned.fill(
                child: IgnorePointer(
                  child: ExcludeSemantics(
                    child: HeroMode(enabled: false, child: _espera!),
                  ),
                ),
              ),
            Opacity(opacity: opacidade, child: filho),
          ],
        ),
        child: filho,
      );
    },
  );
}
