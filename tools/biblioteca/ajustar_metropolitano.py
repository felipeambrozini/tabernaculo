# Renomeia os arquivos divididos do Púlpito do Tabernáculo Metropolitano
# tirando o zero à esquerda: 0001_en.json vira 1_en.json, e o `arquivo`
# de cada entrada do indice_en.json acompanha (decisão do usuário em
# 28/12/2026: nome de arquivo sem zero à esquerda, 1 e não 0001, nas
# divisões da Biblioteca, da Bíblia e dos devocionais). O Metropolitano
# foi dividido antes da regra, com zero; este script é o ajuste dele, e
# só dele: dividir obra nova é o tools/biblioteca/dividir_biblioteca.py,
# que já gera sem zero.
#
#   assets/biblioteca/sermoes/o_pulpito_do_tabernaculo_metropolitano/
#     indice_en.json   {slug, capitulos: [{titulo, numero, ano, tema,
#                                          arquivo, inicio}]}
#     1_en.json        {titulo, numero, ano, tema, paragrafos}
#     ...
#     3225_en.json
#
# Conferência antes e depois, sem traduzir nem mexer no texto: o índice é
# relido, a contagem tem de ser a esperada (3.225 sermões), o conjunto de
# arquivos na pasta tem de ser exatamente o do índice mais o índice, e
# cada capítulo confere com a entrada dele (título, número, ano, tema e
# `inicio` igual aos 4 primeiros parágrafos). Só então os arquivos são
# renomeados, o índice é regravado com os nomes novos e tudo é relido e
# conferido de novo, já sem zero. Colisão de nome (1_en.json e
# 0001_en.json os dois na pasta) para o script sem renomear nada.
#
# Idempotente: rodar de novo com os nomes já sem zero só confere índice,
# contagem e capítulos, e não grava nada. Índice apontando para um nome
# e arquivo com o outro (ajuste interrompido no meio) também se resolve:
# o que importa é cada entrada ter o seu arquivo, com ou sem zero, e o
# fim é sempre arquivo e índice sem zero.
#
# O app aceita os dois nomes na transição (lerAssetAceitandoZero), então
# rodar este script antes ou depois de atualizar o app não quebra a
# leitura. Os divididos do Metropolitano sobem no git como recurso
# extra: depois de rodar, os renomeados entram no próximo commit como
# renomeação, sem mudança de conteúdo além do índice.
#
# Uso, da raiz do repositório:
#   python -X utf8 tools/biblioteca/ajustar_metropolitano.py
#
# Rode com `python -X utf8` se o console reclamar de acento.

import argparse
import json
import re
import sys
from pathlib import Path

RAIZ = Path(__file__).resolve().parents[2]
SLUG = 'o_pulpito_do_tabernaculo_metropolitano'
PASTA = RAIZ / 'assets' / 'biblioteca' / 'sermoes' / SLUG
ESPERADO = 3225
# 0001_en.json, 1_en.json e, quando a tradução fechar, 1.json: número com
# ou sem zero, com ou sem _en. O índice é indice_en.json ou indice.json.
NOME_DO_CAPITULO = re.compile(r'^0*(\d+)(_en)?\.json$')


class Divergencia(Exception):
    pass


def ler(caminho):
    with open(caminho, encoding='utf-8') as f:
        return json.load(f)


def gravar(caminho, dados):
    with open(caminho, 'w', encoding='utf-8', newline='\n') as f:
        json.dump(dados, f, ensure_ascii=False, indent=2)
        f.write('\n')


def nome_sem_zero(arquivo):
    achado = NOME_DO_CAPITULO.match(arquivo)
    if not achado:
        raise Divergencia(f'arquivo fora do formato esperado: {arquivo!r}')
    return f"{int(achado.group(1))}{achado.group(2) or ''}.json"


def conferir(pasta, nome_do_indice, esperado, exigir_sem_zero=False):
    """Relê índice e capítulos e confere um contra o outro. Devolve
    (índice, renomeações {nome no disco: nome sem zero})."""
    indice = ler(pasta / nome_do_indice)
    if not isinstance(indice, dict) or indice.get('slug') != SLUG:
        raise Divergencia(
            f"índice com slug {indice.get('slug') if isinstance(indice, dict) else indice!r}, "
            f'esperado {SLUG!r}')
    entradas = indice.get('capitulos')
    if not isinstance(entradas, list) or len(entradas) != esperado:
        raise Divergencia(
            f'{len(entradas) if isinstance(entradas, list) else 0} '
            f'capítulos no índice, esperado {esperado}')

    # O arquivo de cada entrada pode estar com ou sem zero no disco e no
    # índice, mas tem de ser um só por capítulo, sem colisão: duas
    # entradas apontando para o mesmo nome sem zero param tudo.
    no_disco = {p.name for p in pasta.glob('*.json')}
    renomear = {}
    vistos = set()
    for posicao, entrada in enumerate(entradas, 1):
        arquivo = entrada.get('arquivo')
        if not isinstance(arquivo, str):
            raise Divergencia(f'capítulo {posicao} sem arquivo no índice')
        sem_zero = nome_sem_zero(arquivo)
        if sem_zero in vistos:
            raise Divergencia(
                f'duas entradas para o mesmo arquivo {sem_zero}: colisão, '
                'nada foi renomeado')
        vistos.add(sem_zero)
        # O nome no disco: o do índice, ou a variante com/sem zero dele.
        candidatos = [nome for nome in no_disco
                      if nome != nome_do_indice
                      and NOME_DO_CAPITULO.match(nome)
                      and nome_sem_zero(nome) == sem_zero]
        if len(candidatos) != 1:
            raise Divergencia(
                f'capítulo {posicao} ({arquivo}): {len(candidatos)} '
                'arquivos no disco para ele, esperado 1. Nada foi renomeado')
        if candidatos[0] != sem_zero:
            renomear[candidatos[0]] = sem_zero
        if exigir_sem_zero and arquivo != sem_zero:
            raise Divergencia(
                f'índice ainda aponta para {arquivo}, esperado {sem_zero}')
        capitulo = ler(pasta / candidatos[0])
        if capitulo.get('titulo') != entrada.get('titulo'):
            raise Divergencia(f'{candidatos[0]}: título diverge do índice')
        paragrafos = capitulo.get('paragrafos')
        if not isinstance(paragrafos, list) or not paragrafos:
            raise Divergencia(f'{candidatos[0]} sem paragrafos')
        if entrada.get('inicio') != paragrafos[:4]:
            raise Divergencia(f'{candidatos[0]}: início diverge do índice')
        for campo in ('numero', 'ano', 'tema'):
            if entrada.get(campo) != capitulo.get(campo):
                raise Divergencia(
                    f'{candidatos[0]}: {campo} diverge do índice')
    esperados = vistos | {nome_do_indice}
    if no_disco != esperados and not renomear:
        raise Divergencia(
            f'{len(no_disco)} arquivos JSON na pasta, esperado '
            f'{len(esperados)} (capítulos mais o índice)')
    if no_disco - esperados - set(renomear):
        estranhos = sorted(no_disco - esperados - set(renomear))
        raise Divergencia(
            f'arquivos estranhos na pasta: {estranhos[:5]}. '
            'Nada foi renomeado')
    return indice, renomear


def ajustar(pasta, esperado):
    """Renomeia sem zero e regrava o índice. Devolve o que aconteceu."""
    indices = [nome for nome in ('indice_en.json', 'indice.json')
               if (pasta / nome).exists()]
    if not indices:
        raise Divergencia(f'nenhum índice em {pasta}')
    if len(indices) > 1:
        raise Divergencia(
            f'{pasta} tem indice.json e indice_en.json os dois; '
            'confira à mão, nada foi renomeado')
    nome_do_indice = indices[0]

    indice, renomear = conferir(pasta, nome_do_indice, esperado)
    indice_desatualizado = any(
        entrada['arquivo'] != nome_sem_zero(entrada['arquivo'])
        for entrada in indice['capitulos'])
    if not renomear and not indice_desatualizado:
        return (f'já sem zero à esquerda, conferido: {esperado} sermões '
                'mais o índice, nada gravado')

    # Renomeia em duas passadas, com nome temporário no meio: o destino
    # sem zero pode ser o nome atual de outro capítulo no meio do caminho
    # (0001_en.json -> 1_en.json enquanto um 1_en.json de outro capítulo
    # ainda espera), e nenhuma passada pode sobrescrever capítulo alheio.
    temporarios = {}
    for atual in renomear:
        temporario = f'{atual}.ajustando'
        if (pasta / temporario).exists():
            raise Divergencia(
                f'já existe {temporario} em {pasta}; confira à mão, '
                'nada foi renomeado')
        temporarios[atual] = temporario
    for atual, temporario in temporarios.items():
        (pasta / atual).rename(pasta / temporario)
    for atual, sem_zero in renomear.items():
        (pasta / temporarios[atual]).rename(pasta / sem_zero)

    if indice_desatualizado:
        for entrada in indice['capitulos']:
            entrada['arquivo'] = nome_sem_zero(entrada['arquivo'])
        gravar(pasta / nome_do_indice, indice)

    # Relido e conferido já sem zero, índice e arquivos: é o estado que
    # o app vai ler.
    conferir(pasta, nome_do_indice, esperado, exigir_sem_zero=True)
    return (f'{len(renomear)} arquivos renomeados sem zero à esquerda, '
            f'índice {"regravado" if indice_desatualizado else "já estava certo"}, '
            f'{esperado} sermões mais o índice conferidos depois')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--pasta', type=Path, default=PASTA,
                        help='pasta do Metropolitano dividido')
    parser.add_argument('--esperado', type=int, default=ESPERADO,
                        help='número de sermões esperado')
    args = parser.parse_args()

    if not args.pasta.is_dir():
        print(f'ERRO: pasta não encontrada: {args.pasta}')
        return 1
    try:
        feito = ajustar(args.pasta, args.esperado)
    except (Divergencia, OSError, ValueError) as erro:
        print(f'ERRO: {erro}')
        return 1
    print(f'OK: {args.pasta}')
    print(f'  {feito}.')
    return 0


if __name__ == '__main__':
    sys.exit(main())
