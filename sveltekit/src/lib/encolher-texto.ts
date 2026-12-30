/**
 * FittedBox(scaleDown) do Flutter para títulos de barra: a letra
 * encolhe até caber numa linha, e reticências só aparecem quando nem
 * no tamanho mínimo coube. Vale para a data do Devocional, o nome do
 * livro da Bíblia e o título da obra da Biblioteca.
 */
export function encolherParaCaber(no: HTMLElement) {
	const base = parseFloat(getComputedStyle(no).fontSize) || 20;
	const ajustar = () => {
		no.style.fontSize = `${base}px`;
		if (no.clientWidth > 0 && no.scrollWidth > no.clientWidth) {
			const escala = no.clientWidth / no.scrollWidth;
			no.style.fontSize = `${Math.max(11, Math.floor(base * escala * 10) / 10)}px`;
		}
	};
	ajustar();
	const observador = new ResizeObserver(ajustar);
	observador.observe(no.parentElement ?? no);
	// A largura do título muda sem a barra mudar (ícone que entra,
	// centralização que encosta): observar a si mesmo também.
	observador.observe(no);
	// A Cinzel pode chegar depois da primeira medida e mudar a largura.
	document.fonts?.ready.then(ajustar).catch(() => {});
	return () => observador.disconnect();
}

/**
 * centerTitle do Flutter (NavigationToolbar): o título centra na
 * barra inteira, não no espaço que sobra entre os lados. Sem isto,
 * título curto ficava deslocado para o lado contrário das ações
 * (Cantares de Salomão 1 com três ícones à direita e nada à
 * esquerda). Quando o título não cabe centrado sem invadir um lado,
 * ele encosta nesse lado, como no Flutter, e a letra encolhe pelo
 * encolherParaCaber só até caber entre os lados.
 *
 * Vai no <header> da barra: lados em .lado, título marcado com
 * data-titulo-barra e, quando o texto mora dentro dele (o botão do
 * capítulo), data-titulo-texto no texto.
 */
export function centrarTituloNaBarra(cabecalho: HTMLElement) {
	const titulo = cabecalho.querySelector<HTMLElement>('[data-titulo-barra]');
	const lados = cabecalho.querySelectorAll<HTMLElement>(':scope > .lado');
	if (!titulo || lados.length < 2) return;
	const texto = titulo.querySelector<HTMLElement>('[data-titulo-texto]') ?? titulo;

	const ajustar = () => {
		const largura = cabecalho.clientWidth;
		const esquerda = lados[0].offsetWidth;
		const direita = lados[1].offsetWidth;
		const estilo = getComputedStyle(cabecalho);
		const respiro =
			parseFloat(estilo.paddingLeft) + parseFloat(estilo.paddingRight);
		const disponivel = Math.max(largura - respiro - esquerda - direita, 0);
		// Largura natural do título no tamanho cheio da letra: se o
		// encolherParaCaber já encolheu, a medida volta à escala.
		const fonte = parseFloat(getComputedStyle(texto).fontSize) || 20;
		const textoNatural = (texto.scrollWidth * 20) / fonte;
		const moldura = titulo.offsetWidth - texto.clientWidth;
		const natural = textoNatural + Math.max(moldura, 0);
		const larguraTitulo = Math.min(natural, disponivel);
		const inicioColuna = parseFloat(estilo.paddingLeft) + esquerda;
		const centrado = (largura - larguraTitulo) / 2;
		const encostado =
			largura - parseFloat(estilo.paddingRight) - direita - larguraTitulo;
		// Folga de 12: o respiro do IconButton de 48 com ícone de 24.
		// O título pode entrar nele sem ficar em cima do desenho, e
		// títulos médios (Gênesis 1) chegam mais perto do centro.
		const inicio = Math.max(
			inicioColuna - 12,
			Math.min(centrado, encostado + 12)
		);
		titulo.style.width = `${larguraTitulo}px`;
		titulo.style.marginLeft = `${inicio - inicioColuna}px`;
	};
	ajustar();
	const observador = new ResizeObserver(ajustar);
	observador.observe(cabecalho);
	observador.observe(titulo);
	for (const lado of lados) observador.observe(lado);
	// Ícone que entra ou sai (voz, marcador com conta) muda o lado
	// sem mudar a barra: a mutação avisa.
	const mutacoes = new MutationObserver(ajustar);
	mutacoes.observe(cabecalho, { childList: true, subtree: true });
	document.fonts?.ready.then(ajustar).catch(() => {});
	return () => {
		observador.disconnect();
		mutacoes.disconnect();
	};
}
