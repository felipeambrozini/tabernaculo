part of 'planos.dart';

/// Os oito dias de "A Semana que Mudou o Mundo", a série de sermões.
///
/// Cada dia: título, descrição e os trechos de leitura
/// (livro, capítulo, de versículo, até versículo) — versículos nulos =
/// capítulo inteiro, como em [_diasDoPlanoDeJesus].
const _diasDoPlanoDaSemana =
    <
      ({
        String titulo,
        String descricao,
        List<(String, int, int?, int?)> faixas,
      })
    >[
      (
        titulo: 'Domingo de Ramos (A Entrada Triunfal)',
        descricao:
            'A chegada do Rei humilde a Jerusalém, a aclamação das multidões '
            'e o pranto de Jesus sobre a cidade.',
        faixas: [
          ('mateus', 21, 1, 11),
          ('marcos', 11, 1, 11),
          ('lucas', 19, 28, 44),
          ('joao', 12, 12, 19),
        ],
      ),
      (
        titulo:
            'Segunda-feira (A Autoridade sobre o Templo e a Figueira Estéril)',
        descricao:
            'A purificação da casa de oração, a figueira amaldiçoada e o '
            'anúncio da glorificação do Filho do Homem pela cruz.',
        faixas: [
          ('mateus', 21, 12, 22),
          ('marcos', 11, 12, 19),
          ('lucas', 19, 45, 48),
          ('joao', 12, 20, 36),
        ],
      ),
      (
        titulo: 'Terça-feira (Os Confrontos no Templo e o Sermão Profético)',
        descricao:
            'Os debates com os líderes religiosos, as parábolas de juízo, a '
            'oferta da viúva pobre, os ais contra a hipocrisia e as profecias '
            'sobre o fim dos tempos.',
        faixas: [
          ('mateus', 21, 23, 46),
          ('mateus', 22, 1, 46),
          ('mateus', 23, 1, 39),
          ('mateus', 24, 1, 51),
          ('mateus', 25, 1, 46),
          ('marcos', 11, 20, 33),
          ('marcos', 12, 1, 44),
          ('marcos', 13, 1, 37),
          ('lucas', 20, 1, 47),
          ('lucas', 21, 1, 38),
          ('joao', 12, 37, 50),
        ],
      ),
      (
        titulo: 'Quarta-feira (O Recolhimento em Betânia e a Traição)',
        descricao:
            'A unção de Jesus com perfume precioso em Betânia, a conspiração '
            'dos sacerdotes e o pacto de Judas Iscariotes para entregá-Lo.',
        faixas: [
          ('mateus', 26, 1, 16),
          ('marcos', 14, 1, 11),
          ('lucas', 22, 1, 6),
          ('joao', 12, 1, 11),
        ],
      ),
      (
        titulo: 'Quinta-feira (A Última Ceia, o Getsêmani e a Prisão)',
        descricao:
            'O lava-pés, a instituição da Nova Aliança, o discurso de '
            'despedida, a Oração Sacerdotal, a agonia no Getsêmani e a prisão '
            'de Jesus.',
        faixas: [
          ('mateus', 26, 17, 56),
          ('marcos', 14, 12, 52),
          ('lucas', 22, 7, 53),
          ('joao', 13, 1, 38),
          ('joao', 14, 1, 31),
          ('joao', 15, 1, 27),
          ('joao', 16, 1, 33),
          ('joao', 17, 1, 26),
          ('joao', 18, 1, 11),
        ],
      ),
      (
        titulo: 'Sexta-feira (O Julgamento, a Crucificação e o Sepultamento)',
        descricao:
            'O interrogatório no Sinédrio, a negação de Pedro, a sentença '
            'diante de Pilatos, a crucificação no Gólgota, a morte sacrificial '
            'e o sepultamento.',
        faixas: [
          ('mateus', 26, 57, 75),
          ('mateus', 27, 1, 61),
          ('marcos', 14, 53, 72),
          ('marcos', 15, 1, 47),
          ('lucas', 22, 54, 71),
          ('lucas', 23, 1, 56),
          ('joao', 18, 12, 40),
          ('joao', 19, 1, 42),
        ],
      ),
      (
        titulo: 'Sábado (O Silêncio do Túmulo)',
        descricao:
            'A guarda diante da sepultura lacrada: o Filho de Deus descansa, '
            'e a promessa espera o amanhecer.',
        faixas: [('mateus', 27, 62, 66)],
      ),
      (
        titulo: 'Domingo (A Ressurreição)',
        descricao:
            'O túmulo vazio no primeiro dia da semana, as aparições do Cristo '
            'ressurreto e a comissão aos discípulos.',
        faixas: [
          ('mateus', 28, 1, 20),
          ('marcos', 16, 1, 20),
          ('lucas', 24, 1, 53),
          ('joao', 20, 1, 31),
          ('joao', 21, 1, 25),
        ],
      ),
    ];
