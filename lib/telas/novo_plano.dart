import 'package:material_ui/material_ui.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../controladores/novo_plano_controlador.dart';
import '../dados/estado.dart';
import '../dados/nuvem.dart';
import '../dados/planos.dart';
import '../estilo/espacamento.dart';
import '../widgets/widgets.dart';

/// Formulário de um novo plano de leitura: nome opcional, um ou mais livros
/// e em quantos dias. Monta o plano na hora ([montarPlanoDeLeitura]) e mostra
/// uma prévia dos primeiros dias, para quem cria ver o resultado antes de
/// confirmar.
class TelaNovoPlano extends StatefulWidget {
  const TelaNovoPlano({
    super.key,
    required this.estado,
    this.origem = OrigemDoPlano.biblia,
  });

  final Estado estado;
  final OrigemDoPlano origem;

  @override
  State<TelaNovoPlano> createState() => _TelaNovoPlanoState();
}

class _TelaNovoPlanoState extends State<TelaNovoPlano> {
  late final _controller = NovoPlanoControlador(
    estado: widget.estado,
    origem: widget.origem,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Os planos são da conta: sem ela, o convite ocupa o lugar do formulário
    // (a rota também abre pela barra de endereço ou por favorito).
    return ListenableBuilder(
      listenable: Nuvem.instancia,
      builder: (context, _) {
        if (Nuvem.instancia.logado) return _formulario(context);
        return Scaffold(
          appBar: TabernaculoAppBar(title: Text(_tituloDaTela)),
          body: Nuvem.instancia.carregandoConta
              ? const TabernaculoVerificandoConta()
              : const TabernaculoCartaoDeEntrar(
                  titulo: 'Entre para criar seus planos',
                  descricao:
                      'Os planos de leitura ficam guardados na sua conta.',
                ),
        );
      },
    );
  }

  String get _tituloDaTela => widget.origem == OrigemDoPlano.biblioteca
      ? 'Novo plano da Biblioteca'
      : 'Novo plano de leitura';

  Widget _formulario(BuildContext context) {
    final tema = Theme.of(context).textTheme;

    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final livros = _controller.livros;
        final dias = int.tryParse(_controller.dias.text) ?? 0;
        final previa = _controller.previa;
        final totalDeCapitulos = _controller.totalDeCapitulos;

        return Scaffold(
          appBar: TabernaculoAppBar(title: Text(_tituloDaTela)),
          body: TabernaculoLarguraDeLeitura(
            child: Form(
              key: _controller.form,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  TabernaculoEspacamento.sp16,
                  TabernaculoEspacamento.sp12,
                  TabernaculoEspacamento.sp16,
                  TabernaculoEspacamento.sp32,
                ),
                children: [
                  TextFormField(
                    controller: _controller.titulo,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: 'Nome do plano (opcional)',
                      hintText: livros.isEmpty
                          ? widget.origem == OrigemDoPlano.biblioteca
                                ? 'Ex.: Ler os sermões'
                                : 'Ex.: Ler os Evangelhos'
                          : tituloDePlanoDoUsuario(
                              livros,
                              dias,
                              origem: widget.origem,
                            ),
                    ),
                  ),
                  const SizedBox(height: TabernaculoEspacamento.sp20),
                  Text('Quais livros?', style: tema.titleMedium),
                  const SizedBox(height: TabernaculoEspacamento.sp8),
                  TabernaculoBotaoSecundario.icon(
                    onPressed: () => _controller.escolherLivros(context),
                    icon: const FaIcon(FontAwesomeIcons.book),
                    label: Text(
                      livros.isEmpty
                          ? 'Escolher livros'
                          : livros.length == 1
                          ? '1 livro escolhido'
                          : '${livros.length} livros escolhidos',
                    ),
                  ),
                  if (livros.isNotEmpty) ...[
                    const SizedBox(height: TabernaculoEspacamento.sp10),
                    TabernaculoLivrosEscolhidos(
                      livros: livros,
                      origem: widget.origem,
                      aoRemover: _controller.removerLivro,
                      aoReordenar: _controller.reordenarLivros,
                      aoRestaurar: _controller.restaurarLivros,
                    ),
                  ],
                  const SizedBox(height: TabernaculoEspacamento.sp20),
                  TextFormField(
                    controller: _controller.dias,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => _controller.diasAlterados(),
                    validator: _controller.validarDias,
                    // O texto de ajuda já mostra o teto de capítulos enquanto
                    // digita; sem isto, o erro só aparecia ao tocar "Criar
                    // plano", mesmo com o valor inválido visível há tempo.
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    // O rótulo mora no campo, e não num título solto acima:
                    // só assim o leitor de tela anuncia o que se digita ali.
                    decoration: InputDecoration(
                      labelText: 'Em quantos dias?',
                      helperText: totalDeCapitulos == 0
                          ? 'Escolha os livros para ver o tamanho do plano'
                          : 'O plano terá $totalDeCapitulos '
                                '${totalDeCapitulos == 1 ? 'capítulo' : 'capítulos'}',
                    ),
                  ),
                  if (widget.origem == OrigemDoPlano.biblia) ...[
                    const SizedBox(height: TabernaculoEspacamento.sp20),
                    TabernaculoOpcaoDeDevocionais(
                      incluir: _controller.incluirDevocionais,
                      antes: _controller.devocionalAntes,
                      aoMudarIncluir: _controller.definirIncluirDevocionais,
                      aoMudarOrdem: _controller.definirDevocionalAntes,
                    ),
                  ],
                  if (previa.isNotEmpty) ...[
                    const SizedBox(height: TabernaculoEspacamento.sp20),
                    TabernaculoCartao(
                      titulo: 'Prévia',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (final dia in previa.take(5))
                            Padding(
                              padding: const EdgeInsets.only(
                                bottom: TabernaculoEspacamento.sp4,
                              ),
                              child: Text(
                                'Dia ${dia.numero} · ${dia.rotulo}',
                                style: tema.bodySmall,
                              ),
                            ),
                          if (previa.length > 5)
                            Text(
                              previa.length == 6
                                  ? '… e mais 1 dia'
                                  : '… e mais ${previa.length - 5} dias',
                              style: tema.bodySmall?.copyWith(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: TabernaculoEspacamento.sp24),
                  TabernaculoBotaoPrimario.icon(
                    onPressed: () => _controller.criar(context),
                    icon: const FaIcon(FontAwesomeIcons.check),
                    label: const Text('Criar plano'),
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

/// Seletor de livros com busca: a lista do canon com uma caixa de marcar
/// para cada livro, e dois atalhos antes dela para marcar o Antigo ou o Novo
/// Testamento inteiros de uma vez. Devolve os slugs escolhidos, ou nulo se
/// cancelado.
///
/// Quem já estava escolhido mantém a ordem que tinha (a ordem de leitura que
/// quem cria ajusta depois); livro novo entra no fim, em ordem canônica.
///
/// Dialog e não bottom sheet: são 66 livros, e a busca + a lista rolável
/// precisam da janela inteira no celular.
Future<List<String>?> mostrarSeletorDeLivros(
  BuildContext context, {
  required List<String> jaEscolhidos,
  OrigemDoPlano origem = OrigemDoPlano.biblia,
}) => showDialog<List<String>>(
  context: context,
  animationStyle: estiloDoMovimento(context),
  builder: (_) => TabernaculoSeletorDeLivrosDoPlano(
    jaEscolhidos: jaEscolhidos,
    origem: origem,
  ),
);
