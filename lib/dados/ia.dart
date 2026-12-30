import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:http/http.dart' as http;

import 'citacoes_da_biblioteca.dart';
import 'leituras_da_conversa.dart';
import 'modelos.dart';
import 'personas.dart';
import 'registro.dart';

/// Cliente das Conversas, pelo proxy em Cloud Function
/// (`functions/src/proxy_conversas.ts`).
///
/// A chave da Gemini, paga por uso, mora só no servidor, como segredo: ela
/// já foi embutida no build por plataforma, e quem a extraísse chamava a API
/// direto, sem conta, sem App Check e sem a cota da mensagem grátis. Aqui
/// vão o token da conta e o do App Check; o servidor confere os dois, o
/// interruptor, quem conversa sem limite e a cota, fixa modelo e teto de
/// tokens da persona, chama a Gemini e devolve o streaming como veio. A
/// leitura em voz alta não usa chave nem TTS: os áudios são MP3 pré-gerados
/// (ver `lib/dados/voz.dart`).
///
/// A URL é a da Function direto, não um rewrite do Hosting, para o
/// streaming chegar pedaço a pedaço sem buffer no meio.
const _endpointDoProxy =
    'https://us-central1-devocional-15815.cloudfunctions.net/'
    'conversarComPersona';

/// Cliente compartilhado do app. Um cliente por chamada deixaria uma conexão
/// aberta a cada mensagem do chat; os testes injetam o próprio cliente falso.
final _clientePadrao = http.Client();

/// Quantas falas do histórico vão ao modelo: conversa longa não pode crescer o
/// custo e a latência de cada pergunta sem limite.
const _maxFalasDeHistorico = 20;

const _avisoDeRespostaCortada =
    '\n\n(Resposta cortada pelo limite de tamanho. Peça para continuar.)';

const _mensagemDePerguntaBloqueada =
    'A pergunta não pôde ser respondida pela inteligência artificial. '
    'Tente reformulá-la com outras palavras.';

/// Falha na conversa com a Gemini, já traduzida para o que o usuário deve ler.
///
/// Quem chama (a tela do chat) mostra [mensagem] num balão de erro com botão
/// de tentar de novo; nada disto é persistido no histórico.
class IaExcecao implements Exception {
  const IaExcecao(this.mensagem);

  final String mensagem;

  @override
  String toString() => mensagem;
}

/// Fala com a persona e devolve a resposta.
///
/// [historico] é o que o [Estado] já guardou, [pergunta] a mensagem nova. O
/// histórico vai ao modelo limitado às últimas [_maxFalasDeHistorico] falas, com
/// o papel mapeado para o vocabulário do Gemini ("user"/"model"), e a pergunta
/// fecha como última fala do usuário, que é o formato que a API exige.
///
/// [cliente] existe só para os testes injetarem um HTTP falso; quem chama de
/// verdade usa o cliente global do pacote `http`. [carregarLeituras], pelo
/// mesmo motivo, troca as leituras do dia (que vêm dos assets) por um texto
/// fixo no teste. [aoReceber] recebe o texto acumulado a cada pedaço do
/// streaming, para a tela mostrar a resposta conforme ela é gerada; o retorno
/// continua sendo a resposta inteira, já resolvida.
Future<String> perguntar({
  required Persona persona,
  required List<Mensagem> historico,
  required String pergunta,
  http.Client? cliente,
  Future<String?> Function(String pergunta, DateTime agora) carregarLeituras =
      leiturasDaConversa,
  void Function(String parcial)? aoReceber,
}) async {
  final agora = DateTime.now();
  final leituras = await carregarLeituras(pergunta, agora);
  final conteudos = <Map<String, dynamic>>[];
  var ultimoPapel = '';
  for (final mensagem in _recentes(historico)) {
    // Fala vazia guardada (resposta que caiu antes do primeiro pedaço)
    // derrubaria o pedido inteiro na validação do proxy.
    if (mensagem.texto.trim().isEmpty) continue;
    final papel = mensagem.doUsuario ? 'user' : 'model';
    if (papel == ultimoPapel) continue;
    // A API exige que a conversa comece no usuário.
    if (conteudos.isEmpty && papel != 'user') continue;
    conteudos.add({
      'role': papel,
      'parts': [
        {
          // A resposta guardada traz o marcador já resolvido
          // (`[[slug#4]]`); ao modelo ele volta como o título, para não
          // aprender a copiar número de capítulo.
          'text': papel == 'model'
              ? semMarcadoresDeCitacao(mensagem.texto)
              : mensagem.texto,
        },
      ],
    });
    ultimoPapel = papel;
  }
  // A API não aceita duas falas seguidas do mesmo papel, nem uma conversa que
  // não termine no usuário. Quando o histórico já termina no usuário (a
  // pergunta anterior que falhou), a nova pergunta entra junta na mesma fala.
  if (ultimoPapel == 'user') {
    final ultimo = conteudos.last['parts'] as List;
    ultimo[0] = {'text': '${(ultimo[0] as Map)['text']}\n\n$pergunta'};
  } else {
    conteudos.add({
      'role': 'user',
      'parts': [
        {'text': pergunta},
      ],
    });
  }

  final requisicao = http.Request('POST', Uri.parse(_endpointDoProxy));
  // Conta e App Check provam quem pede; sem os dois o proxy recusa. A
  // chave da Gemini não sai do servidor.
  requisicao.headers.addAll({
    ...await _cabecalhosDeAcesso(),
    'content-type': 'application/json',
  });
  requisicao.body = json.encode({
    'persona': persona.id,
    'systemInstruction': {
      'parts': [
        {'text': instrucaoDoSistema(persona, agora, leituras: leituras)},
      ],
    },
    'contents': conteudos,
  });

  final http.StreamedResponse resposta;
  try {
    // Folga para a resposta longa do Felipe (sermão, pacote de cortes): com
    // teto de 16 mil tokens, 90 s cortava a geração no meio. O prazo vale
    // para abrir a conexão e, depois, para cada pedaço: um fluxo que para
    // de entregar por 180 s é conexão caída, não geração lenta.
    resposta = await (cliente ?? _clientePadrao)
        .send(requisicao)
        .timeout(const Duration(seconds: 180));
  } catch (erro, pilha) {
    Registro.erro('Ia.responder', erro, pilha);
    throw const IaExcecao(
      'Não foi possível falar agora. Verifique se há conexão e tente de novo.',
    );
  }

  if (resposta.statusCode != 200) {
    final corpo = await resposta.stream.bytesToString();
    Registro.erro('Ia.responder', 'HTTP ${resposta.statusCode}: $corpo');
    throw IaExcecao(_mensagemDeErro(resposta.statusCode));
  }

  final texto = await _lerFluxo(resposta.stream, aoReceber);
  return _respostaDaPersona(persona, texto, pergunta);
}

/// Os cabeçalhos que o proxy exige: token da conta logada e token do App
/// Check. Sem Firebase (teste com HTTP falso) não há o que mandar. Sem
/// conta, a conversa nem deveria ter aberto: o erro é o de conexão de
/// sempre, para a tela oferecer tentar de novo depois de entrar. App Check
/// que falha não derruba aqui: o pedido segue e o proxy recusa, com a mesma
/// mensagem genérica.
Future<Map<String, String>> _cabecalhosDeAcesso() async {
  if (Firebase.apps.isEmpty) return const {};
  final usuario = FirebaseAuth.instance.currentUser;
  final tokenDaConta = await usuario?.getIdToken();
  if (tokenDaConta == null || tokenDaConta.isEmpty) {
    throw const IaExcecao(
      'Não foi possível falar agora. Verifique se há conexão e tente de novo.',
    );
  }
  String? tokenAppCheck;
  try {
    tokenAppCheck = await FirebaseAppCheck.instance.getToken().timeout(
      const Duration(seconds: 10),
      onTimeout: () => null,
    );
  } catch (erro, pilha) {
    Registro.esperado('Ia.appCheck', erro, pilha);
  }
  return {
    'authorization': 'Bearer $tokenDaConta',
    if (tokenAppCheck != null && tokenAppCheck.isNotEmpty)
      'x-firebase-appcheck': tokenAppCheck,
  };
}

/// Lê o fluxo SSE que o proxy repassa da Gemini (`data: {json}` por pedaço, texto incremental)
/// e devolve a resposta inteira. Cada pedaço acumulado vai para [aoReceber].
///
/// Um corpo sem `data:` (proxy que juntou a resposta, teste com JSON único)
/// é lido como a resposta de sempre, num pedaço só. Se a conexão cair no
/// meio, o que já chegou fica na tela por [aoReceber] e o erro é o de
/// conexão de sempre, para a tela oferecer tentar de novo.
Future<String> _lerFluxo(
  Stream<List<int>> fluxo,
  void Function(String parcial)? aoReceber,
) async {
  final acumulado = StringBuffer();
  String? motivoDoFim;
  var viuPeco = false;
  try {
    await for (final linha
        in fluxo
            .timeout(const Duration(seconds: 180))
            .transform(utf8.decoder)
            .transform(const LineSplitter())) {
      final limpa = linha.trim();
      if (limpa.isEmpty) continue;
      final dados = limpa.startsWith('data:')
          ? limpa.substring(5).trim()
          : limpa;
      if (dados == '[DONE]') continue;
      final Map corpo;
      try {
        corpo = json.decode(dados) as Map;
      } catch (erro, pilha) {
        // 200 com corpo ilegível (HTML de proxy, resposta truncada): a mesma
        // mensagem do serviço fora do ar, não uma exceção sem tratamento.
        Registro.erro('Ia.responder', erro, pilha);
        throw const IaExcecao(
          'A inteligência artificial não respondeu agora. Tente de novo em '
          'instantes.',
        );
      }
      viuPeco = true;
      final (pedaco, motivo) = _pedacoDaResposta(corpo);
      if (motivo != null) motivoDoFim = motivo;
      if (pedaco.isNotEmpty) {
        acumulado.write(pedaco);
        aoReceber?.call(acumulado.toString());
      }
    }
  } on IaExcecao {
    rethrow;
  } catch (erro, pilha) {
    Registro.erro('Ia.responder', erro, pilha);
    throw const IaExcecao(
      'Não foi possível falar agora. Verifique se há conexão e tente de novo.',
    );
  }
  if (!viuPeco || acumulado.toString().trim().isEmpty) {
    throw motivoDoFim != null && _motivosDeBloqueio.contains(motivoDoFim)
        ? const IaExcecao(_mensagemDePerguntaBloqueada)
        : const IaExcecao('A resposta veio vazia. Tente de novo.');
  }
  final texto = acumulado.toString().trim();
  return motivoDoFim == 'MAX_TOKENS' ? '$texto$_avisoDeRespostaCortada' : texto;
}

/// O pedaço de texto e o motivo do fim de um evento do fluxo. Bloqueio de
/// segurança vira mensagem própria: reenviar a mesma pergunta não adianta, é
/// preciso reformulá-la.
(String, String?) _pedacoDaResposta(Map corpo) {
  final bloqueio = (corpo['promptFeedback'] as Map?)?['blockReason'];
  if (bloqueio != null) throw const IaExcecao(_mensagemDePerguntaBloqueada);
  final candidatos = corpo['candidates'];
  final primeiro = candidatos is List && candidatos.isNotEmpty
      ? candidatos.first
      : null;
  final motivo = primeiro is Map ? primeiro['finishReason'] : null;
  final conteudo = primeiro is Map ? primeiro['content'] : null;
  final partes = conteudo is Map ? conteudo['parts'] : null;
  final texto = StringBuffer();
  if (partes is List) {
    for (final parte in partes) {
      // Parte de pensamento (`thought: true`) não é a resposta.
      if (parte is Map && parte['thought'] != true) {
        final pedaco = parte['text'];
        if (pedaco is String) texto.write(pedaco);
      }
    }
  }
  return (texto.toString(), motivo is String ? motivo : null);
}

/// O texto da resposta pronto para o histórico: o marcador do modelo é
/// trocado pelo livro e capítulo quando a persona remete à Biblioteca. Sem
/// marcador, o texto volta como veio; a falha de resolução não derruba o
/// turno (ver `resolverCitacoesDaBiblioteca`).
Future<String> _respostaDaPersona(
  Persona persona,
  String texto,
  String pergunta,
) => persona.remeteABiblioteca
    ? resolverCitacoesDaBiblioteca(texto, pergunta)
    : Future.value(texto);

List<Mensagem> _recentes(List<Mensagem> historico) =>
    historico.length <= _maxFalasDeHistorico
    ? historico
    : historico.sublist(historico.length - _maxFalasDeHistorico);

const _motivosDeBloqueio = {
  'SAFETY',
  'PROHIBITED_CONTENT',
  'BLOCKLIST',
  'SPII',
  'RECITATION',
  'IMAGE_SAFETY',
};

/// 429 é o teto de cota do projeto, que zera sozinho em até um dia. 403 é outra
/// coisa: a chave sem permissão para o modelo (não se resolve sozinho, e sem
/// isso o usuário achava que era o mesmo limite e ficava esperando à toa). Os
/// outros códigos são serviço fora do ar. Não se envia o corpo da API ao
/// usuário: é inglês técnico que não ajuda ninguém; fica no registro.
String _mensagemDeErro(int statusCode) {
  if (statusCode == 429) {
    return 'O limite de uso da inteligência artificial foi atingido. '
        'Espere um pouco e tente de novo.';
  }
  if (statusCode == 403) {
    return 'A inteligência artificial recusou o pedido (chave sem permissão '
        'para este modelo). Isto não se resolve sozinho: avise quem mantém '
        'o app.';
  }
  return 'A inteligência artificial não respondeu agora. Tente de novo em '
      'instantes.';
}

/// Identificador único de mensagem, para a fusão com a nuvem não duplicar.
String novoIdDeMensagem() {
  final agora = DateTime.now().millisecondsSinceEpoch;
  return '$agora-${Random().nextInt(0x7FFFFFFF)}';
}
