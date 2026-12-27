import 'dart:async';

import 'package:flutter/foundation.dart' show visibleForTesting;

import 'armazem_de_textos.dart';

bool _pedido = false;

/// Troca o pedido ao navegador nos testes, e volta a permitir um novo pedido.
@visibleForTesting
set pedidoDeProtecaoParaTeste(Future<void> Function()? pedido) {
  _pedidoParaTeste = pedido;
  _pedido = false;
}

Future<void> Function()? _pedidoParaTeste;

/// Pede ao navegador que não apague sozinho o que o site guardou, na primeira
/// nota ou favorito gravado desde a abertura. Anotar pede conta, então isto
/// protege o que ainda não subiu (gravado sem rede) e a própria sessão. Uma
/// vez por abertura, porque o Chrome decide calado e pode mudar de ideia
/// depois, mas no Firefox é uma pergunta à pessoa. Fora da web não faz nada.
void protegerNotasNoNavegador() {
  if (_pedido) return;
  _pedido = true;
  unawaited((_pedidoParaTeste ?? criarArmazemDeTextos().pedirParaGuardar)());
}
