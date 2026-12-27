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
import 'movimento.dart';
import 'previa_da_leitura.dart';

/// O cartão de *O Intérprete* na aba Hoje: o título da leitura da hora, as
/// passagens e o "Ler tudo", que abre a aba Devocional no bloco dele. O
/// cabeçalho diz o período como o do Manhã e Noite ("O Intérprete da
/// manhã", com o sol; "da noite", com a lua), para se saber que há uma
/// leitura de cada período.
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
    return TabernaculoHoverMetal(
      child: TabernaculoCartao(
        titulo:
            '${LivroDoDevocional.interprete.titulo} '
            '${leitura == Leitura.manha ? 'da manhã' : 'da noite'}',
        acessorio: FaIcon(leitura.icone, color: cor.primary, size: 20),
        child: TabernaculoCarregaUmaVez<LeituraDoInterprete?>(
          chave: '${leitura.name}/${Conteudo.chaveDoDia(data)}/$_tentativa',
          carregar: () => Conteudo.instancia.interprete(data, leitura.periodo!),
          construir: (context, snap) {
            // Carregando, erro e leitura trocam com altura e fade; o que já
            // está em cache nasce pronto, sem passar pelo esqueleto.
            if (snap.connectionState != ConnectionState.done) {
              return TabernaculoAltura(
                child: Semantics(
                  key: const ValueKey('interprete-carregando'),
                  label: 'Carregando...',
                  child: const TabernaculoEsqueleto(linhas: 3),
                ),
              );
            }
            final texto = snap.data;
            if (texto == null) {
              return TabernaculoAltura(
                child: TabernaculoFalhaNoCartao(
                  key: const ValueKey('interprete-falha'),
                  mensagem: 'Não foi possível carregar esta leitura',
                  aoTentarDeNovo: _tentarDeNovo,
                ),
              );
            }
            return TabernaculoAltura(
              child: Column(
                key: const ValueKey('interprete-leitura'),
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    texto.titulo,
                    style: tema.titleMedium?.copyWith(color: cor.primary),
                  ),
                  const SizedBox(height: TabernaculoEspacamento.sp8),
                  Text(
                    texto.referencia,
                    style: tema.bodyMedium?.copyWith(
                      color: cor.onSurfaceVariant,
                    ),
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
              ),
            );
          },
        ),
      ),
    );
  }
}
