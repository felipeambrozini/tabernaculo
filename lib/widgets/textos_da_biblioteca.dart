import 'package:material_ui/material_ui.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../dados/biblioteca.dart';
import '../dados/config_admin.dart';
import '../dados/ligacoes_da_biblia.dart';
import '../dados/modelos.dart';
import '../dados/recursos.dart';
import '../estilo/espacamento.dart';
import '../funcoes/abrir_na_biblioteca.dart';
import 'movimento.dart';
import 'secao_expansivel.dart';

/// No fim de um capítulo da Bíblia, os capítulos da Biblioteca em que Spurgeon
/// trata dele. Sem nenhum, ou com a Biblioteca desligada no painel, não ocupa
/// lugar.
class TabernaculoTextosDaBiblioteca extends StatelessWidget {
  const TabernaculoTextosDaBiblioteca({super.key, required this.capitulo});

  final Capitulo capitulo;

  /// Até quantos textos aparecem à vista; acima disso (Isaías 53, e o Salmo
  /// 119 com uma letra a cada oito versículos) a lista nasce recolhida.
  static const _maximoAVista = 4;

  @override
  Widget build(BuildContext context) {
    final textos = ligacoesDaBiblia['${capitulo.livro}.${capitulo.numero}'];
    if (textos == null) return const SizedBox.shrink();
    final titulo = 'Spurgeon sobre ${capitulo.referencia}';
    final linhas = [
      for (final texto in textos)
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(texto.titulo),
          subtitle: Text(obraPorSlug(texto.slug)!.titulo),
          trailing: const FaIcon(FontAwesomeIcons.chevronRight, size: 14),
          onTap: () => abrirNaBiblioteca(context, texto.slug, texto.capitulo),
        ),
    ];
    return ListenableBuilder(
      listenable: ConfigAdmin.instancia,
      // Desligar a Biblioteca no painel recolhe a seção com altura e fade.
      builder: (context, _) => TabernaculoAltura(
        milissegundos: 200,
        child: !Recursos.biblioteca
            ? const SizedBox.shrink(key: ValueKey('sem-textos'))
            : Padding(
                key: const ValueKey('textos-da-biblioteca'),
                padding: const EdgeInsets.only(
                  top: TabernaculoEspacamento.sp24,
                ),
                child: textos.length > _maximoAVista
                    ? TabernaculoSecaoExpansivel(
                        icone: FontAwesomeIcons.bookBookmark,
                        titulo: titulo,
                        children: linhas,
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Semantics(
                            container: true,
                            header: true,
                            child: Text(
                              titulo,
                              style: Theme.of(context).textTheme.headlineSmall,
                            ),
                          ),
                          const SizedBox(height: TabernaculoEspacamento.sp4),
                          ...linhas,
                        ],
                      ),
              ),
      ),
    );
  }
}
