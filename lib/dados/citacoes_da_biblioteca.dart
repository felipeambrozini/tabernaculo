/// As remissões do chat aos livros da Biblioteca.
///
/// O modelo não conhece os capítulos e inventaria o número se tivesse de
/// escrevê-lo. Ele escreve só o título do livro, entre colchetes duplos,
/// sempre depois de uma preposição:
///
///     Como escrevi no [[O Consolador dos Aflitos]], a dor não é sinal...
///
/// A escolha do capítulo é do aplicativo, e é feita lendo o texto de verdade:
/// conta quantas vezes as palavras da pergunta e da resposta aparecem em cada
/// capítulo do livro citado e fica com o que mais fala do assunto. O marcador
/// volta para o histórico com o capítulo junto,
/// `[[o_consolador_dos_aflitos#4]]`, e a tela do chat o troca por um link (ver
/// `lib/funcoes/citacao_da_biblioteca.dart`).
///
/// A resposta nunca transcreve o livro: o marcador só remete, e o texto que
/// aparece na tela ("capítulo 4 de...") também é escrito aqui, não pelo modelo.
library;

import 'biblioteca.dart';
import 'conteudo.dart';
import 'modelos.dart';
import 'registro.dart';

/// O que o modelo escreve: `[[Título do Livro]]`, ou o marcador já resolvido
/// `[[slug#capitulo]]`.
final marcadorDaCitacao = RegExp(r'\[\[([^\[\]\n]{1,120})\]\]');

/// Quantas ocorrências de uma palavra contam num capítulo. Uma palavra
/// repetida trinta vezes não deve decidir sozinha contra um capítulo que trata
/// do assunto com vocabulário variado.
const _tetoDeOcorrencias = 4;

/// Abaixo disto nenhum capítulo fala do assunto: a remissão fica no livro.
const _pontuacaoMinima = 3;

/// O maior número de palavras da conversa que entra na conta.
const _maximoDeChaves = 24;

/// Troca cada marcador de [resposta] pelo livro (e capítulo) que o assunto
/// indica. Sem marcador, devolve o texto como veio, sem carregar asset nenhum.
///
/// Falha de leitura não derruba o turno: o texto volta com o título do livro no
/// lugar do marcador, sem link, e o erro fica no registro.
Future<String> resolverCitacoesDaBiblioteca(
  String resposta,
  String pergunta,
) async {
  if (!resposta.contains('[[')) return resposta;
  try {
    final chaves = _chavesDoAssunto(
      '$pergunta ${resposta.replaceAll(marcadorDaCitacao, ' ')}',
    );
    final resolvidos = <String, String>{};
    for (final achado in marcadorDaCitacao.allMatches(resposta)) {
      final original = achado.group(0)!;
      if (resolvidos.containsKey(original)) continue;
      resolvidos[original] = await _resolverMarcador(achado.group(1)!, chaves);
    }
    var texto = resposta;
    for (final MapEntry(key: original, value: novo) in resolvidos.entries) {
      texto = texto.replaceAll(original, novo);
    }
    return texto;
  } catch (erro, pilha) {
    Registro.erro('CitacoesDaBiblioteca.resolver', erro, pilha);
    return resposta.replaceAllMapped(
      marcadorDaCitacao,
      (achado) => achado.group(1)!.split('#').first.trim(),
    );
  }
}

/// O livro de um trecho de marcador: o slug (do histórico) ou o título que o
/// modelo copiou da lista do sistema.
ObraDaBiblioteca? obraDoMarcador(String chave) {
  final porSlug = obraPorSlug(chave.trim());
  if (porSlug != null) return porSlug;
  final alvo = _chaveDeComparacao(chave);
  if (alvo.isEmpty) return null;
  for (final obra in obrasDaBiblioteca) {
    final titulo = _chaveDeComparacao(obra.titulo);
    // O modelo pode repetir o subtítulo da lista ("Título: subtítulo") ou
    // acrescentar o autor; o título no começo já identifica o livro.
    if (alvo == titulo || alvo.startsWith('$titulo ')) return obra;
  }
  return null;
}

/// A resposta sem os marcadores resolvidos, para o histórico que volta ao
/// modelo: só o título, nunca o número do capítulo que o aplicativo escolheu.
String semMarcadoresDeCitacao(String texto) =>
    texto.replaceAllMapped(marcadorDaCitacao, (achado) {
      final partes = achado.group(1)!.split('#');
      return obraDoMarcador(partes.first)?.titulo ?? partes.first.trim();
    });

/// Marcador já resolvido ou escrito pelo modelo, pronto para o histórico.
Future<String> _resolverMarcador(String conteudo, List<String> chaves) async {
  final partes = conteudo.split('#');
  final obra = obraDoMarcador(partes.first);
  // Título que não é de nenhum livro da Biblioteca: o texto do marcador fica
  // como palavra comum, sem prometer um link que não existe.
  if (obra == null) return partes.first.trim();
  final informado = partes.length > 1 ? int.tryParse(partes[1].trim()) : null;
  final capitulo = informado != null && informado > 0
      ? informado
      : await _melhorCapitulo(obra.slug, chaves);
  return capitulo == null ? '[[${obra.slug}]]' : '[[${obra.slug}#$capitulo]]';
}

/// O capítulo do livro que mais fala do assunto, a partir de 1, ou `null`
/// quando nenhum fala.
Future<int?> _melhorCapitulo(String slug, List<String> chaves) async {
  if (chaves.isEmpty) return null;
  final capitulos = await Biblioteca.instancia.capitulos(slug);
  if (capitulos == null || capitulos.isEmpty) return null;

  var melhor = 0;
  var melhorPontuacao = 0;
  for (var i = 0; i < capitulos.length; i++) {
    // No dividido o índice só traz o início: o capítulo inteiro vem do
    // arquivo dele, um por vez e sem guardar, como na busca.
    final capitulo = capitulos[i].arquivo == null
        ? capitulos[i]
        : await Biblioteca.instancia.capitulo(slug, i, guardarEmMemoria: false);
    if (capitulo == null) continue;
    final texto = Conteudo.normalizar(
      '${capitulo.titulo} ${capitulo.paragrafos.join(' ')}',
    );
    var pontuacao = 0;
    for (final chave in chaves) {
      final vezes = _ocorrencias(texto, chave);
      if (vezes == 0) continue;
      pontuacao += vezes > _tetoDeOcorrencias ? _tetoDeOcorrencias : vezes;
    }
    if (pontuacao > melhorPontuacao) {
      melhorPontuacao = pontuacao;
      melhor = i + 1;
    }
  }
  return melhorPontuacao >= _pontuacaoMinima ? melhor : null;
}

/// As palavras que identificam o assunto: sem acento, sem caixa, sem as que
/// aparecem em qualquer frase, e reduzidas ao começo (quatro letras) para
/// "ansioso" e "ansiedade" caírem na mesma chave. Quatro, e não cinco, porque
/// o radical português encurta antes disso ("sofrimento" e "sofrer" só
/// compartilham "sofr").
List<String> _chavesDoAssunto(String texto) {
  final chaves = <String>[];
  for (final palavra in Conteudo.normalizar(
    texto,
  ).split(RegExp('[^a-z0-9]+'))) {
    if (palavra.length < 5 || _vazias.contains(palavra)) continue;
    final chave = palavra.substring(0, 4);
    if (chaves.contains(chave)) continue;
    chaves.add(chave);
    if (chaves.length >= _maximoDeChaves) break;
  }
  return chaves;
}

/// Quantas vezes [chave] aparece em [texto]. Contagem simples de trecho, não
/// de palavra inteira: a chave já é um pedaço de palavra de propósito.
int _ocorrencias(String texto, String chave) {
  var total = 0;
  var inicio = 0;
  while (true) {
    final achado = texto.indexOf(chave, inicio);
    if (achado < 0) return total;
    total++;
    inicio = achado + chave.length;
  }
}

String _chaveDeComparacao(String valor) =>
    Conteudo.normalizar(valor).replaceAll(RegExp('[^a-z0-9]+'), ' ').trim();

/// Palavras de ligação e os nomes que aparecem em quase toda página desta
/// biblioteca: não distinguem um capítulo de outro. As de menos de cinco letras
/// já ficam de fora pelo tamanho da chave.
const _vazias = {
  'ainda',
  'alguma',
  'alguns',
  'aquela',
  'aquele',
  'aquilo',
  'assim',
  'bastante',
  'coisa',
  'coisas',
  'como',
  'cristo',
  'deus',
  'depois',
  'desde',
  'dessa',
  'desse',
  'desta',
  'deste',
  'dizer',
  'dizendo',
  'entre',
  'entao',
  'eram',
  'essa',
  'esse',
  'esta',
  'estamos',
  'estao',
  'estava',
  'este',
  'estive',
  'estou',
  'evangelho',
  'falar',
  'falou',
  'fazer',
  'feito',
  'foram',
  'irmao',
  'irmaos',
  'isso',
  'isto',
  'jesus',
  'mesma',
  'mesmo',
  'muita',
  'muitas',
  'muito',
  'muitos',
  'nessa',
  'nesse',
  'nesta',
  'neste',
  'nisso',
  'nossa',
  'nossas',
  'nosso',
  'nossos',
  'nunca',
  'outra',
  'outras',
  'outro',
  'outros',
  'palavra',
  'palavras',
  'para',
  'pela',
  'pelas',
  'pelo',
  'pelos',
  'pode',
  'podem',
  'podia',
  'porque',
  'quando',
  'quanto',
  'sempre',
  'senhor',
  'sendo',
  'serao',
  'seria',
  'sobre',
  'tambem',
  'tenho',
  'tinha',
  'todas',
  'todos',
  'tudo',
  'voce',
  'voces',
};
