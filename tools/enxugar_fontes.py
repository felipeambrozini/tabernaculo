"""Enxuga as fontes variáveis de assets/fontes para o que o app escreve.

Cinzel e Montserrat completas somam cerca de 870 KB e entram no pré-cache
do PWA e na frente do primeiro texto. O app escreve em português: os textos
de assets/ só usam, além do latim, pontuação geral (“ ” — ’ …) e meia dúzia
de letras gregas, que nenhuma das duas fontes tem (já caem na fonte de
reserva do aparelho). O resto do arquivo é cirílico, vietnamita e afins.

O corte mantém latim, latim estendido, diacríticos combinantes, pontuação,
moedas, símbolos de letra, setas, operadores matemáticos básicos e
ligaduras, com o eixo `wght` inteiro: o desenho não muda, só o tamanho
(Montserrat de ~745 KB para ~203 KB, Cinzel de ~125 KB para ~72 KB).

Uso, da raiz do repositório, uma vez por troca de arquivo de fonte:

    pip install fonttools
    python -X utf8 tools/enxugar_fontes.py

Rodar de novo sobre a fonte já enxugada não muda nada. Depois, conferir
no app os pesos 600 e 700 da Cinzel e os da Montserrat (eixo `wght`).
"""

import subprocess
import sys
from pathlib import Path

UNICODES = (
    "U+0000-024F,U+0300-036F,U+2000-206F,U+2070-209F,U+20A0-20BF,"
    "U+2100-214F,U+2190-21FF,U+2200-22FF,U+FB00-FB04"
)
# tnum é o tabularFigures dos números de capítulo e do tempo do áudio;
# ccmp/mark/mkmk são os diacríticos combinantes; o resto é o uso comum.
FEATURES = "kern,liga,tnum,ccmp,locl,mark,mkmk,frac,ordn,sups,subs"
FONTES = ("Cinzel-Variable.ttf", "Montserrat-Variable.ttf")


def main() -> int:
    pasta = Path(__file__).resolve().parent.parent / "assets" / "fontes"
    for nome in FONTES:
        fonte = pasta / nome
        temporario = fonte.with_suffix(".enxuta.ttf")
        antes = fonte.stat().st_size
        subprocess.run(
            [
                sys.executable,
                "-m",
                "fontTools.subset",
                str(fonte),
                f"--output-file={temporario}",
                f"--unicodes={UNICODES}",
                f"--layout-features={FEATURES}",
            ],
            check=True,
        )
        temporario.replace(fonte)
        depois = fonte.stat().st_size
        print(f"{nome}: {antes} -> {depois} bytes")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
