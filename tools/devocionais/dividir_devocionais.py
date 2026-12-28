# Divide cada devocional anual em um JSON por dia, no mesmo padrão da
# Bíblia dividida (ver tools/biblia/dividir_biblia.py): a pasta que já
# existe ganha o índice leve ao lado dos dias, e o JSON único sai.
#
#   assets/devocionais/manha_noite/
#     indice.json   {livro, dias: [{data, arquivo,
#                                   manha: {referencia},
#                                   noite: {referencia}}]}
#     1-1.json      {manha: {referencia, versiculo, devocional},
#                    noite: {referencia, versiculo, devocional}}
#     ...
#     31-12.json
#   assets/devocionais/promessas/
#     indice.json   {livro, dias: [{data, arquivo, titulo, referencia}]}
#     1-1.json      {referencia, versiculo, titulo, devocional}
#     ...
#   assets/devocionais/interprete/
#     indice.json   {livro, dias: [{data, arquivo,
#                                   manha: {titulo, referencia},
#                                   noite: {titulo, referencia}}]}
#     1-1.json      {manha: {titulo, referencia, blocos},
#                    noite: {titulo, referencia, blocos}}
#     ...
#
# Nome sem zero à esquerda (decisão do usuário em 28/12/2026): 1-1, não
# 01-01. A chave `data` do índice continua DD-MM, como o app a usa;
# divisão já rodada com zero continua conferida e aceita como está, sem
# renomear, e o app lê os dois nomes na transição
# (lerAssetAceitandoZero).
#
# Manhã e noite do mesmo dia ficam no mesmo arquivo, como já vinham
# juntas no JSON único: o arquivo do dia é o valor do dia na fonte, sem
# campo novo nem campo tirado. São 366 dias por livro, 29-02 incluído.
#
# O índice não traz o texto das leituras: só a data, o nome do arquivo e,
# por leitura, a referência (e o título, onde o livro dá título ao dia).
# É o que o índice livro+capítulo dos planos e o título da promessa no
# botão do plano leem sem abrir dia nenhum; a busca varre os arquivos de
# dia livro por livro, só quando a pessoa busca (ver
# Conteudo.buscarDevocionais em lib/dados/conteudo.dart).
#
# Conferência antes de tirar o arquivo antigo, livro por livro: os dias
# são gravados numa pasta temporária ao lado, relidos do disco e
# comparados com a fonte dia a dia (o arquivo inteiro, campo a campo),
# mais as contagens de dias e de leituras e o índice relido. Só depois
# de bater tudo é que os dias entram na pasta do livro (o índice por
# último, para o app continuar lendo o JSON único até a divisão estar
# completa), a pasta é relida mais uma vez e o JSON único sai. Se algo
# divergir, o livro fica como estava e o script para com erro, sem
# apagar nada.
#
# Idempotente: rodar de novo num livro já dividido só confere o índice
# contra os arquivos de dia e não grava nada. Se o arquivo antigo e o
# dividido existirem os dois (transição interrompida depois de o índice
# entrar), os dois são comparados: batendo, o antigo sai; divergindo, o
# script para sem apagar nem sobrescrever, para a conferência ser à
# mão. Interrompida antes de o índice entrar, a rodada seguinte regrava
# os dias da fonte por cima dos que já entraram (iguais, conferidos) e
# completa a divisão.
#
# O pubspec.yaml já tem uma entrada de asset por pasta de devocional
# (assets/devocionais/manha_noite/ e as irmãs), e ela cobre o índice e
# os dias, que moram na mesma pasta do JSON único: nenhuma entrada nova
# é preciso antes da divisão. Se alguma faltar, o script a acrescenta
# depois de dividir, sem repetir as que já há.
#
# A ordem da rodada é do menor para o maior (decisão do usuário em
# 28/12/2026): Promessas, Manhã e Noite e *O Intérprete*, pelo tamanho
# do JSON único (ou do dividido, numa rodada repetida). Vale também
# para a lista do --livro.
#
# Uso, da raiz do repositório:
#   python tools/devocionais/dividir_devocionais.py
#   python tools/devocionais/dividir_devocionais.py --livro manha_noite
#   python tools/devocionais/dividir_devocionais.py --manter-antigo
#
# Rode com `python -X utf8` se o console reclamar de acento.

import argparse
import json
import shutil
import sys
from pathlib import Path

RAIZ = Path(__file__).resolve().parents[2]
DEVOCIONAIS = RAIZ / 'assets' / 'devocionais'
PUBSPEC = RAIZ / 'pubspec.yaml'
# Os três livros anuais fechados: com os três na rodada, as contagens
# têm de bater com estes totais (732 + 366 + 732 leituras).
LIVROS_ESPERADOS = 3
DIAS_ESPERADOS = 366
LEITURAS_ESPERADAS = 1830

# Pasta, JSON único dentro dela, se o dia tem manhã e noite, os campos
# de texto de cada leitura e os campos que o índice guarda por leitura.
LIVROS = {
    'manha_noite': {
        'antigo': 'manha_e_noite.json',
        'periodos': True,
        'campos': ('referencia', 'versiculo', 'devocional'),
        'indice': ('referencia',),
    },
    'promessas': {
        'antigo': 'promessas_de_deus.json',
        'periodos': False,
        'campos': ('referencia', 'versiculo', 'titulo', 'devocional'),
        'indice': ('titulo', 'referencia'),
    },
    'interprete': {
        'antigo': 'o_interprete.json',
        'periodos': True,
        'campos': ('titulo', 'referencia'),
        'indice': ('titulo', 'referencia'),
    },
}

# O ano bissexto inteiro, em ordem de calendário: é a ordem da fonte e
# a do índice.
DIAS_DO_ANO = [
    f'{dia:02d}-{mes:02d}'
    for mes, dias in enumerate(
        [31, 29, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31], 1)
    for dia in range(1, dias + 1)
]


class Divergencia(Exception):
    pass


def gravar(caminho, dados):
    with open(caminho, 'w', encoding='utf-8', newline='\n') as f:
        json.dump(dados, f, ensure_ascii=False, indent=2)
        f.write('\n')


def ler(caminho):
    with open(caminho, encoding='utf-8') as f:
        return json.load(f)


def leituras_do_dia(livro, data, dia):
    """As leituras de um dia como (período ou None, leitura), na ordem
    de leitura. O dia de Promessas é a própria leitura."""
    if not LIVROS[livro]['periodos']:
        return [(None, dia)]
    if not isinstance(dia, dict) or set(dia) != {'manha', 'noite'}:
        raise Divergencia(f'{data}: o dia não tem só manha e noite')
    return [('manha', dia['manha']), ('noite', dia['noite'])]


def conferir_leitura(livro, data, periodo, leitura):
    onde = f'{data} {periodo}' if periodo else data
    if not isinstance(leitura, dict):
        raise Divergencia(f'{onde}: a leitura não é um objeto')
    for campo in LIVROS[livro]['campos']:
        valor = leitura.get(campo)
        if not isinstance(valor, str) or not valor.strip():
            raise Divergencia(f'{onde}: campo {campo} vazio ou não é texto')
    if livro == 'interprete':
        blocos = leitura.get('blocos')
        if not isinstance(blocos, list) or not blocos:
            raise Divergencia(f'{onde}: sem blocos')
        for bloco in blocos:
            if not isinstance(bloco, dict) or not bloco \
                    or not set(bloco) <= {'c', 'v', 'e'}:
                raise Divergencia(f'{onde}: bloco fora do formato c/v/e: {bloco!r}')
            for valor in bloco.values():
                if not isinstance(valor, str) or not valor.strip():
                    raise Divergencia(f'{onde}: bloco com texto vazio')


def conferir_fonte(livro, dados):
    """A estrutura que o app espera do JSON único, antes de dividir."""
    if not isinstance(dados, dict):
        raise Divergencia('a fonte não é um objeto de dias')
    if set(dados) != set(DIAS_DO_ANO):
        faltam = [d for d in DIAS_DO_ANO if d not in dados]
        sobram = [d for d in dados if d not in DIAS_DO_ANO]
        raise Divergencia(
            f'{len(dados)} dias na fonte, esperado {len(DIAS_DO_ANO)} '
            f'(faltam {faltam[:3]}, sobram {sobram[:3]})')
    for data in DIAS_DO_ANO:
        for periodo, leitura in leituras_do_dia(livro, data, dados[data]):
            conferir_leitura(livro, data, periodo, leitura)
    return DIAS_DO_ANO


def arquivo_do_dia(data):
    """O nome do arquivo do dia, sem zero: 1-1.json para 01-01."""
    dia, mes = data.split('-')
    return f'{int(dia)}-{int(mes)}.json'


def entrada_do_indice(livro, data, dia):
    entrada = {'data': data, 'arquivo': arquivo_do_dia(data)}
    for periodo, leitura in leituras_do_dia(livro, data, dia):
        campos = {campo: leitura[campo] for campo in LIVROS[livro]['indice']}
        if periodo is None:
            entrada.update(campos)
        else:
            entrada[periodo] = campos
    return entrada


def indice_de(livro, dados):
    return {
        'livro': livro,
        'dias': [entrada_do_indice(livro, data, dados[data])
                 for data in DIAS_DO_ANO],
    }


def conferir_dividido(pasta, livro, dados=None, com_antigo=False):
    """Relê índice e dias do disco e confere um contra o outro e,
    quando a fonte vem junto, contra ela. Devolve (dias, leituras).
    `com_antigo` aceita o JSON único ainda na pasta, ao lado do
    dividido, que é o estado da transição antes de ele sair.
    """
    indice = ler(pasta / 'indice.json')
    if indice.get('livro') != livro:
        raise Divergencia(f"índice com livro {indice.get('livro')!r}, esperado {livro!r}")
    entradas = indice.get('dias')
    if not isinstance(entradas, list) or len(entradas) != len(DIAS_DO_ANO):
        raise Divergencia('índice sem os 366 dias')
    if dados is not None:
        # Divisão antiga com zero no nome confere igual.
        relido_sem_zero = {
            **indice,
            'dias': [
                {**entrada, 'arquivo': arquivo_do_dia(entrada['data'])}
                for entrada in entradas
            ],
        }
        if relido_sem_zero != indice_de(livro, dados):
            raise Divergencia('índice diverge da fonte')
    gravados = sorted(p.name for p in pasta.glob('*.json'))
    esperados = sorted([e['arquivo'] for e in entradas] + ['indice.json']
                       + ([LIVROS[livro]['antigo']] if com_antigo else []))
    if gravados != esperados:
        raise Divergencia(
            f'{len(gravados)} arquivos na pasta, esperado {len(esperados)} '
            '(dias mais o índice' + (' e o antigo)' if com_antigo else ')'))
    total_leituras = 0
    for data, entrada in zip(DIAS_DO_ANO, entradas):
        if entrada.get('data') != data or entrada.get('arquivo') not in (
                arquivo_do_dia(data), f'{data}.json'):
            raise Divergencia(f'índice fora de ordem em {data}')
        dia = ler(pasta / entrada['arquivo'])
        if {**entrada, 'arquivo': arquivo_do_dia(data)} != \
                entrada_do_indice(livro, data, dia):
            raise Divergencia(f"{entrada['arquivo']}: índice diverge do dia")
        for periodo, leitura in leituras_do_dia(livro, data, dia):
            conferir_leitura(livro, data, periodo, leitura)
            total_leituras += 1
        if dados is not None and dia != dados[data]:
            raise Divergencia(f"{entrada['arquivo']} diverge da fonte")
    return len(entradas), total_leituras


def dividir_livro(devocionais, livro, manter_antigo):
    """Divide um livro. Devolve (dias, leituras, o que aconteceu)."""
    pasta = devocionais / livro
    antigo = pasta / LIVROS[livro]['antigo']

    if not antigo.exists():
        if not (pasta / 'indice.json').exists():
            raise Divergencia(f'nem {antigo} nem {pasta}/indice.json existem')
        dias, leituras = conferir_dividido(pasta, livro)
        return dias, leituras, 'já dividido, conferido'

    dados = ler(antigo)
    conferir_fonte(livro, dados)

    # Arquivo estranho na pasta não é apagado nem sobrescrito: a divisão
    # só conhece o antigo, o índice e os 366 dias.
    conhecidos = {LIVROS[livro]['antigo'], 'indice.json'} \
        | {f'{data}.json' for data in DIAS_DO_ANO} \
        | {arquivo_do_dia(data) for data in DIAS_DO_ANO}
    estranhos = sorted(p.name for p in pasta.glob('*.json')
                       if p.name not in conhecidos)
    if estranhos:
        raise Divergencia(f'arquivos estranhos na pasta: {estranhos}')

    if (pasta / 'indice.json').exists():
        # Transição interrompida depois de o índice entrar, ou rodada
        # repetida com o antigo ainda presente: só tira o antigo se o
        # dividido bater com ele inteiro.
        dias, leituras = conferir_dividido(
            pasta, livro, dados, com_antigo=True)
        if manter_antigo:
            return dias, leituras, 'dividido já batia com o antigo, mantido'
        antigo.unlink()
        return dias, leituras, 'dividido já batia com a fonte, antigo saiu'

    temporaria = devocionais / f'{livro}.dividindo'
    if temporaria.exists():
        shutil.rmtree(temporaria)
    temporaria.mkdir()
    try:
        for data in DIAS_DO_ANO:
            gravar(temporaria / arquivo_do_dia(data), dados[data])
        gravar(temporaria / 'indice.json', indice_de(livro, dados))
        dias, leituras = conferir_dividido(temporaria, livro, dados)
        # Os dias entram primeiro e o índice por último: sem índice o
        # app lê o JSON único, então a divisão só passa a valer quando
        # está completa na pasta.
        for data in DIAS_DO_ANO:
            shutil.move(temporaria / arquivo_do_dia(data),
                        pasta / arquivo_do_dia(data))
        shutil.move(temporaria / 'indice.json', pasta / 'indice.json')
    finally:
        shutil.rmtree(temporaria, ignore_errors=True)
    # A pasta no lugar, relida mais uma vez antes de o antigo sair: é a
    # conferência do que o app vai ler, não da pasta temporária.
    conferir_dividido(pasta, livro, dados, com_antigo=True)
    if manter_antigo:
        return dias, leituras, 'dividido e conferido, antigo mantido'
    antigo.unlink()
    return dias, leituras, 'dividido e conferido, antigo saiu'


def garantir_pubspec(pubspec, livros):
    """Uma entrada de asset por pasta de devocional, sem repetir as que
    já há. Devolve quantas entraram."""
    linhas = pubspec.read_text(encoding='utf-8').splitlines(keepends=True)
    presentes = {linha.strip() for linha in linhas}
    faltantes = [livro for livro in livros
                 if f'- assets/devocionais/{livro}/' not in presentes]
    if not faltantes:
        return 0
    ancora = next(
        (i for i, linha in enumerate(linhas)
         if linha.strip() == '- assets/imagens/'),
        None,
    )
    if ancora is None:
        raise Divergencia(
            'pubspec.yaml sem a entrada de assets/imagens/, '
            'não sei onde pôr as pastas dos devocionais')
    novas = [
        '    # Um JSON por dia, com o índice leve ao lado: uma entrada\n',
        '    # por pasta de devocional, porque a do pai não inclui as\n',
        '    # subpastas (tools/devocionais/dividir_devocionais.py).\n',
    ] + [f'    - assets/devocionais/{livro}/\n' for livro in faltantes]
    linhas[ancora:ancora] = novas
    pubspec.write_text(''.join(linhas), encoding='utf-8', newline='\n')
    return len(faltantes)


def tamanho_do_livro(devocionais, livro):
    """O tamanho que ordena a rodada, do menor para o maior: o do JSON
    único, ou o do dividido somado numa rodada repetida."""
    pasta = devocionais / livro
    antigo = pasta / LIVROS[livro]['antigo']
    if antigo.exists():
        return antigo.stat().st_size
    return sum(arquivo.stat().st_size for arquivo in pasta.glob('*.json'))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--livro', action='append', dest='livros',
                        choices=sorted(LIVROS), metavar='LIVRO',
                        help='divide só este livro (repetível); '
                             'padrão: os três')
    parser.add_argument('--raiz', type=Path, default=DEVOCIONAIS,
                        help='pasta dos devocionais '
                             '(padrão: assets/devocionais)')
    parser.add_argument('--manter-antigo', action='store_true',
                        help='confere a divisão mas não tira o JSON único')
    parser.add_argument('--sem-pubspec', action='store_true',
                        help='não mexe nas entradas de asset do pubspec.yaml')
    args = parser.parse_args()

    devocionais = args.raiz
    # Do menor para o maior, sempre: a ordem da rodada é a do tamanho,
    # não a alfabética nem a da linha de comando.
    livros = sorted(args.livros or LIVROS,
                    key=lambda livro: tamanho_do_livro(devocionais, livro))

    total_dias = 0
    total_leituras = 0
    for livro in livros:
        try:
            dias, leituras, feito = dividir_livro(
                devocionais, livro, args.manter_antigo)
        except (Divergencia, OSError, ValueError) as erro:
            print(f'ERRO em {livro}: {erro}. Nada foi apagado deste livro.')
            return 1
        total_dias += dias
        total_leituras += leituras
        print(f'{livro}: {dias} dias, {leituras} leituras, {feito}.')

    if len(livros) == LIVROS_ESPERADOS and (
            total_dias != DIAS_ESPERADOS * LIVROS_ESPERADOS
            or total_leituras != LEITURAS_ESPERADAS):
        print(f'ERRO: total de {total_dias} dias e {total_leituras} '
              f'leituras, esperado {DIAS_ESPERADOS * LIVROS_ESPERADOS} e '
              f'{LEITURAS_ESPERADAS}.')
        return 1
    print(f'OK: {len(livros)} livros, {total_dias} dias, '
          f'{total_leituras} leituras em {devocionais}.')

    if not args.sem_pubspec and devocionais.resolve() == DEVOCIONAIS.resolve():
        try:
            entraram = garantir_pubspec(PUBSPEC, livros)
        except (Divergencia, OSError) as erro:
            print(f'ERRO no pubspec.yaml: {erro}')
            return 1
        print(f'pubspec.yaml: {entraram} entradas de asset novas.'
              if entraram else 'pubspec.yaml: entradas já estavam lá.')
    return 0


if __name__ == '__main__':
    sys.exit(main())
