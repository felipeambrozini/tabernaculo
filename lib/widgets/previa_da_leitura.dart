import 'package:material_ui/material_ui.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';

import '../controladores/devocional_controlador.dart';
import '../dados/conteudo.dart';
import '../dados/modelos.dart';
import '../estilo/espacamento.dart';
import '../funcoes/abrir_na_biblia.dart';
import '../funcoes/citacao.dart';
import '../telas/devocional.dart';
import 'aviso_vazio.dart';
import 'botao.dart';
import 'cartao.dart';
import 'carrega_uma_vez.dart';
import 'com_fade_ao_fim.dart';
import 'filete.dart';
import 'moldura.dart';
import 'movimento.dart';

/// "Ler tudo" leva à aba Devocional, na leitura e no dia da prévia, em vez
/// de empilhar uma segunda tela de devocional por cima da Hoje: a barra de
/// baixo passa a marcar a aba certa e a URL diz a leitura, com o bloco de
/// [livro] já aberto. Sem go_router (o cartão testado sozinho), o push direto
/// de antes.
void abrirLeituraDoDevocional(
  BuildContext context,
  Leitura leitura,
  DateTime data, {
  required LivroDoDevocional livro,
}) {
  final roteador = GoRouter.maybeOf(context);
  if (roteador != null) {
    final shell = StatefulNavigationShell.maybeOf(context)?.widget;
    roteador.go(
      DevocionalControlador.caminhoDaLeitura(leitura, data, livro: livro),
    );
    // O `go` troca de aba sem passar pela barra de baixo: o foco ficaria no
    // "Ler tudo", agora escondido na Hoje (ver `focarAba`).
    final aba =
        shell?.route.branches.indexWhere(
          (ramo) => ramo.routes.any(
            (rota) => rota is GoRoute && rota.path == '/devocional',
          ),
        ) ??
        -1;
    if (shell != null && aba >= 0) focarAba(shell, aba);
    return;
  }
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => TelaDevocional(
        dataInicial: data,
        leituraInicial: leitura,
        livroInicial: livro,
      ),
    ),
  );
}

/// Prévia de uma das três leituras do dia, com atalho para a tela inteira.
///
/// Serve às três porque só o que muda é de onde o texto vem e se há título e
/// versículo em destaque: Promessas de Deus tem os dois, Manhã e Noite não.
///
/// [destaque] marca a leitura do período da hora (a "de agora"): é a que
/// ganha o filete dourado embaixo do título, dizendo que uma leitura começa
/// ali. As outras leituras do dia mantêm o mesmo cartão, só sem o filete.
class TabernaculoPreviaDaLeitura extends StatefulWidget {
  const TabernaculoPreviaDaLeitura({
    super.key,
    required this.data,
    required this.leitura,
    this.destaque = false,
  });

  final DateTime data;
  final Leitura leitura;
  final bool destaque;

  @override
  State<TabernaculoPreviaDaLeitura> createState() => _PreviaDaLeituraState();
}

class _PreviaDaLeituraState extends State<TabernaculoPreviaDaLeitura> {
  /// Muda a chave do carregamento para refazer o pedido que falhou.
  int _tentativa = 0;

  void _tentarDeNovo() {
    Conteudo.instancia.esquecerFalhas();
    setState(() => _tentativa++);
  }

  DateTime get data => widget.data;
  Leitura get leitura => widget.leitura;
  String get _titulo => leitura.tituloCompleto;

  Future<Devocional?> _futuro() {
    final periodo = leitura.periodo;
    return periodo == null
        ? Conteudo.instancia.promessa(data)
        : Conteudo.instancia.devocional(data, periodo);
  }

  /// Cartão de uma linha só, para quando ainda não há texto para mostrar.
  Widget _aviso(BuildContext context, Widget conteudo) => TabernaculoCartao(
    titulo: _titulo,
    acessorio: FaIcon(
      leitura.icone,
      color: Theme.of(context).colorScheme.primary,
      size: 20,
    ),
    child: conteudo,
  );

  @override
  Widget build(BuildContext context) {
    final cor = Theme.of(context).colorScheme;
    final tema = Theme.of(context).textTheme;
    return TabernaculoHoverMetal(
      child: TabernaculoCarregaUmaVez<Devocional?>(
        chave: '${leitura.name}/${Conteudo.chaveDoDia(data)}/$_tentativa',
        carregar: _futuro,
        construir: (context, snap) {
          // A ordem importa: `snap.data` é nulo enquanto carrega, e só depois
          // de `done` é que nulo significa anomalia. Com os corpora completos
          // (366/366 verificados nos testes), erro de carga e entrada ausente
          // dizem a mesma coisa: conteúdo que devia estar ali não veio.
          // Espera, erro e conteúdo trocam com fade e altura animada.
          Widget comAltura(String estadoDoCartao, Widget filho) =>
              TabernaculoAltura(
                milissegundos: 250,
                alinhamento: Alignment.topCenter,
                child: KeyedSubtree(
                  key: ValueKey(estadoDoCartao),
                  child: filho,
                ),
              );
          if (snap.connectionState != ConnectionState.done) {
            return comAltura(
              'espera',
              _aviso(context, const Text('Carregando...')),
            );
          }
          final dev = snap.data;
          if (snap.hasError || dev == null) {
            return comAltura(
              'erro',
              _aviso(
                context,
                TabernaculoFalhaNoCartao(
                  mensagem: 'Não foi possível carregar esta leitura',
                  aoTentarDeNovo: _tentarDeNovo,
                ),
              ),
            );
          }

          final spans = spansDeCitacao(
            dev,
            estiloCitacao: tema.bodyMedium?.copyWith(
              height: 1.6,
              fontStyle: FontStyle.italic,
              color: cor.secondary,
            ),
            estiloReferencia: tema.titleSmall?.copyWith(color: cor.secondary),
            // A prévia segue o cartão do devocional: a referência da epígrafe
            // abre a Bíblia no versículo citado.
            aoAbrirReferencia: (livro, capitulo, deVersiculo, ateVersiculo) =>
                abrirNaBiblia(
                  context,
                  livro.slug,
                  capitulo,
                  destacar: (deVersiculo, ateVersiculo),
                ),
          );
          return comAltura(
            'pronto',
            TabernaculoCartao(
              titulo: _titulo,
              acessorio: FaIcon(leitura.icone, color: cor.primary, size: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // O filete sob o título é a gramática da leitura que começa
                  // ali, a mesma da capa do devocional: a prévia de agora tem o
                  // mesmo gesto de chamada da leitura em si.
                  if (widget.destaque) ...[
                    const TabernaculoFilete(),
                    const SizedBox(height: TabernaculoEspacamento.sp12),
                  ],
                  if (dev.titulo.isNotEmpty)
                    Text(
                      dev.titulo,
                      style: tema.titleMedium?.copyWith(color: cor.primary),
                    ),
                  const SizedBox(height: TabernaculoEspacamento.sp8),
                  // A citação vem antes do nome do livro, e o nome do livro fica
                  // ao lado do fim da citação, não numa linha própria embaixo.
                  // Mais de uma linha no raro dia com mais de um versículo-base.
                  if (spans.isNotEmpty) ...[
                    Text.rich(TextSpan(children: spans)),
                    const SizedBox(height: TabernaculoEspacamento.sp8),
                  ],
                  // O corte em 5 linhas precisa ler como corte, não como fim do
                  // texto: a prévia desvanece a última linha quando o texto
                  // realmente não cabe.
                  TabernaculoComFadeAoFim(
                    texto: dev.textoCorrido,
                    estilo: tema.bodyMedium?.copyWith(height: 1.6),
                  ),
                  const SizedBox(height: TabernaculoEspacamento.sp10),
                  Align(
                    alignment: Alignment.centerRight,
                    // "Ler tudo" é TextButton em todo lugar (ação quieta, ver
                    // DESIGN.md); esta prévia usava OutlinedButton e a mesma
                    // ação tinha dois controles na mesma tela.
                    child: TabernaculoBotaoTerciario.icon(
                      onPressed: () => abrirLeituraDoDevocional(
                        context,
                        leitura,
                        data,
                        livro: LivroDoDevocional.manhaENoite,
                      ),
                      icon: const FaIcon(FontAwesomeIcons.arrowRight, size: 16),
                      label: const Text('Ler tudo'),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
