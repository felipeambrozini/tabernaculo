import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../dados/canon.dart';
import '../dados/modelos.dart';
import '../estilo/espacamento.dart';
import '../estilo/tema.dart';
import '../funcoes/abrir_na_biblia.dart';
import '../funcoes/aviso.dart';
import '../funcoes/capa_biblia.dart';
import '../funcoes/cartao_imagem.dart';
import '../funcoes/citacao.dart';
import '../funcoes/datas.dart';
import 'widgets.dart';

/// Uma leitura de *O Intérprete*: título, passagens, o texto bíblico e os
/// comentários de Spurgeon entre os versículos.
class TabernaculoCartaoDoInterprete extends StatelessWidget {
  const TabernaculoCartaoDoInterprete({
    super.key,
    required this.leitura,
    required this.nomeDaLeitura,
    required this.data,
    required this.vozChave,
    required this.link,
  });

  static const capa = 'assets/imagens/capa_o_interprete.webp';

  final LeituraDoInterprete leitura;

  /// "O Intérprete, manhã": abre o texto de Compartilhar.
  final String nomeDaLeitura;
  final DateTime data;
  final String vozChave;
  final String link;

  @override
  Widget build(BuildContext context) {
    final cor = Theme.of(context).colorScheme;
    final tema = Theme.of(context).textTheme;
    final passagens = leitura.passagens;
    // Uma linha por passagem, cada uma abrindo a Bíblia, como na epígrafe dos
    // outros devocionais.
    final spans = spansDeCitacao(
      Devocional(
        referencia: passagens.first,
        texto: '',
        outrosVersiculos: [for (final p in passagens.skip(1)) (p, '')],
      ),
      estiloCitacao: null,
      estiloReferencia: tema.titleSmall?.copyWith(color: cor.secondary),
      aoAbrirReferencia: (livro, capitulo, deVersiculo, ateVersiculo) =>
          abrirNaBiblia(
            context,
            livro.slug,
            capitulo,
            destacar: (deVersiculo, ateVersiculo),
          ),
    );
    return TabernaculoCartao(
      padding: const EdgeInsets.all(TabernaculoEspacamento.sp20),
      child: _comSelecao(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: Image.asset(
                    capa,
                    height: alturaCapa(context, 130),
                    cacheWidth: larguraDeDecodificacao(
                      context,
                      alturaCapa(context, 130) * 0.75,
                    ),
                    fit: BoxFit.cover,
                    excludeFromSemantics: true,
                  ),
                ),
                const SizedBox(width: TabernaculoEspacamento.sp14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                        header: true,
                        container: true,
                        child: Text(leitura.titulo, style: tema.headlineMedium),
                      ),
                      Text.rich(TextSpan(children: spans)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: TabernaculoEspacamento.sp14),
            const TabernaculoFilete(),
            const SizedBox(height: TabernaculoEspacamento.sp14),
            Row(
              children: [
                Flexible(
                  child: TabernaculoBotaoDeVoz(
                    chave: vozChave,
                    referencia: nomeDaLeitura,
                  ),
                ),
              ],
            ),
            const SizedBox(height: TabernaculoEspacamento.sp14),
            ..._blocos(context),
            const TabernaculoAssinaturaDeSpurgeon(),
            const SizedBox(height: TabernaculoEspacamento.sp8),
            Align(
              alignment: Alignment.centerRight,
              child: TabernaculoBotaoTerciario.icon(
                onPressed: () => _compartilhar(context),
                icon: const FaIcon(
                  FontAwesomeIcons.arrowUpFromBracket,
                  size: 16,
                ),
                label: const Text('Compartilhar'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Os blocos, com o nome do capítulo antes do primeiro versículo de cada um:
  /// a leitura passa de um livro a outro, e o número sozinho não diz de onde é.
  List<Widget> _blocos(BuildContext context) {
    final cor = Theme.of(context).colorScheme;
    final tema = Theme.of(context).textTheme;
    final escritura = tema.bodyLarge?.copyWith(height: 1.7);
    final filhos = <Widget>[];
    (String, int)? aberto;
    for (final bloco in leitura.blocos) {
      final versiculo = bloco.versiculo;
      if (versiculo != null && (versiculo.$1, versiculo.$2) != aberto) {
        aberto = (versiculo.$1, versiculo.$2);
        filhos.add(
          Padding(
            padding: const EdgeInsets.symmetric(
              vertical: TabernaculoEspacamento.sp8,
            ),
            child: Semantics(
              header: true,
              container: true,
              child: Text(
                '${nomeNaReferencia(versiculo.$1)} ${versiculo.$2}',
                style: tema.titleSmall?.copyWith(color: cor.primary),
              ),
            ),
          ),
        );
      }
      filhos.add(
        Padding(
          padding: const EdgeInsets.only(bottom: TabernaculoEspacamento.sp12),
          child: bloco.ehComentario
              ? Semantics(
                  container: true,
                  label: 'Comentário de Spurgeon',
                  child: TabernaculoCaixaDeCitacao(
                    comFundo: false,
                    expandir: true,
                    padding: const EdgeInsets.only(
                      left: TabernaculoEspacamento.sp12,
                    ),
                    // O verso citado vem em estrofe, como no `Devocional.texto`.
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: TabernaculoEspacamento.sp12,
                      children: [
                        for (final trecho in bloco.texto.split('\n\n'))
                          Text(
                            trecho,
                            textAlign: trecho.contains('\n')
                                ? TextAlign.center
                                : null,
                            style: tema.bodyMedium?.copyWith(
                              height: 1.6,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                      ],
                    ),
                  ),
                )
              // Nó próprio também: fundidos ao cartão, os versículos saíam todos
              // juntos no leitor de tela, longe do comentário de cada um.
              : Semantics(
                  container: true,
                  child: Text.rich(
                    TextSpan(
                      children: [
                        if (versiculo != null)
                          TextSpan(
                            text: '${versiculo.$3} ',
                            style: tema.labelMedium
                                ?.copyWith(color: cor.primary)
                                .comPeso(FontWeight.w700),
                          ),
                        TextSpan(text: bloco.texto, style: escritura),
                      ],
                    ),
                  ),
                ),
        ),
      );
    }
    return filhos;
  }

  /// Selecionável também na web, ao contrário do cartão de *Manhã e Noite*:
  /// lá o toque no texto abre a folha com o Copiar, e aqui não há folha.
  Widget _comSelecao(Widget filho) => TabernaculoAreaDeSelecaoComCompartilhar(
    referencia: '$nomeDaLeitura, ${dataLonga(data)}',
    link: link,
    child: filho,
  );

  /// Vai o título, as passagens e o link, sem o texto: a leitura inteira
  /// passa de mil palavras e não cabe numa mensagem.
  Future<void> _compartilhar(BuildContext context) async {
    final mensageiro = ScaffoldMessenger.of(context);
    try {
      await compartilharCartao(
        texto: '"${leitura.titulo}"',
        referencia: '$nomeDaLeitura, ${dataLonga(data)}',
        link: link,
        textoParaAcompanhar: [
          '$nomeDaLeitura\n${dataLonga(data)}',
          '${leitura.titulo}\n${leitura.referencia}',
          link,
        ].join('\n\n'),
      );
    } catch (_) {
      mostrarErroNo(mensageiro, 'Não foi possível compartilhar');
    }
  }
}
