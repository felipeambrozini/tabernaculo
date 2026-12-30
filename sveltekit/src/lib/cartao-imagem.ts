// Cartão-imagem para compartilhar (lib/funcoes/cartao_imagem.dart do
// Flutter): TABERNÁCULO no alto, filete de metal, o texto em itálico,
// a assinatura em Cinzel dourada e o link no pé, sempre na paleta
// escura (couro #2E1B10, bege, ouro claro), qualquer que seja o tema.
// A imagem viaja junto do texto de sempre; navegador que não aceita
// arquivo recebe o texto puro, e sem compartilhar nativo o texto vai
// para a área de transferência.

const largura = 1080;
const margem = 96;
const fundo = '#2E1B10';
const corTexto = '#EDE0C8';
const destaque = '#E3C567';
const apoio = '#C9B99A';

type Estilo = {
	fonte: string;
	cor: string;
	alturaLinha: number;
	espacamento?: number;
};

function quebrar(
	ctx: CanvasRenderingContext2D,
	texto: string,
	estilo: Estilo
): string[] {
	ctx.font = estilo.fonte;
	const maximo = largura - margem * 2;
	const linhas: string[] = [];
	for (const paragrafo of texto.split('\n')) {
		if (!paragrafo.trim()) {
			linhas.push('');
			continue;
		}
		let linha = '';
		for (const palavra of paragrafo.split(/\s+/)) {
			const candidata = linha ? `${linha} ${palavra}` : palavra;
			if (ctx.measureText(candidata).width <= maximo || !linha) {
				linha = candidata;
			} else {
				linhas.push(linha);
				linha = palavra;
			}
		}
		if (linha) linhas.push(linha);
	}
	return linhas;
}

function alturaDe(linhas: string[], estilo: Estilo): number {
	return linhas.length * estilo.alturaLinha;
}

function pintar(
	ctx: CanvasRenderingContext2D,
	linhas: string[],
	estilo: Estilo,
	y: number
): number {
	ctx.font = estilo.fonte;
	ctx.fillStyle = estilo.cor;
	ctx.textBaseline = 'top';
	// letterSpacing do canvas onde o navegador o tem (a marca espaçada).
	const comEspaco = ctx as CanvasRenderingContext2D & { letterSpacing?: string };
	if ('letterSpacing' in comEspaco) {
		comEspaco.letterSpacing = estilo.espacamento ? `${estilo.espacamento}px` : '0px';
	}
	for (const linha of linhas) {
		if (linha) ctx.fillText(linha, margem, y);
		y += estilo.alturaLinha;
	}
	if ('letterSpacing' in comEspaco) comEspaco.letterSpacing = '0px';
	return y;
}

/** Gera o PNG do cartão: texto, assinatura (referência ou leitura) e link. */
export async function gerarImagemDoCartao(opcoes: {
	texto: string;
	referencia: string;
	rodape?: string;
}): Promise<Blob> {
	// As fontes da página, para o cartão sair em Cinzel/Montserrat e
	// não na fonte padrão do sistema.
	try {
		await Promise.all([
			document.fonts.load('700 46px Cinzel'),
			document.fonts.load('400 34px Cinzel'),
			document.fonts.load('italic 400 54px Montserrat'),
			document.fonts.load('400 34px Montserrat')
		]);
	} catch {
		// Sem a fonte carregada, o canvas usa a do sistema; o cartão sai.
	}
	const medida = document.createElement('canvas').getContext('2d');
	if (!medida) throw new Error('cartao-imagem: sem canvas');

	const marca: Estilo = { fonte: '400 34px Cinzel, serif', cor: apoio, alturaLinha: 51, espacamento: 8 };
	const corpo: Estilo = { fonte: 'italic 400 54px Montserrat, sans-serif', cor: corTexto, alturaLinha: 81 };
	const assinatura: Estilo = { fonte: '700 46px Cinzel, serif', cor: destaque, alturaLinha: 69 };
	const pe: Estilo = { fonte: '400 34px Montserrat, sans-serif', cor: apoio, alturaLinha: 48 };

	const linhasMarca = quebrar(medida, 'TABERNÁCULO', marca);
	const linhasCorpo = quebrar(medida, opcoes.texto, corpo);
	const linhasAssinatura = quebrar(medida, opcoes.referencia, assinatura);
	const linhasPe = opcoes.rodape ? quebrar(medida, opcoes.rodape, pe) : [];

	const espaco = 40;
	const fileteAltura = 8;
	const fileteLargura = 192;
	let altura = margem * 2 + alturaDe(linhasMarca, marca) + espaco + fileteAltura + espaco * 1.5;
	altura += alturaDe(linhasCorpo, corpo) + espaco + alturaDe(linhasAssinatura, assinatura);
	if (linhasPe.length) altura += espaco + alturaDe(linhasPe, pe);

	const canvas = document.createElement('canvas');
	canvas.width = largura;
	canvas.height = Math.ceil(altura);
	const ctx = canvas.getContext('2d');
	if (!ctx) throw new Error('cartao-imagem: sem canvas');
	ctx.fillStyle = fundo;
	ctx.fillRect(0, 0, largura, canvas.height);

	let y = margem;
	y = pintar(ctx, linhasMarca, marca, y) + espaco;
	ctx.fillStyle = destaque;
	ctx.fillRect(margem, y, fileteLargura, fileteAltura);
	y += fileteAltura + espaco * 1.5;
	y = pintar(ctx, linhasCorpo, corpo, y) + espaco;
	y = pintar(ctx, linhasAssinatura, assinatura, y);
	if (linhasPe.length) pintar(ctx, linhasPe, pe, y + espaco);

	return new Promise((resolver, rejeitar) => {
		canvas.toBlob(
			(blob) => (blob ? resolver(blob) : rejeitar(new Error('cartao-imagem: PNG vazio'))),
			'image/png'
		);
	});
}

/**
 * Compartilha o cartão-imagem com o texto junto. Se a imagem falhar,
 * cai para o texto puro; sem compartilhar nativo, copia o texto e
 * devolve 'copiado' para quem chamou avisar. Cancelar pelo usuário
 * (AbortError) sobe para quem chamou, que fica em silêncio.
 */
export async function compartilharCartao(opcoes: {
	texto: string;
	referencia: string;
	link?: string;
	textoParaAcompanhar?: string;
}): Promise<'compartilhado' | 'copiado'> {
	const acompanhamento =
		opcoes.textoParaAcompanhar ??
		`${opcoes.texto}\n${opcoes.referencia}${opcoes.link ? `\n${opcoes.link}` : ''}`;
	try {
		const blob = await gerarImagemDoCartao({
			texto: opcoes.texto,
			referencia: opcoes.referencia,
			rodape: opcoes.link
		});
		const arquivo = new File([blob], 'tabernaculo.png', { type: 'image/png' });
		if (navigator.share && navigator.canShare?.({ files: [arquivo] })) {
			await navigator.share({ files: [arquivo], text: acompanhamento });
			return 'compartilhado';
		}
	} catch (erro) {
		if (erro instanceof Error && erro.name === 'AbortError') throw erro;
		// Imagem recusada ou falha do canvas: segue só com o texto.
	}
	if (navigator.share) {
		await navigator.share({ text: acompanhamento });
		return 'compartilhado';
	}
	await navigator.clipboard.writeText(acompanhamento);
	return 'copiado';
}
