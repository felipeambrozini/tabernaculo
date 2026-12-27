import 'dart:convert';

import 'package:flutter/foundation.dart' show VoidCallback;
import 'package:shared_preferences/shared_preferences.dart';

import 'personas.dart';
import 'registro.dart';

/// O que a conta já usou das Conversas: a mensagem grátis de cada persona e se
/// a aba saiu do menu.
///
/// Mora num campo próprio da conta (`usoDasConversas`), fora do histórico do
/// chat: apagar a conversa não devolve a mensagem, e uma versão antiga do app,
/// que regrava o campo `conversas` inteiro, não apaga este registro. Quem não
/// tem limite (`Recursos.conversasSemLimite`) nunca é registrado aqui.
class UsoDasConversas {
  UsoDasConversas._(this._prefs, this._aoMudar);

  /// Corrompido não impede o app de abrir: a conta devolve o que valia na
  /// próxima fusão.
  factory UsoDasConversas.ler(SharedPreferences prefs, VoidCallback aoMudar) {
    final uso = UsoDasConversas._(prefs, aoMudar);
    final cru = prefs.getString(chave);
    if (cru != null) uso._absorver(cru);
    return uso;
  }

  static const chave = 'uso_das_conversas';

  final SharedPreferences _prefs;
  final VoidCallback _aoMudar;

  final Set<String> _usadas = {};
  bool _foraDoMenu = false;

  /// Quando [_foraDoMenu] mudou, em milissegundos: a escolha mais nova vence
  /// entre aparelhos.
  int _foraDoMenuEm = 0;

  /// Se a mensagem grátis de [persona] (o id dela) já teve resposta.
  bool gratisUsada(String persona) => _usadas.contains(persona);

  bool get todasUsadas => todasAsPersonas.every((p) => gratisUsada(p.id));

  bool get foraDoMenu => _foraDoMenu;

  Future<void> usarGratis(String persona) async {
    if (!_usadas.add(persona)) return;
    _aoMudar();
    await _gravar();
  }

  Future<void> definirForaDoMenu(bool novo) async {
    if (novo == _foraDoMenu) return;
    _foraDoMenu = novo;
    _foraDoMenuEm = DateTime.now().millisecondsSinceEpoch;
    _aoMudar();
    await _gravar();
  }

  String serializar() => json.encode({
    'usadas': _usadas.toList()..sort(),
    'foraDoMenu': _foraDoMenu,
    'foraDoMenuEm': _foraDoMenuEm,
  });

  /// Funde o que veio da conta: as mensagens usadas se somam e nunca voltam.
  Future<void> fundir(String remota) async {
    if (!_absorver(remota)) return;
    _aoMudar();
    await _gravar();
  }

  /// Devolve se algo mudou. Registro ilegível fica no log e não muda nada.
  bool _absorver(String cru) {
    try {
      final mapa = json.decode(cru) as Map<String, dynamic>;
      final antes = serializar();
      _usadas.addAll((mapa['usadas'] as List? ?? const []).whereType<String>());
      final em = mapa['foraDoMenuEm'] as int? ?? 0;
      if (em > _foraDoMenuEm) {
        _foraDoMenu = mapa['foraDoMenu'] as bool? ?? false;
        _foraDoMenuEm = em;
      }
      return serializar() != antes;
    } catch (erro, pilha) {
      Registro.erro('UsoDasConversas.absorver', erro, pilha);
      return false;
    }
  }

  Future<void> _gravar() => _prefs.setString(chave, serializar());

  /// Esquece tudo ao sair da conta (ver `Estado.limparDadosPessoais`), sem
  /// avisar: quem limpa avisa uma vez só.
  Future<void> limpar() async {
    _usadas.clear();
    _foraDoMenu = false;
    _foraDoMenuEm = 0;
    await _prefs.remove(chave);
  }
}
