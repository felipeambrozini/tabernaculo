"""Converte o render de uma capa (PNG ou WebP sobre fundo claro) em WebP 225x300 com fundo transparente.

Uso: python tools/capa_para_webp.py <imagem> <slug>   (grava assets/imagens/capa_<slug>.webp)

O fundo é o que se liga à borda da imagem e é claro e sem cor (branco ou creme); a sombra de contato sai junto.
O bloco de páginas do topo, que tem a cor do fundo mas a textura das folhas, é mantido no livro.
O livro é recortado rente e encaixado em 225x300, como as outras capas.
"""

import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

DESTINO = Path(__file__).resolve().parent.parent / "assets" / "imagens"
LARGURA, ALTURA = 225, 300
BRILHO_MINIMO_DO_FUNDO = 130
SATURACAO_MAXIMA_DO_FUNDO = 50
LIMIAR_DE_TEXTURA = 2.5
ALTURA_MAXIMA_DE_PAGINAS = 120


def mascara_do_livro(rgb: np.ndarray) -> np.ndarray:
    claro_e_sem_cor = (rgb.min(axis=2) >= BRILHO_MINIMO_DO_FUNDO) & (
        rgb.max(axis=2).astype(int) - rgb.min(axis=2) <= SATURACAO_MAXIMA_DO_FUNDO
    )
    rotulos, _ = ndimage.label(claro_e_sem_cor)
    borda = np.unique(np.concatenate([rotulos[0], rotulos[-1], rotulos[:, 0], rotulos[:, -1]]))
    fundo = np.isin(rotulos, borda[borda > 0])
    livro = ndimage.binary_opening(~fundo, structure=np.ones((5, 5)))
    rotulos, quantidade = ndimage.label(livro)
    maior = np.argmax(ndimage.sum(livro, rotulos, range(1, quantidade + 1))) + 1
    return ndimage.binary_fill_holes(rotulos == maior)


def extensao_das_paginas(rgb: np.ndarray, livro: np.ndarray) -> np.ndarray:
    """Estende o livro para cima sobre o bloco de páginas do topo.

    As páginas têm a cor do fundo, mas não a lisura: as linhas das folhas formam
    uma textura fina que o fundo não tem. O recorte sobe enquanto a textura
    cobre boa parte da largura do livro, e cada linha entra com a largura da
    própria página.
    """
    cinza = rgb.mean(axis=2)
    alta = cinza - ndimage.uniform_filter(cinza, size=9)
    textura = np.sqrt(np.maximum(ndimage.uniform_filter(alta ** 2, size=15), 0))
    texturizado = textura > LIMIAR_DE_TEXTURA
    ys, xs = np.where(livro)
    topo, esquerda, direita = ys.min(), xs.min(), xs.max()
    linhas = []
    vazias = 0
    y = topo - 1
    while y >= 0 and vazias <= 4 and topo - y <= ALTURA_MAXIMA_DE_PAGINAS:
        faixa = texturizado[y, esquerda:direita + 1]
        if faixa.mean() > 0.25:
            inicio = esquerda + int(np.argmax(faixa))
            fim = esquerda + len(faixa) - 1 - int(np.argmax(faixa[::-1]))
            linhas.append((y, inicio, fim))
            vazias = 0
        else:
            vazias += 1
        y -= 1
    for y, inicio, fim in linhas:
        livro[y, inicio:fim + 1] = True
    return livro


def converter(origem: Path, slug: str) -> Path:
    imagem = Image.open(origem).convert("RGB")
    rgb = np.array(imagem)
    livro = extensao_das_paginas(rgb, mascara_do_livro(rgb))
    recuada = ndimage.binary_erosion(livro, iterations=1)
    alfa = ndimage.gaussian_filter(recuada.astype(float), 0.8)
    rgba = imagem.convert("RGBA")
    rgba.putalpha(Image.fromarray((alfa * 255).astype(np.uint8)))
    rgba = rgba.crop(rgba.getchannel("A").point(lambda v: 255 if v > 8 else 0).getbbox())
    escala = min(ALTURA / rgba.height, LARGURA / rgba.width)
    rgba = rgba.resize((round(rgba.width * escala), round(rgba.height * escala)), Image.LANCZOS)
    tela = Image.new("RGBA", (LARGURA, ALTURA), (0, 0, 0, 0))
    tela.paste(rgba, ((LARGURA - rgba.width) // 2, (ALTURA - rgba.height) // 2))
    saida = DESTINO / f"capa_{slug}.webp"
    tela.save(saida, "WEBP", quality=82, method=6, alpha_quality=90)
    return saida


if __name__ == "__main__":
    print(converter(Path(sys.argv[1]), sys.argv[2]))
