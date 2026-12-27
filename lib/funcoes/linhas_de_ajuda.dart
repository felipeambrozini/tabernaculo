import '../dados/recursos.dart';

/// As linhas do cartão "Como usar" da Hoje. A mesma ajuda reaparece em Sobre,
/// porque quem dispensou o cartão na primeira visita não tem como vê-lo de
/// novo — e o caminho para a ajuda não pode depender só do primeiro dia.
///
/// As linhas de Conversas e de Ouvir só entram com a função no ar (ver
/// [Recursos.conversasNoAr] e [Recursos.ouvirTextos]): sem o filtro, quem abre
/// "Ver tudo" em Sobre lia uma instrução para algo que não existe para ele.
///
/// Cada linha descreve o app como ele é hoje: uma ajuda que ensina um atalho
/// removido ou manda fazer à mão o que o app já faz sozinho custa mais que
/// nenhuma ajuda. Ao mudar o comportamento descrito aqui, mude a linha.
List<String> get linhasDeAjuda => [
  'Na Bíblia, deslize o dedo para virar o capítulo; com mouse e teclado, '
      'use as setas.',
  'O Devocional tem Manhã, Noite e Promessas de Deus. Até as 18h ele abre na '
      'Manhã, e depois na Noite.',
  'Na Hoje, toque em "Ler tudo" para abrir o texto inteiro no Devocional.',
  if (Recursos.conversasNoAr)
    'Na aba Conversas, o chat com Spurgeon e com Felipe: pergunte sobre a '
        'Palavra, peça uma aplicação, desabafe.',
  if (Recursos.ouvirTextos)
    'Nas telas de leitura, toque em Ouvir, ao lado do retrato de Spurgeon, '
        'para escutar o texto na voz dele. Enquanto o áudio toca, a barra de '
        'cima ganha um botão de parar.',
  'Com conta, abra a leitura pelo dia do Plano: quando você chega ao fim dos '
      'capítulos, o dia fica marcado como lido. Num dia com devocional, toque '
      'em Marcar como lido.',
];
