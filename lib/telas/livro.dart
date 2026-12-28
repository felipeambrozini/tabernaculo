import 'package:material_ui/material_ui.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../controladores/notas_controlador.dart';
import '../dados/biblioteca.dart';
import '../dados/estado.dart';
import '../dados/modelos.dart';
import '../dados/recursos.dart';
import '../estilo/espacamento.dart';
import '../widgets/widgets.dart';

/// O sumário de um livro: os capítulos, o que já foi lido e o botão de
/// continuar de onde parou.
class TelaDoLivro extends StatefulWidget {
  const TelaDoLivro({super.key, required this.slug});

  final String slug;

  @override
  State<TelaDoLivro> createState() => _TelaDoLivroState();
}

class _TelaDoLivroState extends State<TelaDoLivro> {
  /// A chave do carregamento muda a cada "Tentar de novo" para o
  /// [TabernaculoCarregaUmaVez] refazer o future em vez de reusar a falha.
  var _tentativa = 0;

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

    return Scaffold(
      appBar: TabernaculoAppBar(
        esconderAoRolar: true,
        title: Text(
          obra?.titulo ?? 'Biblioteca',
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          const TabernaculoBotaoDeNotas(origem: OrigemDasNotas.biblioteca),
          TabernaculoBotaoDeAjustes(estado: estado),
        ],
      ),
      body: TabernaculoBarrasAoRolar(
        child: obra == null
            ? const TabernaculoAvisoVazio(
                icone: FontAwesomeIcons.book,
                titulo: 'Livro não encontrado',
                detalhe: 'Este livro não está na biblioteca',
              )
            : TabernaculoLarguraDeLeitura(
                child: TabernaculoCarregaUmaVez<List<CapituloDoLivro>?>(
                  chave: '${widget.slug}/$_tentativa',
                  carregar: () => Biblioteca.instancia.capitulos(widget.slug),
                  construir: (context, snap) {
                    if (snap.connectionState != ConnectionState.done) {
                      // Enquanto baixa, a capa já está no lugar (é para ela
                      // que o Hero da estante voa), com a candeia e o
                      // esqueleto do sumário. Em cache nasce pronto, sem
                      // passar por aqui.
                      return ListView(
                        padding: const EdgeInsets.fromLTRB(
                          TabernaculoEspacamento.sp32,
                          TabernaculoEspacamento.sp24,
                          TabernaculoEspacamento.sp32,
                          TabernaculoEspacamento.sp32,
                        ),
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ExcludeSemantics(
                                child: TabernaculoCapaDeObra(
                                  titulo: obra.titulo,
                                  capa: obra.capa,
                                  tagHero: 'capa-${obra.slug}',
                                ),
                              ),
                              const SizedBox(
                                width: TabernaculoEspacamento.sp14,
                              ),
                              const Expanded(
                                child: TabernaculoEsqueleto(linhas: 3),
                              ),
                            ],
                          ),
                          const SizedBox(height: TabernaculoEspacamento.sp24),
                          const Center(child: TabernaculoCandeia()),
                          const SizedBox(height: TabernaculoEspacamento.sp24),
                          const TabernaculoEsqueleto(linhas: 5),
                        ],
                      );
                    }
                    final capitulos = snap.data;
                    if (capitulos == null || capitulos.isEmpty) {
                      return TabernaculoAvisoDeErro(
                        aoTentarDeNovo: _tentarDeNovo,
                        // O _en é arquivo local fora do git: num build
                        // anterior à entrada dele, ou publicado, o asset
                        // não existe e não é a conexão. Asset novo só
                        // entra reiniciando o app por completo, hot reload
                        // não basta.
                        detalhe: obra.textoEmIngles
                            ? 'O texto em inglês é local e não está neste '
                                  'build. Reinicie o app por completo para '
                                  'ele entrar'
                            : 'Verifique a conexão e tente de novo',
                      );
                    }
                    return TabernaculoSumarioDoLivro(
                      obra: obra,
                      capitulos: capitulos,
                    );
                  },
                ),
              ),
      ),
    );
  }
}
