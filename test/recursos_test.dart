import 'package:tabernaculo/dados/config_admin.dart';
import 'package:tabernaculo/dados/nuvem.dart';
import 'package:tabernaculo/dados/recursos.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Recursos.conversas', () {
    tearDown(() {
      Recursos.conversasForcado = null;
      Nuvem.instancia.logadoForcado = null;
      Nuvem.instancia.emailForcado = null;
      ConfigAdmin.instancia.redefinirParaTeste();
    });

    test('conversasForcado tem prioridade sobre o convite', () {
      Recursos.conversasForcado = true;
      expect(Recursos.conversas, isTrue);
      expect(Recursos.conversasSemLimite, isTrue);
    });

    test('toda conta abre com limite, e o interruptor geral fecha', () {
      Nuvem.instancia.logadoForcado = true;
      ConfigAdmin.instancia.definirParaTeste();
      expect(Recursos.conversasSemLimite, isFalse);
      expect(Recursos.conversas, isTrue);

      ConfigAdmin.instancia.definirParaTeste(conversasAtivas: false);
      expect(Recursos.conversas, isFalse);
    });

    test('o convite e a conta do dono tiram o limite', () {
      ConfigAdmin.instancia.definirParaTeste(souConvidado: true);
      expect(Recursos.conversasSemLimite, isTrue);

      ConfigAdmin.instancia.definirParaTeste(souConvidado: false);
      expect(Recursos.conversasSemLimite, isFalse);
      Nuvem.instancia.emailForcado = Recursos.emailDoAdmin;
      expect(Recursos.conversasSemLimite, isTrue);
    });

    test('espera saber do convite antes de abrir', () {
      Nuvem.instancia.logadoForcado = true;
      ConfigAdmin.instancia.definirParaTeste(conviteConferido: false);
      expect(Recursos.conversas, isFalse);
    });

    test('configuração carregada sem conta fica fechada, mas no ar', () {
      ConfigAdmin.instancia.definirParaTeste();
      expect(Recursos.conversas, isFalse);
      expect(Recursos.conversasNoAr, isTrue);
    });

    test('sem login e sem override, fica fechado', () {
      Recursos.conversasForcado = null;
      expect(Recursos.conversas, isFalse);
    });
  });

  group('Recursos interruptores remotos', () {
    tearDown(() {
      ConfigAdmin.instancia.redefinirParaTeste();
      Recursos.planoPersonalizadoForcado = null;
      Recursos.ouvirTextosForcado = null;
      Recursos.cronogramaForcado = null;
      Recursos.devocionalManhaForcado = null;
      Recursos.devocionalNoiteForcado = null;
      Recursos.promessasForcado = null;
      Recursos.loginAppleForcado = null;
    });

    test('padrão é tudo ligado', () {
      expect(Recursos.planoPersonalizado, isTrue);
      expect(Recursos.ouvirTextos, isTrue);
      expect(Recursos.cronograma, isTrue);
      expect(Recursos.devocionalManha, isTrue);
      expect(Recursos.devocionalNoite, isTrue);
      expect(Recursos.promessas, isTrue);
    });

    test('forçado desliga sem Firestore', () {
      Recursos.planoPersonalizadoForcado = false;
      Recursos.ouvirTextosForcado = false;
      Recursos.cronogramaForcado = false;
      Recursos.devocionalManhaForcado = false;
      Recursos.devocionalNoiteForcado = false;
      Recursos.promessasForcado = false;
      expect(Recursos.planoPersonalizado, isFalse);
      expect(Recursos.ouvirTextos, isFalse);
      expect(Recursos.cronograma, isFalse);
      expect(Recursos.devocionalManha, isFalse);
      expect(Recursos.devocionalNoite, isFalse);
      expect(Recursos.promessas, isFalse);
    });

    test('config semeada desliga sem forçado', () {
      ConfigAdmin.instancia.definirParaTeste(
        planoPersonalizadoAtivo: false,
        cronogramaAtivo: false,
      );
      expect(Recursos.planoPersonalizado, isFalse);
      expect(Recursos.cronograma, isFalse);
      expect(Recursos.ouvirTextos, isTrue);
    });

    test('login com Apple começa desligado e liga pelo painel', () {
      expect(Recursos.loginApple, isFalse);

      ConfigAdmin.instancia.definirParaTeste(loginAppleAtivo: true);
      expect(Recursos.loginApple, isTrue);
    });

    test('loginAppleForcado vence a configuração', () {
      ConfigAdmin.instancia.definirParaTeste(loginAppleAtivo: false);
      Recursos.loginAppleForcado = true;
      expect(Recursos.loginApple, isTrue);
    });
  });

  group('Recursos admin', () {
    test('sem login não é admin, e teste nunca é web', () {
      expect(Recursos.ehAdmin, isFalse);
      expect(Recursos.adminNaWeb, isFalse);
    });
  });

  group('Recursos.planos', () {
    tearDown(() {
      Recursos.planosForcado = null;
      Recursos.planoPersonalizadoForcado = null;
      Nuvem.instancia.logadoForcado = null;
      ConfigAdmin.instancia.redefinirParaTeste();
    });

    test('forcado tem prioridade sobre todo o resto', () {
      Recursos.planosForcado = false;
      Nuvem.instancia.logadoForcado = true;
      expect(Recursos.planos, isFalse);
    });

    test('sem login fica fechado mesmo com o interruptor ligado', () {
      expect(Recursos.planos, isFalse);
    });

    test('com login e interruptor ligado fica aberto', () {
      Nuvem.instancia.logadoForcado = true;
      expect(Recursos.planos, isTrue);
    });

    test('interruptor global desligado fecha mesmo logado', () {
      Nuvem.instancia.logadoForcado = true;
      Recursos.planoPersonalizadoForcado = false;
      expect(Recursos.planos, isFalse);
    });
  });
}
