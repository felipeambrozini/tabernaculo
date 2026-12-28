# Divide cada livro da Bíblia em um JSON por capítulo, no mesmo formato do
# Púlpito do Tabernáculo Metropolitano (ver tools/biblioteca/
# dividir_metropolitano.py): uma pasta por livro, com o índice leve ao lado
# dos capítulos.
#
#   assets/biblia/genesis/
#     indice.json   {slug, nome, abbrev, capitulos: [{numero, titulo,
#                                                     arquivo, versiculos}]}
#     1.json        {numero, titulo, versiculos: {"1": "...", ...}}
#     ...
#     50.json
#
# Nome sem zero à esquerda (decisão do usuário em 28/12/2026): 1, não
# 0001. Divisão já rodada com zero continua conferida e aceita como
# está, sem renomear, e o app lê os dois nomes na transição
# (lerAssetAceitandoZero).
#
# O índice não traz o texto dos versículos: só número, título do capítulo
# (o sobrescrito dos salmos mora nele), nome do arquivo e quantos
# versículos o capítulo tem. É o que o sumário lê sem abrir capítulo
# nenhum; a busca varre os arquivos de capítulo livro por livro, só quando
# a pessoa busca (ver Conteudo.buscar em lib/dados/conteudo.dart).
# Introduções, comentários e falas divinas ficam onde estão, um JSON por
# livro em assets/biblia/introducoes/, comentarios/ e falas_divinas/: esta
# divisão é só do texto da Bíblia.
#
# Conferência antes de tirar o arquivo antigo, livro por livro: os
# capítulos são gravados numa pasta temporária ao lado, relidos do disco e
# comparados com a fonte capítulo a capítulo (título e cada versículo),
# mais as contagens de capítulos e de versículos e o índice relido. Só
# depois de bater tudo é que a pasta temporária vira a pasta do livro e o
# assets/biblia/<slug>.json sai. Se algo divergir, o livro fica como
# estava e o script para com erro, sem apagar nada.
#
# Idempotente: rodar de novo num livro já dividido só confere o índice
# contra os arquivos de capítulo e não grava nada. Se o arquivo antigo e a
# pasta dividida existirem os dois (transição interrompida), os dois são
# comparados: batendo, o antigo sai; divergindo, o script para sem apagar
# nem sobrescrever, para a conferência ser à mão.
#
# O pubspec.yaml ganha uma entrada de asset por pasta de livro
# (assets/biblia/<slug>/), porque a entrada da pasta pai não inclui as
# subpastas. Entrada que já existe não se repete.
#
# Uso, da raiz do repositório:
#   python tools/biblia/dividir_biblia.py
#   python tools/biblia/dividir_biblia.py --livro genesis --livro salmos
#   python tools/biblia/dividir_biblia.py --manter-antigo
#
# Rode com `python -X utf8` se o console reclamar de acento.

import argparse
import json
import shutil
import sys
from pathlib import Path

RAIZ = Path(__file__).resolve().parents[2]
BIBLIA = RAIZ / 'assets' / 'biblia'
PUBSPEC = RAIZ / 'pubspec.yaml'
# O cânon fechado: com os 66 livros na rodada, as contagens têm de bater
# com estes totais (os mesmos que test/conteudo_test.dart cobra).
LIVROS_ESPERADOS = 66
CAPITULOS_ESPERADOS = 1189
VERSICULOS_ESPERADOS = 31102


class Divergencia(Exception):
    pass


def gravar(caminho, dados):
    with open(caminho, 'w', encoding='utf-8', newline='\n') as f:
        json.dump(dados, f, ensure_ascii=False, indent=2)
        f.write('\n')


def ler(caminho):
    with open(caminho, encoding='utf-8') as f:
        return json.load(f)


def conferir_fonte(slug, dados):
    """A estrutura que o app espera do JSON único, antes de dividir."""
    if dados.get('slug') != slug:
        raise Divergencia(f"slug da fonte é {dados.get('slug')!r}, esperado {slug!r}")
    capitulos = dados.get('capitulos')
    if not isinstance(capitulos, dict) or not capitulos:
        raise Divergencia('fonte sem capitulos')
    numeros = sorted(int(n) for n in capitulos)
    if numeros != list(range(1, len(numeros) + 1)):
        raise Divergencia(f'capítulos não são 1..{len(numeros)}: {numeros[:5]}...')
    for numero in numeros:
        capitulo = capitulos[str(numero)]
        if not isinstance(capitulo.get('titulo'), str):
            raise Divergencia(f'capítulo {numero} sem titulo')
        versiculos = capitulo.get('versiculos')
        if not isinstance(versiculos, dict) or not versiculos:
            raise Divergencia(f'capítulo {numero} sem versiculos')
        numeros_v = sorted(int(v) for v in versiculos)
        if numeros_v != list(range(1, len(numeros_v) + 1)):
            raise Divergencia(f'capítulo {numero}: versículos não são 1..{len(numeros_v)}')
        for versiculo, texto in versiculos.items():
            if not isinstance(texto, str) or not texto.strip():
                raise Divergencia(f'{numero}:{versiculo} vazio ou não é texto')
    return numeros


def indice_de(slug, dados, numeros):
    return {
        'slug': slug,
        'nome': dados.get('nome', ''),
        'abbrev': dados.get('abbrev', ''),
        'capitulos': [
            {
                'numero': numero,
                'titulo': dados['capitulos'][str(numero)]['titulo'],
                'arquivo': f'{numero}.json',
                'versiculos': len(dados['capitulos'][str(numero)]['versiculos']),
            }
            for numero in numeros
        ],
    }


def conferir_dividido(pasta, slug, dados=None):
    """Relê índice e capítulos do disco e confere um contra o outro e,
    quando a fonte vem junto, contra ela. Devolve (capítulos, versículos).
    """
    indice = ler(pasta / 'indice.json')
    if indice.get('slug') != slug:
        raise Divergencia(f"índice com slug {indice.get('slug')!r}, esperado {slug!r}")
    entradas = indice.get('capitulos')
    if not isinstance(entradas, list) or not entradas:
        raise Divergencia('índice sem capitulos')
    if dados is not None:
        # Divisão antiga com zero no nome confere igual: o que importa é
        # número, título e contagem, capítulo a capítulo.
        relido_sem_zero = {
            **indice,
            'capitulos': [
                {**entrada,
                 'arquivo': entrada.get('arquivo', '').lstrip('0') or '0.json'}
                for entrada in entradas
            ],
        }
        if relido_sem_zero != indice_de(slug, dados, conferir_fonte(slug, dados)):
            raise Divergencia('índice diverge da fonte')
    gravados = sorted(p.name for p in pasta.glob('*.json'))
    esperados = sorted([e['arquivo'] for e in entradas] + ['indice.json'])
    if gravados != esperados:
        raise Divergencia(
            f'{len(gravados)} arquivos na pasta, esperado {len(esperados)} '
            '(capítulos mais o índice)')
    total_versiculos = 0
    for posicao, entrada in enumerate(entradas, 1):
        if entrada.get('numero') != posicao:
            raise Divergencia(f"índice fora de ordem na posição {posicao}")
        capitulo = ler(pasta / entrada['arquivo'])
        if capitulo.get('numero') != posicao:
            raise Divergencia(f"{entrada['arquivo']} com numero {capitulo.get('numero')!r}")
        if capitulo.get('titulo') != entrada.get('titulo'):
            raise Divergencia(f"{entrada['arquivo']}: título diverge do índice")
        versiculos = capitulo.get('versiculos')
        if not isinstance(versiculos, dict) or len(versiculos) != entrada.get('versiculos'):
            raise Divergencia(f"{entrada['arquivo']}: contagem de versículos diverge do índice")
        if dados is not None:
            original = dados['capitulos'][str(posicao)]
            if capitulo['titulo'] != original['titulo'] or versiculos != original['versiculos']:
                raise Divergencia(f"{entrada['arquivo']} diverge da fonte")
        total_versiculos += len(versiculos)
    return len(entradas), total_versiculos


def dividir_livro(biblia, slug, manter_antigo):
    """Divide um livro. Devolve (capítulos, versículos, o que aconteceu)."""
    antigo = biblia / f'{slug}.json'
    pasta = biblia / slug

    if not antigo.exists():
        if not (pasta / 'indice.json').exists():
            raise Divergencia(f'nem {antigo} nem {pasta}/indice.json existem')
        capitulos, versiculos = conferir_dividido(pasta, slug)
        return capitulos, versiculos, 'já dividido, conferido'

    dados = ler(antigo)
    numeros = conferir_fonte(slug, dados)

    if pasta.exists():
        # Transição interrompida ou rodada repetida com o antigo ainda
        # presente: só tira o antigo se o dividido bater com ele inteiro.
        capitulos, versiculos = conferir_dividido(pasta, slug, dados)
        if manter_antigo:
            return capitulos, versiculos, 'dividido já batia com o antigo, mantido'
        antigo.unlink()
        return capitulos, versiculos, 'dividido já batia com a fonte, antigo saiu'

    temporaria = biblia / f'{slug}.dividindo'
    if temporaria.exists():
        shutil.rmtree(temporaria)
    temporaria.mkdir()
    try:
        for numero in numeros:
            capitulo = dados['capitulos'][str(numero)]
            gravar(temporaria / f'{numero}.json', {
                'numero': numero,
                'titulo': capitulo['titulo'],
                'versiculos': capitulo['versiculos'],
            })
        gravar(temporaria / 'indice.json', indice_de(slug, dados, numeros))
        capitulos, versiculos = conferir_dividido(temporaria, slug, dados)
        temporaria.rename(pasta)
    except BaseException:
        shutil.rmtree(temporaria, ignore_errors=True)
        raise
    # A pasta no lugar, relida mais uma vez antes de o antigo sair: é a
    # conferência do que o app vai ler, não da pasta temporária.
    conferir_dividido(pasta, slug, dados)
    if manter_antigo:
        return capitulos, versiculos, 'dividido e conferido, antigo mantido'
    antigo.unlink()
    return capitulos, versiculos, 'dividido e conferido, antigo saiu'


def garantir_pubspec(pubspec, slugs):
    """Uma entrada de asset por pasta de livro, sem repetir as que já há.
    Devolve quantas entraram."""
    linhas = pubspec.read_text(encoding='utf-8').splitlines(keepends=True)
    presentes = {linha.strip() for linha in linhas}
    faltantes = [s for s in slugs if f'- assets/biblia/{s}/' not in presentes]
    if not faltantes:
        return 0
    ancora = next(
        (i for i, linha in enumerate(linhas)
         if linha.strip() == '- assets/biblia/falas_divinas/'),
        None,
    )
    if ancora is None:
        raise Divergencia(
            'pubspec.yaml sem a entrada de assets/biblia/falas_divinas/, '
            'não sei onde pôr as pastas dos livros')
    novas = [
        '    # Um JSON por capítulo, com o índice leve ao lado: uma entrada\n',
        '    # por pasta de livro, porque a do pai não inclui as subpastas\n',
        '    # (tools/biblia/dividir_biblia.py).\n',
    ] + [f'    - assets/biblia/{s}/\n' for s in faltantes]
    linhas[ancora + 1:ancora + 1] = novas
    pubspec.write_text(''.join(linhas), encoding='utf-8', newline='\n')
    return len(faltantes)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--livro', action='append', dest='livros', metavar='SLUG',
                        help='divide só este livro (repetível); padrão: os 66')
    parser.add_argument('--raiz', type=Path, default=BIBLIA,
                        help='pasta da Bíblia (padrão: assets/biblia)')
    parser.add_argument('--manter-antigo', action='store_true',
                        help='confere a divisão mas não tira o JSON único')
    parser.add_argument('--sem-pubspec', action='store_true',
                        help='não mexe nas entradas de asset do pubspec.yaml')
    args = parser.parse_args()

    biblia = args.raiz
    if args.livros:
        slugs = args.livros
    else:
        # Os livros são os JSON únicos da pasta mais as pastas já
        # divididas; introducoes/, comentarios/ e falas_divinas/ são
        # pastas sem indice.json e ficam de fora.
        slugs = sorted(
            {p.stem for p in biblia.glob('*.json')}
            | {p.name for p in biblia.iterdir()
               if p.is_dir() and (p / 'indice.json').exists()}
        )
    if not slugs:
        print(f'ERRO: nenhum livro encontrado em {biblia}.')
        return 1

    total_capitulos = 0
    total_versiculos = 0
    for slug in slugs:
        try:
            capitulos, versiculos, feito = dividir_livro(
                biblia, slug, args.manter_antigo)
        except (Divergencia, OSError, ValueError) as erro:
            print(f'ERRO em {slug}: {erro}. Nada foi apagado deste livro.')
            return 1
        total_capitulos += capitulos
        total_versiculos += versiculos
        print(f'{slug}: {capitulos} capítulos, {versiculos} versículos, {feito}.')

    if len(slugs) == LIVROS_ESPERADOS and (
            total_capitulos != CAPITULOS_ESPERADOS
            or total_versiculos != VERSICULOS_ESPERADOS):
        print(f'ERRO: total de {total_capitulos} capítulos e {total_versiculos} '
              f'versículos, esperado {CAPITULOS_ESPERADOS} e {VERSICULOS_ESPERADOS}.')
        return 1
    print(f'OK: {len(slugs)} livros, {total_capitulos} capítulos, '
          f'{total_versiculos} versículos em {biblia}.')

    if not args.sem_pubspec and biblia.resolve() == BIBLIA.resolve():
        try:
            entraram = garantir_pubspec(PUBSPEC, slugs)
        except (Divergencia, OSError) as erro:
            print(f'ERRO no pubspec.yaml: {erro}')
            return 1
        print(f'pubspec.yaml: {entraram} entradas de asset novas.'
              if entraram else 'pubspec.yaml: entradas já estavam lá.')
    return 0


if __name__ == '__main__':
    sys.exit(main())
