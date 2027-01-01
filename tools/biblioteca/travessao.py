"""Restaura o travessao do original nas traducoes de Spurgeon.

  travessao.py lotes <obra> <pasta> <n>   divide o trabalho em n lotes de texto
  travessao.py aplicar <obra> <trocas.json>   confere e grava as trocas
  travessao.py resumo <obra>   travessoes no ingles e no portugues

<obra> e o slug. O ingles vem de <slug>_en.json (do disco ou do git) e o
portugues, do app ou, se a obra ainda nao saiu, da pasta <slug>_pt.

<trocas.json> e uma lista de {"f": "01", "p": 12, "de": "...", "para": "..."}.
Uma troca so entra se as palavras forem as mesmas: muda apenas a pontuacao.
"""
import json
import re
import subprocess
import sys
from pathlib import Path

AQUI = Path(__file__).parent
TRACO = re.compile(r"\s*(?:—|--)\s*")
FRASE = re.compile(r'(?<=[.!?])["”’)]*\s+(?=["“‘(]*[A-Z0-9])')

FRASE_PT = re.compile(r'(?<=[.!?])\s+|(?<=[.!?]["\')])\s+')
REFERENCIA = re.compile(r"\s*—\s*(?=(?:[1-3] )?[A-Z][A-Za-z ]+ \d+:\d+)")


def original(obra):
    """Os capitulos em ingles: do disco ou, se ja apagado, do historico do git."""
    nome = f"{obra}_en.json"
    if (AQUI / nome).exists():
        return json.loads((AQUI / nome).read_text("utf-8"))["capitulos"]
    rev = subprocess.run(
        ["git", "log", "--all", "--diff-filter=AM", "-1", "--format=%H", "--", nome],
        cwd=AQUI, capture_output=True, text=True, check=True,
    ).stdout.strip()
    if not rev:
        sys.exit(f"{obra}: sem o original em ingles ({nome}); coloque o arquivo em {AQUI}")
    texto = subprocess.run(
        ["git", "show", f"{rev}:tools/biblioteca/{nome}"],
        cwd=AQUI, capture_output=True, check=True,
    ).stdout.decode("utf-8")
    return json.loads(texto)["capitulos"]


def traducoes(obra):
    """A pasta do portugues: a do app se a obra ja saiu, senao a <obra>_pt."""
    for pasta in (AQUI.parents[1] / "assets" / "biblioteca").glob(f"*/{obra}"):
        if (pasta / "1.json").exists():
            return pasta
    return AQUI / f"{obra}_pt"


def pares(obra):
    """(arquivo, ingles, portugues) de cada texto ja traduzido."""
    ingles = original(obra)
    arquivos = [a for a in traducoes(obra).glob("*.json") if re.fullmatch(r"\d+", a.stem)]
    for arq in sorted(arquivos, key=lambda a: int(a.stem)):
        if int(arq.stem) > len(ingles):
            print("SEM ORIGINAL", arq.stem)
            continue
        yield arq, ingles[int(arq.stem) - 1], json.loads(arq.read_text("utf-8"))


def palavras(texto):
    return re.findall(r"\w+", texto.casefold())


def recorte(en, pt, frases):
    """So as frases do portugues perto de onde o ingles tem travessao."""
    if len(pt) < 900:
        return pt
    partes, pos = [], 0
    for f in FRASE_PT.split(pt):
        ini = pt.index(f, pos)
        pos = ini + len(f)
        partes.append((ini / len(pt), pos / len(pt), f))
    folga, fica = 300 / len(pt) + 0.03, set()
    for f in frases:
        ini = en.find(f)
        a, b = ini / len(en) - folga, (ini + len(f)) / len(en) + folga
        fica |= {k for k, (x, y, _) in enumerate(partes) if y > a and x < b}
    saida, antes = [], -1
    for k in sorted(fica):
        saida.append(("[...] " if k != antes + 1 else "") + partes[k][2])
        antes = k
    return " ".join(saida)


def lotes(obra, pasta, n):
    blocos = []
    for arq, en, pt in pares(obra):
        if len(en["paragrafos"]) != len(pt["paragrafos"]):
            print("PARAGRAFOS DIFERENTES", arq.stem, len(en["paragrafos"]), len(pt["paragrafos"]))
            continue
        itens = []
        for i, (a, b) in enumerate(zip(en["paragrafos"], pt["paragrafos"])):
            a = REFERENCIA.sub(" ", a)
            frases = [f for f in FRASE.split(a) if TRACO.search(f)]
            if frases and "—" not in b:
                itens.append(f"## {arq.stem} p{i}\nEN: " + " / ".join(frases) + f"\nPT: {recorte(a, b, frases)}\n")
        if itens:
            blocos.append("\n".join(itens))
    Path(pasta).mkdir(parents=True, exist_ok=True)
    total, alvo, k, atual = sum(map(len, blocos)), 0, 1, []
    alvo = total / int(n)
    for b in blocos:
        atual.append(b)
        if sum(map(len, atual)) >= alvo and k < int(n):
            (Path(pasta) / f"lote{k:02}.txt").write_text("\n".join(atual), "utf-8", newline="\n")
            k, atual = k + 1, []
    (Path(pasta) / f"lote{k:02}.txt").write_text("\n".join(atual), "utf-8", newline="\n")
    print(len(blocos), "textos,", total, "caracteres,", k, "lotes")


def aplicar(obra, caminho):
    trocas, ok, erros = json.loads(Path(caminho).read_text("utf-8")), 0, []
    por_arquivo = {}
    for t in trocas:
        por_arquivo.setdefault(t["f"], []).append(t)
    for f, lista in por_arquivo.items():
        arq = traducoes(obra) / f"{f}.json"
        bruto = arq.read_bytes().decode("utf-8")
        d = json.loads(bruto)
        for t in lista:
            par, de, para = d["paragrafos"][t["p"]], t["de"], t["para"]
            if par.count(de) != 1:
                if par.count(para) != 1:
                    erros.append((f, t["p"], f"trecho aparece {par.count(de)}x", de[:60]))
            elif palavras(de) != palavras(para):
                erros.append((f, t["p"], "palavras mudaram", de[:60]))
            elif "—" not in para or re.search(r"[–‘’“”]|--|\S—|—[^\s\"',.;:!?)]|,\s*—|—\s*,|  ", para):
                erros.append((f, t["p"], "forma do travessao", para[:60]))
            elif de.count('"') != para.count('"'):
                erros.append((f, t["p"], "aspas mudaram", de[:60]))
            else:
                d["paragrafos"][t["p"]] = par.replace(de, para)
                ok += 1
        novo = json.dumps(d, ensure_ascii=False, indent=2).replace("\n", "\r\n" if "\r\n" in bruto else "\n")
        arq.write_bytes((novo + ("\n" if bruto.endswith("\n") else "")).encode("utf-8"))
    print(ok, "trocas gravadas,", len(erros), "recusadas")
    for e in erros:
        print(*e, sep=" | ")


def resumo(obra):
    a = b = fora = 0
    for _, en, pt in pares(obra):
        a += sum(len(TRACO.findall(p)) for p in en["paragrafos"])
        b += sum(p.count("—") for p in pt["paragrafos"])
        fora += len(en["paragrafos"]) != len(pt["paragrafos"])
    print(f"{obra}: ingles {a}, portugues {b}, capitulos com outra divisao de paragrafos {fora}")


if __name__ == "__main__":
    {"lotes": lotes, "aplicar": aplicar, "resumo": resumo}[sys.argv[1]](*sys.argv[2:])
