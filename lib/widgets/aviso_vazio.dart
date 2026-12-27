import 'package:material_ui/material_ui.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../estilo/espacamento.dart';
import 'botao.dart';
import 'movimento.dart';

/// Estado de "ainda não há texto para isto", em vez de uma tela em branco.
class TabernaculoAvisoVazio extends StatelessWidget {
  const TabernaculoAvisoVazio({
    super.key,
    required this.icone,
    required this.titulo,
    this.detalhe,
    this.acao,
  });

  final FaIconData icone;
  final String titulo;
  final String? detalhe;

  /// A próxima ação do estado vazio, quando existe: "Tentar de novo" num
  /// erro, "Exportar" numa lista vazia que tem saída.
  final Widget? acao;

  @override
  Widget build(BuildContext context) {
    final cor = Theme.of(context).colorScheme;
    // O estado vazio (ou o erro) entra com fade curto, uma vez por estado:
    // na busca é a troca vazio/lista/erro que esmaece, não cada tecla, e
    // voltar para o mesmo estado na sessão não repete a entrada.
    return TabernaculoEntrada(
      chaveDeEntrada: 'aviso:$titulo|${detalhe ?? ''}',
      milissegundos: 200,
      deslocamento: 6,
      child: Center(
        // Rolável: com fonte grande e o teclado aberto, o texto e a ação passam
        // da altura que sobra.
        child: SingleChildScrollView(
          primary: false,
          padding: const EdgeInsets.all(TabernaculoEspacamento.sp32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              FaIcon(icone, size: 44, color: cor.outline),
              const SizedBox(height: TabernaculoEspacamento.sp16),
              Semantics(
                header: true,
                child: Text(
                  titulo,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
              ),
              if (detalhe != null) ...[
                const SizedBox(height: TabernaculoEspacamento.sp8),
                Text(
                  detalhe!,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
              if (acao != null) ...[
                const SizedBox(height: TabernaculoEspacamento.sp12),
                acao!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// A falha de um cartão da Hoje: o motivo e o "Tentar de novo" ali mesmo, sem
/// tomar a tela como o [TabernaculoAvisoDeErro].
class TabernaculoFalhaNoCartao extends StatelessWidget {
  const TabernaculoFalhaNoCartao({
    super.key,
    required this.mensagem,
    required this.aoTentarDeNovo,
  });

  final String mensagem;
  final VoidCallback aoTentarDeNovo;

  @override
  Widget build(BuildContext context) => TabernaculoEntrada(
    chaveDeEntrada: 'falha-no-cartao:$mensagem',
    milissegundos: 180,
    deslocamento: 4,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(mensagem),
        const SizedBox(height: TabernaculoEspacamento.sp10),
        Align(
          alignment: Alignment.centerRight,
          child: TabernaculoBotaoTerciario(
            onPressed: aoTentarDeNovo,
            child: const Text('Tentar de novo'),
          ),
        ),
      ],
    ),
  );
}

/// Falha ao ler um asset.
///
/// Existe porque nenhuma tela olhava `snapshot.hasError`: um JSON corrompido ou
/// ausente deixava o CircularProgressIndicator girando para sempre, sem saída e
/// sem dizer o que houve. Girar é promessa de que algo vai chegar; quando não
/// vai, a tela precisa dizer isso.
class TabernaculoAvisoDeErro extends StatelessWidget {
  const TabernaculoAvisoDeErro({
    super.key,
    required this.aoTentarDeNovo,
    this.detalhe = 'Verifique a conexão e tente de novo',
  });

  /// A recuperação fica na tela onde a falha aconteceu: mandar fechar o
  /// aplicativo não serve na web, onde não há aplicativo para fechar e a
  /// falha quase sempre é a rede.
  final VoidCallback aoTentarDeNovo;

  /// O que houve e o que fazer. A busca troca o padrão (rede) por "A busca
  /// falhou": o "Tentar de novo" dela refaz a última busca sem digitar nada.
  final String detalhe;

  @override
  Widget build(BuildContext context) => TabernaculoAvisoVazio(
    icone: FontAwesomeIcons.triangleExclamation,
    titulo: 'Não foi possível carregar',
    detalhe: detalhe,
    acao: TabernaculoBotaoTerciario(
      onPressed: aoTentarDeNovo,
      child: const Text('Tentar de novo'),
    ),
  );
}
