import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../dados/registro.dart';
import 'aviso.dart';

/// Número do dono, destino de "Relatar um problema" em Sobre e de quem
/// quer continuar nas Conversas. Vem por `--dart-define`, como o
/// `emailDeContato`: sem número versionado no repositório, e vazio esconde
/// os dois itens.
const _numero = String.fromEnvironment('WHATSAPP_NUMERO');

/// Só para testes: o número que o `--dart-define` daria.
@visibleForTesting
String? numeroDoWhatsappForcado;

// ignore: deprecated_member_use
final _naoDigito = RegExp(r'\D');

String get _numeroAtual => numeroDoWhatsappForcado ?? _numero;

bool get temWhatsapp => _numeroAtual.isNotEmpty;

/// O link `wa.me` com a [mensagem] já escrita.
///
/// O `wa.me` só aceita o número internacional, sem símbolos: um número
/// brasileiro com DDD (10 ou 11 dígitos) ganha o 55, senão o primeiro dígito do
/// DDD viraria código de outro país. A mensagem é codificada à mão pelo mesmo
/// `queryParameters` do `Uri` escreveria os espaços como `+`.
Uri linkDoWhatsapp(String numero, String mensagem) {
  final digitos = numero.replaceAll(_naoDigito, '');
  final completo = digitos.length == 10 || digitos.length == 11
      ? '55$digitos'
      : digitos;
  return Uri(
    scheme: 'https',
    host: 'wa.me',
    path: '/$completo',
    query: 'text=${Uri.encodeComponent(mensagem)}',
  );
}

/// Abre o WhatsApp com a [mensagem] pronta; quem tocou só envia.
Future<void> abrirWhatsapp(BuildContext context, String mensagem) async {
  final mensageiro = ScaffoldMessenger.of(context);
  try {
    final link = linkDoWhatsapp(_numeroAtual, mensagem);
    if (await launchUrl(link, mode: LaunchMode.externalApplication)) return;
  } catch (erro, pilha) {
    Registro.erro('abrirWhatsapp', erro, pilha);
  }
  mostrarErroNo(mensageiro, 'Não foi possível abrir o WhatsApp');
}
