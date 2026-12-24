"""Gera lib/dados/ligacoes_da_biblia.dart: os capítulos da Biblioteca que
tratam de cada capítulo da Bíblia.

Rode na raiz do projeto, e de novo sempre que um título ou a ordem dos
capítulos destes livros mudar (test/ligacoes_da_biblia_test.dart acusa):

    python tools/biblioteca/ligacoes_da_biblia.py
    fvm dart format lib/dados/ligacoes_da_biblia.dart

- Tesouro de Davi: um capítulo por salmo; Alfabeto de Ouro: o Salmo 119, uma
  letra a cada oito versículos; O Evangelho do Reino: um capítulo de Mateus
  por capítulo.
- Esboços de Sermões: o texto-base abre o primeiro parágrafo.
- Cristo no Antigo Testamento: a referência fecha a citação do texto-base,
  nos parágrafos logo abaixo da linha "Pregado...".
"""

import json
import re
import sys

SAIDA = "lib/dados/ligacoes_da_biblia.dart"

# Textos-base que o parágrafo não traz por extenso no formato comum.
A_MAO = {
    "Amor questionado e confirmado": [("malaquias", 1, 2)],
    "Saúde da alma": [("3joao", 1, 2)],
    "A doxologia de Judas": [("judas", 1, 24)],
}


def canon():
    """Nome por extenso -> slug, e a posição de cada livro."""
    fonte = open("lib/dados/canon.dart", encoding="utf-8").read()
    livros = re.findall(r"Livro\(\s*'([a-z0-9]+)',\s*'([^']+)'", fonte)
    assert len(livros) == 66, len(livros)
    return {nome: slug for slug, nome in livros}, [s for s, _ in livros]


def capitulos(slug):
    with open(f"assets/livros/{slug}.json", encoding="utf-8") as f:
        return json.load(f)["capitulos"]


def main():
    nomes, ordem = canon()
    nomes["Salmo"] = "salmos"
    nomes["Cantares"] = "cantares"
    nomes["Oséias"] = "oseias"
    alternativas = "|".join(sorted(map(re.escape, nomes), key=len, reverse=True))
    referencia = re.compile(rf"({alternativas}) (\d+):(\d+)")
    # Outro capítulo do mesmo livro na mesma referência ("62:11, 12 e 63:1").
    outro = re.compile(r"[\d,\- ]*(?: e |; )(\d+):(\d+)")
    # (livro, capítulo) -> [(versículo, ordem da obra, slug, n, título)]
    ligacoes = {}

    def ligar(livro, capitulo, versiculo, obra, n, titulo):
        lista = ligacoes.setdefault((livro, capitulo), [])
        if not any(o == obra and m == n for _, o, m, _ in lista):
            lista.append((versiculo, obra, n, titulo))

    for n, c in enumerate(capitulos("tesouro_de_davi"), 1):
        salmo = int(re.fullmatch(r"Salmo (\d+)", c["titulo"])[1])
        ligar("salmos", salmo, 0, "tesouro_de_davi", n, c["titulo"])
    for n, c in enumerate(capitulos("alfabeto_de_ouro"), 1):
        m = re.search(r"versículos (\d+) a \d+", c["titulo"])
        if m:
            ligar("salmos", 119, int(m[1]), "alfabeto_de_ouro", n, c["titulo"])
    for n, c in enumerate(capitulos("o_evangelho_do_reino"), 1):
        numero = int(re.fullmatch(r"Capítulo (\d+)", c["titulo"])[1])
        ligar("mateus", numero, 0, "o_evangelho_do_reino", n, c["titulo"])

    sem_texto = []

    def pelo_texto_base(obra, n, titulo, achados):
        if titulo in A_MAO:
            achados = A_MAO[titulo]
        if not achados:
            sem_texto.append((obra, n, titulo))
        for livro, cap, versiculo in achados:
            ligar(livro, cap, versiculo, obra, n, titulo)

    def ler(m, texto):
        livro = nomes[m[1]]
        achados = [(livro, int(m[2]), int(m[3]))]
        mais = outro.match(texto, m.end(3))
        if mais:
            achados.append((livro, int(mais[1]), int(mais[2])))
        return achados

    for n, c in enumerate(capitulos("cristo_no_antigo_testamento"), 1):
        if c["titulo"] == "Prefácio":
            continue
        achados = []
        for p in c["paragrafos"][1:4]:
            # Só a referência colada ao fecho das aspas, no fim do parágrafo.
            for m in re.finditer(rf'"\s*\(?{referencia.pattern}[^"]*$', p):
                achados += ler(m, p)
        pelo_texto_base("cristo_no_antigo_testamento", n, c["titulo"], achados)
    for n, c in enumerate(capitulos("esbocos_de_sermoes"), 1):
        p = c["paragrafos"][0]
        m = referencia.match(p)
        pelo_texto_base("esbocos_de_sermoes", n, c["titulo"], ler(m, p) if m else [])

    if sem_texto:
        sys.exit(f"Sem texto-base, acrescente em A_MAO: {sem_texto}")

    linhas = [
        "// Gerado por tools/biblioteca/ligacoes_da_biblia.py: não edite à mão.",
        "",
        "/// Os capítulos da Biblioteca sobre cada capítulo da Bíblia, na ordem dos",
        "/// versículos. A chave é `livro.capitulo` (`salmos.23`); `capitulo` conta a",
        "/// partir de 1, como na rota. Índice pronto para o leitor da Bíblia não",
        "/// precisar carregar os livros.",
        "const ligacoesDaBiblia =",
        "    <String, List<({String slug, int capitulo, String titulo})>>{",
    ]
    for livro, cap in sorted(ligacoes, key=lambda k: (ordem.index(k[0]), k[1])):
        linhas.append(f"  '{livro}.{cap}': [")
        for _, obra, n, titulo in sorted(ligacoes[livro, cap], key=lambda x: x[0]):
            texto = titulo.replace("\\", "\\\\").replace("'", "\\'").replace("$", "\\$")
            linhas.append(f"    (slug: '{obra}', capitulo: {n}, titulo: '{texto}'),")
        linhas.append("  ],")
    linhas.append("};")
    with open(SAIDA, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(linhas) + "\n")
    print(f"{sum(map(len, ligacoes.values()))} ligações em {len(ligacoes)} capítulos")
    if "--listar" in sys.argv:
        for k, v in ligacoes.items():
            for item in v:
                print(*k, *item, sep=" | ")


main()
