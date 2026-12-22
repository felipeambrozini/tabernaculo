import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../dados/conteudo.dart';
import '../dados/modelos.dart';
import '../estilo/espacamento.dart';
import '../telas/devocional.dart';
import 'aviso_vazio.dart';
import 'botao.dart';
import 'cartao.dart';
import 'carrega_uma_vez.dart';
import 'previa_da_leitura.dart';

/// O cartão de *O Intérprete* na aba Hoje: o título da leitura da hora, as
/// passagens e o "Ler tudo", que abre a aba Devocional no bloco dele.
class TabernaculoPreviaDoInterprete extends StatefulWidget {
  const TabernaculoPreviaDoInterprete({
    super.key,
    required this.data,
    required this.leitura,
  });

  final DateTime data;

  /// [Leitura.manha] ou [Leitura.noite].
  final Leitura leitura;

  @override
  State<TabernaculoPreviaDoInterprete> createState() =>
      _PreviaDoInterpreteState();
}

class _PreviaDoInterpreteState extends State<TabernaculoPreviaDoInterprete> {
  /// Muda a chave do carregamento para refazer o pedido que falhou.
  int _tentativa = 0;

  void _tentarDeNovo() {
    Conteudo.instancia.esquecerFalhas();
    setState(() => _tentativa++);
  }

  DateTime get data => widget.data;
  Leitura get leitura => widget.leitura;

  @override
  Widget build(BuildContext context) {
    final cor = Theme.of(context).colorScheme;
    final tema = Theme.of(context).textTheme;
    return TabernaculoCartao(
      titulo: LivroDoDevocional.interprete.titulo,
      acessorio: FaIcon(
        LivroDoDevocional.interprete.icone,
        color: cor.primary,
        size: 20,
      ),
      child: TabernaculoCarregaUmaVez<LeituraDoInterprete?>(
        chave: '${leitura.name}/${Conteudo.chaveDoDia(data)}/$_tentativa',
        carregar: () => Conteudo.instancia.interprete(data, leitura.periodo!),
        construir: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Text('Carregando...');
          }
          final texto = snap.data;
          if (texto == null) {
            return TabernaculoFalhaNoCartao(
              mensagem: 'Não foi possível carregar esta leitura',
              aoTentarDeNovo: _tentarDeNovo,
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                texto.titulo,
                style: tema.titleMedium?.copyWith(color: cor.primary),
              ),
              const SizedBox(height: TabernaculoEspacamento.sp8),
              Text(
                texto.referencia,
                style: tema.bodyMedium?.copyWith(color: cor.onSurfaceVariant),
              ),
              const SizedBox(height: TabernaculoEspacamento.sp10),
              Align(
                alignment: Alignment.centerRight,
                child: TabernaculoBotaoTerciario.icon(
                  onPressed: () => abrirLeituraDoDevocional(
                    context,
                    leitura,
                    data,
                    livro: LivroDoDevocional.interprete,
                  ),
                  icon: const FaIcon(FontAwesomeIcons.arrowRight, size: 16),
                  label: const Text('Ler tudo'),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
