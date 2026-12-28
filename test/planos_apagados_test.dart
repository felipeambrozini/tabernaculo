import 'dart:convert';

import 'package:tabernaculo/controladores/plano_controlador.dart';
import 'package:tabernaculo/dados/estado.dart';
import 'package:tabernaculo/dados/nuvem.dart';
import 'package:tabernaculo/dados/planos.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Um plano excluído não volta: nem pela cópia velha da conta, nem por outro
/// aparelho que ainda o tinha.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<PlanoDoUsuario> criar(Estado estado) => estado.criarPlano(
    titulo: 'Gênesis em 10 dias',
    livros: ['genesis'],
    dias: 10,
  );

  Map<String, dynamic> mapaDe(String copia) =>
      json.decode(copia) as Map<String, dynamic>;

  PlanoDoUsuario compartilhado(String id) => PlanoDoUsuario(
    id: id,
    titulo: 'Plano do grupo',
    livros: ['joao'],
    dias: 3,
    criadoEm: DateTime(2026, 9),
    compartilhado: true,
    criadoPor: 'outra-pessoa',
  );

  /// Espera o relógio andar: a exclusão e a volta ao plano se comparam em
  /// milissegundos.
  Future<void> passarTempo() =>
      Future<void>.delayed(const Duration(milliseconds: 3));

  test('excluído aqui não volta da cópia velha da conta, nem depois de '
      'reabrir', () async {
    final antes = await Estado.abrir();
    final plano = await criar(antes);
    await antes.alternarLidoNoPlano(plano.id, 1);
    await antes.recomecarPlano(plano.id);
    await antes.alternarLidoNoPlano(plano.id, 2);
    final copiaVelha = antes.serializarPlanos();
    await antes.removerPlano(plano.id);

    // O app fechou antes de a exclusão subir.
    final estado = await Estado.abrir();
    await estado.fundirPlanos(copiaVelha);

    expect(estado.planosDoUsuario, isEmpty);
    final mapa = mapaDe(estado.serializarPlanos());
    expect(mapa['planos_lidos'], isEmpty, reason: 'nem os dias ficam órfãos');
    expect(mapa['planos_concluidos'], isEmpty);
    expect(mapa['planos_recomecados'], isEmpty);
  });

  test('excluído em outro aparelho sai deste e continua fora', () async {
    final a = await Estado.abrir();
    final plano = await criar(a);
    await a.alternarLidoNoPlano(plano.id, 1);
    final comPlano = a.serializarPlanos();
    await a.removerPlano(plano.id);
    final semPlano = a.serializarPlanos();

    SharedPreferences.setMockInitialValues({});
    final b = await Estado.abrir();
    await b.fundirPlanos(comPlano);
    expect(b.planosDoUsuario, hasLength(1));
    var avisos = 0;
    b.addListener(() => avisos++);

    await b.fundirPlanos(semPlano);

    expect(b.planosDoUsuario, isEmpty);
    expect(b.diasLidosDoPlano(plano.id), 0);
    expect(avisos, 1);
    final reaberto = await Estado.abrir();
    await reaberto.fundirPlanos(comPlano);
    expect(reaberto.planosDoUsuario, isEmpty);
  });

  test('exclusão que chega antes do plano também vale', () async {
    final a = await Estado.abrir();
    final plano = await criar(a);
    final comPlano = a.serializarPlanos();
    await a.removerPlano(plano.id);
    final semPlano = a.serializarPlanos();

    SharedPreferences.setMockInitialValues({});
    await (await Estado.abrir()).fundirPlanos(semPlano);
    final b = await Estado.abrir();
    await b.fundirPlanos(comPlano);
    expect(b.planosDoUsuario, isEmpty);
  });

  test('versão antiga do app devolve o plano à conta: ele não volta aqui e a '
      'exclusão sobe de novo', () async {
    final estado = await Estado.abrir();
    final plano = await criar(estado);
    final daVersaoAntiga = estado.serializarPlanos();
    await estado.removerPlano(plano.id);

    String? enviado;
    final sincronia = Sincronia(
      estado: estado,
      serializar: estado.serializarPlanos,
      fundir: estado.fundirPlanos,
      puxar: () async => daVersaoAntiga,
      empurrar: (copia) async => enviado = copia,
      atraso: Duration.zero,
    );
    addTearDown(sincronia.parar);
    await sincronia.comecar();
    await pumpEventQueue();

    expect(estado.planosDoUsuario, isEmpty);
    final mapa = mapaDe(enviado!);
    expect(mapa['planos'], isEmpty);
    expect((mapa['planos_apagados'] as Map).keys, [plano.id]);
  });

  test('excluir um plano não mexe nos outros, e sem exclusão o campo não '
      'sobe', () async {
    final estado = await Estado.abrir();
    final fica = await criar(estado);
    final sai = await criar(estado);
    final copia = estado.serializarPlanos();
    expect(mapaDe(copia).containsKey('planos_apagados'), isFalse);

    await estado.removerPlano(sai.id);
    await estado.fundirPlanos(copia);
    expect(estado.planosDoUsuario.map((p) => p.id), [fica.id]);
  });

  test('sair da conta esquece as exclusões', () async {
    final estado = await Estado.abrir();
    await estado.removerPlano((await criar(estado)).id);
    await estado.limparDadosPessoais();

    expect(
      mapaDe(estado.serializarPlanos()).containsKey('planos_apagados'),
      isFalse,
    );
    expect(
      mapaDe(
        (await Estado.abrir()).serializarPlanos(),
      ).containsKey('planos_apagados'),
      isFalse,
    );
  });

  group('plano compartilhado', () {
    test('voltar pelo link vence a saída, antes ou depois da fusão', () async {
      final estado = await Estado.abrir();
      final plano = compartilhado('grupo');
      await estado.aplicarPlanoDaNuvem(plano, lidos: {1});
      await estado.removerPlano(plano.id);
      final comSaida = estado.serializarPlanos();
      await passarTempo();

      await estado.aplicarPlanoDaNuvem(
        plano,
        lidos: {1},
        participaEm: DateTime.now(),
      );
      expect(estado.planosDoUsuario, hasLength(1));
      // A cópia da conta ainda traz a saída antiga.
      await estado.fundirPlanos(comSaida);
      expect(estado.planosDoUsuario, hasLength(1));
      expect(
        mapaDe(estado.serializarPlanos()).containsKey('planos_apagados'),
        isFalse,
      );

      // Outro aparelho, com a saída já gravada: a nuvem confirma a volta.
      SharedPreferences.setMockInitialValues({});
      final outro = await Estado.abrir();
      await outro.fundirPlanos(comSaida);
      await outro.aplicarPlanoDaNuvem(
        plano,
        lidos: {1},
        participaEm: DateTime.now(),
      );
      expect(outro.planosDoUsuario, hasLength(1));
    });

    test('uma leitura antiga que chega tarde não enfraquece a volta', () async {
      final estado = await Estado.abrir();
      final plano = compartilhado('grupo');
      final leituraAntiga = DateTime.now();
      await estado.aplicarPlanoDaNuvem(plano, lidos: const {});
      await passarTempo();
      await estado.removerPlano(plano.id);
      final comSaida = estado.serializarPlanos();
      await passarTempo();
      for (final em in [DateTime.now(), leituraAntiga]) {
        await estado.aplicarPlanoDaNuvem(
          plano,
          lidos: const {},
          participaEm: em,
        );
      }

      await estado.fundirPlanos(comSaida);
      expect(estado.planosDoUsuario, hasLength(1));
    });

    test('leitura iniciada antes da exclusão, ou do cache, não o traz de '
        'volta', () async {
      final estado = await Estado.abrir();
      final plano = compartilhado('grupo');
      final inicioDaLeitura = DateTime.now();
      await estado.aplicarPlanoDaNuvem(
        plano,
        lidos: const {},
        participaEm: inicioDaLeitura,
      );
      await passarTempo();
      await estado.removerPlano(plano.id);

      await estado.aplicarPlanoDaNuvem(
        plano,
        lidos: const {},
        participaEm: inicioDaLeitura,
      );
      await estado.aplicarPlanoDaNuvem(plano, lidos: const {});
      expect(estado.planosDoUsuario, isEmpty);
    });

    test('documento atrasado na tela não traz de volta quem saiu; quem '
        'reentrou volta', () async {
      final estado = await Estado.abrir();
      Nuvem.instancia.logadoForcado = true;
      Nuvem.instancia.uidForcado = 'conta-a';
      addTearDown(() {
        Nuvem.instancia.uidForcado = null;
        Nuvem.instancia.logadoForcado = null;
      });
      await estado.aplicarPlanoDaNuvem(compartilhado('grupo'), lidos: const {});
      // Aberto pelo link: sem o plano em mãos.
      final controlador = PlanoControlador(estado: estado, planoId: 'grupo');
      addTearDown(controlador.dispose);
      await controlador.iniciar();
      await estado.aplicarPlanoDaNuvem(compartilhado('grupo'), lidos: const {});
      await estado.removerPlano('grupo');
      await passarTempo();

      Map<String, dynamic> dados(Map<String, dynamic> participantes) => {
        'titulo': 'Plano do grupo',
        'livros': ['joao'],
        'dias': 3,
        'criadoPor': 'outra-pessoa',
        'participantes': participantes,
      };
      controlador.espelhar(
        dados({
          'outra-pessoa': {'nome': 'Ana', 'lidos': <int>[]},
        }),
      );
      await pumpEventQueue();
      expect(estado.planosDoUsuario, isEmpty);

      final comigo = dados({
        'conta-a': {'nome': 'Bia', 'lidos': <int>[]},
      });
      expect(controlador.espelhar(comigo), isFalse);
      await pumpEventQueue();
      expect(
        estado.planosDoUsuario,
        isEmpty,
        reason: 'sem o servidor confirmar, pode ser só o cache',
      );

      controlador.participaEm = DateTime.now();
      expect(controlador.espelhar(comigo), isTrue);
      expect(controlador.plano?.id, 'grupo');
      await pumpEventQueue();
      expect(estado.planosDoUsuario.map((p) => p.id), ['grupo']);
    });
  });
}
