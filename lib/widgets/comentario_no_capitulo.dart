import 'package:material_ui/material_ui.dart';

import '../estilo/espacamento.dart';
import 'botao_de_voz.dart';
import 'caixa_de_citacao.dart';

/// O comentário de Spurgeon abaixo de um versículo, em corpo menor e com o
/// fio do metal à esquerda (como a caixa de citação). Some sem rastro quando
/// o versículo não tem comentário ([texto] nulo); quem decide se o recurso
/// está ligado é o [TabernaculoComentariosDoCapitulo].
///
/// Com [chaveDeVoz], o player vem antes do texto: nesse modo o capítulo é o
/// único lugar do comentário, e a folha do versículo não repete nem o texto
/// nem o botão.
class TabernaculoComentarioNoCapitulo extends StatelessWidget {
  const TabernaculoComentarioNoCapitulo({
    super.key,
    required this.texto,
    this.chaveDeVoz,
    this.referencia,
  });

  final String? texto;

  /// Chave do áudio deste comentário. Nula onde o player não deve aparecer.
  final String? chaveDeVoz;

  /// A referência do versículo ("João 3:16"), usada no aviso do fim da
  /// leitura e no rótulo do player, que precisa distinguir um versículo dos
  /// outros quando há um botão abaixo de cada comentário.
  final String? referencia;

  @override
  Widget build(BuildContext context) {
    final comentario = texto;
    if (comentario == null) return const SizedBox.shrink();
    final cor = Theme.of(context).colorScheme;
    // container: o leitor de tela anuncia que o trecho é de Spurgeon, e não
    // da Escritura, em vez de fundi-lo ao versículo.
    final citacao = Semantics(
      container: true,
      label: 'Comentário no estilo de Spurgeon',
      child: TabernaculoCaixaDeCitacao(
        comFundo: false,
        expandir: true,
        padding: const EdgeInsets.only(left: TabernaculoEspacamento.sp12),
        child: Text(
          comentario,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: cor.onSurfaceVariant,
            height: 1.5,
          ),
        ),
      ),
    );
    final chave = chaveDeVoz;
    if (chave == null) {
      return Padding(
        padding: const EdgeInsets.only(top: TabernaculoEspacamento.sp8),
        child: citacao,
      );
    }
    return Padding(
      padding: const EdgeInsets.only(top: TabernaculoEspacamento.sp8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TabernaculoBotaoDeVoz(
            chave: chave,
            referencia: referencia == null ? null : '$referencia, comentário',
            oQueOuvir: 'o comentário',
            rotuloSemantico: referencia == null
                ? 'Ouvir o comentário na voz de Spurgeon'
                : 'Ouvir o comentário de $referencia na voz de Spurgeon',
            // Sem rede, um aviso por versículo se repetiria dezenas de vezes
            // no meio da leitura. Aqui o botão simplesmente não aparece.
            mostrarSemRede: false,
          ),
          const SizedBox(height: TabernaculoEspacamento.sp8),
          citacao,
        ],
      ),
    );
  }
}
