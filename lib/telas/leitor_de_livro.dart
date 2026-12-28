import 'package:material_ui/material_ui.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../controladores/notas_controlador.dart';
import '../dados/biblioteca.dart';
import '../dados/estado.dart';
import '../dados/modelos.dart';
import '../dados/recursos.dart';
import '../widgets/widgets.dart';

/// Um capítulo de um livro da biblioteca. [capitulo] vem da URL, a partir de 1.
class TelaLeitorDeLivro extends StatefulWidget {
  const TelaLeitorDeLivro({
    super.key,
    required this.slug,
    required this.capitulo,
    this.consulta = false,
    this.paragrafo,
  });

  final String slug;
  final int capitulo;

  /// Aberto como consulta, por cima de outra tela (chat, Bíblia, busca): não grava
  /// posição, não restaura a fração salva e não marca leitura (ver
  /// `LeitorDeLivroControlador.consulta`).
  final bool consulta;

  /// O parágrafo a mostrar ao abrir, a partir de 1 (o achado da busca).
  final int? paragrafo;

  @override
  State<TelaLeitorDeLivro> createState() => _TelaLeitorDeLivroState();
}

class _TelaLeitorDeLivroState extends State<TelaLeitorDeLivro> {
  /// A chave do carregamento muda a cada "Tentar de novo" para o
  /// [TabernaculoCarregaUmaVez] refazer o future em vez de reusar a falha.
  var _tentativa = 0;

  /// Leva a página que vira de um capítulo para o outro (ver
  /// [TabernaculoCapituloAberto.chaveDaPagina]).
  final _chaveDaPagina = GlobalKey();

  void _tentarDeNovo() {
    Biblioteca.instancia.esquecer(widget.slug);
    setState(() => _tentativa++);
  }

  @override
  Widget build(BuildContext context) {
    // As obras ainda em inglês só abrem atrás da Biblioteca dividida;
    // fora dela a rota direta não as encontra, como a estante de sempre.
    final encontrada = obraParaAbrir(widget.slug);
    final obra =
        encontrada != null &&
            (!encontrada.textoEmIngles || Recursos.bibliotecaDividida)
        ? encontrada
        : null;
    final estado = EscopoDoEstado.de(context);

    Widget aviso(String titulo, [Widget? corpo]) => Scaffold(
      appBar: TabernaculoAppBar(
        title: Text(
          obra?.titulo ?? 'Biblioteca',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        voltarPara: widget.consulta ? '/biblioteca/${widget.slug}' : null,
        actions: [
          const TabernaculoBotaoDeNotas(origem: OrigemDasNotas.biblioteca),
          TabernaculoBotaoDeAjustes(estado: estado),
        ],
      ),
      body:
          corpo ??
          TabernaculoAvisoVazio(icone: FontAwesomeIcons.book, titulo: titulo),
    );

    if (obra == null) return aviso('Livro não encontrado');

    return TabernaculoCarregaUmaVez<List<CapituloDoLivro>?>(
      chave: '${widget.slug}/$_tentativa',
      carregar: () async {
        final capitulos = await Biblioteca.instancia.capitulos(widget.slug);
        if (capitulos == null) return null;
        // Na obra dividida a lista é o índice, só com o início de cada
        // capítulo: o aberto entra inteiro, lido do arquivo dele.
        final inteiro = await Biblioteca.instancia.capitulo(
          widget.slug,
          widget.capitulo - 1,
        );
        if (inteiro == null) return capitulos;
        return [...capitulos]..[widget.capitulo - 1] = inteiro;
      },
      construir: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return aviso('', const Center(child: TabernaculoCandeia()));
        }
        final capitulos = snap.data;
        if (capitulos == null || capitulos.isEmpty) {
          return aviso(
            '',
            TabernaculoAvisoDeErro(
              aoTentarDeNovo: _tentarDeNovo,
              detalhe: obra.textoEmIngles
                  ? 'O texto em inglês é local e não está neste build. '
                        'Reinicie o app por completo para ele entrar'
                  : 'Verifique a conexão e tente de novo',
            ),
          );
        }
        final indice = widget.capitulo - 1;
        if (indice < 0 || indice >= capitulos.length) {
          return aviso('Capítulo não encontrado');
        }
        // A chave leva o capítulo junto: o go_router pode reaproveitar a
        // página ao trocar só o parâmetro, e a rolagem do capítulo anterior
        // não pode sobrar no próximo.
        return TabernaculoCapituloAberto(
          key: ValueKey('${widget.slug}/$indice'),
          chaveDaPagina: _chaveDaPagina,
          estado: estado,
          obra: obra,
          capitulos: capitulos,
          indice: indice,
          consulta: widget.consulta,
          paragrafo: widget.paragrafo,
          // Só o link de consulta chega sozinho na pilha (F5); nele, o voltar
          // sem tela embaixo leva ao sumário do livro.
          voltarPara: widget.consulta ? '/biblioteca/${widget.slug}' : null,
        );
      },
    );
  }
}
