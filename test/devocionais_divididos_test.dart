import 'dart:convert';
import 'dart:io';

import 'package:tabernaculo/dados/conteudo.dart';
import 'package:tabernaculo/dados/modelos.dart';
import 'package:flutter_test/flutter_test.dart';

/// Os devocionais divididos: um arquivo por dia na pasta do livro, manhã
/// e noite juntas no mesmo arquivo, com o índice leve ao lado (ver
/// tools/devocionais/dividir_devocionais.py). Na transição, livro ainda
/// no JSON único também conta como presente, do mesmo jeito que o app
/// lê os dois formatos.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const livros = <String, String>{
    'manha_noite': 'manha_e_noite.json',
    'promessas': 'promessas_de_deus.json',
    'interprete': 'o_interprete.json',
  };

  Map<String, dynamic> ler(String caminho) =>
      json.decode(File(caminho).readAsStringSync()) as Map<String, dynamic>;

  group('assets divididos', () {
    for (final MapEntry(key: pasta, value: antigo) in livros.entries) {
      test('$pasta: 366 dias, índice e arquivos batendo', () {
        final indice = File('assets/devocionais/$pasta/indice.json');
        if (!indice.existsSync()) {
          // Transição: o JSON único ainda é o formato do livro.
          final dados = ler('assets/devocionais/$pasta/$antigo');
          expect(dados.length, 366, reason: pasta);
          expect(dados.containsKey('29-02'), isTrue, reason: pasta);
          return;
        }
        final dados = ler(indice.path);
        expect(dados['livro'], pasta);
        final entradas = [
          for (final cru in dados['dias'] as List) cru as Map<String, dynamic>,
        ];
        expect(entradas.length, 366, reason: pasta);
        // Ordem de calendário, 29-02 entre 28-02 e 01-03.
        final datas = [for (final entrada in entradas) entrada['data']];
        expect(datas.first, '01-01', reason: pasta);
        expect(datas.last, '31-12', reason: pasta);
        expect(
          datas.indexOf('29-02'),
          datas.indexOf('28-02') + 1,
          reason: pasta,
        );
        expect(datas.indexOf('01-03'), datas.indexOf('29-02') + 1);
        // Nenhum arquivo a mais nem a menos na pasta: os 366 dias e o
        // índice, sem o JSON único.
        final arquivos = Directory('assets/devocionais/$pasta')
            .listSync()
            .whereType<File>()
            .map((arquivo) => arquivo.uri.pathSegments.last)
            .toSet();
        expect(arquivos, {
          'indice.json',
          for (final entrada in entradas) entrada['arquivo'] as String,
        }, reason: pasta);
        var leituras = 0;
        for (final entrada in entradas) {
          // Sem zero à esquerda na divisão nova (1-1.json); a já rodada
          // com zero (01-01.json) continua aceita.
          final partes = (entrada['data'] as String).split('-');
          expect(
            entrada['arquivo'],
            anyOf(
              '${int.parse(partes[0])}-${int.parse(partes[1])}.json',
              '${entrada['data']}.json',
            ),
            reason: pasta,
          );
          final dia = ler('assets/devocionais/$pasta/${entrada['arquivo']}');
          if (entrada['manha'] is Map<String, dynamic>) {
            // Manhã e noite juntas no mesmo arquivo do dia.
            expect(dia.keys.toSet(), {'manha', 'noite'}, reason: pasta);
            for (final periodo in ['manha', 'noite']) {
              final noIndice = entrada[periodo] as Map<String, dynamic>;
              final noDia = dia[periodo] as Map<String, dynamic>;
              expect(
                noDia['referencia'],
                noIndice['referencia'],
                reason: '$pasta ${entrada['data']} $periodo',
              );
              if (noIndice.containsKey('titulo')) {
                expect(noDia['titulo'], noIndice['titulo']);
              }
              leituras++;
            }
          } else {
            expect(dia['titulo'], entrada['titulo'], reason: pasta);
            expect(dia['referencia'], entrada['referencia'], reason: pasta);
            leituras++;
          }
        }
        expect(leituras, pasta == 'promessas' ? 366 : 732, reason: pasta);
      });
    }
  });

  group('leitura pelo Conteudo', () {
    test('Manhã e Noite abre o dia, inclusive 29 de fevereiro', () async {
      final dev = await Conteudo.instancia.devocional(
        DateTime(2028, 2, 29),
        Periodo.manha,
      );
      expect(dev, isNotNull);
      expect(dev!.texto, isNotEmpty);
      final noite = await Conteudo.instancia.devocional(
        DateTime(2028, 2, 29),
        Periodo.noite,
      );
      expect(noite!.texto, isNotEmpty);
      expect(noite.texto, isNot(dev.texto));
    });

    test('Promessas abre o dia e o título sai do índice aquecido', () async {
      final promessa = await Conteudo.instancia.promessa(DateTime(2026, 1, 1));
      expect(promessa!.titulo, 'A primeira promessa da Bíblia');
      // O botão do plano lê o título sem abrir dia nenhum: ele vem do
      // índice leve que o aquecimento carrega.
      await Conteudo.instancia.aquecerIndiceDeDevocionais();
      expect(
        Conteudo.instancia.tituloDaPromessa('01-01'),
        'A primeira promessa da Bíblia',
      );
      expect(Conteudo.instancia.tituloDaPromessa('99-99'), isNull);
    });

    test('O Intérprete abre manhã e noite do mesmo dia', () async {
      final manha = await Conteudo.instancia.interprete(
        DateTime(2026, 1, 1),
        Periodo.manha,
      );
      expect(manha!.titulo, 'O SENHOR é a minha luz');
      expect(manha.blocos, isNotEmpty);
      final noite = await Conteudo.instancia.interprete(
        DateTime(2026, 1, 1),
        Periodo.noite,
      );
      expect(noite!.blocos, isNotEmpty);
    });
  });
}
