import 'package:material_ui/material_ui.dart';

import '../dados/citacoes_da_biblioteca.dart';
import '../dados/modelos.dart';
import '../estilo/espacamento.dart';

/// A remissão de uma resposta do chat a um livro da Biblioteca, já quebrada
/// em pedaços para a tela desenhar: o texto corrido e cada menção resolvida
/// contra o catálogo.
///
/// O marcador chega do modelo como `[[O Consolador dos Aflitos]]` e é
/// reescrito por `resolverCitacoesDaBiblioteca` para
/// `[[o_consolador_dos_aflitos#4]]`. A tela não mostra o marcador: mostra
/// "capítulo 4 de O Consolador dos Aflitos", com o número que o aplicativo
/// escolheu lendo o livro, nunca um número inventado pelo modelo.
sealed class PedacoDaResposta {
  const PedacoDaResposta();
}

final class TextoDaResposta extends PedacoDaResposta {
  const TextoDaResposta(this.texto);

  final String texto;
}

final class CitacaoDaBiblioteca extends PedacoDaResposta {
  const CitacaoDaBiblioteca(this.obra, this.capitulo);

  final ObraDaBiblioteca obra;

  /// Capítulo a partir de 1, ou `null` quando a remissão é ao livro inteiro.
  final int? capitulo;
}

/// Separa o texto da resposta nas menções que o catálogo reconhece. Título
/// desconhecido vira texto comum: melhor uma frase sem link do que uma frase
/// quebrada ou um link para lugar nenhum.
List<PedacoDaResposta> pedacosDaResposta(String texto) {
  final pedacos = <PedacoDaResposta>[];
  var cursor = 0;
  for (final achado in marcadorDaCitacao.allMatches(texto)) {
    if (achado.start > cursor) {
      pedacos.add(TextoDaResposta(texto.substring(cursor, achado.start)));
    }
    final conteudo = achado.group(1)!;
    final partes = conteudo.split('#');
    final obra = obraDoMarcador(partes.first);
    final numero = partes.length > 1 ? int.tryParse(partes[1].trim()) : null;
    if (obra == null) {
      pedacos.add(TextoDaResposta(partes.first.trim()));
    } else {
      // O total só é conhecido nos livros que o declararam; sem ele, o número
      // vale, e o leitor avisa se o capítulo não existir.
      final total = obra.totalDeCapitulos;
      final valido =
          numero != null && numero > 0 && (total == 0 || numero <= total);
      pedacos.add(CitacaoDaBiblioteca(obra, valido ? numero : null));
    }
    cursor = achado.end;
  }
  if (cursor < texto.length) {
    pedacos.add(TextoDaResposta(texto.substring(cursor)));
  }
  return pedacos;
}

/// Os spans de [pedacosDaResposta] para um `Text.rich` dentro de uma
/// `SelectionArea`: o texto selecionável continua selecionável, e a menção é
/// um alvo de toque próprio, com rótulo para o leitor de tela.
///
/// O link cobre só "capítulo N", e o título do livro vem num span comum
/// depois: um WidgetSpan não quebra linha, e o título inteiro dentro dele
/// estouraria a largura em celular estreito. A frase lê "no capítulo 4 de O
/// Consolador dos Aflitos" por inteiro.
List<InlineSpan> spansDaResposta(
  List<PedacoDaResposta> pedacos, {
  required TextStyle? estiloDoLink,
  void Function(ObraDaBiblioteca obra, int capitulo)? aoAbrir,
}) {
  final spans = <InlineSpan>[];
  for (final pedaco in pedacos) {
    switch (pedaco) {
      case TextoDaResposta(:final texto):
        spans.add(TextSpan(text: texto));
      case CitacaoDaBiblioteca(:final obra, :final capitulo):
        if (capitulo == null) {
          // Sem capítulo certo, a remissão ainda diz de que livro se trata,
          // mas não promete um link que não existe.
          spans.add(TextSpan(text: 'livro ${obra.titulo}'));
          break;
        }
        final abrir = aoAbrir;
        if (abrir == null) {
          spans.add(TextSpan(text: 'capítulo $capitulo'));
        } else {
          spans.add(
            WidgetSpan(
              alignment: PlaceholderAlignment.baseline,
              baseline: TextBaseline.alphabetic,
              child: _MencaoDaBiblioteca(
                obra: obra,
                capitulo: capitulo,
                estilo: estiloDoLink,
                aoAbrir: () => abrir(obra, capitulo),
              ),
            ),
          );
        }
        spans.add(TextSpan(text: ' de ${obra.titulo}'));
    }
  }
  return spans;
}

/// A menção tocável. Sublinhada para não depender só da cor para parecer
/// clicável, e com padding vertical que leva o alvo aos 48 dp mínimos, como a
/// referência da epígrafe em `citacao.dart`.
class _MencaoDaBiblioteca extends StatelessWidget {
  const _MencaoDaBiblioteca({
    required this.obra,
    required this.capitulo,
    required this.estilo,
    required this.aoAbrir,
  });

  final ObraDaBiblioteca obra;
  final int capitulo;
  final TextStyle? estilo;
  final VoidCallback aoAbrir;

  @override
  Widget build(BuildContext context) {
    // Nó próprio (`container`): dentro do WidgetSpan, sem ele o botão fundia
    // no texto do parágrafo e o leitor de tela anunciava a resposta inteira
    // como um botão só.
    return Semantics(
      container: true,
      button: true,
      label: 'Abrir o capítulo $capitulo de ${obra.titulo} na Biblioteca',
      child: Material(
        // A caixa de citação desenha um fundo opaco por cima do Material do
        // Scaffold: sem este, o ripple e o realce de foco da web ficavam
        // escondidos atrás do pergaminho.
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(4),
          onTap: aoAbrir,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              vertical: TabernaculoEspacamento.sp14,
            ),
            child: ExcludeSemantics(
              child: Text(
                'capítulo $capitulo',
                style: estilo?.copyWith(decoration: TextDecoration.underline),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
