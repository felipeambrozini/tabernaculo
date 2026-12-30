import 'dart:async';
import 'dart:io' show Directory, File;
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/widgets.dart' show WidgetsBinding;
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';

import '../funcoes/movimento.dart';

/// Os sons curtos do app, sintetizados aqui mesmo: o sino de
/// conclusão ao fechar a leitura de um dia do plano, o sinal discreto
/// entre capítulos na reprodução contínua do áudio e o livro fechando
/// ao deslizar para fora do primeiro ou do último capítulo da
/// Biblioteca ou da Bíblia (só nesse caso).
///
/// Não há arquivo de som no repositório nem download: os bytes do WAV
/// nascem da fórmula abaixo (senoides com harmônicos e decaimento de
/// sino), leves para o PWA e iguais em toda plataforma. Na web tocam
/// de uma data URI; fora dela, de um arquivo gravado uma vez na pasta
/// de documentos. O volume é baixo e o som do aparelho manda: nada
/// força a saída por cima do silencioso.
///
/// Com animações reduzidas não toca: é a mesma preferência que para a
/// celebração visual, e quem a liga não quer estímulo a mais. Falha de
/// plataforma de áudio é silêncio, nunca erro na tela: o som é enfeite
/// da ação, não a ação.
abstract final class Sons {
  /// Gancho dos testes: quando posto, recebe o nome do som em vez de
  /// tocar de verdade ('conclusao', 'troca-de-capitulo' ou
  /// 'livro-fechando').
  static void Function(String nome)? aoTocarParaTestes;

  /// Força animações reduzidas nos testes; nulo lê do aparelho.
  static bool? semAnimacoesParaTestes;

  static AudioPlayer? _player;

  static bool get _semAnimacoes =>
      semAnimacoesParaTestes ??
      prefereReduzirMovimento ||
          WidgetsBinding
              .instance
              .platformDispatcher
              .accessibilityFeatures
              .disableAnimations;

  /// O sino curto de conclusão: duas batidas suaves subindo, mi e lá,
  /// com o decaimento longo do sino por baixo do próximo toque.
  static Future<void> conclusao() => _tocar('conclusao', wavDeConclusao());

  /// O sinal discreto da troca de capítulo: uma batida só, mais curta
  /// e mais baixa que o sino, para marcar a virada sem competir com a
  /// narração que vem em seguida.
  static Future<void> trocaDeCapitulo() =>
      _tocar('troca-de-capitulo', wavDeTrocaDeCapitulo());

  /// O livro fechando: o deslize para fora da borda no primeiro ou no
  /// último capítulo da Biblioteca devolve à estante, e em Gênesis 1 ou
  /// Apocalipse 22 devolve à Hoje. Só esse gesto faz este som. Fechar
  /// não é terminar a leitura: nada é concluído.
  static Future<void> livroFechando() =>
      _tocar('livro-fechando', wavDeLivroFechando());

  static Future<void> _tocar(String nome, Uint8List wav) async {
    if (_semAnimacoes) return;
    final gancho = aoTocarParaTestes;
    if (gancho != null) {
      gancho(nome);
      return;
    }
    try {
      final player = _player ??= AudioPlayer();
      await player.stop();
      await player.setVolume(0.35);
      await player.setAudioSource(
        kIsWeb
            ? AudioSource.uri(Uri.dataFromBytes(wav, mimeType: 'audio/wav'))
            : AudioSource.file(await _arquivo(nome, wav)),
      );
      unawaited(player.play().catchError((_) {}));
    } catch (_) {
      // Sem plataforma de áudio, sem permissão do navegador ou com o
      // aparelho em silencioso: fica o silêncio, como se o som não
      // existisse. Nada aqui pode derrubar a marcação do dia nem a
      // troca de capítulo.
    }
  }

  /// O WAV gravado na pasta de documentos, regravado só se o tamanho
  /// não bater com o da fórmula de hoje.
  static Future<String> _arquivo(String nome, Uint8List wav) async {
    final dir = await getApplicationDocumentsDirectory();
    final pasta = Directory('${dir.path}/sons');
    await pasta.create(recursive: true);
    final arquivo = File('${pasta.path}/$nome.wav');
    if (!await arquivo.exists() || await arquivo.length() != wav.length) {
      await arquivo.writeAsBytes(wav, flush: true);
    }
    return arquivo.path;
  }

  /// Amostras por segundo dos dois sons: metade do CD basta para sino
  /// e mantém os bytes gerados pequenos.
  static const _amostragem = 22050;

  /// O sino de conclusão em WAV: mi5 e lá5, a segunda batida 180 ms
  /// depois da primeira, 1,1 s no todo.
  static Uint8List wavDeConclusao() => _wav(
    duracao: 1.1,
    batidas: const [
      (inicio: 0.0, frequencia: 659.25, forca: 0.55),
      (inicio: 0.18, frequencia: 880.0, forca: 0.75),
    ],
  );

  /// O sinal de troca de capítulo em WAV: lá5 sozinho, 0,35 s.
  static Uint8List wavDeTrocaDeCapitulo() => _wav(
    duracao: 0.35,
    batidas: const [(inicio: 0.0, frequencia: 880.0, forca: 0.4)],
  );

  /// O livro fechando em WAV: o roçar das páginas e da capa (ruído
  /// filtrado subindo e caindo) e o baque surdo do fecho no fim,
  /// 0,5 s no todo. O ruído é determinístico, igual em toda abertura.
  static Uint8List wavDeLivroFechando() {
    const duracao = 0.5;
    final total = (duracao * _amostragem).round();
    final amostras = Float64List(total);
    var semente = 0x2f6e2b1;
    var filtrado = 0.0;
    for (var i = 0; i < total; i++) {
      final t = i / _amostragem;
      semente = (semente * 1103515245 + 12345) & 0x7fffffff;
      final ruido = semente / 0x3fffffff - 1.0;
      // Passa-baixas simples: o roçar do papel, sem o chiado agudo.
      filtrado += 0.18 * (ruido - filtrado);
      final envelope = math.sin(math.pi * math.min(1.0, t / 0.42));
      amostras[i] += 0.5 * envelope * envelope * filtrado;
      // O baque da capa ao encostar, grave e curto, perto do fim.
      if (t >= 0.34) {
        final tb = t - 0.34;
        amostras[i] +=
            0.55 * math.sin(2 * math.pi * 82 * tb) * math.exp(-28 * tb);
      }
    }
    return _wavDeAmostras(amostras);
  }

  /// Monta o WAV mono de 16 bits das [batidas]: cada uma é a
  /// fundamental com os harmônicos de um sino (2×, 3× e 4,2×, cada vez
  /// mais fracos e mais rápidos para sumir), ataque de 4 ms para não
  /// estalar e decaimento exponencial.
  static Uint8List _wav({
    required double duracao,
    required List<({double inicio, double frequencia, double forca})> batidas,
  }) {
    final total = (duracao * _amostragem).round();
    final amostras = Float64List(total);
    const harmonicos = [(1.0, 1.0), (2.0, 0.45), (3.0, 0.18), (4.2, 0.07)];
    for (final batida in batidas) {
      final comeco = (batida.inicio * _amostragem).round();
      for (var i = comeco; i < total; i++) {
        final t = (i - comeco) / _amostragem;
        final ataque = math.min(1.0, t / 0.004);
        var valor = 0.0;
        for (final (multiplo, peso) in harmonicos) {
          valor +=
              peso *
              math.sin(2 * math.pi * batida.frequencia * multiplo * t) *
              math.exp(-3.2 * multiplo * t);
        }
        amostras[i] += batida.forca * ataque * valor;
      }
    }
    return _wavDeAmostras(amostras);
  }

  /// Empacota as [amostras] mono em WAV de 16 bits.
  static Uint8List _wavDeAmostras(Float64List amostras) {
    final total = amostras.length;
    final dados = ByteData(44 + total * 2);
    void texto(int posicao, String s) {
      for (var i = 0; i < s.length; i++) {
        dados.setUint8(posicao + i, s.codeUnitAt(i));
      }
    }

    texto(0, 'RIFF');
    dados.setUint32(4, 36 + total * 2, Endian.little);
    texto(8, 'WAVE');
    texto(12, 'fmt ');
    dados.setUint32(16, 16, Endian.little);
    dados.setUint16(20, 1, Endian.little); // PCM
    dados.setUint16(22, 1, Endian.little); // mono
    dados.setUint32(24, _amostragem, Endian.little);
    dados.setUint32(28, _amostragem * 2, Endian.little);
    dados.setUint16(32, 2, Endian.little);
    dados.setUint16(34, 16, Endian.little);
    texto(36, 'data');
    dados.setUint32(40, total * 2, Endian.little);
    for (var i = 0; i < total; i++) {
      final limitado = amostras[i].clamp(-1.0, 1.0);
      dados.setInt16(44 + i * 2, (limitado * 32767).round(), Endian.little);
    }
    return dados.buffer.asUint8List();
  }
}
