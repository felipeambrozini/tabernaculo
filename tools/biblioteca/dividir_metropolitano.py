# Divide o _en completo do Púlpito do Tabernáculo Metropolitano em um JSON
# por sermão, no formato que o app lê (ver TRADUCAO.md, "Tamanho"):
#
#   assets/biblioteca/sermoes/o_pulpito_do_tabernaculo_metropolitano/
#     indice_en.json   {slug, capitulos: [{titulo, numero, ano, tema,
#                                          arquivo, inicio}]}
#     1_en.json        {titulo, numero, ano, tema, paragrafos}
#     ...
#     3225_en.json
#
# Nome sem zero à esquerda (decisão do usuário em 28/12/2026): 1, não
# 0001. Divisão antiga com zero é renomeada pelo
# tools/biblioteca/ajustar_metropolitano.py; o app aceita os dois nomes.
#
# `inicio` traz os 4 primeiros parágrafos de cada sermão, para o sumário e
# os filtros sem ler os 3.225 arquivos. Nada se traduz aqui: numero sai do
# título ("348. ..."), ano da linha "Delivered on ..." (ou do título) e
# tema fica nulo até a tradução classificar. Todos os arquivos levam _en e
# ficam fora do git (assets/biblioteca/**/*_en.json no .gitignore).
#
# Só depois de conferir a contagem (3.225 sermões mais o índice), os
# parágrafos e o índice relido é que o _en completo sai de assets/ e volta
# para tools/biblioteca/, fora de assets/: ele é só a fonte da divisão, não
# o formato de trabalho. Se já houver um _en completo em tools/biblioteca/,
# ele só é mantido se for idêntico ao de assets/ (aí o de assets/ sai); se
# for diferente, o script para sem apagar nada.
#
# Uso, da raiz do repositório:
#   python tools/biblioteca/dividir_metropolitano.py
#
# Rode com `python -X utf8` se o console reclamar de acento.

import argparse
import hashlib
import json
import re
import shutil
import sys
from pathlib import Path

RAIZ = Path(__file__).resolve().parents[2]
SLUG = 'o_pulpito_do_tabernaculo_metropolitano'
FONTES = [
    RAIZ / 'assets' / 'biblioteca' / 'livros' / f'{SLUG}_en.json',
    RAIZ / 'assets' / 'livros' / f'{SLUG}_en.json',
    RAIZ / 'tools' / 'biblioteca' / f'{SLUG}_en.json',
]
DESTINO = RAIZ / 'assets' / 'biblioteca' / 'sermoes' / SLUG
COMPLETO_EM_TOOLS = RAIZ / 'tools' / 'biblioteca' / f'{SLUG}_en.json'
ESPERADO = 3225


def numero_do_titulo(titulo):
    achado = re.match(r'\s*(\d+)', titulo)
    return int(achado.group(1)) if achado else None


def ano_do_sermao(capitulo):
    # Mesma derivação do app (Biblioteca._comMetadadosDoIngles): o ano mora
    # no título ou no primeiro parágrafo, a linha "Delivered on ...".
    trechos = [capitulo['titulo']]
    if capitulo['paragrafos']:
        trechos.append(capitulo['paragrafos'][0])
    for trecho in trechos:
        achado = re.search(r'\b(18\d\d)\b', trecho)
        if achado:
            return int(achado.group(1))
    return None


def gravar(caminho, dados):
    with open(caminho, 'w', encoding='utf-8', newline='\n') as f:
        json.dump(dados, f, ensure_ascii=False, indent=2)
        f.write('\n')


def sha256(caminho):
    h = hashlib.sha256()
    with open(caminho, 'rb') as f:
        for bloco in iter(lambda: f.read(1024 * 1024), b''):
            h.update(bloco)
    return h.hexdigest()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--fonte', type=Path, help='o _en completo (padrão: procura nos lugares conhecidos)')
    parser.add_argument('--destino', type=Path, default=DESTINO, help='pasta dos JSON por sermão')
    parser.add_argument('--esperado', type=int, default=ESPERADO, help='número de sermões esperado')
    parser.add_argument('--sem-mover', action='store_true', help='não move o _en completo para tools/biblioteca/')
    args = parser.parse_args()

    fonte = args.fonte
    if fonte is None:
        fonte = next((p for p in FONTES if p.exists()), None)
    if fonte is None or not fonte.exists():
        print('ERRO: _en completo não encontrado em:')
        for p in FONTES:
            print(f'  {p}')
        return 1

    destino = args.destino
    destino.mkdir(parents=True, exist_ok=True)
    existentes = sorted(destino.glob('*_en.json'))
    if existentes:
        print(f'ERRO: já há {len(existentes)} arquivos _en em {destino}; '
              'nada foi sobrescrito. Apague-os antes de dividir de novo.')
        return 1

    print(f'Fonte: {fonte} ({fonte.stat().st_size / 1e6:.1f} MB)')
    with open(fonte, encoding='utf-8') as f:
        dados = json.load(f)
    capitulos = dados['capitulos']
    if dados.get('slug') != SLUG and args.fonte is None:
        print(f"ERRO: slug da fonte é {dados.get('slug')!r}, esperado {SLUG!r}.")
        return 1
    if len(capitulos) != args.esperado:
        print(f'ERRO: {len(capitulos)} capítulos na fonte, esperado {args.esperado}. Nada foi gravado.')
        return 1
    for i, capitulo in enumerate(capitulos, 1):
        if not isinstance(capitulo.get('titulo'), str) or not isinstance(capitulo.get('paragrafos'), list):
            print(f'ERRO: capítulo {i} sem titulo/paragrafos. Nada foi gravado.')
            return 1

    indice = {'slug': dados.get('slug', SLUG), 'capitulos': []}
    total_paragrafos = 0
    sem_numero = 0
    sem_ano = 0
    for i, capitulo in enumerate(capitulos, 1):
        arquivo = f'{i}_en.json'
        numero = capitulo.get('numero', numero_do_titulo(capitulo['titulo']))
        ano = capitulo.get('ano', ano_do_sermao(capitulo))
        tema = capitulo.get('tema')
        if numero is None:
            sem_numero += 1
        if ano is None:
            sem_ano += 1
        gravar(destino / arquivo, {
            'titulo': capitulo['titulo'],
            'numero': numero,
            'ano': ano,
            'tema': tema,
            'paragrafos': capitulo['paragrafos'],
        })
        indice['capitulos'].append({
            'titulo': capitulo['titulo'],
            'numero': numero,
            'ano': ano,
            'tema': tema,
            'arquivo': arquivo,
            'inicio': capitulo['paragrafos'][:4],
        })
        total_paragrafos += len(capitulo['paragrafos'])
    gravar(destino / 'indice_en.json', indice)

    # Conferência: contagem, índice relido e parágrafos de volta.
    gravados = sorted(p.name for p in destino.glob('*_en.json'))
    esperado_nomes = sorted([f'{i}_en.json' for i in range(1, args.esperado + 1)] + ['indice_en.json'])
    if gravados != esperado_nomes:
        print(f'ERRO: {len(gravados)} arquivos gravados, esperado {len(esperado_nomes)} '
              f'({args.esperado} sermões mais o índice). O _en completo não foi movido.')
        return 1
    with open(destino / 'indice_en.json', encoding='utf-8') as f:
        relido = json.load(f)
    if len(relido['capitulos']) != args.esperado:
        print('ERRO: índice relido com contagem errada. O _en completo não foi movido.')
        return 1
    conferidos = 0
    for entrada, original in zip(relido['capitulos'], capitulos):
        if entrada['inicio'] != original['paragrafos'][:4] or entrada['titulo'] != original['titulo']:
            print(f"ERRO: índice diverge da fonte em {entrada['arquivo']}. O _en completo não foi movido.")
            return 1
        with open(destino / entrada['arquivo'], encoding='utf-8') as f:
            sermao = json.load(f)
        if sermao['paragrafos'] != original['paragrafos'] or sermao['titulo'] != original['titulo']:
            print(f"ERRO: {entrada['arquivo']} diverge da fonte. O _en completo não foi movido.")
            return 1
        conferidos += len(sermao['paragrafos'])
    if conferidos != total_paragrafos:
        print('ERRO: total de parágrafos diverge. O _en completo não foi movido.')
        return 1

    numeros = [c['numero'] for c in indice['capitulos'] if c['numero'] is not None]
    print(f'OK: {args.esperado} sermões mais o índice em {destino}')
    print(f'  parágrafos: {total_paragrafos}; números {min(numeros)} a {max(numeros)}; '
          f'sem número: {sem_numero}; sem ano: {sem_ano}')

    if args.sem_mover:
        print('O _en completo ficou onde estava (--sem-mover).')
        return 0
    if fonte.resolve() == COMPLETO_EM_TOOLS.resolve():
        print(f'O _en completo já está em {COMPLETO_EM_TOOLS}, fora de assets/.')
        return 0
    if COMPLETO_EM_TOOLS.exists():
        if sha256(fonte) == sha256(COMPLETO_EM_TOOLS):
            fonte.unlink()
            print(f'O _en completo já estava idêntico em {COMPLETO_EM_TOOLS}; o de assets/ saiu.')
            return 0
        print(f'ERRO: já há um _en completo diferente em {COMPLETO_EM_TOOLS}; '
              'nada foi apagado nem sobrescrito. Confira os dois à mão.')
        return 1
    COMPLETO_EM_TOOLS.parent.mkdir(parents=True, exist_ok=True)
    shutil.move(str(fonte), str(COMPLETO_EM_TOOLS))
    print(f'O _en completo saiu de assets/ para {COMPLETO_EM_TOOLS}.')
    return 0


if __name__ == '__main__':
    sys.exit(main())
