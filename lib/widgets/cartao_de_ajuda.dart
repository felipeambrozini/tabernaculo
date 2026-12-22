import 'package:material_ui/material_ui.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';

import '../dados/estado.dart';
import '../dados/nuvem.dart';
import '../estilo/espacamento.dart';
import '../funcoes/abrir_na_biblia.dart';
import '../funcoes/linhas_de_ajuda.dart';
import 'botao.dart';
import 'cartao.dart';

/// Primeira visita: três linhas essenciais e nada mais, para a ajuda não
/// competir com a leitura que abre a tela. A lista completa continua em Sobre
/// ("Ver tudo"), junto com as fontes e a privacidade; o botão "Entendi" some
/// com o cartão para sempre (ver `Estado.ajudaDispensada`).
class TabernaculoCartaoDeAjuda extends StatelessWidget {
  static const _oQueE =
      'Aqui você lê a Bíblia, em tradução própria da King James 1611, e os '
      'devocionais e livros de Charles Spurgeon. Há uma leitura para cada dia '
      'do ano, e tudo é gratuito.';

  const TabernaculoCartaoDeAjuda({super.key, required this.estado});

  final Estado estado;

  @override
  Widget build(BuildContext context) {
    final cor = Theme.of(context).colorScheme;
    final tema = Theme.of(context).textTheme;
    return TabernaculoCartao(
      titulo: 'Como usar',
      acessorio: FaIcon(
        FontAwesomeIcons.bookOpenReader,
        color: cor.primary,
        size: 20,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Primeiro o que o app é, para quem chega por um link sem saber;
          // depois só as duas linhas que valem para a primeira visita.
          for (final linha in [_oQueE, ...linhasDeAjuda.take(2)]) ...[
            Text(linha, style: tema.bodyMedium),
            const SizedBox(height: TabernaculoEspacamento.sp6),
          ],
          if (!Nuvem.instancia.logado) ...[
            const SizedBox(height: TabernaculoEspacamento.sp2),
            Semantics(
              hint: 'Abre o Evangelho de João, capítulo 1',
              child: TabernaculoBotaoSecundario(
                onPressed: () => _abrirJoao1(context),
                child: const Text('Começar por João 1'),
              ),
            ),
          ],
          const SizedBox(height: TabernaculoEspacamento.sp2),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: TabernaculoEspacamento.sp8,
            children: [
              TabernaculoBotaoTerciario(
                onPressed: () => context.push('/sobre'),
                child: const Text('Ver tudo'),
              ),
              TabernaculoBotaoTerciario(
                onPressed: () => estado.dispensarAjuda(),
                child: const Text('Entendi'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _abrirJoao1(BuildContext context) {
    abrirNaBiblia(context, 'joao', 1, destacar: (1, 18));
  }
}
