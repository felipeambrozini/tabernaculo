import 'package:tabernaculo/dados/audio_offline.dart';
import 'package:tabernaculo/dados/conteudo.dart';
import 'package:tabernaculo/dados/estado.dart';
import 'package:tabernaculo/dados/leitura_de_livros.dart';
import 'package:tabernaculo/dados/modelos.dart';
import 'package:tabernaculo/dados/recursos.dart';
import 'package:tabernaculo/dados/voz.dart';
import 'package:tabernaculo/estilo/tema.dart';
import 'package:tabernaculo/telas/devocional.dart';
import 'package:tabernaculo/widgets/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// O leitor de tela precisa ouvir o texto do devocional como texto, o título
/// como título e a pílula de voz uma vez só. O que quebrava: o cabeçalho do
/// cartão (um `Semantics` que não era contêiner) se fundia ao nó do cartão e
/// levava junto todo o texto de dentro, e o tooltip da pílula repetia o
/// rótulo dela.
void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    Recursos.ouvirTextosForcado = true;
    Voz.baseUrlForTest = 'https://test.audio';
    AudioOffline.temOfflineParaTeste = (_) => false;
  });
  tearDown(() {
    Recursos.ouvirTextosForcado = null;
    Voz.baseUrlForTest = null;
    AudioOffline.temOfflineParaTeste = null;
  });

  const texto =
      'Aqui está o evangelho num versículo. Que a alma o leia devagar e '
      'repouse nele, como quem encontra água fresca no deserto. Mais uma '
      'frase para o texto passar das cinco linhas da prévia, porque ela só '
      'desvanece quando o texto estoura. Outra frase longa para garantir o '
      'corte real, com muitas palavras seguidas aqui. E mais uma, e outra, '
      'até estourar de verdade as cinco linhas do cartão numa tela estreita.';
  const dev = Devocional(
    referencia: 'João 3:16',
    versiculo: 'Porque Deus amou o mundo',
    texto: texto,
  );

  const temas = {'claro': Brightness.light, 'escuro': Brightness.dark};

  Future<void> montar(
    WidgetTester tester,
    Brightness brilho,
    Widget cartao,
  ) async {
    tester.view.physicalSize = const Size(400, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final estado = Estado(await SharedPreferences.getInstance());
    await tester.pumpWidget(
      EscopoDoEstado(
        estado: estado,
        child: MaterialApp(
          theme: construirTema(brilho: brilho),
          home: Scaffold(body: ListView(children: [cartao])),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));
  }

  Widget cartaoDeLeitura() => TabernaculoCartaoDeLeitura(
    titulo: 'Manhã',
    nomeDaLeitura: 'Devocional da manhã',
    data: DateTime(DateTime.now().year, 1, 1),
    dev: dev,
    texto: texto,
    vozChave: 'devocional:manha:1/1',
    vozReferencia: 'Manhã, 1 de janeiro',
    link: 'https://exemplo.test/manha/01-01',
    slugDeNota: slugDoDevocional('manha'),
    diaDeNota: 1,
  );

  for (final tema in temas.entries) {
    group('no tema ${tema.key}', () {
      testWidgets('cartão do devocional: título, texto e voz são nós à parte', (
        tester,
      ) async {
        final semantica = tester.ensureSemantics();
        await montar(tester, tema.value, cartaoDeLeitura());

        // O título é só o título, sem levar a epígrafe nem o texto.
        final titulo = tester.getSemantics(find.bySemanticsLabel('Manhã'));
        expect(titulo, isSemantics(isHeader: true, label: 'Manhã'));

        // O texto do devocional chega inteiro, como rótulo exato de um nó
        // (a prova de que não está fundido a outro).
        expect(find.bySemanticsLabel(texto), findsOneWidget);

        // A pílula de voz diz o nome uma vez: sem o tooltip repetido, que no
        // navegador virava "Ouvir na voz de Spurgeon Ouvir na voz de Spurgeon".
        final voz = tester.getSemantics(
          find.bySemanticsLabel('Ouvir na voz de Spurgeon'),
        );
        expect(
          voz,
          isSemantics(
            isButton: true,
            label: 'Ouvir na voz de Spurgeon',
            tooltip: '',
          ),
        );
        semantica.dispose();
      });

      testWidgets('o parágrafo é um texto lido como texto e um botão curto', (
        tester,
      ) async {
        final semantica = tester.ensureSemantics();
        await montar(tester, tema.value, cartaoDeLeitura());

        // O corpo é um nó de texto, sem ação: lido como texto, não como o
        // nome de um botão de mil caracteres.
        final corpo = tester.getSemantics(find.bySemanticsLabel(texto));
        expect(
          corpo,
          isSemantics(label: texto, isButton: false, hasTapAction: false),
        );

        // O toque continua, com um rótulo claro e a dica do que a folha faz.
        final botao = tester.getSemantics(
          find.bySemanticsLabel('Opções do parágrafo'),
        );
        expect(
          botao,
          isSemantics(
            isButton: true,
            hasTapAction: true,
            label: 'Opções do parágrafo',
            hint: 'Toque para copiar ou compartilhar',
          ),
        );
        expect(botao.rect.height, greaterThanOrEqualTo(48));

        // Lê-se o texto antes do botão que o acompanha.
        final ordem = tester.semantics
            .simulatedAccessibilityTraversal()
            .map((no) => no.label)
            .toList();
        expect(
          ordem.indexOf(texto),
          lessThan(ordem.indexOf('Opções do parágrafo')),
        );
        semantica.dispose();
      });

      testWidgets('o botão do parágrafo abre as ações pela semântica', (
        tester,
      ) async {
        final semantica = tester.ensureSemantics();
        await montar(tester, tema.value, cartaoDeLeitura());

        tester.semantics.tap(find.semantics.byLabel('Opções do parágrafo'));
        await tester.pumpAndSettle();

        // A folha de ações do texto abriu.
        expect(find.text('Copiar'), findsOneWidget);
        semantica.dispose();
      });

      testWidgets('a pílula sem conexão diz o aviso uma vez só', (
        tester,
      ) async {
        final semantica = tester.ensureSemantics();
        Voz.semRedeParaTeste = true;
        addTearDown(() => Voz.semRedeParaTeste = false);
        await montar(tester, tema.value, cartaoDeLeitura());

        final voz = tester.getSemantics(
          find.bySemanticsLabel(RegExp('indisponível sem conexão')),
        );
        expect(voz, isSemantics(isButton: true, tooltip: ''));
        semantica.dispose();
      });

      testWidgets('cartão do devocional passa nas diretrizes de toque', (
        tester,
      ) async {
        final semantica = tester.ensureSemantics();
        await montar(tester, tema.value, cartaoDeLeitura());
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        semantica.dispose();
      });

      testWidgets('prévia da Hoje: o texto é um nó próprio', (tester) async {
        final semantica = tester.ensureSemantics();
        final hoje = DateTime.now();
        late Devocional promessa;
        await tester.runAsync(() async {
          promessa = (await Conteudo.instancia.promessa(hoje))!;
        });
        await montar(
          tester,
          tema.value,
          TabernaculoPreviaDaLeitura(
            data: hoje,
            leitura: Leitura.promessas,
            destaque: true,
          ),
        );
        await tester.pumpAndSettle();

        expect(
          tester.getSemantics(find.bySemanticsLabel('Promessas de Deus')),
          isSemantics(isHeader: true, label: 'Promessas de Deus'),
        );
        // A prévia mostra só cinco linhas, mas o leitor de tela recebe o
        // texto inteiro, sem o desvanecimento.
        expect(find.bySemanticsLabel(promessa.texto), findsOneWidget);
        semantica.dispose();
      });
    });
  }
}
