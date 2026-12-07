import 'package:material_ui/material_ui.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';

import '../controladores/notas_controlador.dart';
import '../dados/config_admin.dart';
import '../dados/estado.dart';
import '../dados/recursos.dart';
import '../dados/temas_da_biblioteca.dart';
import '../dados/planos.dart';
import '../estilo/espacamento.dart';
import '../funcoes/compartilhar_biblioteca.dart';
import '../widgets/widgets.dart';

/// A aba Biblioteca: a estante com os livros de Spurgeon que o app traz,
/// com o filtro por tema na barra de cima, e os planos de leitura próprios.
class TelaBiblioteca extends StatefulWidget {
  const TelaBiblioteca({super.key});

  @override
  State<TelaBiblioteca> createState() => _TelaBibliotecaState();
}

class _TelaBibliotecaState extends State<TelaBiblioteca> {
  TemaDaBiblioteca? _tema;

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
    if (ativa && !_ativaAnterior) _tema = null;
    _ativaAnterior = ativa;
  }

  @override
  Widget build(BuildContext context) {
    final estado = EscopoDoEstado.de(context);
    final tema = _tema;
    final obras = obrasDoTema(tema);
    // Com um tema escolhido, a primeira linha da lista diz qual é.
    final cabeca = tema == null ? 0 : 1;

    return ListenableBuilder(
      listenable: ConfigAdmin.instancia,
      builder: (context, _) => DefaultTabController(
        length: 2,
        child: Scaffold(
          appBar: TabernaculoAppBar(
            title: const Text('Biblioteca'),
            actions: [
              if (Recursos.biblioteca)
                TabernaculoBotaoDeTema(
                  tema: tema,
                  aoEscolher: (t) => setState(() => _tema = t),
                ),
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
          body: !Recursos.biblioteca
              ? const TabernaculoAvisoVazio(
                  icone: FontAwesomeIcons.bookBookmark,
                  titulo: 'Biblioteca desativada',
                  detalhe: 'A Biblioteca está desativada temporariamente',
                )
              : TabBarView(
                  children: [
                    TabernaculoLarguraDeLeitura(
                      child: ListView.separated(
                        padding: const EdgeInsets.fromLTRB(
                          TabernaculoEspacamento.sp16,
                          TabernaculoEspacamento.sp8,
                          TabernaculoEspacamento.sp16,
                          TabernaculoEspacamento.sp32,
                        ),
                        itemCount: obras.length + cabeca,
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: TabernaculoEspacamento.sp12),
                        itemBuilder: (context, indice) {
                          if (tema != null && indice == 0) {
                            return TabernaculoTemaEscolhido(
                              tema: tema,
                              quantos: obras.length,
                              aoVerTodos: () => setState(() => _tema = null),
                            );
                          }
                          final obra = obras[indice - cabeca];
                          return TabernaculoCartaoDaObra(
                            obra: obra,
                            aoAbrir: () =>
                                context.push('/biblioteca/${obra.slug}'),
                            aoCompartilhar: () => compartilharBiblioteca(obra),
                          );
                        },
                      ),
                    ),
                    const TabernaculoAbaDosMeusPlanos(
                      origem: OrigemDoPlano.biblioteca,
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
