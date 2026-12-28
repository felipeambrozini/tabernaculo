import 'dart:async';

import 'package:tabernaculo/dados/armazem_de_textos.dart';
import 'package:tabernaculo/dados/textos_offline.dart';
import 'package:tabernaculo/estilo/tema.dart';
import 'package:tabernaculo/widgets/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _biblia = 'assets/assets/biblia/genesis.0a1b2c3d.json';
const _devocional =
    'assets/assets/devocionais/promessas/promessas_de_deus.1a2b3c4d.json';
const _comentario = 'assets/assets/biblia/comentarios/genesis.2a2b3c4d.json';
const _livro = 'assets/assets/biblioteca/livros/a_hora_livre.3a2b3c4d.json';

class _ArmazemFalso implements ArmazemDeTextos {
  _ArmazemFalso({Set<String>? cache, this.vazio = false}) : cache = {...?cache};

  final Set<String> cache;
  final bool vazio;
  final pedidos = <String>[];
  bool semLista = false;

  /// O endereço que falha ao baixar.
  String? quebrado;

  /// Segura cada download até ser completado.
  Completer<void>? trava;

  @override
  Future<Map<String, int>> listarDoBuild() async {
    if (semLista) throw StateError('sem rede');
    if (vazio) return const {};
    return const {
      'main.dart.0a1b2c3d.js': 9,
      'assets/assets/imagens/capa.4a2b3c4d.webp': 9,
      _comentario: 3 * 1024 * 1024,
      _livro: 2 * 1024 * 1024,
      _biblia: 10,
      _devocional: 10,
    };
  }

  @override
  Future<Set<String>> guardados(Iterable<String> enderecos) async =>
      enderecos.where(cache.contains).toSet();

  @override
  Future<void> baixar(String endereco) async {
    pedidos.add(endereco);
    await trava?.future;
    if (endereco == quebrado) throw StateError('sem rede');
    cache.add(endereco);
  }

  @override
  Future<void> apagar(Iterable<String> enderecos) async =>
      cache.removeAll(enderecos.toSet());

  @override
  Future<void> pedirParaGuardar() async {}
}

void main() {
  final escolhas = <bool>[];
  setUp(escolhas.clear);

  Future<TextosOffline> iniciar(
    _ArmazemFalso armazem, {
    bool querTudo = false,
  }) async {
    final textos = TextosOffline(armazem);
    await textos.iniciar(
      querTudo: querTudo,
      aoMudarQuerTudo: (novo) async => escolhas.add(novo),
      folga: Duration.zero,
    );
    return textos;
  }

  group('TextosOffline', () {
    test('baixa sozinho só a Bíblia e os devocionais', () async {
      final armazem = _ArmazemFalso();
      final textos = await iniciar(armazem);
      expect(armazem.pedidos, [_biblia, _devocional]);
      expect(textos.baseGuardada, isTrue);
      expect(textos.temAPedido, isFalse);
      expect(textos.bytesQueFaltam, 5 * 1024 * 1024);
    });

    test('baixa só o que falta, e o que mudou numa versão nova', () async {
      final armazem = _ArmazemFalso(cache: {_biblia, _comentario});
      await iniciar(armazem, querTudo: true);
      expect(armazem.pedidos, [_devocional, _livro]);
    });

    test('a pedido, baixa o resto e guarda a escolha', () async {
      final armazem = _ArmazemFalso();
      final textos = await iniciar(armazem);
      await textos.baixarTudo();
      expect(textos.tudoGuardado, isTrue);
      expect(textos.progresso, 1);
      expect(escolhas, [true]);
    });

    test('parar não começa arquivo novo e guarda a escolha', () async {
      final armazem = _ArmazemFalso(cache: {_biblia, _devocional});
      final textos = await iniciar(armazem);
      armazem.trava = Completer();
      final download = textos.baixarTudo();
      await pumpEventQueue();
      expect(textos.baixando, isTrue);
      await textos.parar();
      armazem.trava!.complete();
      await download;
      // Os dois arquivos a pedido já tinham começado quando parar foi
      // chamado (o download vai em lotes, a Bíblia dividida tem mais de
      // 1.200 arquivos); o que parar impede é começar arquivo novo.
      expect(armazem.pedidos, [_comentario, _livro]);
      expect(textos.baixando, isFalse);
      expect(textos.falhou, isFalse);
      expect(escolhas, [true, false]);
    });

    test('falha a pedido aparece, e tentar de novo termina', () async {
      final armazem = _ArmazemFalso()..quebrado = _livro;
      final textos = await iniciar(armazem);
      await textos.baixarTudo();
      expect(textos.falhou, isTrue);
      armazem.quebrado = null;
      await textos.baixarTudo();
      expect(textos.falhou, isFalse);
      expect(textos.tudoGuardado, isTrue);
    });

    test('falha no download automático fica calada', () async {
      final textos = await iniciar(_ArmazemFalso()..quebrado = _biblia);
      expect(textos.baseGuardada, isFalse);
      expect(textos.falhou, isFalse);
    });

    test('apagar tira os comentários e livros e deixa a Bíblia', () async {
      final armazem = _ArmazemFalso();
      final textos = await iniciar(armazem, querTudo: true);
      await textos.apagar();
      expect(armazem.cache, {_biblia, _devocional});
      expect(textos.temAPedido, isFalse);
      expect(escolhas, [false]);
    });

    test('sem rede ou fora da web, não há o que oferecer', () async {
      final semRede = await iniciar(_ArmazemFalso()..semLista = true);
      expect(semRede.suportado, isFalse);
      final foraDaWeb = await iniciar(_ArmazemFalso(vazio: true));
      expect(foraDaWeb.suportado, isFalse);
      expect(await criarArmazemDeTextos().listarDoBuild(), isEmpty);
    });
  });

  group('seção dos Ajustes', () {
    Future<void> montar(
      WidgetTester tester,
      TextosOffline textos, {
      Brightness brilho = Brightness.light,
      double escala = 1,
    }) async {
      tester.view
        ..physicalSize = const Size(360, 800)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: construirTema(brilho: brilho),
          builder: (context, filho) => MediaQuery.withClampedTextScaling(
            minScaleFactor: escala,
            child: filho!,
          ),
          home: Scaffold(
            body: SingleChildScrollView(
              child: TabernaculoTextosOffline(textos: textos),
            ),
          ),
        ),
      );
      if (textos.suportado) {
        await tester.tap(find.text('Textos offline'));
        await tester.pumpAndSettle();
      }
    }

    Future<TextosOffline> prontos(WidgetTester tester, _ArmazemFalso a) async =>
        (await tester.runAsync(() => iniciar(a)))!;

    testWidgets('some onde não há o que guardar', (tester) async {
      await montar(tester, await prontos(tester, _ArmazemFalso(vazio: true)));
      expect(find.byType(ExpansionTile), findsNothing);
    });

    testWidgets('baixa, oferece apagar e volta a oferecer baixar', (
      tester,
    ) async {
      final armazem = _ArmazemFalso();
      await montar(tester, await prontos(tester, armazem));
      expect(find.text('Ocupam 5 MB'), findsOneWidget);
      await tester.tap(find.text('Baixar'));
      await tester.pumpAndSettle();
      expect(find.text('Guardados neste navegador'), findsNWidgets(2));
      await tester.tap(find.text('Apagar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Apagar').last);
      await tester.pumpAndSettle();
      expect(armazem.cache, {_biblia, _devocional});
      expect(find.text('Baixar'), findsOneWidget);
    });

    testWidgets('mostra o andamento, e a falha com o que falta', (
      tester,
    ) async {
      final armazem = _ArmazemFalso();
      final textos = await prontos(tester, armazem);
      await montar(tester, textos);
      armazem
        ..trava = Completer()
        ..quebrado = _livro;
      await tester.tap(find.text('Baixar'));
      await tester.pump();
      await tester.pump();
      expect(find.text('Parar'), findsOneWidget);
      expect(find.byType(TabernaculoProgressoFino), findsOneWidget);
      armazem.trava!.complete();
      await tester.pumpAndSettle();
      expect(find.textContaining('O download parou'), findsOneWidget);
      expect(find.text('Faltam 2 MB'), findsOneWidget);
      expect(find.text('Continuar'), findsOneWidget);
    });

    testWidgets('o foco do teclado fica no botão do começo ao fim', (
      tester,
    ) async {
      final armazem = _ArmazemFalso()..quebrado = _livro;
      await montar(tester, await prontos(tester, armazem));
      final foco = Focus.of(tester.element(find.text('Baixar')))
        ..requestFocus();
      await tester.pump();
      armazem.trava = Completer();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(find.text('Parar'), findsOneWidget);
      expect(foco.hasPrimaryFocus, isTrue);
      armazem.trava!.complete();
      await tester.pumpAndSettle();
      expect(find.text('Continuar'), findsOneWidget);
      expect(foco.hasPrimaryFocus, isTrue);
    });

    for (final brilho in Brightness.values) {
      testWidgets('atende às diretrizes baixando e parado, ${brilho.name}', (
        tester,
      ) async {
        final semantica = tester.ensureSemantics();
        final armazem = _ArmazemFalso()..quebrado = _livro;
        await montar(tester, await prontos(tester, armazem), brilho: brilho);
        armazem.trava = Completer();
        await tester.tap(find.text('Baixar'));
        // Dois quadros: o do toque e o do fim da animação dele.
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        for (final texto in ['Parar', 'Continuar']) {
          expect(find.text(texto), findsOneWidget);
          for (final diretriz in [
            androidTapTargetGuideline,
            labeledTapTargetGuideline,
            textContrastGuideline,
          ]) {
            await expectLater(tester, meetsGuideline(diretriz));
          }
          if (!armazem.trava!.isCompleted) armazem.trava!.complete();
          await tester.pumpAndSettle();
        }
        semantica.dispose();
      });

      for (final guardado in [false, true]) {
        testWidgets(
          'atende às diretrizes, tema ${brilho.name}, guardado: $guardado',
          (tester) async {
            final semantica = tester.ensureSemantics();
            final armazem = _ArmazemFalso(
              cache: guardado ? {_comentario, _livro} : null,
            );
            await montar(
              tester,
              await prontos(tester, armazem),
              brilho: brilho,
            );
            for (final diretriz in [
              androidTapTargetGuideline,
              labeledTapTargetGuideline,
              textContrastGuideline,
            ]) {
              await expectLater(tester, meetsGuideline(diretriz));
            }
            semantica.dispose();
          },
        );
      }
    }

    testWidgets('cabe em 360px com a fonte em 200%', (tester) async {
      await montar(tester, await prontos(tester, _ArmazemFalso()), escala: 2);
      expect(tester.takeException(), isNull);
    });
  });
}
