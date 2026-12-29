"""Uso: python checar_intro.py <slug>   (ex.: genesis)
Confere assets/biblia/introducoes/<slug>.json: citações bíblicas byte a byte na King James,
pontuação, hífen, vocabulário, primeira pessoa na seção 4 e formato da fonte da frase.
Imprime cada problema como  [TIPO] detalhe  e sai com 1 se houver algum."""
import json, re, sys
from pathlib import Path
RAIZ = Path(__file__).resolve().parent.parent.parent
sys.stdout.reconfigure(encoding='utf-8')
slug = sys.argv[1]
intro = json.load(open(RAIZ / 'assets' / 'biblia' / 'introducoes' / f'{slug}.json', encoding='utf-8'))
canon = re.findall(r"Livro\(\s*'([a-z0-9]+)',\s*'([^']+)'", (RAIZ / 'lib' / 'dados' / 'canon.dart').read_text(encoding='utf-8'))
slug_por_nome = {nome: s for s, nome in canon}
slug_por_nome.update({'Salmo': 'salmos', 'Cantares de Salomão': 'cantares', 'Cânticos': 'cantares'})
biblias = {}

def versiculos(nome, cap, ini, fim):
    s = slug_por_nome.get(nome)
    if not s: return None
    chave = (s, cap)
    if chave not in biblias:
        # Biblia dividida: pasta do livro, indice leve e um JSON por
        # capitulo. O JSON unico antigo continua aceito na transicao.
        pasta = RAIZ / 'assets' / 'biblia' / s
        indice = pasta / 'indice.json'
        if indice.exists():
            entradas = json.load(open(indice, encoding='utf-8'))['capitulos']
            arquivo = next((e['arquivo'] for e in entradas if e['numero'] == int(cap)), None)
            biblias[chave] = json.load(open(pasta / arquivo, encoding='utf-8'))['versiculos'] if arquivo else {}
        else:
            livro = json.load(open(RAIZ / 'assets' / 'biblia' / f'{s}.json', encoding='utf-8'))
            biblias[chave] = livro['capitulos'].get(cap, {}).get('versiculos', {})
    vs = biblias[chave]
    return ' '.join(vs.get(str(v), '') for v in range(int(ini), int(fim or ini) + 1))

erros = []
secoes = intro['sections']
for i, sec in enumerate(secoes):
    t, nome_sec = sec['body'], sec['heading']
    for q, livro, cap, ini, fim in re.findall(
            r'["“]([^"”]+)["”]\s*\(([1-3]?\s?[A-ZÀ-Ú][^\d()]*?) (\d+):(\d+)(?:-(\d+))?\)', t):
        texto = versiculos(livro.strip(), cap, ini, fim)
        if texto is None:
            erros.append(f'[REFERENCIA] {nome_sec}: livro "{livro}" não reconhecido')
        elif q.strip(' .,;:!?') not in texto:
            erros.append(f'[CITACAO] {nome_sec}: "{q[:60]}" não é byte a byte {livro} {cap}:{ini}')
    if re.search(r'—|―|–|--| -|- ', t): erros.append(f'[TRAVESSAO] {nome_sec}')
    for m in re.finditer(r'\b\w+ (lo|la|los|las)\b|\brecém [a-zà-ú]+|\b(note|veja|dá|diga|lembra) (se|me|te|nos)\b', t):
        erros.append(f'[HIFEN] {nome_sec}: "{m.group(0)}"')
    m = re.search(r'\b(rez(a|am|ar|ava|ou|e)|voc[êe]s?|regista\w*|marketing|equipe|agenda|vitrine|investiment\w*|'
                  r'holofotes?|curr[íi]culo|log[ií]stica|dieta|laborat[óo]rio|vira o jogo|paga a conta)\b', t, re.I)
    if m: erros.append(f'[PALAVRA] {nome_sec}: "{m.group(0)}" é moderna ou alheia à voz de Spurgeon')
    if i == 3 and re.search(r'\bSpurgeon (cria|achava|pregou|dizia|escreveu|amava|viu|leu)|\bo pregador (achava|cria)', t):
        erros.append('[PESSOA] a seção 4 fala de Spurgeon na terceira pessoa')
fonte = intro.get('quoteSource', '').strip()
if intro.get('quoteAttributed'):
    if not fonte: erros.append('[FRASE] quoteAttributed sem quoteSource')
    # Frase com destino no app é conferida no capítulo ou na leitura que o
    # cartão abre, byte a byte. Destino ainda em inglês (os púlpitos, nos
    # arquivos _en divididos dos recursos extras): a prova é o
    # quoteOriginal dentro do capítulo do _en, com pontuação e aspas
    # normalizadas, e o quoteOriginal/quoteUrl ficam até a tradução
    # substituir cada _en pelo arquivo final, quando a frase em
    # português passa a ser conferida nele. Sem destino, a prova é o
    # original e a URL.
    frase = intro.get('quote', '').strip()
    if intro.get('quoteWork') and intro.get('quoteChapter'):
        # A obra mora dividida na pasta da seção dela (livros, sermões ou
        # revista): indice.json e um JSON por capítulo, ou indice_en.json
        # e um N_en.json por capítulo enquanto está em inglês. O JSON
        # único antigo continua aceito na transição.
        biblioteca = RAIZ / 'assets' / 'biblioteca'
        pastas = sorted(biblioteca.glob(f"*/{intro['quoteWork']}"))
        pasta = next((p for p in pastas if p.is_dir()), None)
        unico = sorted(biblioteca.glob(f"*/{intro['quoteWork']}.json"))
        unico_en = sorted(biblioteca.glob(f"*/{intro['quoteWork']}_en.json"))
        n = intro['quoteChapter']
        capitulos, em_portugues = None, False
        if pasta and (pasta / 'indice.json').exists():
            entradas = json.load(open(pasta / 'indice.json', encoding='utf-8'))['capitulos']
            capitulos = [json.load(open(pasta / e['arquivo'], encoding='utf-8'))
                         if i == n - 1 else {} for i, e in enumerate(entradas)]
            em_portugues = True
        elif pasta and (pasta / 'indice_en.json').exists():
            entradas = json.load(open(pasta / 'indice_en.json', encoding='utf-8'))['capitulos']
            capitulos = [json.load(open(pasta / e['arquivo'], encoding='utf-8'))
                         if i == n - 1 else {} for i, e in enumerate(entradas)]
        elif unico or unico_en:
            caminho = unico[0] if unico else unico_en[0]
            capitulos = json.load(open(caminho, encoding='utf-8'))['capitulos']
            em_portugues = bool(unico)
        if capitulos is None:
            erros.append(f"[FRASE] quoteWork {intro['quoteWork']} não está em assets/biblioteca nem como _en dividido")
        else:
            if not 1 <= n <= len(capitulos):
                erros.append(f'[FRASE] quoteChapter {n} fora de 1..{len(capitulos)}')
            elif em_portugues:
                if frase not in ' '.join(capitulos[n - 1].get('paragrafos', [])):
                    erros.append('[FRASE] a frase não é byte a byte o capítulo do destino')
            else:
                def palavras(texto):
                    return ' '.join(re.findall(r"[a-z0-9']+", texto.lower().replace('’', "'")))
                original = intro.get('quoteOriginal', '').strip()
                if not original or not intro.get('quoteUrl', '').strip():
                    erros.append('[FRASE] destino em inglês sem quoteOriginal e quoteUrl')
                elif palavras(original) not in palavras(' '.join(capitulos[n - 1].get('paragrafos', []))):
                    erros.append('[FRASE] o quoteOriginal não está no capítulo em inglês do destino')
    elif intro.get('quoteReading') and intro.get('quoteDay'):
        pastas = {'manha': ('manha_noite', 'manha_e_noite.json'),
                  'noite': ('manha_noite', 'manha_e_noite.json'),
                  'promessas': ('promessas', 'promessas_de_deus.json')}
        # quoteDay vem DD-MM com zero; o arquivo do dia e sem zero.
        destino = pastas.get(intro['quoteReading'])
        if not destino:
            erros.append(f"[FRASE] quoteReading {intro['quoteReading']} desconhecida")
        else:
            pasta, antigo = destino
            base = RAIZ / 'assets' / 'devocionais' / pasta
            dia_mes = intro['quoteDay'].split('-')
            sem_zero = f"{int(dia_mes[0])}-{int(dia_mes[1])}.json"
            dividido = base / sem_zero
            if not dividido.exists():
                dividido = base / f"{intro['quoteDay']}.json"
            if dividido.exists():
                # Um arquivo por dia, manhã e noite juntas; em Promessas
                # o dia é a própria leitura.
                dia = json.load(open(dividido, encoding='utf-8'))
            else:
                dias = json.load(open(base / antigo, encoding='utf-8'))
                dia = dias.get(intro['quoteDay'], {})
            leitura = dia.get(intro['quoteReading'], dia)
            if frase not in leitura.get('devocional', ''):
                erros.append('[FRASE] a frase não é byte a byte a leitura do destino')
    elif not intro.get('quoteOriginal', '').strip() or not intro.get('quoteUrl', '').strip():
        erros.append('[FRASE] frase atribuída sem destino e sem quoteOriginal (texto em inglês) e quoteUrl (onde foi conferida)')
    if re.search(r'\b(The|the|of|and|Sermon|Morning and Evening)\b', fonte):
        erros.append(f'[FONTE] "{fonte}" tem título em inglês; traduza (sermão: "Sermão N: Título traduzido"; obra: "O Tesouro de Davi, Salmo 4")')
    if 'Sermão' in fonte and not re.match(r'Sermão \d+(-\d+)?: \S', fonte):
        erros.append(f'[FONTE] "{fonte}" fora do formato "Sermão N: Título traduzido"')
for i, sec in enumerate(secoes):
    for m in re.finditer(r'\bSermão (?!\d+(-\d+)?: |do Monte)', sec['body']):
        erros.append(f'[FONTE] {sec["heading"]}: sermão citado fora do formato "Sermão N: Título traduzido"')
        break
print('\n'.join(erros) if erros else f'OK {slug}')
sys.exit(1 if erros else 0)
