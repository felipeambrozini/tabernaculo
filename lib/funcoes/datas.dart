const meses = <String>[
  'Janeiro',
  'Fevereiro',
  'Março',
  'Abril',
  'Maio',
  'Junho',
  'Julho',
  'Agosto',
  'Setembro',
  'Outubro',
  'Novembro',
  'Dezembro',
];

String dataLonga(DateTime data) {
  final base = '${data.day} de ${meses[data.month - 1].toLowerCase()}';
  // Sem ano no ano corrente ("17 de agosto"), com ano fora dele: na virada
  // do ano, "17 de agosto" de outro ano seria ambíguo por um instante.
  return data.year == DateTime.now().year ? base : '$base de ${data.year}';
}

/// O dia [dia]/[mes] no ano corrente, para o conteúdo que se repete todo ano e
/// não guarda ano (os devocionais). 29 de fevereiro cai em 2024 quando o ano
/// corrente não o tem: sem isso o DateTime o levaria calado para 1º de março.
/// Nulo para um dia que não existe em ano nenhum.
DateTime? diaNoAnoCorrente(int dia, int mes) {
  if (mes < 1 || mes > 12 || dia < 1 || dia > 31) return null;
  final data = DateTime(DateTime.now().year, mes, dia);
  if (data.month == mes) return data;
  final bissexto = DateTime(2024, mes, dia);
  return bissexto.month == mes ? bissexto : null;
}

/// A data como parâmetro de URL (`dd-mm-aaaa`, o padrão brasileiro).
String parametroDeData(DateTime data) =>
    '${data.day.toString().padLeft(2, '0')}-'
    '${data.month.toString().padLeft(2, '0')}-${data.year}';

/// A data de um parâmetro de URL, em [parametroDeData] ou no antigo
/// `aaaa-mm-dd`: links compartilhados e lembretes gravados antes da troca
/// continuam abrindo o dia certo. Nulo para valor ausente ou inválido.
DateTime? dataDoParametro(String? texto) {
  if (texto == null) return null;
  final partes = texto.split('-');
  if (partes.length != 3) return null;
  final numeros = [for (final parte in partes) int.tryParse(parte)];
  if (numeros.any((numero) => numero == null)) return null;
  final valores = numeros.cast<int>();
  // O ano é o trecho de 4 dígitos: primeiro no formato antigo (aaaa-mm-dd),
  // último no brasileiro (dd-mm-aaaa). Sem nenhum dos dois, não é data.
  final anoPrimeiro = partes.first.length == 4;
  if (!anoPrimeiro && partes.last.length != 4) return null;
  final (ano, mes, dia) = anoPrimeiro
      ? (valores[0], valores[1], valores[2])
      : (valores[2], valores[1], valores[0]);
  if (mes < 1 || mes > 12 || dia < 1 || dia > 31) return null;
  final data = DateTime(ano, mes, dia);
  // 31 de fevereiro vira 2 de março no DateTime: o ida e volta recusa.
  return data.month == mes && data.day == dia ? data : null;
}
