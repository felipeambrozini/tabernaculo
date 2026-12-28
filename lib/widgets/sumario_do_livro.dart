import 'package:material_ui/material_ui.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';

import '../dados/audio_offline.dart';
import '../dados/estado.dart';
import '../dados/modelos.dart';
import '../dados/nuvem.dart';
import '../dados/texto_base.dart';
import '../estilo/espacamento.dart';
import '../funcoes/compartilhar_biblioteca.dart';
import '../funcoes/terminar_leitura.dart';
import 'baixar_livro.dart';
import 'botao.dart';
import 'cartao_da_obra.dart';
import 'filtro_por_livro_da_biblia.dart';
import 'linha_do_capitulo.dart';
import 'movimento.dart';

/// O corpo do sumário de um livro: o cartão da obra, o botão de começar ou
/// continuar a leitura e a lista de capítulos.
class TabernaculoSumarioDoLivro extends StatefulWidget {
  const TabernaculoSumarioDoLivro({
    super.key,
    required this.obra,
    required this.capitulos,
  });

  final ObraDaBiblioteca obra;
  final List<CapituloDoLivro> capitulos;

  @override
  State<TabernaculoSumarioDoLivro> createState() => _SumarioDoLivroState();
}

class _SumarioDoLivroState extends State<TabernaculoSumarioDoLivro> {
  ObraDaBiblioteca get obra => widget.obra;
  List<CapituloDoLivro> get capitulos => widget.capitulos;

  /// Muda só quando a leitura termina aqui, para a celebração curta do
  /// metal disparar uma vez. Abrir o sumário já concluído não celebra.
  Object? _celebracao;

  /// Slug do livro da Bíblia filtrado no sumário de um livro de sermões, ou
  /// `null` para todos. Mora no estado: abrir um capítulo e voltar mantém o
  /// filtro, como a pessoa deixou.
  String? _livroFiltrado;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Nuvem.instancia,
      builder: (context, _) => _corpo(context),
    );
  }

  Widget _corpo(BuildContext context) {
    final estado = EscopoDoEstado.de(context);
    final leitura = estado.leituraDeLivros;
    // O progresso só existe com conta: sem ela, o livro abre sempre no começo
    // e nada do que ficou gravado antes aparece.
    final logado = Nuvem.instancia.logado;
    final posicao = logado ? leitura.posicaoDe(obra.slug) : null;
    final capituloAtual = (posicao?.capitulo ?? 0).clamp(
      0,
      capitulos.length - 1,
    );
    final emLeitura =
        posicao != null || (logado && leitura.quantosLidos(obra.slug) > 0);

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        TabernaculoEspacamento.sp16,
        TabernaculoEspacamento.sp8,
        TabernaculoEspacamento.sp16,
        TabernaculoEspacamento.sp32,
      ),
      children: [
        TabernaculoCelebracao(
          disparo: _celebracao,
          child: TabernaculoCartaoDaObra(
            obra: obra,
            aoAbrir: null,
            capaQueVoa: true,
            aoCompartilhar: () => compartilharBiblioteca(obra),
          ),
        ),
        const SizedBox(height: TabernaculoEspacamento.sp16),
        // Wrap: em tela estreita ou letra grande, os dois botões descem um
        // para cada linha em vez de estourar.
        // Terminar a leitura recolhe o botão com altura e fade, sem salto.
        TabernaculoAltura(
          milissegundos: 200,
          child: Wrap(
            key: ValueKey('acoes-$emLeitura'),
            spacing: TabernaculoEspacamento.sp8,
            runSpacing: TabernaculoEspacamento.sp8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              TabernaculoBotaoPrimario.icon(
                onPressed: () => context.push(
                  '/biblioteca/${obra.slug}/${capituloAtual + 1}',
                ),
                icon: const FaIcon(FontAwesomeIcons.bookOpenReader, size: 16),
                label: Text(
                  posicao == null ? 'Começar a ler' : 'Continuar de onde parei',
                ),
              ),
              // Terminar sem precisar chegar ao último capítulo: quem já leu o
              // livro em outro lugar, ou quer recomeçar. O mesmo fluxo do botão
              // do último capítulo, com a mesma confirmação.
              if (emLeitura)
                TabernaculoBotaoTerciario.icon(
                  onPressed: () async {
                    // A confirmação mora no fluxo compartilhado; a
                    // celebração só vem depois dela, uma vez.
                    final terminou = await terminarLeituraDoLivro(
                      context,
                      estado,
                      obra,
                    );
                    if (terminou && mounted) {
                      setState(() => _celebracao = Object());
                    }
                  },
                  icon: const FaIcon(FontAwesomeIcons.flagCheckered, size: 16),
                  label: const Text('Terminar a leitura'),
                ),
            ],
          ),
        ),
        // Só aparece quando o áudio do livro já está no Storage.
        TabernaculoBaixarLivro(
          livro: LivroParaBaixar.daBiblioteca(obra, capitulos.length),
        ),
        const SizedBox(height: TabernaculoEspacamento.sp20),
        if (obra.deSermoes) ...[
          TabernaculoFiltroPorLivroDaBiblia(
            contagem: contagemPorLivroDaBiblia(capitulos),
            escolhido: _livroFiltrado,
            aoEscolher: (slug) => setState(() => _livroFiltrado = slug),
          ),
          const SizedBox(height: TabernaculoEspacamento.sp12),
        ],
        // Filtrar troca a lista com fade e deslize curto, como toda troca
        // de conteúdo no mesmo lugar; a chave é o filtro.
        TabernaculoTroca(
          milissegundos: 200,
          child: Column(
            key: ValueKey('capitulos-${_livroFiltrado ?? 'todos'}'),
            children: [
              for (final (indice, capitulo) in capitulos.indexed)
                if (_livroFiltrado == null ||
                    livroDoTextoBase(capitulo)?.slug == _livroFiltrado)
                  TabernaculoLinhaDoCapitulo(
                    numero: indice + 1,
                    titulo: capitulo.titulo,
                    lido: logado && leitura.foiLido(obra.slug, indice),
                    parouAqui: posicao?.capitulo == indice,
                    aoAbrir: () =>
                        context.push('/biblioteca/${obra.slug}/${indice + 1}'),
                  ),
            ],
          ),
        ),
      ],
    );
  }
}
