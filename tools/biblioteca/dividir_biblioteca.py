# Divide as obras da Biblioteca em um JSON por capítulo, com o índice leve
# ao lado, no formato que o app lê (ver TRADUCAO.md, "Divisão por
# tamanho" e "Tamanho"):
#
#   assets/biblioteca/livros/<slug>/
#     indice.json   {slug, capitulos: [{titulo, arquivo, inicio}]}
#     1.json        {titulo, paragrafos}
#     2.json        ...
#   assets/biblioteca/sermoes/<slug>/
#     indice.json   {slug, capitulos: [{titulo, numero, ano, tema,
#                                       arquivo, inicio}]}
#     1.json        {titulo, numero, ano, tema, paragrafos}
#   assets/biblioteca/revista/a_espada_e_a_colher_de_pedreiro/
#     indice_en.json
#     1865/1_en.json, 1865/2_en.json, ..., 1892/N_en.json
#
# Nome de arquivo sem zero à esquerda (decisão do usuário em 28/12/2026):
# 1, 2, 3, não 0001. Vale também para a Bíblia e os devocionais (os
# scripts deles geram sem zero e o app aceita os dois nomes na transição);
# o Tabernáculo Metropolitano, já dividido com zero, é renomeado pelo
# tools/biblioteca/ajustar_metropolitano.py, e esta rodada só o confere.
#
# A ordem da rodada é crescente de tamanho, da menor obra para a maior
# (decisão do usuário em 28/12/2026), contando livros (38), sermões (10
# mais os dois púlpitos) e revista juntos. O `inicio` do índice traz os 4
# primeiros parágrafos nos sermões, onde o filtro pelo livro da Bíblia
# precisa deles (texto-base), e só o primeiro nos livros comuns e na
# revista, para o índice continuar leve e o sumário, a busca por título
# ou número e os filtros não baixarem a obra toda.
#
# Revista por ano: uma pasta por ano (1865 a 1892) dentro da pasta da
# obra, numerando os textos dentro do ano, e o `arquivo` do índice leva a
# pasta junto ("1865/1_en.json"). O ano sai do campo `ano` do capítulo ou
# do título ("January 1865: ...", "Preface to the 1865 Volume"); capítulo
# sem ano nessa faixa para a revista sem dividir nada dela.
#
# Inglês: obra ainda sem tradução divide do `<slug>_en.json` inteiro para
# `indice_en.json` mais `1_en.json`..., e a tradução depois é feita nesses
# arquivos divididos, um por texto. Conferida a divisão, o `_en` inteiro
# sai de assets/ e volta para tools/biblioteca/, fora de assets/: ele é
# só a fonte da divisão. Se já houver um `_en` inteiro diferente em
# tools/biblioteca/, o script para sem apagar nada. Os `_en` divididos
# ficam fora do git (assets/biblioteca/**/*_en.json no .gitignore), com a
# exceção dos do Tabernáculo Metropolitano.
#
# Conferência antes de tirar o arquivo antigo, obra por obra: os capítulos
# são gravados numa pasta temporária ao lado, relidos do disco e
# comparados com a fonte capítulo a capítulo (título, metadados e cada
# parágrafo), mais as contagens de capítulos e de parágrafos, o conjunto
# exato de arquivos e o índice relido (arquivo e `inicio` de cada
# capítulo). Só depois de bater tudo é que a pasta temporária vira a
# pasta da obra, a pasta no lugar é relida mais uma vez e o JSON único
# sai (ou volta para tools/, no `_en`). Se algo divergir, a obra fica
# como estava e o script para com erro, sem apagar nada dela; as obras
# menores já divididas na mesma rodada ficam divididas.
#
# Idempotente: rodar de novo numa obra já dividida só confere o índice
# contra os arquivos de capítulo e não grava nada. Se o JSON único e a
# pasta dividida existirem os dois (transição interrompida), os dois são
# comparados: batendo, o único sai; divergindo, o script para sem apagar
# nem sobrescrever, para a conferência ser à mão.
#
# O pubspec.yaml ganha uma entrada de asset por pasta criada (a da obra e,
# na revista, a de cada ano), porque a entrada da pasta pai não inclui as
# subpastas. Entrada que já existe não se repete, e nenhuma entrada entra
# antes de a pasta existir: antes da divisão o app continua lendo o JSON
# único, sem quebrar.
#
# Uso, da raiz do repositório:
#   python -X utf8 tools/biblioteca/dividir_biblioteca.py
#   python -X utf8 tools/biblioteca/dividir_biblioteca.py --obra somente_pela_graca
#   python -X utf8 tools/biblioteca/dividir_biblioteca.py --manter-antigo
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
BIBLIOTECA = RAIZ / 'assets' / 'biblioteca'
SECOES = ('livros', 'sermoes', 'revista')
SLUG_REVISTA = 'a_espada_e_a_colher_de_pedreiro'
SLUG_METROPOLITANO = 'o_pulpito_do_tabernaculo_metropolitano'
PRIMEIRO_ANO_REVISTA = 1865
ULTIMO_ANO_REVISTA = 1892

# Contagem de capítulos das obras conhecidas, a mesma do catálogo em
# lib/dados/biblioteca.dart: fonte com outra contagem para a rodada para
# conferência à mão, em vez de dividir por cima de uma obra trocada. A
# revista fica fora da tabela de propósito: o catálogo diz 1.046 textos
# e o _en no PC tem 1.073, então travar na contagem impediria a divisão;
# ela divide com a contagem que a fonte tem, e a divergência fica para
# conferência à mão.
CAPITULOS_ESPERADOS = {
    'um_catecismo_puritano': 82,
    'confissao_de_fe_batista_de_1689': 33,
    'o_santo_e_o_seu_salvador': 14,
    'pedras_lisas_tiradas_de_antigos_riachos': 41,
    'respigas_entre_os_feixes': 146,
    'nosso_proprio_hinario': 30,
    'conversas_de_joao_lavrador': 25,
    'tesouro_de_davi': 149,
    'penas_para_flechas': 24,
    'licoes_aos_meus_alunos': 31,
    'tipos_e_emblemas': 17,
    'comentando_e_comentarios': 9,
    'o_tabernaculo_metropolitano_sua_historia_e_obra': 16,
    'as_gloriosas_realizacoes_de_cristo': 8,
    'a_biblia_e_o_jornal': 46,
    'o_consolador_dos_aflitos': 8,
    'pregadores_excentricos': 5,
    'a_hora_livre': 13,
    'retratos_de_joao_lavrador': 39,
    'conversas_com_lavradores': 19,
    'flores_de_um_jardim_puritano': 379,
    'esbocos_de_sermoes': 264,
    'somente_pela_graca': 20,
    'alfabeto_de_ouro': 23,
    'segundo_a_promessa': 20,
    'os_saleiros': 1,
    'ao_redor_do_portao_estreito': 12,
    'sermoes_em_velas': 2,
    'memorias_de_stambourne': 13,
    'o_maior_combate_do_mundo': 4,
    'mensagens_a_multidao': 14,
    'o_fio_do_labirinto': 68,
    'o_evangelho_do_reino': 28,
    'o_pastor_em_oracao': 33,
    'a_arte_de_ilustrar': 5,
    'o_ganhador_de_almas': 15,
    'ate_que_ele_venha': 21,
    'conselhos_aos_obreiros_cristaos': 19,
    'flechas_farpadas': 23,
    'nos_nos_esforcamos': 19,
    'autobiografia': 106,
    'pescadores_de_criancas': 23,
    'cristo_no_antigo_testamento': 61,
    'um_ministerio_completo': 12,
    'apenas_uma_reuniao_de_oracao': 41,
    'quadros_do_peregrino': 21,
    'oracoes_de_spurgeon': 28,
    'cartas_de_spurgeon': 28,
    'o_pulpito_de_new_park_street': 335,
    SLUG_METROPOLITANO: 3225,
}


class Divergencia(Exception):
    pass


def gravar(caminho, dados):
    caminho.parent.mkdir(parents=True, exist_ok=True)
    with open(caminho, 'w', encoding='utf-8', newline='\n') as f:
        json.dump(dados, f, ensure_ascii=False, indent=2)
        f.write('\n')


def ler(caminho):
    with open(caminho, encoding='utf-8') as f:
        return json.load(f)


def sha256(caminho):
    h = hashlib.sha256()
    with open(caminho, 'rb') as f:
        for bloco in iter(lambda: f.read(1024 * 1024), b''):
            h.update(bloco)
    return h.hexdigest()


def numero_do_titulo(titulo):
    achado = re.match(r'\s*(\d+)', titulo)
    return int(achado.group(1)) if achado else None


def ano_do_texto(trechos):
    for trecho in trechos:
        achado = re.search(r'\b(18\d\d)\b', trecho)
        if achado:
            return int(achado.group(1))
    return None


def capitulo_com_metadados(secao, slug, ingles, posicao, capitulo):
    """O capítulo como ele vai para o arquivo dividido: o da fonte, com
    número e ano derivados no `_en` quando a fonte não os traz (a mesma
    derivação do app, Biblioteca._comMetadadosDoIngles). Na revista o ano
    é obrigatório e sai do título, como o índice dela pede."""
    if not isinstance(capitulo, dict):
        raise Divergencia(f'capítulo {posicao} não é um objeto')
    if not isinstance(capitulo.get('titulo'), str) \
            or not capitulo['titulo'].strip():
        raise Divergencia(f'capítulo {posicao} sem titulo')
    paragrafos = capitulo.get('paragrafos')
    if not isinstance(paragrafos, list) or not paragrafos \
            or any(not isinstance(p, str) or not p.strip()
                   for p in paragrafos):
        raise Divergencia(f'capítulo {posicao} sem paragrafos')
    pronto = dict(capitulo)
    if ingles:
        if pronto.get('numero') is None:
            numero = numero_do_titulo(pronto['titulo'])
            if numero is not None:
                pronto['numero'] = numero
        if pronto.get('ano') is None:
            trechos = [pronto['titulo']]
            if secao != 'revista':
                # Nos púlpitos o ano mora na linha "Delivered on ...",
                # o primeiro parágrafo. Carta pastoral não tem essa
                # linha: a data vai na assinatura, no último parágrafo
                # (221. A Pastoral Letter, "November 2nd, 1858"). Na
                # revista o ano sai do título.
                trechos.append(paragrafos[0])
                trechos.append(paragrafos[-1])
            ano = ano_do_texto(trechos)
            if ano is not None:
                pronto['ano'] = ano
    if slug == SLUG_REVISTA:
        ano = pronto.get('ano')
        if not isinstance(ano, int) \
                or not PRIMEIRO_ANO_REVISTA <= ano <= ULTIMO_ANO_REVISTA:
            raise Divergencia(
                f'capítulo {posicao} da revista sem ano entre '
                f'{PRIMEIRO_ANO_REVISTA} e {ULTIMO_ANO_REVISTA}: '
                f"{pronto['titulo']!r} (ano {ano!r})")
    # Ordem de chaves do arquivo: titulo, metadados, paragrafos, e o que
    # mais a fonte trouxer, na ordem dela.
    ordenado = {'titulo': pronto['titulo']}
    for campo in ('numero', 'ano', 'tema'):
        if campo in pronto:
            ordenado[campo] = pronto[campo]
    ordenado['paragrafos'] = paragrafos
    for campo, valor in pronto.items():
        if campo not in ordenado:
            ordenado[campo] = valor
    return ordenado


def conferir_fonte(secao, slug, ingles, dados):
    """A estrutura que o app espera do JSON único, antes de dividir.
    Devolve os capítulos já com os metadados derivados."""
    # A revista ainda traz o slug antigo dentro do _en
    # (a_espada_e_a_trolha); o índice dividido sai com o slug do app.
    slugs_aceitos = {slug}
    if slug == SLUG_REVISTA:
        slugs_aceitos.add('a_espada_e_a_trolha')
    if not isinstance(dados, dict) or dados.get('slug') not in slugs_aceitos:
        raise Divergencia(
            f"slug da fonte é {dados.get('slug') if isinstance(dados, dict) else dados!r}, "
            f'esperado {slug!r}')
    capitulos = dados.get('capitulos')
    if not isinstance(capitulos, list) or not capitulos:
        raise Divergencia('fonte sem capitulos')
    esperado = CAPITULOS_ESPERADOS.get(slug)
    if esperado is not None and len(capitulos) != esperado:
        raise Divergencia(
            f'{len(capitulos)} capítulos na fonte, esperado {esperado}')
    prontos = [
        capitulo_com_metadados(secao, slug, ingles, posicao, capitulo)
        for posicao, capitulo in enumerate(capitulos, 1)
    ]
    if ingles:
        # Sermão sem data no texto (342. Grace Reviving Israel só traz o
        # lugar) herda o ano quando os vizinhos dos dois lados, na ordem
        # de publicação, concordam: ele saiu no volume daquele ano.
        for posicao in range(1, len(prontos) - 1):
            capitulo = prontos[posicao]
            if capitulo.get('ano') is not None:
                continue
            antes = prontos[posicao - 1].get('ano')
            depois = prontos[posicao + 1].get('ano')
            if antes is not None and antes == depois:
                capitulo['ano'] = antes
                # Volta à ordem de chaves: titulo, metadados, paragrafos.
                prontos[posicao] = {
                    chave: capitulo[chave]
                    for chave in ('titulo', 'numero', 'ano', 'tema',
                                  'paragrafos')
                    if chave in capitulo
                } | {chave: valor for chave, valor in capitulo.items()
                     if chave not in ('titulo', 'numero', 'ano', 'tema',
                                      'paragrafos')}
    return prontos


def nomes_dos_arquivos(slug, ingles, capitulos):
    """O `arquivo` de cada capítulo, sem zero à esquerda: na ordem da
    obra, e na revista dentro da pasta do ano, numerando no ano."""
    sufixo = '_en' if ingles else ''
    if slug != SLUG_REVISTA:
        return [f'{posicao}{sufixo}.json'
                for posicao in range(1, len(capitulos) + 1)]
    nomes = []
    contagem_por_ano = {}
    for capitulo in capitulos:
        ano = capitulo['ano']
        contagem_por_ano[ano] = contagem_por_ano.get(ano, 0) + 1
        nomes.append(f'{ano}/{contagem_por_ano[ano]}{sufixo}.json')
    return nomes


def quantos_no_inicio(secao):
    # Sermões: os 4 primeiros, que é onde o filtro pelo livro da Bíblia
    # acha o texto-base. Livro comum e revista: só o primeiro, para o
    # índice continuar leve (o filtro da revista é título, ano e tema,
    # que já vão no índice).
    return 4 if secao == 'sermoes' else 1


def indice_de(secao, slug, ingles, capitulos):
    nomes = nomes_dos_arquivos(slug, ingles, capitulos)
    inicio = quantos_no_inicio(secao)
    entradas = []
    for capitulo, arquivo in zip(capitulos, nomes):
        entrada = {'titulo': capitulo['titulo']}
        for campo in ('numero', 'ano', 'tema'):
            if campo in capitulo:
                entrada[campo] = capitulo[campo]
        entrada['arquivo'] = arquivo
        entrada['inicio'] = capitulo['paragrafos'][:inicio]
        entradas.append(entrada)
    return {'slug': slug, 'capitulos': entradas}


def nome_sem_zero(arquivo):
    """O mesmo arquivo com o nome na regra nova, para conferir divisão
    antiga com zero (o Metropolitano) sem renomear nada aqui."""
    partes = arquivo.split('/')
    partes[-1] = re.sub(r'^0+(\d)', r'\1', partes[-1])
    return '/'.join(partes)


def conferir_dividido(pasta, secao, slug, ingles, capitulos=None):
    """Relê índice e capítulos do disco e confere um contra o outro e,
    quando os capítulos da fonte vêm junto, contra eles. Devolve
    (capítulos, parágrafos)."""
    nome_do_indice = 'indice_en.json' if ingles else 'indice.json'
    indice = ler(pasta / nome_do_indice)
    if not isinstance(indice, dict) or indice.get('slug') != slug:
        raise Divergencia(
            f"índice com slug {indice.get('slug') if isinstance(indice, dict) else indice!r}, "
            f'esperado {slug!r}')
    entradas = indice.get('capitulos')
    if not isinstance(entradas, list) or not entradas:
        raise Divergencia('índice sem capitulos')
    esperado = CAPITULOS_ESPERADOS.get(slug)
    if esperado is not None and len(entradas) != esperado:
        raise Divergencia(
            f'{len(entradas)} capítulos no índice, esperado {esperado}')
    if capitulos is not None:
        desejado = indice_de(secao, slug, ingles, capitulos)
        # Divisão antiga com zero no nome confere igual: o que importa é
        # título, metadados e início, capítulo a capítulo.
        relido_sem_zero = {
            'slug': indice['slug'],
            'capitulos': [
                {**entrada, 'arquivo': nome_sem_zero(entrada.get('arquivo', ''))}
                for entrada in entradas
            ],
        }
        if relido_sem_zero != desejado:
            raise Divergencia('índice diverge da fonte')
    gravados = sorted(
        str(p.relative_to(pasta)).replace('\\', '/')
        for p in pasta.rglob('*.json'))
    esperados = sorted([e['arquivo'] for e in entradas] + [nome_do_indice])
    if gravados != esperados:
        raise Divergencia(
            f'{len(gravados)} arquivos na pasta, esperado {len(esperados)} '
            '(capítulos mais o índice)')
    inicio = quantos_no_inicio(secao)
    total_paragrafos = 0
    for posicao, entrada in enumerate(entradas, 1):
        arquivo = entrada.get('arquivo')
        if not isinstance(arquivo, str) or '..' in arquivo.split('/'):
            raise Divergencia(f'índice com arquivo inválido: {arquivo!r}')
        capitulo = ler(pasta / arquivo)
        if capitulo.get('titulo') != entrada.get('titulo'):
            raise Divergencia(f'{arquivo}: título diverge do índice')
        paragrafos = capitulo.get('paragrafos')
        if not isinstance(paragrafos, list) or not paragrafos:
            raise Divergencia(f'{arquivo} sem paragrafos')
        if entrada.get('inicio') != paragrafos[:inicio]:
            raise Divergencia(f'{arquivo}: início diverge do índice')
        for campo in ('numero', 'ano', 'tema'):
            if entrada.get(campo) != capitulo.get(campo):
                raise Divergencia(f'{arquivo}: {campo} diverge do índice')
        if capitulos is not None and capitulo != capitulos[posicao - 1]:
            raise Divergencia(f'{arquivo} diverge da fonte')
        total_paragrafos += len(paragrafos)
    return len(entradas), total_paragrafos


def tirar_o_antigo(antigo, slug, ingles, manter_antigo, pasta_tools):
    """Depois da divisão conferida: o JSON único sai de assets/. O final
    é apagado; o `_en` inteiro volta para tools/biblioteca/, que é só a
    fonte da divisão. Devolve o que aconteceu."""
    if manter_antigo:
        return 'antigo mantido'
    if not ingles:
        antigo.unlink()
        return 'antigo saiu'
    destino = pasta_tools / antigo.name
    if destino.exists():
        if sha256(antigo) == sha256(destino):
            antigo.unlink()
            return '_en inteiro já estava idêntico em tools/biblioteca/, o de assets/ saiu'
        raise Divergencia(
            f'já há um {antigo.name} diferente em {pasta_tools}; a divisão '
            'está conferida, mas nada foi apagado nem sobrescrito. '
            'Confira os dois à mão')
    pasta_tools.mkdir(parents=True, exist_ok=True)
    shutil.move(str(antigo), str(destino))
    return '_en inteiro voltou para tools/biblioteca/'


def dividir_obra(biblioteca, secao, slug, ingles, manter_antigo, pasta_tools):
    """Divide uma obra. Devolve (capítulos, parágrafos, o que aconteceu,
    pastas de asset da obra)."""
    pasta_da_secao = biblioteca / secao
    antigo = pasta_da_secao / f'{slug}{"_en" if ingles else ""}.json'
    pasta = pasta_da_secao / slug
    nome_do_indice = 'indice_en.json' if ingles else 'indice.json'
    outro_indice = 'indice.json' if ingles else 'indice_en.json'

    def pastas_de_asset():
        pastas = [f'assets/biblioteca/{secao}/{slug}/']
        if slug == SLUG_REVISTA and pasta.exists():
            pastas += [
                f'assets/biblioteca/{secao}/{slug}/{ano}/'
                for ano in range(PRIMEIRO_ANO_REVISTA, ULTIMO_ANO_REVISTA + 1)
                if (pasta / str(ano)).is_dir()
            ]
        return pastas

    if not antigo.exists():
        if not (pasta / nome_do_indice).exists():
            raise Divergencia(
                f'nem {antigo} nem {pasta}/{nome_do_indice} existem')
        capitulos, paragrafos = conferir_dividido(pasta, secao, slug, ingles)
        return capitulos, paragrafos, 'já dividido, conferido', pastas_de_asset()

    dados = ler(antigo)
    capitulos = conferir_fonte(secao, slug, ingles, dados)

    if (pasta / nome_do_indice).exists():
        # Transição interrompida ou rodada repetida com o antigo ainda
        # presente: só tira o antigo se o dividido bater com ele inteiro.
        total, paragrafos = conferir_dividido(
            pasta, secao, slug, ingles, capitulos)
        feito = tirar_o_antigo(antigo, slug, ingles, manter_antigo, pasta_tools)
        return total, paragrafos, f'dividido já batia com a fonte, {feito}', \
            pastas_de_asset()
    if (pasta / outro_indice).exists():
        raise Divergencia(
            f'a pasta já tem {outro_indice} e a fonte é '
            f'{"_en" if ingles else "final"}; confira à mão, nada foi mexido')
    if pasta.exists():
        # Pasta criada antes da hora (o .gitkeep do clone) entra; arquivo
        # estranho nela não é apagado nem sobrescrito.
        estranhos = sorted(
            str(p.relative_to(pasta)) for p in pasta.rglob('*')
            if p.is_file() and p.name != '.gitkeep')
        if estranhos:
            raise Divergencia(
                f'arquivos estranhos em {pasta}: {estranhos[:5]}')

    temporaria = pasta_da_secao / f'{slug}.dividindo'
    if temporaria.exists():
        shutil.rmtree(temporaria)
    temporaria.mkdir(parents=True)
    try:
        nomes = nomes_dos_arquivos(slug, ingles, capitulos)
        for capitulo, arquivo in zip(capitulos, nomes):
            gravar(temporaria / arquivo, capitulo)
        gravar(temporaria / nome_do_indice,
               indice_de(secao, slug, ingles, capitulos))
        total, paragrafos = conferir_dividido(
            temporaria, secao, slug, ingles, capitulos)
        if pasta.exists():
            # Só o .gitkeep mora aqui (conferido acima): os arquivos
            # entram e ele sai, para não ir empacotado como asset.
            for arquivo in sorted(temporaria.rglob('*')):
                if arquivo.is_file():
                    destino = pasta / arquivo.relative_to(temporaria)
                    destino.parent.mkdir(parents=True, exist_ok=True)
                    shutil.move(str(arquivo), str(destino))
            gitkeep = pasta / '.gitkeep'
            if gitkeep.exists():
                gitkeep.unlink()
            shutil.rmtree(temporaria)
        else:
            temporaria.rename(pasta)
    except BaseException:
        shutil.rmtree(temporaria, ignore_errors=True)
        raise
    # A pasta no lugar, relida mais uma vez antes de o antigo sair: é a
    # conferência do que o app vai ler, não da pasta temporária.
    conferir_dividido(pasta, secao, slug, ingles, capitulos)
    feito = tirar_o_antigo(antigo, slug, ingles, manter_antigo, pasta_tools)
    return total, paragrafos, f'dividido e conferido, {feito}', pastas_de_asset()


def obras_da_biblioteca(biblioteca):
    """As obras para a rodada, do menor para o maior: os JSON únicos das
    três seções mais as pastas já divididas (índice final ou `_en`)."""
    obras = []
    for secao in SECOES:
        pasta_da_secao = biblioteca / secao
        if not pasta_da_secao.is_dir():
            continue
        for arquivo in sorted(pasta_da_secao.glob('*.json')):
            ingles = arquivo.name.endswith('_en.json')
            slug = arquivo.name[:-len('_en.json' if ingles else '.json')]
            obras.append((arquivo.stat().st_size, secao, slug, ingles))
        for pasta in sorted(p for p in pasta_da_secao.iterdir() if p.is_dir()):
            for nome_do_indice, ingles in (('indice.json', False),
                                           ('indice_en.json', True)):
                if (pasta / nome_do_indice).exists():
                    tamanho = sum(p.stat().st_size
                                  for p in pasta.rglob('*.json'))
                    obras.append((tamanho, secao, pasta.name, ingles))
                    break
    # Obra com o único e o dividido ao mesmo tempo é uma obra só: vale o
    # tamanho do único, que é a fonte da conferência.
    unicas = {}
    for tamanho, secao, slug, ingles in obras:
        chave = (secao, slug, ingles)
        if chave not in unicas or tamanho < unicas[chave][0]:
            unicas[chave] = (tamanho, secao, slug, ingles)
    return sorted(unicas.values())


def garantir_pubspec(pubspec, pastas):
    """Uma entrada de asset por pasta criada, sem repetir as que já há.
    Devolve quantas entraram."""
    linhas = pubspec.read_text(encoding='utf-8').splitlines(keepends=True)
    presentes = {linha.strip() for linha in linhas}
    faltantes = [p for p in pastas if f'- {p}' not in presentes]
    if not faltantes:
        return 0
    ancora = next(
        (i for i, linha in enumerate(linhas)
         if linha.strip() == '- assets/biblioteca/revista/'),
        None,
    )
    if ancora is None:
        raise Divergencia(
            'pubspec.yaml sem a entrada de assets/biblioteca/revista/, '
            'não sei onde pôr as pastas das obras')
    novas = [
        '    # Obra da Biblioteca dividida: índice leve mais um JSON por\n',
        '    # capítulo na pasta dela (na revista, uma pasta por ano), sem\n',
        '    # zero à esquerda. Uma entrada por pasta, porque a do pai não\n',
        '    # inclui as subpastas (tools/biblioteca/dividir_biblioteca.py).\n',
    ] + [f'    - {p}\n' for p in faltantes]
    linhas[ancora + 1:ancora + 1] = novas
    pubspec.write_text(''.join(linhas), encoding='utf-8', newline='\n')
    return len(faltantes)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--obra', action='append', dest='obras', metavar='SLUG',
                        help='divide só esta obra (repetível); padrão: todas, '
                             'do menor para o maior')
    parser.add_argument('--raiz', type=Path, default=BIBLIOTECA,
                        help='pasta da Biblioteca (padrão: assets/biblioteca)')
    parser.add_argument('--manter-antigo', action='store_true',
                        help='confere a divisão mas não tira o JSON único')
    parser.add_argument('--sem-pubspec', action='store_true',
                        help='não mexe nas entradas de asset do pubspec.yaml')
    args = parser.parse_args()

    biblioteca = args.raiz
    # A raiz do repositório a partir da pasta da Biblioteca, para o
    # pubspec e o tools/ acompanharem uma amostra fora do clone.
    repo = biblioteca.resolve().parents[1] \
        if biblioteca.name == 'biblioteca' else RAIZ
    pasta_tools = repo / 'tools' / 'biblioteca'

    obras = obras_da_biblioteca(biblioteca)
    if args.obras:
        pedidas = set(args.obras)
        obras = [o for o in obras if o[2] in pedidas]
        faltando = pedidas - {o[2] for o in obras}
        if faltando:
            print(f'ERRO: obra não encontrada em {biblioteca}: '
                  f'{sorted(faltando)}')
            return 1
    if not obras:
        print(f'ERRO: nenhuma obra encontrada em {biblioteca}.')
        return 1

    pastas_de_asset = []
    for tamanho, secao, slug, ingles in obras:
        try:
            capitulos, paragrafos, feito, pastas = dividir_obra(
                biblioteca, secao, slug, ingles, args.manter_antigo,
                pasta_tools)
        except (Divergencia, OSError, ValueError) as erro:
            print(f'ERRO em {secao}/{slug}{"_en" if ingles else ""}: {erro}. '
                  'Nada foi apagado desta obra.')
            return 1
        pastas_de_asset += pastas
        print(f'{secao}/{slug}{"_en" if ingles else ""} '
              f'({tamanho / 1e6:.2f} MB): {capitulos} capítulos, '
              f'{paragrafos} parágrafos, {feito}.')

    print(f'OK: {len(obras)} obras divididas e conferidas em {biblioteca}, '
          'do menor para o maior.')

    pubspec = repo / 'pubspec.yaml'
    if not args.sem_pubspec and pubspec.exists():
        try:
            entraram = garantir_pubspec(pubspec, pastas_de_asset)
        except (Divergencia, OSError) as erro:
            print(f'ERRO no pubspec.yaml: {erro}')
            return 1
        print(f'pubspec.yaml: {entraram} entradas de asset novas.'
              if entraram else 'pubspec.yaml: entradas já estavam lá.')
    return 0


if __name__ == '__main__':
    sys.exit(main())
