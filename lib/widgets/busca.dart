import 'package:material_ui/material_ui.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import 'movimento.dart';

/// O campo de busca usado em toda tela do app: mesma lupa, mesmo
/// espaçamento, mesmo padrão de limpar/buscar — sem isto, cada tela
/// reescrevia o próprio `TextField`, e um ajuste (como o espaçamento da
/// lupa) tinha de ser repetido em todo lugar que tinha um.
class TabernaculoBusca extends StatelessWidget {
  const TabernaculoBusca({
    super.key,
    required this.controller,
    required this.hintText,
    required this.onChanged,
    this.autofocus = false,
    this.aoBuscar,
    this.aoLimpar,
    this.border,
  });

  final TextEditingController controller;
  final String hintText;
  final ValueChanged<String> onChanged;
  final bool autofocus;

  /// Quando definido, mostra a seta de busca (e a tecla Enter também busca)
  /// — telas que só filtram a lista ao digitar deixam isto de fora.
  final VoidCallback? aoBuscar;

  /// Quando definido, mostra o X de limpar assim que há texto no campo.
  final VoidCallback? aoLimpar;

  final InputBorder? border;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      autofocus: autofocus,
      onChanged: onChanged,
      textInputAction: aoBuscar == null
          ? TextInputAction.done
          : TextInputAction.search,
      onSubmitted: aoBuscar == null ? null : (_) => aoBuscar!(),
      decoration: InputDecoration(
        hintText: hintText,
        border: border,
        // SizedBox do tamanho do alvo de toque do IconButton do sufixo: sem
        // isto o FaIcon (que não força caixa quadrada como o Icon comum)
        // fica colado na borda do campo.
        prefixIcon: SizedBox(
          width: kMinInteractiveDimension,
          child: Center(
            child: FaIcon(
              FontAwesomeIcons.magnifyingGlass,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        suffixIcon: _sufixo(context, controller.text.isNotEmpty),
        // Sem o mínimo de 48 do Material: com o X escondido o sufixo
        // encolhe de verdade, e a largura animada tem o que animar.
        suffixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
      ),
    );
  }

  Widget? _sufixo(BuildContext context, bool temTexto) {
    final buscar = aoBuscar == null
        ? null
        : IconButton(
            tooltip: 'Buscar',
            icon: const FaIcon(FontAwesomeIcons.arrowRight),
            onPressed: aoBuscar,
          );
    if (aoLimpar == null) return buscar;
    // O X entra e sai com fade e escala curtos, e a largura do sufixo
    // acompanha: sem isto ele pipocava no campo a cada primeira letra e
    // empurrava o texto de uma vez.
    final limpar = AnimatedSize(
      duration: duracaoDoMovimento(context, 150),
      curve: Curves.easeOutCubic,
      alignment: Alignment.centerRight,
      child: AnimatedSwitcher(
        duration: duracaoDoMovimento(context, 150),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeOutCubic,
        transitionBuilder: (child, animation) => FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: Tween(begin: 0.8, end: 1.0).animate(animation),
            child: child,
          ),
        ),
        child: temTexto
            ? IconButton(
                key: const ValueKey('limpar'),
                tooltip: 'Limpar busca',
                icon: const FaIcon(FontAwesomeIcons.xmark),
                onPressed: aoLimpar,
              )
            : const SizedBox.shrink(key: ValueKey('sem-limpar')),
      ),
    );
    if (buscar == null) return limpar;
    return Row(mainAxisSize: MainAxisSize.min, children: [limpar, buscar]);
  }
}
