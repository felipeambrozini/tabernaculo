import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tabernaculo/dados/voz.dart';
import 'package:tabernaculo/widgets/botao_de_voz.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('chaves de áudio', () {
    test('chaveDeCapitulo e chaveDaIntroducao geram formato esperado', () {
      expect(chaveDeCapitulo('joao', 3), 'capitulo:joao.3');
      expect(chaveDaIntroducao('genesis'), 'introducao:genesis');
    });

    test('chaveDoCapituloDoLivro e o caminho do mp3 do livro', () {
      expect(
        chaveDoCapituloDoLivro('o_santo_e_o_seu_salvador', 1),
        'livro:o_santo_e_o_seu_salvador.1',
      );
      expect(
        caminhoRelativoParaChave('livro:o_santo_e_o_seu_salvador.1'),
        'biblioteca/livros/o_santo_e_o_seu_salvador/1.mp3',
      );
      expect(caminhoRelativoParaChave('livro:somente_pela_graca'), isNull);
    });

    // A estrutura nova do Storage vale desde a virada de
    // audioDaBibliotecaPorSecao (28/12/2026): o caminho publicado é
    // biblioteca/<seção>/<slug>/, e o antigo fica como legado do cache.
    test('Biblioteca por seção: caminho novo é o publicado', () {
      expect(audioDaBibliotecaPorSecao, isTrue);
      String? novo(String chave) =>
          caminhoRelativoParaChave(chave, bibliotecaPorSecao: true);
      expect(
        novo('livro:somente_pela_graca.3'),
        'biblioteca/livros/somente_pela_graca/3.mp3',
      );
      expect(
        novo('livro:tipos_e_emblemas.1'),
        'biblioteca/sermoes/tipos_e_emblemas/1.mp3',
      );
      expect(
        novo('livro:o_pulpito_de_new_park_street.1'),
        'biblioteca/sermoes/o_pulpito_de_new_park_street/1.mp3',
      );
      expect(
        novo('livro:a_espada_e_a_colher_de_pedreiro.1'),
        'biblioteca/revista/a_espada_e_a_colher_de_pedreiro/1.mp3',
      );
      // Bíblia: capítulos ficam, introduções e comentários entram nela.
      expect(novo('capitulo:joao.3'), 'biblia/joao/3.mp3');
      expect(novo('introducao:joao'), 'biblia/introducoes/joao.mp3');
      expect(novo('comentario:joao.3.16'), 'biblia/comentarios/joao/3-16.mp3');
      expect(
        caminhoRelativoParaChave('introducao:joao'),
        'biblia/introducoes/joao.mp3',
      );
      expect(caminhoLegadoParaChave('introducao:joao'), 'introducoes/joao.mp3');
      expect(
        caminhoLegadoParaChave('comentario:joao.3.16'),
        'comentarios/joao/3-16.mp3',
      );
      expect(
        caminhoLegadoParaChave('livro:tipos_e_emblemas.1'),
        'livros/tipos_e_emblemas/1.mp3',
      );
      expect(caminhoLegadoParaChave('capitulo:joao.3'), isNull);
      // Cache guardado: o caminho de hoje e o legado, para quem baixou
      // antes da virada continuar com o áudio.
      expect(caminhosRelativosParaChave('livro:tipos_e_emblemas.1'), [
        'biblioteca/sermoes/tipos_e_emblemas/1.mp3',
        'livros/tipos_e_emblemas/1.mp3',
      ]);
      expect(
        caminhosRelativosParaChave(
          'livro:tipos_e_emblemas.1',
          bibliotecaPorSecao: true,
        ),
        [
          'biblioteca/sermoes/tipos_e_emblemas/1.mp3',
          'livros/tipos_e_emblemas/1.mp3',
        ],
      );
      // Sermões em Velas e Apenas uma Reunião de Oração mudaram de Livros
      // para Sermões em 28/12/2026: o caminho publicado é o da seção nova
      // e o cache da seção anterior continua reconhecido.
      expect(
        novo('livro:sermoes_em_velas.1'),
        'biblioteca/sermoes/sermoes_em_velas/1.mp3',
      );
      expect(
        novo('livro:apenas_uma_reuniao_de_oracao.41'),
        'biblioteca/sermoes/apenas_uma_reuniao_de_oracao/41.mp3',
      );
      expect(caminhosRelativosParaChave('livro:sermoes_em_velas.1'), [
        'biblioteca/sermoes/sermoes_em_velas/1.mp3',
        'biblioteca/livros/sermoes_em_velas/1.mp3',
        'livros/sermoes_em_velas/1.mp3',
      ]);
    });
  });

  group('velocidade', () {
    setUp(() {
      final voz = Voz.instancia;
      voz.aoMudarVelocidade = null;
      voz.restaurarVelocidade(1.0);
    });

    tearDown(() {
      final voz = Voz.instancia;
      voz.aoMudarVelocidade = null;
      voz.restaurarVelocidade(1.0);
    });

    test('cicla de 1x até 2x e volta a 1x', () async {
      final voz = Voz.instancia;
      final vistas = <String>[];
      for (var i = 0; i < Voz.velocidades.length; i++) {
        vistas.add(rotuloDaVelocidade(voz.velocidade));
        await voz.proximaVelocidade();
      }
      expect(vistas, ['1x', '1,25x', '1,5x', '1,75x', '2x']);
      expect(voz.velocidade, 1.0);
    });

    test('restaura a guardada e ignora valor desconhecido', () {
      final voz = Voz.instancia;
      voz.restaurarVelocidade(1.5);
      expect(voz.velocidade, 1.5);
      // Gravado por versão futura ou corrompido: fica onde estava.
      voz.restaurarVelocidade(9.0);
      expect(voz.velocidade, 1.5);
    });

    test('trocar de velocidade avisa quem guarda a escolha', () async {
      final voz = Voz.instancia;
      final guardadas = <double>[];
      voz.aoMudarVelocidade = (v) async => guardadas.add(v);
      await voz.proximaVelocidade();
      expect(guardadas, [1.25]);
    });
  });

  group('ampulheta do preparo', () {
    testWidgets('areia cai e ela vira no fim do ciclo', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: TabernaculoAmpulhetaAnimada())),
      );
      FaIcon icone() => tester.widget<FaIcon>(find.byType(FaIcon));
      expect(icone().icon, FontAwesomeIcons.hourglassStart.data);
      await tester.pump(const Duration(milliseconds: 900));
      expect(icone().icon, FontAwesomeIcons.hourglassHalf.data);
      await tester.pump(const Duration(milliseconds: 500));
      expect(icone().icon, FontAwesomeIcons.hourglassEnd.data);
      await tester.pump(const Duration(milliseconds: 300));
      final virada = tester.widget<Transform>(
        find
            .descendant(
              of: find.byType(TabernaculoAmpulhetaAnimada),
              matching: find.byType(Transform),
            )
            .first,
      );
      expect(virada.transform.storage[0], lessThan(0));
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('menos movimento deixa a ampulheta parada', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: true),
            child: Scaffold(body: TabernaculoAmpulhetaAnimada()),
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 2));
      final icone = tester.widget<FaIcon>(find.byType(FaIcon));
      expect(icone.icon, FontAwesomeIcons.hourglassStart.data);
    });
  });

  group('streams', () {
    test('sem player, posicao e duracao devolvem a mesma instancia', () {
      final voz = Voz.instancia;
      expect(identical(voz.posicao, voz.posicao), isTrue);
      expect(identical(voz.duracao, voz.duracao), isTrue);
    });
  });
}
