/**
 * FittedBox(scaleDown) do Flutter para títulos de barra: a letra
 * encolhe até caber numa linha, e reticências só aparecem quando nem
 * no tamanho mínimo coube. Vale para a data do Devocional, o nome do
 * livro da Bíblia e o título da obra da Biblioteca.
 */
/**
 * A Cinzel pode chegar depois da primeira medida e mudar a largura do
 * texto sem mudar a caixa (largura já fixada pela centralização): o
 * ResizeObserver não dispara e o título ficava cortado com reticências
 * tendo espaço sobrando (BIBLIOTECA e a data do Devocional). O
 * fonts.ready resolve cedo demais quando a fonte ainda nem foi pedida;
 * quem avisa a troca de verdade é o loadingdone.
 */
function aoCarregarFontes(ajustar: () => void) {
	document.fonts?.ready.then(ajustar).catch(() => {});
	document.fonts?.addEventListener?.('loadingdone', ajustar);
	return () => document.fonts?.removeEventListener?.('loadingdone', ajustar);
}

export function encolherParaCaber(no: HTMLElement) {
	const base = parseFloat(getComputedStyle(no).fontSize) || 20;
	const ajustar = () => {
		no.style.fontSize = `${base}px`;
		// Repetir até caber: o letter-spacing e o arredondamento fazem
		// uma passada só ainda sobrar um fio e cair nas reticências.
		for (let vez = 0; vez < 3; vez++) {
			if (no.clientWidth <= 0 || no.scrollWidth <= no.clientWidth) break;
			const atual = parseFloat(no.style.fontSize) || base;
			if (atual <= 11) break;
			const escala = no.clientWidth / no.scrollWidth;
			no.style.fontSize = `${Math.max(11, Math.floor(atual * escala * 10) / 10)}px`;
		}
	};
	ajustar();
	const observador = new ResizeObserver(ajustar);
	observador.observe(no.parentElement ?? no);
	// A largura do título muda sem a barra mudar (ícone que entra,
	// centralização que encosta): observar a si mesmo também.
	observador.observe(no);
	const pararFontes = aoCarregarFontes(ajustar);
	return () => {
		observador.disconnect();
		pararFontes();
	};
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
		// Largura natural no tamanho cheio, medida com a letra de volta
		// em 20: escalar pelo tamanho encolhido realimentava os
		// observadores, a caixa crescia a cada volta e o título do
		// capítulo andava para a esquerda ao abrir. O encolherParaCaber
		// encolhe de novo depois, se a caixa centrada pedir.
		const fonteAnterior = texto.style.fontSize;
		texto.style.fontSize = '20px';
		const textoNatural = texto.scrollWidth;
		texto.style.fontSize = fonteAnterior;
		const moldura = titulo.offsetWidth - texto.clientWidth;
		// Folga de 2: scrollWidth é inteiro e a largura real do texto é
		// fracionária; sem ela a caixa nasce um fio menor que o título
		// e as reticências comem a última letra tendo espaço sobrando.
		const natural = Math.ceil(textoNatural + Math.max(moldura, 0)) + 2;
		const larguraTitulo = Math.min(natural, disponivel);
		const inicioColuna = parseFloat(estilo.paddingLeft) + esquerda;
		const centrado = (largura - larguraTitulo) / 2;
		const encostado =
			largura - parseFloat(estilo.paddingRight) - direita - larguraTitulo;
		// Folga de 4 no respiro do IconButton de 48 com ícone de 24:
		// entrar os 12 inteiros encostava o título no desenho do
		// ícone (a data do Devocional e BIBLIOTECA no celular). Com 4,
		// sobram 8 de respiro até o desenho, o sp8 da escala.
		const inicio = Math.max(
			inicioColuna - 4,
			Math.min(centrado, encostado + 4)
		);
		const margem = inicio - inicioColuna;
		if (Math.abs(titulo.offsetWidth - larguraTitulo) > 0.5) {
			titulo.style.width = `${larguraTitulo}px`;
		}
		if (Math.abs(parseFloat(titulo.style.marginLeft || '0') - margem) > 0.5) {
			titulo.style.marginLeft = `${margem}px`;
		}
	};
	ajustar();
	const observador = new ResizeObserver(ajustar);
	observador.observe(cabecalho);
	// O título não é observado: a largura dele é saída desta função, e
	// observá-la fazia cada ajuste disparar o próximo.
	for (const lado of lados) observador.observe(lado);
	// Ícone que entra ou sai (voz, marcador com conta) muda o lado
	// sem mudar a barra: a mutação avisa.
	const mutacoes = new MutationObserver(ajustar);
	mutacoes.observe(cabecalho, { childList: true, subtree: true });
	const pararFontes = aoCarregarFontes(ajustar);
	return () => {
		observador.disconnect();
		mutacoes.disconnect();
		pararFontes();
	};
}
