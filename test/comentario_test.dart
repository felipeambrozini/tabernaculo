import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:tabernaculo/dados/audio_offline.dart';
import 'package:tabernaculo/dados/canon.dart';
import 'package:tabernaculo/dados/config_admin.dart';
import 'package:tabernaculo/dados/conteudo.dart';
import 'package:tabernaculo/dados/estado.dart';
import 'package:tabernaculo/dados/nuvem.dart';
import 'package:tabernaculo/dados/recursos.dart';
import 'package:tabernaculo/dados/voz.dart';
import 'package:tabernaculo/telas/biblia.dart';
import 'package:tabernaculo/widgets/widgets.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:share_plus_platform_interface/share_plus_platform_interface.dart';

/// Guarda o que foi compartilhado, sem falar com o canal de plataforma.
class _CompartilharFalso extends SharePlatform {
  final pedidos = <ShareParams>[];

  @override
  Future<ShareResult> share(ShareParams params) async {
    pedidos.add(params);
    return ShareResult.unavailable;
  }
}

/// Sem diretório temporário, o cartão-imagem cai para o texto puro, que é o
/// que o teste confere. Sem isto, o path_provider sem plugin trava a chamada.
class _SemTemporario extends PathProviderPlatform {
  @override
  Future<String?> getTemporaryPath() async =>
      throw Exception('sem temporário no teste');
}

/// Leitor sem plataforma para o teste de que a folha encerra o áudio ao fechar.
/// A leitura fica pendente até [silenciar], como um MP3 tocando.
class _LeitorDaFolha implements LeitorDeAudio {
  @override
  Duration? posicaoAtual;

  @override
  bool concluida = true;

  @override
  bool pausadoDeFora = false;

  Completer<void>? _fim;

  @override
  Future<void> tocar(
    Uint8List bytes, {
    Duration? de,
    required void Function(Future<void> fim) aoFim,
  }) {
    pausadoDeFora = false;
    final fim = Completer<void>();
    _fim = fim;
    aoFim(fim.future);
    return Future<void>.value();
  }

  @override
  Future<void> silenciar() async {
    final fim = _fim;
    if (fim != null && !fim.isCompleted) fim.complete();
  }

  @override
  Future<void> pausar() async => pausadoDeFora = true;

  @override
  Stream<Duration> get posicao => const Stream.empty();

  @override
  Stream<Duration?> get duracao => const Stream.empty();
}

/// Guarda o formato dos comentários de Spurgeon por versículo enquanto são
/// escritos aos poucos, livro por livro, versículo por versículo.
///
/// Diferente de introducao_test.dart, não exige as 66 livros completos: um
/// comentário por versículo é uma escala muito maior, e o app trata a
/// ausência de arquivo, ou de um versículo dentro dele, como "ainda não
/// escrito", não como erro.
void main() {
  final diretorio = Directory('assets/biblia/comentarios');
  final arquivos =
      (diretorio.existsSync() ? diretorio.listSync() : <FileSystemEntity>[])
          .whereType<File>()
          .where((f) => f.path.endsWith('.json'))
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));

  for (final arquivo in arquivos) {
    final slug = arquivo.uri.pathSegments.last.replaceAll('.json', '');

    group('comentários de $slug', () {
      late Map<String, dynamic> cru;

      setUp(() {
        cru = json.decode(arquivo.readAsStringSync()) as Map<String, dynamic>;
      });

      test('o slug é um livro do canon e casa com o nome do arquivo', () {
        expect(cru['slug'], slug);
        final livro = livroPorSlug(slug);
        expect(livro, isNotNull, reason: '$slug não está no canon');
        expect(cru['book'], livro!.nome);
      });

      test('cada capítulo e versículo comentado existe no livro', () {
        final livro = livroPorSlug(slug)!;
        final capitulos = cru['capitulos'] as Map<String, dynamic>? ?? {};
        for (final entradaDeCapitulo in capitulos.entries) {
          final capitulo = int.parse(entradaDeCapitulo.key);
          expect(
            capitulo,
            inInclusiveRange(1, livro.capitulos),
            reason: '$slug não tem capítulo ${entradaDeCapitulo.key}',
          );
          final versiculos = entradaDeCapitulo.value as Map<String, dynamic>;
          for (final entradaDeVersiculo in versiculos.entries) {
            expect(
              int.parse(entradaDeVersiculo.key),
              greaterThan(0),
              reason:
                  '$slug $capitulo:${entradaDeVersiculo.key} tem número '
                  'inválido',
            );
          }
        }
      });

      test('nenhum comentário está vazio, raquítico ou usa travessão', () {
        final capitulos = cru['capitulos'] as Map<String, dynamic>? ?? {};
        for (final entradaDeCapitulo in capitulos.entries) {
          final versiculos = entradaDeCapitulo.value as Map<String, dynamic>;
          for (final entradaDeVersiculo in versiculos.entries) {
            final referencia =
                '$slug ${entradaDeCapitulo.key}:${entradaDeVersiculo.key}';
            final corpo = entradaDeVersiculo.value as String;
            expect(corpo.trim(), isNotEmpty, reason: referencia);
            expect(
              // ignore: deprecated_member_use
              corpo.split(RegExp(r'\s+')).length,
              greaterThan(20),
              reason: '$referencia tem texto curto demais',
            );
            for (final proibido in ['—', '–', '--', ' -', '- ']) {
              expect(
                corpo,
                isNot(contains(proibido)),
                reason: '$referencia usa $proibido',
              );
            }
          }
        }
      });
    });
  }

  group('comentário no capítulo', () {
    const trechoDeJoao1v1 = 'Três afirmações curtas, três muralhas';

    setUp(() => SharedPreferences.setMockInitialValues({}));
    tearDown(() {
      ConfigAdmin.instancia.redefinirParaTeste();
      Recursos.comentarioNoCapituloForcado = null;
    });

    test('a flag nasce ligada, mesmo com o documento sem o campo', () {
      expect(Recursos.comentarioNoCapitulo, isTrue);
      ConfigAdmin.instancia.aplicarMapa({'bibliotecaAtiva': true});
      expect(Recursos.comentarioNoCapitulo, isTrue);
      ConfigAdmin.instancia.aplicarMapa({'comentarioNoCapituloAtivo': false});
      expect(Recursos.comentarioNoCapitulo, isFalse);
    });

    test('comentariosDoCapitulo devolve os 51 versículos de João 1', () async {
      final mapa = await Conteudo.instancia.comentariosDoCapitulo('joao', 1);
      expect(mapa.length, 51);
      expect(mapa[1], startsWith(trechoDeJoao1v1));
    });

    test('livro sem arquivo de comentário devolve vazio', () async {
      expect(await Conteudo.instancia.comentariosDoCapitulo('livro-x', 1), {});
    });

    Future<void> abrirLeitor(
      WidgetTester tester, {
      required bool flag,
      String livro = 'joao',
    }) async {
      Recursos.comentarioNoCapituloForcado = flag;
      final estado = Estado(await SharedPreferences.getInstance());
      await estado.definirComentarioNoTexto(true);
      await tester.runAsync(() async {
        await Conteudo.instancia.capitulo(livro, 1);
        await Conteudo.instancia.introducao(livro);
        await Conteudo.instancia.comentariosDoCapitulo(livro, 1);
      });
      await tester.pumpWidget(
        EscopoDoEstado(
          estado: estado,
          child: MaterialApp(home: TelaBiblia(livroInicial: livro)),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('com a flag ligada mostra o comentário de 1:1', (tester) async {
      await abrirLeitor(tester, flag: true);
      expect(find.textContaining(trechoDeJoao1v1), findsOneWidget);
    });

    testWidgets('aberto num versículo pedido, o versículo continua à vista '
        'depois que os comentários entram', (tester) async {
      Recursos.comentarioNoCapituloForcado = true;
      final estado = Estado(await SharedPreferences.getInstance());
      await estado.definirComentarioNoTexto(true);
      await tester.runAsync(() async {
        await Conteudo.instancia.capitulo('joao', 1);
        await Conteudo.instancia.introducao('joao');
        await Conteudo.instancia.comentariosDoCapitulo('joao', 1);
      });
      await tester.pumpWidget(
        EscopoDoEstado(
          estado: estado,
          child: const MaterialApp(
            home: TelaBiblia(livroInicial: 'joao', destacar: (14, 14)),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final versiculo14 = find.byWidgetPredicate(
        (w) =>
            w is RichText &&
            w.text.toPlainText().contains('E o Verbo se fez carne'),
      );
      expect(versiculo14, findsOneWidget);
      final posicao = tester.getRect(versiculo14);
      expect(posicao.top, greaterThanOrEqualTo(0));
      expect(posicao.bottom, lessThanOrEqualTo(600));
    });

    testWidgets('aoCarregar roda uma vez, depois que os comentários entram', (
      tester,
    ) async {
      Recursos.comentarioNoCapituloForcado = true;
      await tester.runAsync(
        () => Conteudo.instancia.comentariosDoCapitulo('joao', 1),
      );
      var chamadas = 0;
      var comentariosNaTela = 0;
      final estado = Estado(await SharedPreferences.getInstance());
      await estado.definirComentarioNoTexto(true);
      await tester.pumpWidget(
        EscopoDoEstado(
          estado: estado,
          child: MaterialApp(
            home: TabernaculoComentariosDoCapitulo(
              livro: 'joao',
              capituloNumero: 1,
              aoCarregar: () => chamadas++,
              construir: (context, comentarios) {
                comentariosNaTela = comentarios?.length ?? 0;
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(comentariosNaTela, 51);
      expect(chamadas, 1);
    });

    testWidgets('aoCarregar não roda com o recurso desligado', (tester) async {
      Recursos.comentarioNoCapituloForcado = false;
      var chamadas = 0;
      final estado = Estado(await SharedPreferences.getInstance());
      await estado.definirComentarioNoTexto(true);
      await tester.pumpWidget(
        EscopoDoEstado(
          estado: estado,
          child: MaterialApp(
            home: TabernaculoComentariosDoCapitulo(
              livro: 'joao',
              capituloNumero: 1,
              aoCarregar: () => chamadas++,
              construir: (context, comentarios) => const SizedBox.shrink(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(chamadas, 0);
    });

    testWidgets('por padrão o comentário não aparece junto do texto', (
      tester,
    ) async {
      Recursos.comentarioNoCapituloForcado = true;
      final estado = Estado(await SharedPreferences.getInstance());
      expect(estado.comentarioNoTexto, isFalse);
      expect(comentarioNoTextoAtivo(estado), isFalse);
    });

    testWidgets('com a flag desligada, não mostra', (tester) async {
      await abrirLeitor(tester, flag: false);
      expect(find.textContaining(trechoDeJoao1v1), findsNothing);
    });

    testWidgets('livro sem arquivo de comentário não mostra nada nem quebra', (
      tester,
    ) async {
      Recursos.comentarioNoCapituloForcado = true;
      final estado = Estado(await SharedPreferences.getInstance());
      await estado.definirComentarioNoTexto(true);
      await tester.pumpWidget(
        EscopoDoEstado(
          estado: estado,
          child: MaterialApp(
            home: TabernaculoComentariosDoCapitulo(
              livro: 'livro-x',
              capituloNumero: 1,
              construir: (context, comentarios) =>
                  Text('comentários: ${comentarios?.length}'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('comentários: 0'), findsOneWidget);
    });

    group('folha do versículo', () {
      setUp(() {
        // Anotar e Favoritar só existem com conta.
        Nuvem.instancia.logadoForcado = true;
        // O botão de ouvir aparece de verdade, sem rede nem path_provider.
        Recursos.ouvirTextosForcado = true;
        Voz.baseUrlForTest = 'https://test.audio';
        Voz.disponibilidadeRemotaParaTeste = true;
        AudioOffline.temOfflineParaTeste = (_) => false;
        Voz.instancia.injetarLeitor = _LeitorDaFolha();
      });
      tearDown(() async {
        await Voz.instancia.parar();
        Voz.instancia.injetarLeitor = null;
        Nuvem.instancia.logadoForcado = null;
        Recursos.ouvirTextosForcado = null;
        Voz.baseUrlForTest = null;
        Voz.disponibilidadeRemotaParaTeste = null;
        AudioOffline.temOfflineParaTeste = null;
      });

      Future<void> tocarVersiculo1(WidgetTester tester) async {
        await tester.tap(
          find.byWidgetPredicate(
            (w) =>
                w is RichText &&
                w.text.toPlainText().contains('No princípio era o Verbo'),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Favoritar'), findsOneWidget);
      }

      testWidgets('com o comentário no texto, o player vem antes dele e a '
          'folha não repete nenhum dos dois', (tester) async {
        await abrirLeitor(tester, flag: true);
        final player = find.text('Ouvir o comentário').first;
        final texto = find.textContaining(trechoDeJoao1v1).first;
        expect(
          tester.getRect(player).bottom,
          lessThan(tester.getRect(texto).top),
        );
        await tocarVersiculo1(tester);
        final folha = find.byType(BottomSheet);
        expect(
          find.descendant(
            of: folha,
            matching: find.byType(TabernaculoBotaoDeVoz),
          ),
          findsNothing,
        );
        expect(
          find.descendant(
            of: folha,
            matching: find.textContaining(trechoDeJoao1v1),
          ),
          findsNothing,
        );
        expect(find.text('Comentário no estilo de Spurgeon'), findsNothing);
        expect(find.textContaining(trechoDeJoao1v1), findsOneWidget);
      });

      testWidgets('com o comentário só na folha, mostra título, ouvir e '
          'texto', (tester) async {
        await abrirLeitor(tester, flag: false);
        await tocarVersiculo1(tester);
        expect(find.text('Comentário no estilo de Spurgeon'), findsOneWidget);
        expect(find.text('Ouvir o comentário'), findsNothing);
        expect(find.textContaining(trechoDeJoao1v1), findsOneWidget);
      });

      testWidgets('fechar a folha encerra o áudio do comentário', (
        tester,
      ) async {
        await abrirLeitor(tester, flag: false);
        await tocarVersiculo1(tester);
        await tester.tap(find.text('Ouvir').last);
        await tester.pump(const Duration(milliseconds: 100));
        expect(Voz.instancia.tocando, isTrue);
        expect(Voz.instancia.tocandoChave, 'comentario:joao.1.1');

        Navigator.pop(tester.element(find.byType(TelaBiblia)));
        await tester.pump(const Duration(milliseconds: 100));

        // A folha era o único lugar com o botão: o áudio não pode ficar
        // tocando sem ele à vista.
        expect(Voz.instancia.tocando, isFalse);
        expect(Voz.instancia.tocandoChave, isNull);
      });

      testWidgets('com o comentário no texto, fechar a folha não encerra o '
          'áudio', (tester) async {
        await abrirLeitor(tester, flag: true);
        await tester.tap(find.text('Ouvir o comentário').first);
        await tester.pump(const Duration(milliseconds: 100));
        expect(Voz.instancia.tocandoChave, 'comentario:joao.1.1');
        // O player fica dentro da área de toque do versículo, mas o toque é
        // dele: não abre a folha de ações por cima da leitura.
        expect(find.byType(BottomSheet), findsNothing);
        // Mesmo com o player do comentário fora da tela, a barra mantém os
        // controles da leitura à vista.
        expect(
          find.descendant(
            of: find.byType(AppBar),
            matching: find.byTooltip('Encerrar a leitura do comentário'),
          ),
          findsOneWidget,
        );

        // Com a leitura em curso a pílula tem progresso animado: pumpAndSettle
        // nunca assenta, então aqui é pump curto mesmo.
        await tester.tap(
          find.byWidgetPredicate(
            (w) =>
                w is RichText &&
                w.text.toPlainText().contains('No princípio era o Verbo'),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        expect(find.text('Favoritar'), findsOneWidget);
        Navigator.pop(tester.element(find.byType(TelaBiblia)));
        await tester.pump(const Duration(milliseconds: 100));
        expect(Voz.instancia.tocandoChave, 'comentario:joao.1.1');

        // Desligar a opção tira a pílula do capítulo, mas não pode tirar o
        // único controle da leitura: o indicador da barra permanece.
        final estado = EscopoDoEstado.de(
          tester.element(find.byType(TelaBiblia)),
        );
        await estado.definirComentarioNoTexto(false);
        await tester.pump();
        expect(
          find.descendant(
            of: find.byType(AppBar),
            matching: find.byTooltip('Encerrar a leitura do comentário'),
          ),
          findsOneWidget,
        );
      });

      // Copiar e compartilhar um versículo com comentário oferecem as três
      // partes. O comentário no texto também vale: a folha não o repete,
      // mas a escolha aparece igual.
      for (final (opcao, aviso, trecho) in [
        ('Só o versículo', 'Versículo copiado', 'No princípio era o Verbo'),
        ('Só o comentário', 'Comentário copiado', trechoDeJoao1v1),
        (
          'Versículo e comentário',
          'Versículo e comentário copiados',
          trechoDeJoao1v1,
        ),
      ]) {
        testWidgets('copiar oferece e copia: $opcao', (tester) async {
          String? copiado;
          tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
            SystemChannels.platform,
            (chamada) async {
              if (chamada.method == 'Clipboard.setData') {
                copiado = (chamada.arguments as Map)['text'] as String?;
              }
              return null;
            },
          );
          await abrirLeitor(tester, flag: true);
          await tocarVersiculo1(tester);
          await tester.ensureVisible(find.text('Copiar'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Copiar'));
          await tester.pumpAndSettle();
          expect(find.text('Só o versículo'), findsOneWidget);
          expect(find.text('Só o comentário'), findsOneWidget);
          expect(find.text('Versículo e comentário'), findsOneWidget);
          await tester.tap(find.text(opcao));
          await tester.pumpAndSettle();
          expect(copiado, contains(trecho));
          expect(copiado, contains('João 1:1'));
          expect(
            copiado,
            contains(
              'https://www.felipeambrozini.com.br/tabernaculo/?ler=joao.1.1',
            ),
          );
          if (opcao == 'Só o versículo') {
            expect(copiado, isNot(contains(trechoDeJoao1v1)));
          }
          if (opcao == 'Versículo e comentário') {
            expect(copiado, contains('No princípio era o Verbo'));
          }
          expect(find.text(aviso), findsOneWidget);
          await tester.pump(const Duration(seconds: 3));
          await tester.pumpAndSettle();
        });
      }

      testWidgets('compartilhar oferece as três partes e manda a escolhida', (
        tester,
      ) async {
        final falso = _CompartilharFalso();
        SharePlatform.instance = falso;
        PathProviderPlatform.instance = _SemTemporario();
        await abrirLeitor(tester, flag: false);
        await tocarVersiculo1(tester);
        await tester.ensureVisible(find.text('Compartilhar'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Compartilhar'));
        await tester.pumpAndSettle();
        expect(find.text('Só o versículo'), findsOneWidget);
        expect(find.text('Só o comentário'), findsOneWidget);
        expect(find.text('Versículo e comentário'), findsOneWidget);
        await tester.tap(find.text('Versículo e comentário'));
        // Gerar a imagem do cartão é assíncrono de verdade, fora do relógio
        // falso do teste: espera no tempo real antes de conferir o pedido.
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 500)),
        );
        await tester.pumpAndSettle();
        final pedido = falso.pedidos.last;
        expect(pedido.text, contains('No princípio era o Verbo'));
        expect(pedido.text, contains(trechoDeJoao1v1));
        expect(pedido.text, contains('João 1:1'));
      });
    });
  });
}
