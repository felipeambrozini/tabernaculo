import 'package:material_ui/material_ui.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../dados/modelos.dart';
import '../estilo/espacamento.dart';
import '../funcoes/datas.dart';
import '../telas/devocional.dart';
import 'aviso_vazio.dart';
import 'item_de_achado.dart';

class TabernaculoAbaDevocionais extends StatefulWidget {
  const TabernaculoAbaDevocionais({
    super.key,
    required this.termoBuscado,
    required this.achados,
    required this.buscando,
    required this.erro,
    required this.aoTentarDeNovo,
  });

  final String termoBuscado;
  final List<AchadoDevocional> achados;
  final bool buscando;
  final bool erro;
  final VoidCallback aoTentarDeNovo;

  @override
  State<TabernaculoAbaDevocionais> createState() =>
      _TabernaculoAbaDevocionaisState();
}

class _TabernaculoAbaDevocionaisState extends State<TabernaculoAbaDevocionais> {
  /// A data digitada e a leitura escolhida são campos de estado, e não a
  /// leitura de um controlador dentro de um getter: com o controlador, cada
  /// tecla-digitada era um `setState` sem nome, e o filtro inteiro rodava a
  /// cada caractere sem nada mudar de fato.
  String _data = '';
  String? _filtroDeLeitura;

  List<AchadoDevocional> get _filtrados {
    return widget.achados.where((a) {
      if (_filtroDeLeitura != null && a.leitura != _filtroDeLeitura) {
        return false;
      }
      if (_data.isNotEmpty && !_casaComData(a.data, _data)) return false;
      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.erro) {
      return TabernaculoAvisoDeErro(
        detalhe: 'A busca falhou. Tente de novo.',
        aoTentarDeNovo: widget.aoTentarDeNovo,
      );
    }
    if (widget.termoBuscado.isEmpty) {
      return const TabernaculoAvisoVazio(
        icone: FontAwesomeIcons.bookOpen,
        titulo: 'Busque nos devocionais',
        detalhe: 'Manhã e Noite e Promessas de Deus, na voz de Spurgeon',
      );
    }
    final lista = _filtrados;
    final espaco = const EdgeInsets.fromLTRB(
      TabernaculoEspacamento.sp16,
      0,
      TabernaculoEspacamento.sp16,
      TabernaculoEspacamento.sp8,
    );

    // Contagem, data e chips rolam junto com a lista: fixos em cima, com o
    // teclado aberto para digitar a data, sobrava pouco ou nada para os
    // resultados num celular pequeno. E o "Nada encontrado" mora dentro da
    // rolagem, abaixo dos filtros: antes ele trocava a aba inteira, e quem
    // zerava a lista com um chip ou uma data não tinha como voltar.
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: espaco,
          sliver: SliverToBoxAdapter(
            child: Row(
              children: [
                Expanded(
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      '${lista.length} ${lista.length == 1 ? 'resultado' : 'resultados'}',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  ),
                ),
                const SizedBox(width: TabernaculoEspacamento.sp10),
                if (widget.buscando)
                  const SizedBox(
                    width: 13,
                    height: 13,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      semanticsLabel: 'Carregando',
                    ),
                  ),
              ],
            ),
          ),
        ),
        SliverPadding(
          padding: espaco,
          sliver: SliverToBoxAdapter(
            child: TextField(
              onChanged: (valor) {
                final data = valor.trim();
                if (data == _data) return;
                setState(() => _data = data);
              },
              keyboardType: TextInputType.datetime,
              decoration: const InputDecoration(
                labelText: 'Data (dia/mês)',
                // Centrado numa caixa de 48, como o da busca: o FaIcon solto
                // ficava preso no canto de cima do campo.
                prefixIcon: SizedBox(
                  width: kMinInteractiveDimension,
                  child: Center(
                    child: FaIcon(FontAwesomeIcons.calendarDays, size: 16),
                  ),
                ),
              ),
            ),
          ),
        ),
        // Chips e não DropdownButton: o menu do dropdown abria com sombra
        // preta (elevação 8 fixa do SDK) e um fio cinza embaixo, fora da Regra
        // do Chapado e da Regra do Fio. Os chips são o mesmo controle do
        // alternador de leitura e deixam as quatro opções à vista. O rótulo
        // quebra em duas linhas em vez de sumir aos poucos com fonte grande.
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            TabernaculoEspacamento.sp16,
            0,
            TabernaculoEspacamento.sp16,
            TabernaculoEspacamento.sp12,
          ),
          sliver: SliverToBoxAdapter(
            child: Semantics(
              container: true,
              label: 'Filtrar por leitura',
              child: Wrap(
                spacing: TabernaculoEspacamento.sp8,
                runSpacing: TabernaculoEspacamento.sp8,
                children: [
                  ChoiceChip(
                    label: const Text('Todas'),
                    selected: _filtroDeLeitura == null,
                    onSelected: (_) => setState(() => _filtroDeLeitura = null),
                  ),
                  for (final l in Leitura.values)
                    ChoiceChip(
                      label: Text(l.rotulo, softWrap: true, maxLines: 2),
                      selected: _filtroDeLeitura == l.name,
                      onSelected: (_) =>
                          setState(() => _filtroDeLeitura = l.name),
                    ),
                ],
              ),
            ),
          ),
        ),
        if (lista.isEmpty && !widget.buscando)
          SliverFillRemaining(
            hasScrollBody: false,
            child: TabernaculoAvisoVazio(
              icone: FontAwesomeIcons.magnifyingGlassMinus,
              titulo: 'Nada encontrado',
              detalhe: switch ((_filtroDeLeitura != null, _data.isNotEmpty)) {
                (true, true) =>
                  'Nenhum devocional com "${widget.termoBuscado}" nesse '
                      'filtro. Toque em Todas ou apague a data.',
                (true, false) =>
                  'Nenhum devocional com "${widget.termoBuscado}" nesta '
                      'leitura. Toque em Todas para ver as outras.',
                (false, true) =>
                  'Nenhum devocional com "${widget.termoBuscado}" nesta '
                      'data. Apague a data para ver os outros dias.',
                (false, false) =>
                  'Nenhum devocional com "${widget.termoBuscado}"',
              },
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              TabernaculoEspacamento.sp16,
              0,
              TabernaculoEspacamento.sp16,
              TabernaculoEspacamento.sp32,
            ),
            sliver: SliverList.separated(
              itemCount: lista.length,
              separatorBuilder: (_, _) =>
                  const Divider(height: TabernaculoEspacamento.sp18),
              itemBuilder: (context, i) => _item(context, lista[i]),
            ),
          ),
      ],
    );
  }

  Widget _item(BuildContext context, AchadoDevocional achado) {
    final leitura = Leitura.values.byName(achado.leitura);
    final (dia, mes) = _diaEMes(achado.data);
    final data = diaNoAnoCorrente(dia, mes)!;
    return TabernaculoItemDeAchado(
      titulo: '${leitura.rotulo} · ${dataLonga(data)}',
      subtitulo: achado.titulo,
      texto: achado.texto,
      termo: widget.termoBuscado,
      aoAbrir: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => TelaDevocional(
            dataInicial: data,
            leituraInicial: leitura,
            daBusca: true,
          ),
        ),
      ),
    );
  }
}

/// A chave 'DD-MM' de um devocional em dia e mês.
(int, int) _diaEMes(String chave) {
  final partes = chave.split('-');
  return (int.parse(partes[0]), int.parse(partes[1]));
}

/// Se o devocional de [chave] ('DD-MM') é do dia [digitado]. Aceita barra,
/// ponto ou hífen, com ou sem o zero à esquerda ("5/1", "05-01"), e um ano no
/// fim, que não conta. Um número só vale para o dia ou para o mês; o mês pela
/// metade ("25/") ainda não filtra.
bool _casaComData(String chave, String digitado) {
  final partes = digitado.split(RegExp(r'[-/.]'));
  if (partes.length < 2) return chave.contains(digitado);
  final (dia, mes) = _diaEMes(chave);
  final diaPedido = int.tryParse(partes[0]);
  final mesPedido = int.tryParse(partes[1]);
  return (diaPedido == null || diaPedido == dia) &&
      (mesPedido == null || mesPedido == 0 || mesPedido == mes);
}
