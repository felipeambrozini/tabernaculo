import 'package:material_ui/material_ui.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';

import '../controladores/notas_controlador.dart';
import '../dados/config_admin.dart';
import '../dados/conteudo.dart';
import '../dados/estado.dart';
import '../dados/recursos.dart';
import '../dados/temas_da_biblioteca.dart';
import '../dados/planos.dart';
import '../estilo/espacamento.dart';
import '../funcoes/compartilhar_biblioteca.dart';
import '../widgets/widgets.dart';
import 'busca.dart';

/// A aba Biblioteca: a estante com os livros de Spurgeon que o app traz,
/// com a busca no texto e o filtro por tema na barra de cima, a busca no topo da lista e a entrada
/// da linha do tempo, e os planos de leitura próprios.
class TelaBiblioteca extends StatefulWidget {
  const TelaBiblioteca({super.key});

  @override
  State<TelaBiblioteca> createState() => _TelaBibliotecaState();
}

class _TelaBibliotecaState extends State<TelaBiblioteca> {
  TemaDaBiblioteca? _tema;

  /// O texto da busca na estante: filtra a lista de livros enquanto se digita,
  /// junto do tema escolhido.
  final _busca = TextEditingController();

  String get _termo => _busca.text.trim();

  /// Se a aba estava à frente no `didChangeDependencies` anterior: o shell
  /// mantém a aba viva (Offstage + TickerMode), e a volta para a Biblioteca
  /// precisa começar sem filtro, como uma abertura nova.
  bool _ativaAnterior = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // O go_router desliga o TickerMode da aba escondida e liga ao voltar;
    // a troca de aba acorda este método.
    final ativa = TickerMode.valuesOf(context).enabled;
    if (ativa && !_ativaAnterior) _limparFiltros();
    _ativaAnterior = ativa;
  }

  void _limparFiltros() {
    _tema = null;
    _busca.clear();
  }

  @override
  void dispose() {
    _busca.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final estado = EscopoDoEstado.de(context);
    final tema = _tema;
    final termo = _termo;
    // A busca procura no título sem acento e sem caixa, como a dos livros da
    // Bíblia, e dentro do tema escolhido.
    final alvo = Conteudo.normalizar(termo);
    final doTema = obrasDoTema(tema);
    final obras = [
      for (final obra in doTema)
        if (alvo.isEmpty || Conteudo.normalizar(obra.titulo).contains(alvo))
          obra,
    ];
    final semResultados = obras.isEmpty && termo.isNotEmpty;
    // A primeira linha da lista diz o tema escolhido; na estante inteira, sem
    // busca, é a entrada da linha do tempo.
    final comLinhaDoTempo = tema == null && termo.isEmpty;
    final cabeca = tema != null || comLinhaDoTempo ? 1 : 0;

    return ListenableBuilder(
      listenable: ConfigAdmin.instancia,
      builder: (context, _) => DefaultTabController(
        length: 2,
        animationDuration: duracaoDoMovimento(context, 220),
        child: Scaffold(
          appBar: TabernaculoAppBar(
            esconderAoRolar: true,
            // Com conta são quatro ações, e num celular estreito o título não
            // cabe inteiro: encolhe, como o do Devocional.
            title: const FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Text('Biblioteca'),
            ),
            actions: [
              if (Recursos.biblioteca) ...[
                // Procura no texto dos livros; o campo da estante, no título.
                TabernaculoBotaoDeBusca(
                  aoBuscar: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          const TelaBusca(abaInicial: AbaDaBusca.biblioteca),
                    ),
                  ),
                ),
                TabernaculoBotaoDeTema(
                  tema: tema,
                  aoEscolher: (t) => setState(() => _tema = t),
                ),
              ],
              const TabernaculoBotaoDeNotas(origem: OrigemDasNotas.biblioteca),
              TabernaculoBotaoDeAjustes(estado: estado),
            ],
            bottom: Recursos.biblioteca
                ? const TabBar(
                    tabs: [
                      Tab(text: 'Livros'),
                      Tab(text: 'Meus planos'),
                    ],
                  )
                : null,
          ),
          body: TabernaculoBarrasAoRolar(
            child: !Recursos.biblioteca
                ? const TabernaculoAvisoVazio(
                    icone: FontAwesomeIcons.bookBookmark,
                    titulo: 'Biblioteca desativada',
                    detalhe: 'A Biblioteca está desativada temporariamente',
                  )
                : TabBarView(
                    children: [
                      TabernaculoLarguraDeLeitura(
                        child: Column(
                          children: [
                            // A busca fica logo acima da estante, junto do
                            // tema da barra: a lista se refaz a cada letra
                            // digitada.
                            Padding(
                              padding: const EdgeInsets.fromLTRB(
                                TabernaculoEspacamento.sp16,
                                TabernaculoEspacamento.sp12,
                                TabernaculoEspacamento.sp16,
                                TabernaculoEspacamento.sp4,
                              ),
                              child: TabernaculoBusca(
                                controller: _busca,
                                hintText: 'Buscar livro',
                                onChanged: (_) => setState(() {}),
                                aoLimpar: () {
                                  _busca.clear();
                                  setState(() {});
                                },
                              ),
                            ),
                            Expanded(
                              // A estante que zera na busca (e a que volta)
                              // troca com fade; digitar com resultados não
                              // refaz a lista nem repete a cascata.
                              child: TabernaculoTroca(
                                milissegundos: 180,
                                child: ListView.separated(
                                  key: ValueKey(
                                    semResultados
                                        ? 'estante-vazia'
                                        : 'estante-lista',
                                  ),
                                  padding: const EdgeInsets.fromLTRB(
                                    TabernaculoEspacamento.sp16,
                                    TabernaculoEspacamento.sp8,
                                    TabernaculoEspacamento.sp16,
                                    TabernaculoEspacamento.sp32,
                                  ),
                                  itemCount:
                                      obras.length +
                                      cabeca +
                                      (semResultados ? 1 : 0),
                                  separatorBuilder: (_, _) => const SizedBox(
                                    height: TabernaculoEspacamento.sp12,
                                  ),
                                  itemBuilder: (context, indice) {
                                    if (comLinhaDoTempo && indice == 0) {
                                      return TabernaculoEntrada(
                                        chaveDeEntrada:
                                            'biblioteca-linha-do-tempo',
                                        indice: 0,
                                        child: TabernaculoCartaoDaLinhaDoTempo(
                                          aoAbrir: () => context.push(
                                            '/biblioteca/linha-do-tempo',
                                          ),
                                        ),
                                      );
                                    }
                                    if (tema != null && indice == 0) {
                                      return TabernaculoTemaEscolhido(
                                        tema: tema,
                                        // O total do tema, não o que sobrou da
                                        // busca: a linha é uma região viva, e a
                                        // contagem filtrada a faria reanunciar a
                                        // cada tecla digitada.
                                        quantos: doTema.length,
                                        aoVerTodos: () =>
                                            setState(() => _tema = null),
                                      );
                                    }
                                    if (semResultados && indice == cabeca) {
                                      // A busca que zera a estante precisa ser
                                      // ouvida por quem digita, mas o rótulo é
                                      // fixo: com o termo dentro dele, a região
                                      // viva repetiria a frase a cada letra.
                                      return Semantics(
                                        liveRegion: true,
                                        label: 'Nenhum livro encontrado',
                                        excludeSemantics: true,
                                        child: Text(
                                          tema == null
                                              ? 'Nenhum livro com "$termo"'
                                              : 'Nenhum livro com "$termo" em '
                                                    '${tema.nome}',
                                          style: Theme.of(
                                            context,
                                          ).textTheme.bodyMedium,
                                        ),
                                      );
                                    }
                                    final posicao = indice - cabeca;
                                    final obra = obras[posicao];
                                    // Cascata só na primeira aparição de cada
                                    // cartão, com o atraso limitado à primeira
                                    // tela: voltar, rolar, filtrar e buscar
                                    // não repetem.
                                    return TabernaculoEntrada(
                                      chaveDeEntrada: 'biblioteca-${obra.slug}',
                                      indice: posicao > 6 ? 0 : posicao,
                                      child: TabernaculoCartaoDaObra(
                                        obra: obra,
                                        capaQueVoa: true,
                                        aoAbrir: () => context.push(
                                          '/biblioteca/${obra.slug}',
                                        ),
                                        aoCompartilhar: () =>
                                            compartilharBiblioteca(obra),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const TabernaculoAbaDosMeusPlanos(
                        origem: OrigemDoPlano.biblioteca,
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
