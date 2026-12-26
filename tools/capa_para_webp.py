"""Converte o render de uma capa (PNG ou WebP sobre fundo claro) em WebP 450x600 com fundo transparente.

Uso: python tools/capa_para_webp.py <imagem> <slug>   (grava assets/imagens/capa_<slug>.webp)

O fundo é o que se liga à borda da imagem, é claro e sem cor (branco ou creme) e é liso; a sombra de contato sai junto.
O bloco de páginas do topo, que tem a cor do fundo mas não a lisura, e a lombada, que tem a cor do fundo mas o sombreado do couro, são mantidos no livro.
O livro é recortado rente e encaixado em 450x600, como as outras capas.
Um PNG que já vem com fundo transparente usa o próprio canal alfa e pula o recorte do fundo: é o caminho
para capa da mesma cor do fundo (livro creme sobre creme), que nenhum critério de pixel separa.
"""

import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

DESTINO = Path(__file__).resolve().parent.parent / "assets" / "imagens"
LARGURA, ALTURA = 450, 600
BRILHO_MINIMO_DO_FUNDO = 130
SATURACAO_MAXIMA_DO_FUNDO = 50
LIMIAR_DE_TEXTURA = 2.5
LIMIAR_DE_COR_DO_FUNDO = 35
ALTURA_MAXIMA_DE_PAGINAS = 120


def _textura(rgb: np.ndarray) -> np.ndarray:
    """Textura fina local: as linhas das folhas e os relevos da capa marcam,
    o fundo liso não."""
    cinza = rgb.mean(axis=2)
    alta = cinza - ndimage.uniform_filter(cinza, size=9)
    return np.sqrt(np.maximum(ndimage.uniform_filter(alta ** 2, size=15), 0))


def mascara_do_livro(rgb: np.ndarray) -> np.ndarray:
    claro_e_sem_cor = (rgb.min(axis=2) >= BRILHO_MINIMO_DO_FUNDO) & (
        rgb.max(axis=2).astype(int) - rgb.min(axis=2) <= SATURACAO_MAXIMA_DO_FUNDO
    )
    fundo_candidato = claro_e_sem_cor & (_textura(rgb) <= LIMIAR_DE_TEXTURA)
    rotulos, _ = ndimage.label(fundo_candidato)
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
    texturizado = _textura(rgb) > LIMIAR_DE_TEXTURA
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


def extensao_da_lombada(rgb: np.ndarray, livro: np.ndarray) -> np.ndarray:
    """Estende o livro sobre a lombada, que tem a cor do fundo mas o sombreado
    do couro.

    Entre o topo e a base do livro, cada coluna recebe o que não tem a cor do
    fundo de verdade (a moldura da imagem): a face da lombada entra, o fundo
    liso em volta fica fora. Sem isso, a lombada sai falhada, em faixas.
    """
    moldura = np.concatenate([rgb[:8].reshape(-1, 3), rgb[-8:].reshape(-1, 3),
                             rgb[:, :8].reshape(-1, 3), rgb[:, -8:].reshape(-1, 3)])
    fundo = np.median(moldura, axis=0)
    longe_do_fundo = np.abs(rgb.astype(int) - fundo).max(axis=2) > LIMIAR_DE_COR_DO_FUNDO
    ys, xs = np.where(livro)
    topo, base = ys.min(), ys.max()
    for x in range(xs.min(), xs.max() + 1):
        coluna = np.where(livro[topo:base + 1, x])[0]
        if len(coluna) < 2:
            continue
        inicio, fim = topo + coluna.min(), topo + coluna.max()
        livro[inicio:fim + 1, x] |= longe_do_fundo[inicio:fim + 1, x]
    return livro


def recortar_pelo_fundo(imagem: Image.Image) -> Image.Image:
    rgb = np.array(imagem.convert("RGB"))
    livro = extensao_da_lombada(rgb, extensao_das_paginas(rgb, mascara_do_livro(rgb)))
    recuada = ndimage.binary_erosion(livro, iterations=1)
    alfa = ndimage.gaussian_filter(recuada.astype(float), 0.8)
    rgba = imagem.convert("RGBA")
    rgba.putalpha(Image.fromarray((alfa * 255).astype(np.uint8)))
    return rgba


def converter(origem: Path, slug: str) -> Path:
    imagem = Image.open(origem)
    if imagem.mode == "P" and "transparency" in imagem.info:
        imagem = imagem.convert("RGBA")
    transparente = imagem.mode == "RGBA" and imagem.getchannel("A").getextrema()[0] < 255
    rgba = imagem if transparente else recortar_pelo_fundo(imagem)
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
