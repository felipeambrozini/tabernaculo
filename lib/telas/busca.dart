import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';

import '../controladores/busca_controlador.dart';
import '../dados/conteudo.dart';
import '../dados/recursos.dart';
import '../estilo/espacamento.dart';
import '../estilo/tema.dart';
import '../widgets/widgets.dart';

/// Busca no texto da Bíblia, dos devocionais e dos livros de Spurgeon, uma aba
/// para cada.
///
/// Os achados da Bíblia chegam por stream e aparecem conforme os livros são
/// lidos, então a tela mostra Gênesis enquanto o resto ainda carrega, em vez
/// de travar até o fim. Os devocionais são só 732+366+732 registros já
/// cacheados por completo depois da primeira leitura
/// (`Conteudo.buscarDevocionais`,
/// bem mais barato que varrer a Bíblia), então essa aba não precisa de
/// stream nem de teto de resultados. Os livros somam 25 MB: chegam por stream,
/// um lote por livro, e só com a aba Biblioteca aberta.
///
/// Os valores seguem a ordem das abas na tela.
enum AbaDaBusca { biblia, devocionais, biblioteca }

/// Se o campo da busca nasce com foco. Fora da web, sempre. Na web, só com
/// teclado ou mouse ([FocusHighlightMode.traditional]: o atalho, o Tab até o
/// botão de buscar, o clique no computador): no toque do celular o teclado
/// abriria junto e cobriria a lista antes de qualquer intenção de digitar.
/// [peloTeclado] garante o foco no atalho mesmo se o modo ainda não mudou.
bool focarABusca({
  required bool web,
  required bool peloTeclado,
  required FocusHighlightMode modo,
}) => !web || peloTeclado || modo == FocusHighlightMode.traditional;

class TelaBusca extends StatefulWidget {
  const TelaBusca({
    super.key,
    this.abaInicial = AbaDaBusca.biblia,
    this.peloTeclado = false,
  });

  final AbaDaBusca abaInicial;

  /// Aberta pelo Ctrl+F ou Cmd+F: quem usa o atalho tem teclado físico, então
  /// o campo já nasce com foco também na web, onde o foco automático fica
  /// desligado no toque para o teclado do celular não cobrir a lista.
  final bool peloTeclado;

  @override
  State<TelaBusca> createState() => _TelaBuscaState();
}

class _TelaBuscaState extends State<TelaBusca> {
  late final _controller = BuscaControlador();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // A TabernaculoLarguraDeLeitura fica no corpo, não em volta do Scaffold: envolvendo o
    // Scaffold, a própria AppBar ficava numa faixa de 720 px no meio da janela.
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final abas = Recursos.biblioteca ? 3 : 2;
        return DefaultTabController(
          animationDuration: duracaoDoMovimento(context, 220),
          length: abas,
          initialIndex: widget.abaInicial.index.clamp(0, abas - 1),
          child: Scaffold(
            appBar: TabernaculoAppBar(
              title: const Text('Buscar'),
              // Rolável: com três abas, "Devocionais" não cabe na sua parte
              // de um celular estreito, e a aba fixa corta o rótulo.
              bottom: TabBar(
                isScrollable: true,
                tabAlignment: TabAlignment.center,
                tabs: [
                  const Tab(text: 'Bíblia'),
                  const Tab(text: 'Devocionais'),
                  if (Recursos.biblioteca) const Tab(text: 'Biblioteca'),
                ],
              ),
            ),
            body: TabernaculoLarguraDeLeitura(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(TabernaculoEspacamento.sp16),
                    child: TabernaculoBusca(
                      controller: _controller.controle,
                      autofocus: focarABusca(
                        web: kIsWeb,
                        peloTeclado: widget.peloTeclado,
                        modo: FocusManager.instance.highlightMode,
                      ),
                      hintText: 'Palavra, expressão ou referência',
                      // Além de atualizar o botão de limpar, dispara a busca
                      // automaticamente um instante depois que a digitação parar.
                      onChanged: (_) => _controller.aoDigitar(context),
                      aoBuscar: () => _controller.buscar(context),
                      aoLimpar: _controller.limpar,
                    ),
                  ),
                  Expanded(
                    child: TabBarView(
                      children: [
                        TabernaculoAbaBiblia(
                          termoBuscado: _controller.termoBuscado,
                          referencia: _controller.referencia,
                          achados: _controller.achados,
                          buscando: _controller.buscando,
                          erro: _controller.erro,
                          aoTentarDeNovo: () => _controller.buscar(context),
                        ),
                        TabernaculoAbaDevocionais(
                          termoBuscado: _controller.termoBuscado,
                          achados: _controller.achadosDevocionais,
                          buscando: _controller.buscandoDevocionais,
                          erro: _controller.erroDevocionais,
                          aoTentarDeNovo: () => _controller.buscar(context),
                        ),
                        if (Recursos.biblioteca)
                          TabernaculoAbaDaBiblioteca(
                            termoBuscado: _controller.termoBuscado,
                            achados: _controller.achadosDaBiblioteca,
                            buscando: _controller.buscandoNaBiblioteca,
                            erro: _controller.erroDaBiblioteca,
                            aoTentarDeNovo: () => _controller.buscar(context),
                            aoAparecer: _controller.mostrarBiblioteca,
                            aoSair: _controller.esconderBiblioteca,
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Realça as ocorrências do termo, comparando sem acento para que buscar
/// "coracao" destaque "coração" no texto original. Compartilhada pelos dois
/// tipos de resultado, Bíblia e devocionais.
TextSpan destacar(String texto, String termo, TextTheme tema, ColorScheme cor) {
  final base = tema.bodyMedium?.copyWith(height: 1.5);
  final forte = base?.copyWith(color: cor.secondary).comPeso(FontWeight.w700);
  final textoSemAcento = Conteudo.normalizar(texto);
  final expressao = Conteudo.regexDePalavra(Conteudo.normalizar(termo));

  final pedacos = <TextSpan>[];
  var cursor = 0;
  for (final acerto in expressao.allMatches(textoSemAcento)) {
    if (acerto.start > cursor) {
      pedacos.add(
        TextSpan(text: texto.substring(cursor, acerto.start), style: base),
      );
    }
    pedacos.add(
      TextSpan(text: texto.substring(acerto.start, acerto.end), style: forte),
    );
    cursor = acerto.end;
  }
  if (cursor < texto.length) {
    pedacos.add(TextSpan(text: texto.substring(cursor), style: base));
  }
  return TextSpan(children: pedacos);
}
