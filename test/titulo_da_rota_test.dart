import 'dart:async';
import 'dart:io';

import 'package:tabernaculo/dados/audio_offline.dart';
import 'package:tabernaculo/dados/biblioteca.dart';
import 'package:tabernaculo/dados/conteudo.dart';
import 'package:tabernaculo/dados/estado.dart';
import 'package:tabernaculo/dados/modelos.dart';
import 'package:tabernaculo/funcoes/titulo_da_rota.dart';
import 'package:tabernaculo/main.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('tituloDaRota', () {
    test('as abas ganham "Nome · Tabernáculo"', () {
      expect(tituloDaRota('/hoje'), 'Hoje · Tabernáculo');
      expect(tituloDaRota('/biblia'), 'Bíblia · Tabernáculo');
      expect(tituloDaRota('/devocional/manha'), 'Devocional · Tabernáculo');
      expect(tituloDaRota('/biblioteca'), 'Biblioteca · Tabernáculo');
      expect(tituloDaRota('/plano'), 'Plano · Tabernáculo');
      expect(tituloDaRota('/conversas'), 'Conversas · Tabernáculo');
    });

    test('telas abertas por cima seguem a seção de onde vêm', () {
      expect(tituloDaRota('/ler/joao/3'), 'Bíblia · Tabernáculo');
      expect(tituloDaRota('/biblioteca/novo'), 'Biblioteca · Tabernáculo');
      expect(
        tituloDaRota('/biblioteca/livro_que_nao_existe/2'),
        'Biblioteca · Tabernáculo',
      );
      expect(tituloDaRota('/perfil/cronograma/2024'), 'Perfil · Tabernáculo');
      expect(tituloDaRota('/notas'), 'Notas · Tabernáculo');
    });

    test('o que não tem título próprio fica com o nome do app', () {
      expect(tituloDaRota('/'), 'Tabernáculo');
      expect(tituloDaRota('/spurgeon/conversa'), 'Tabernáculo');
      expect(tituloDaRota('/rota-que-nao-existe'), 'Tabernáculo');
    });

    // O HTML estático de cada página (gerado por tool/paginas_estaticas.mjs)
    // e o título que o app põe depois do carregamento têm de ser o mesmo: a
    // aba não pode mudar de nome quando o Flutter termina de abrir.
    test('as páginas de texto repetem o título do HTML estático', () {
      final script = File('tool/paginas_estaticas.mjs').readAsStringSync();
      final pares = RegExp(
        r"rota: '(\w+)',\s*titulo: '([^']+)'",
      ).allMatches(script).map((m) => (m[1]!, m[2]!)).toList();
      expect(pares.map((p) => p.$1), ['sobre', 'faq', 'privacidade', 'termos']);
      for (final (rota, titulo) in pares) {
        expect(tituloDaRota('/$rota'), titulo, reason: '/$rota');
      }
    });
  });

  group('livros da Biblioteca', () {
    setUp(() => Biblioteca.instancia.esquecer('tesouro_de_davi'));
    tearDown(() => Biblioteca.instancia.esquecer('tesouro_de_davi'));

    test('o livro usa o próprio nome', () {
      expect(
        tituloDaRota('/biblioteca/tesouro_de_davi'),
        'Tesouro de Davi · Tabernáculo',
      );
      expect(
        tituloDaRota('/biblioteca/alfabeto_de_ouro'),
        'Alfabeto de Ouro · Tabernáculo',
      );
    });

    test('o capítulo ainda não carregado fica com o nome do livro', () {
      expect(
        tituloDaRota('/biblioteca/tesouro_de_davi/23'),
        'Tesouro de Davi · Tabernáculo',
      );
      expect(Biblioteca.instancia.carregado('tesouro_de_davi'), isFalse);
    });

    testWidgets('o capítulo carregado entra no título, nas duas rotas', (
      tester,
    ) async {
      await tester.runAsync(
        () => Biblioteca.instancia.capitulos('tesouro_de_davi'),
      );
      expect(
        tituloDaRota('/biblioteca/tesouro_de_davi/23'),
        'Tesouro de Davi, Salmo 23 · Tabernáculo',
      );
      expect(
        tituloDaRota('/consultar/tesouro_de_davi/23'),
        'Tesouro de Davi, Salmo 23 · Tabernáculo',
      );
    });

    testWidgets('capítulo que não existe fica com o nome do livro', (
      tester,
    ) async {
      await tester.runAsync(
        () => Biblioteca.instancia.capitulos('tesouro_de_davi'),
      );
      for (final n in ['0', '150', 'abc']) {
        expect(
          tituloDaRota('/biblioteca/tesouro_de_davi/$n'),
          'Tesouro de Davi · Tabernáculo',
          reason: n,
        );
      }
    });
  });

  group('título do documento no app', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({'maior_de_idade': true});
      AudioOffline.temOfflineParaTeste = (_) => false;
    });
    tearDown(() => AudioOffline.temOfflineParaTeste = null);

    testWidgets('cada rota manda o próprio título ao sistema', (tester) async {
      final titulos = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'SystemChrome.setApplicationSwitcherDescription') {
            titulos.add((call.arguments as Map)['label'] as String);
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await tester.runAsync(() async {
        final agora = DateTime.now();
        for (final periodo in Periodo.values) {
          await Conteudo.instancia.devocional(agora, periodo);
        }
        await Conteudo.instancia.promessa(agora);
        await Conteudo.instancia.plano();
        await Conteudo.instancia.capitulo('genesis', 1);
        // O push abaixo abre João 10: sem o capítulo carregado aqui, o leitor
        // fica no indicador de carregamento e o pumpAndSettle não termina.
        await Conteudo.instancia.capitulo('joao', 10);
        await Biblioteca.instancia.capitulos('tesouro_de_davi');
      });

      await tester.pumpWidget(
        AppTabernaculo(estado: Estado(await SharedPreferences.getInstance())),
      );
      await tester.pumpAndSettle();
      final roteador = GoRouter.of(tester.element(find.byType(Scaffold).first));

      Future<void> ir(String caminho, String esperado) async {
        roteador.go(caminho);
        await tester.pumpAndSettle();
        expect(titulos.last, esperado, reason: caminho);
      }

      expect(titulos.last, 'Hoje · Tabernáculo');
      await ir('/faq', 'Perguntas frequentes sobre o Tabernáculo');
      await ir('/sobre', 'Sobre o Tabernáculo');
      await ir('/biblia', 'Bíblia · Tabernáculo');
      await ir('/hoje', 'Hoje · Tabernáculo');

      // Aberta por cima (`push`), a Bíblia ganha o título dela, e ao fechar
      // volta o da tela de baixo.
      unawaited(roteador.push('/ler/joao/10'));
      await tester.pumpAndSettle();
      expect(titulos.last, 'Bíblia · Tabernáculo');
      roteador.pop();
      await tester.pumpAndSettle();
      expect(titulos.last, 'Hoje · Tabernáculo');

      // O livro da Biblioteca usa o nome dele, e o capítulo, o título dele.
      await ir('/biblioteca', 'Biblioteca · Tabernáculo');
      await ir('/biblioteca/tesouro_de_davi', 'Tesouro de Davi · Tabernáculo');
      await ir(
        '/biblioteca/tesouro_de_davi/23',
        'Tesouro de Davi, Salmo 23 · Tabernáculo',
      );
      await ir('/hoje', 'Hoje · Tabernáculo');
    });
  });
}
