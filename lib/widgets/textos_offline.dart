import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../dados/textos_offline.dart';
import '../estilo/espacamento.dart';
import '../funcoes/aviso.dart';
import 'botao.dart';
import 'progresso_fino.dart';
import 'movimento.dart';

/// A seção "Textos offline" da folha de ajustes, só na web: mostra que a
/// Bíblia e os devocionais já ficam guardados sozinhos e oferece baixar os
/// comentários e os livros. Some onde não há o que guardar (ver
/// [TextosOffline.suportado]).
class TabernaculoTextosOffline extends StatelessWidget {
  const TabernaculoTextosOffline({super.key, required this.textos});

  final TextosOffline textos;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: textos,
    builder: (context, _) =>
        textos.suportado ? _secao(context) : const SizedBox.shrink(),
  );

  Widget _secao(BuildContext context) {
    final tema = Theme.of(context);
    return Theme(
      data: tema.copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        expansionAnimationStyle: estiloDoMovimento(context),
        leading: FaIcon(
          FontAwesomeIcons.bookOpen,
          color: tema.colorScheme.primary,
          size: 18,
        ),
        title: const Text('Textos offline'),
        subtitle: Text(
          'Baixe para ler sem internet',
          style: tema.textTheme.bodySmall,
        ),
        children: [
          ListTile(
            title: const Text('Bíblia, introduções e devocionais'),
            subtitle: Text(
              textos.baseGuardada
                  ? 'Guardados neste navegador'
                  : 'Baixam sozinhos quando há internet',
            ),
          ),
          ListTile(
            title: const Text('Comentários e livros da Biblioteca'),
            subtitle: _situacao(),
          ),
          // Embaixo, e não no trailing: com a fonte grande, o botão ao lado
          // espremia o título até quebrar as palavras.
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: TabernaculoEspacamento.sp16,
            ),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: _acao(context),
            ),
          ),
          if (textos.falhou)
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: TabernaculoEspacamento.sp20,
              ),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  'O download parou. Confira a internet e o espaço livre no '
                  'aparelho.',
                  style: TextStyle(color: tema.colorScheme.error),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _situacao() {
    if (textos.baixando) {
      return TabernaculoProgressoFino(
        valor: textos.progresso,
        rotulo: 'Baixando comentários e livros',
      );
    }
    if (textos.tudoGuardado) {
      return Semantics(
        liveRegion: true,
        child: const Text('Guardados neste navegador'),
      );
    }
    final mb = (textos.bytesQueFaltam / (1024 * 1024)).ceil();
    return Text('${textos.temAPedido ? 'Faltam' : 'Ocupam'} $mb MB');
  }

  /// Um botão só que muda de rótulo: trocar de tipo de botão tirava dele o foco
  /// do teclado no meio do download.
  Widget _acao(BuildContext context) {
    final (rotulo, acao) = textos.baixando
        ? ('Parar', textos.parar)
        : textos.tudoGuardado
        ? ('Apagar', () => _apagar(context))
        : (textos.temAPedido ? 'Continuar' : 'Baixar', textos.baixarTudo);
    return TabernaculoBotaoSecundario(
      onPressed: acao,
      child: Text(
        rotulo,
        semanticsLabel: switch (rotulo) {
          'Parar' => 'Parar de baixar comentários e livros',
          'Continuar' => 'Continuar a baixar comentários e livros',
          _ => '$rotulo comentários e livros',
        },
      ),
    );
  }

  Future<void> _apagar(BuildContext context) async {
    final confirmou = await confirmar(
      context,
      titulo: 'Apagar os comentários e livros?',
      conteudo:
          'Eles saem deste navegador e voltam a abrir só com internet. Dá '
          'para baixar de novo depois.',
      rotuloDaAcao: 'Apagar',
    );
    if (confirmou) await textos.apagar();
  }
}
