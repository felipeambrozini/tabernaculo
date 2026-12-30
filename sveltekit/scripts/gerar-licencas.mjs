// Gera src/lib/licencas-geradas.json com os pacotes de produção do
// package-lock (nome, versão, licença e o texto dela), para a página
// /licencas listar tudo como a LicensePage do Flutter lista os pacotes
// do pub. Textos iguais entram uma vez só, apontados por índice.
// Fora de src/lib/gerado de propósito: preparar-dados limpa aquela
// pasta a cada rodada. Rodar depois de mexer nas dependências:
// node scripts/gerar-licencas.mjs
import { readFile, readdir, writeFile } from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const raiz = path.dirname(path.dirname(fileURLToPath(import.meta.url)));
const lock = JSON.parse(await readFile(path.join(raiz, 'package-lock.json'), 'utf8'));

const textos = [];
const indiceDoTexto = new Map();
const pacotes = [];
const vistos = new Set();

for (const [caminho, info] of Object.entries(lock.packages)) {
	if (!caminho || info.dev) continue;
	const nome = caminho.replace(/^.*node_modules\//, '');
	const chave = `${nome}@${info.version ?? ''}`;
	if (vistos.has(chave)) continue;
	vistos.add(chave);
	let licenca = info.license ?? '';
	let texto = -1;
	try {
		const arquivos = await readdir(path.join(raiz, caminho));
		const arquivo = arquivos.find((nomeArquivo) => /^licen[cs]e/i.test(nomeArquivo));
		if (arquivo) {
			const conteudo = (await readFile(path.join(raiz, caminho, arquivo), 'utf8')).trim();
			if (conteudo) {
				if (!indiceDoTexto.has(conteudo)) {
					indiceDoTexto.set(conteudo, textos.length);
					textos.push(conteudo);
				}
				texto = indiceDoTexto.get(conteudo);
			}
		}
		if (!licenca) {
			const pacote = JSON.parse(
				await readFile(path.join(raiz, caminho, 'package.json'), 'utf8')
			);
			licenca = typeof pacote.license === 'string' ? pacote.license : '';
		}
	} catch {}
	pacotes.push({ nome, versao: info.version ?? '', licenca, texto });
}

pacotes.sort((a, b) => a.nome.localeCompare(b.nome));
await writeFile(
	path.join(raiz, 'src/lib/licencas-geradas.json'),
	JSON.stringify({ pacotes, textos })
);
console.log(`licenças: ${pacotes.length} pacotes, ${textos.length} textos`);
