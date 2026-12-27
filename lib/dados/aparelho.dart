import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform;

/// Se é celular ou tablet, no app ou no navegador: ali o dedo desliza para
/// trocar de capítulo e segura para selecionar texto. No computador, não. Na
/// web, [defaultTargetPlatform] é o sistema do aparelho.
bool get aparelhoDeToque =>
    defaultTargetPlatform == TargetPlatform.android ||
    defaultTargetPlatform == TargetPlatform.iOS;
