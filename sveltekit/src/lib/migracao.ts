// Migração dos dados locais do Flutter web para a v2, na abertura
// (item 9 do roteiro): quem usava o app atual no mesmo navegador não
// perde favoritos, notas, dias lidos, planos, progresso dos livros,
// preferências nem o consentimento ao trocar de versão.
//
// O shared_preferences web grava em localStorage com o prefixo
// `flutter.` e codifica por tipo: string como JSON entre aspas
// ("\"[{...}]\""), bool como true/false, número puro e lista de
// strings como JSON. Os nomes são os de lib/dados/estado.dart e
// vizinhos (leitura_de_livros.dart, conversas.dart,
// uso_das_conversas.dart, progresso_dos_dias.dart).
//
// Regras: só migra domínio cuja chave da v2 ainda está vazia, nunca
// apaga a origem (voltar ao Flutter continua possível) e roda uma vez
// só, com a marca tabernaculo:migracao-flutter-v2 — que sobrevive ao
// Sair, para a limpeza da conta não ressuscitar os dados do Flutter.
import { migrarChaveDeLeitura } from './estado.ts';

export const chaveDaMigracao = 'tabernaculo:migracao-flutter-v2';

type Armazem = Pick<Storage, 'getItem' | 'setItem' | 'key' | 'length'>;

/** Valor cru de uma chave do Flutter, já decodificado por tipo. */
function lerDoFlutter(armazem: Armazem, nome: string): unknown {
	const cru = armazem.getItem(`flutter.${nome}`);
	if (cru == null) return undefined;
	try {
		return JSON.parse(cru);
	} catch {
		return cru;
	}
}

function textoDoFlutter(armazem: Armazem, nome: string): string | undefined {
	const valor = lerDoFlutter(armazem, nome);
	return typeof valor === 'string' && valor ? valor : undefined;
}

function jsonDoFlutter<T>(armazem: Armazem, nome: string): T | undefined {
	const texto = textoDoFlutter(armazem, nome);
	if (!texto) return undefined;
	try {
		return JSON.parse(texto) as T;
	} catch {
		return undefined;
	}
}

function boolDoFlutter(armazem: Armazem, nome: string): boolean | undefined {
	const valor = lerDoFlutter(armazem, nome);
	return typeof valor === 'boolean' ? valor : undefined;
}

function numeroDoFlutter(armazem: Armazem, nome: string): number | undefined {
	const valor = lerDoFlutter(armazem, nome);
	return typeof valor === 'number' && Number.isFinite(valor) ? valor : undefined;
}

/** Grava na v2 só se a chave ainda está vazia; devolve se gravou. */
function gravarSeVazio(armazem: Armazem, chave: string, valor: string): boolean {
	const atual = armazem.getItem(chave);
	if (atual != null && atual !== '' && atual !== '[]' && atual !== '{}') return false;
	armazem.setItem(chave, valor);
	return true;
}

const boolV2 = (valor: boolean) => (valor ? '1' : '0');

/**
 * Migra o que houver do Flutter para as chaves da v2. Devolve true se
 * havia dados do Flutter e a migração rodou (com marca gravada).
 */
export function migrarDadosDoFlutter(armazem: Armazem = localStorage): boolean {
	try {
		if (armazem.getItem(chaveDaMigracao)) return false;
		let temFlutter = false;
		for (let i = 0; i < armazem.length; i++) {
			if ((armazem.key(i) ?? '').startsWith('flutter.')) {
				temFlutter = true;
				break;
			}
		}
		if (!temFlutter) return false;

		// Favoritos e notas da Bíblia: mesmo JSON dos dois lados.
		const marcacoes = jsonDoFlutter<unknown[]>(armazem, 'marcacoes');
		if (Array.isArray(marcacoes) && marcacoes.length) {
			gravarSeVazio(armazem, 'tabernaculo:marcacoes', JSON.stringify(marcacoes));
		}

		// Dias lidos do cronograma: lista de chaves canônicas (ou
		// antigas DD-MM, convertidas como o Estado converte).
		const diasLidos = lerDoFlutter(armazem, 'dias_lidos');
		if (Array.isArray(diasLidos)) {
			for (const dia of diasLidos) {
				if (typeof dia !== 'string') continue;
				const canonica = migrarChaveDeLeitura(dia);
				if (armazem.getItem(`tabernaculo:dia-lido:${canonica}`) == null) {
					armazem.setItem(`tabernaculo:dia-lido:${canonica}`, '1');
					armazem.setItem(`plano:${canonica}`, '1');
				}
			}
		}

		// Plano anual escolhido por ano: mesmo mapa dos dois lados.
		const planoAnual = textoDoFlutter(armazem, 'plano_anual_por_ano');
		if (planoAnual) gravarSeVazio(armazem, 'tabernaculo:plano-anual-por-ano', planoAnual);

		// Onde a Bíblia parou: "livro/capitulo" + carimbo à parte.
		const ultima = textoDoFlutter(armazem, 'ultima_leitura');
		if (ultima) {
			const [livro, capituloTexto] = ultima.split('/');
			const capitulo = Number(capituloTexto);
			if (livro && Number.isInteger(capitulo) && capitulo > 0) {
				gravarSeVazio(
					armazem,
					'tabernaculo:ultima-leitura',
					JSON.stringify({
						livro,
						capitulo,
						em: numeroDoFlutter(armazem, 'ultima_leitura_em') ?? 0
					})
				);
			}
		}

		// Planos do usuário e o progresso deles: a v2 guarda tudo num
		// blob só (tabernaculo:planos), o Flutter em cinco chaves.
		const planos = jsonDoFlutter<unknown[]>(armazem, 'planos_do_usuario');
		if (Array.isArray(planos) && planos.length) {
			const mapa = (nome: string) =>
				jsonDoFlutter<Record<string, unknown>>(armazem, nome) ?? {};
			gravarSeVazio(
				armazem,
				'tabernaculo:planos',
				JSON.stringify({
					planos,
					planos_lidos: mapa('planos_lidos'),
					planos_concluidos: mapa('planos_concluidos'),
					planos_recomecados: mapa('planos_recomecados'),
					planos_apagados: mapa('planos_apagados')
				})
			);
		}

		// Progresso dos livros da Biblioteca. No Flutter posição e
		// capítulos lidos são a partir de 0; na v2, a partir de 1. O
		// carimbo `em` da posição vira a recência de "Seus livros".
		const posicoes = jsonDoFlutter<
			Record<string, { capitulo?: number; fracao?: number; em?: number }>
		>(armazem, 'livros_posicoes');
		for (const [slug, posicao] of Object.entries(posicoes ?? {})) {
			if (!Number.isInteger(posicao?.capitulo) || (posicao.capitulo as number) < 0) continue;
			const capitulo = (posicao.capitulo as number) + 1;
			if (gravarSeVazio(armazem, `tabernaculo:livro:${slug}`, String(capitulo))) {
				armazem.setItem(
					`tabernaculo:livro-fracao:${slug}`,
					JSON.stringify({
						capitulo,
						fracao: Math.min(1, Math.max(0, Number(posicao.fracao ?? 0) || 0))
					})
				);
				if (posicao.em && posicao.em > 0) {
					armazem.setItem(`tabernaculo:livro-em:${slug}`, String(posicao.em));
				}
			}
		}
		const lidosDosLivros =
			jsonDoFlutter<Record<string, number[]>>(armazem, 'livros_lidos') ?? {};
		for (const [slug, capitulos] of Object.entries(lidosDosLivros)) {
			if (!Array.isArray(capitulos) || !capitulos.length) continue;
			const convertidos = capitulos
				.filter((c) => Number.isInteger(c) && c >= 0)
				.map((c) => c + 1)
				.sort((a, b) => a - b);
			if (convertidos.length) {
				gravarSeVazio(
					armazem,
					`tabernaculo:livro-lidos:${slug}`,
					JSON.stringify(convertidos)
				);
			}
		}
		const concluidas =
			jsonDoFlutter<Record<string, number>>(armazem, 'livros_concluidas') ?? {};
		for (const [slug, voltas] of Object.entries(concluidas)) {
			if (Number.isInteger(voltas) && voltas > 0) {
				gravarSeVazio(armazem, `tabernaculo:livro-concluidas:${slug}`, String(voltas));
			}
		}
		// Destaques e notas dos livros/devocionais: mesmo JSON, capítulo
		// a partir de 0 dos dois lados.
		const destaques = jsonDoFlutter<unknown[]>(armazem, 'livros_destaques');
		if (Array.isArray(destaques) && destaques.length) {
			gravarSeVazio(armazem, 'tabernaculo:destaques', JSON.stringify(destaques));
		}

		// Conversas e o uso delas: mesmo formato serializado.
		const conversas = textoDoFlutter(armazem, 'conversas');
		if (conversas) gravarSeVazio(armazem, 'tabernaculo:conversas', conversas);
		const uso = jsonDoFlutter<{
			usadas?: string[];
			foraDoMenu?: boolean;
			foraDoMenuEm?: number;
		}>(armazem, 'uso_das_conversas');
		if (uso) {
			gravarSeVazio(
				armazem,
				'tabernaculo:uso-das-conversas',
				JSON.stringify({
					foraDoMenu: uso.foraDoMenu === true,
					foraDoMenuEm: uso.foraDoMenuEm ?? 0
				})
			);
			if (Array.isArray(uso.usadas) && uso.usadas.length) {
				gravarSeVazio(
					armazem,
					'tabernaculo:conversas-usadas',
					JSON.stringify(uso.usadas)
				);
			}
		}

		// Andamento dos dias em leitura: mesmo mapa dos dois lados.
		const progresso = textoDoFlutter(armazem, 'progresso_dos_dias');
		if (progresso) gravarSeVazio(armazem, 'tabernaculo:progresso-dos-dias', progresso);

		// Lembretes: ativo, seis horários e o carimbo da última mudança.
		const lembretesAtivos = boolDoFlutter(armazem, 'lembretes_ativos');
		const minutos = (nome: string, padrao: number) => {
			const valor = numeroDoFlutter(armazem, nome);
			return valor != null && valor >= 0 && valor <= 1439 ? valor : padrao;
		};
		if (
			lembretesAtivos != null ||
			numeroDoFlutter(armazem, 'minutos_lembrete_manha') != null
		) {
			const manha = minutos('minutos_lembrete_manha', 360);
			const noite = minutos('minutos_lembrete_noite', 1080);
			gravarSeVazio(
				armazem,
				'tabernaculo:lembretes',
				JSON.stringify({
					ativo: lembretesAtivos === true,
					leitura: minutos('minutos_lembrete_leitura', 360),
					manha,
					noite,
					promessas: minutos('minutos_lembrete_promessas', 360),
					interpreteManha: minutos('minutos_lembrete_interprete_manha', manha),
					interpreteNoite: minutos('minutos_lembrete_interprete_noite', noite),
					alteradoEm: numeroDoFlutter(armazem, 'lembretes_alterados_em') ?? 0
				})
			);
		}

		// Consentimento e portão de idade: a resposta dada lá vale aqui.
		if (boolDoFlutter(armazem, 'consentimento_da_nuvem') === true) {
			gravarSeVazio(armazem, 'tabernaculo:consentimento-nuvem', '1');
		}
		const maiorDeIdade = boolDoFlutter(armazem, 'maior_de_idade');
		if (maiorDeIdade != null) {
			gravarSeVazio(armazem, 'tabernaculo:maior-de-idade', boolV2(maiorDeIdade));
		}

		// Preferências e tema.
		const escala = numeroDoFlutter(armazem, 'escala_de_leitura');
		if (escala != null) {
			gravarSeVazio(armazem, 'tabernaculo:escala-de-leitura', String(escala));
		}
		const velocidade = numeroDoFlutter(armazem, 'velocidade_da_voz');
		if (velocidade != null) {
			gravarSeVazio(armazem, 'tabernaculo:velocidade-voz', String(velocidade));
		}
		const modoDoTema = textoDoFlutter(armazem, 'modo_do_tema');
		if (modoDoTema === 'claro' || modoDoTema === 'escuro' || modoDoTema === 'sistema') {
			gravarSeVazio(armazem, 'tabernaculo-tema', modoDoTema);
		}
		// Animação de abertura: os mesmos valores dos dois lados, e a
		// chave da v2 fora do prefixo `tabernaculo:`, como o tema.
		const abertura = textoDoFlutter(armazem, 'abertura');
		if (abertura === 'sempre' || abertura === 'primeira-do-dia' || abertura === 'nunca') {
			gravarSeVazio(armazem, 'tabernaculo-abertura', abertura);
		}
		const preferencias: [string, string][] = [
			['reproducao_continua', 'tabernaculo:reproducao-continua'],
			['letra_vermelha', 'tabernaculo:letra-vermelha'],
			['comentario_no_texto', 'tabernaculo:comentario-no-texto'],
			['setas_do_rodape', 'tabernaculo:setas-do-rodape'],
			['biblioteca_em_blocos', 'tabernaculo:biblioteca-em-blocos'],
			['ajuda_dispensada', 'tabernaculo:ajuda-dispensada'],
			['convite_de_instalar_dispensado', 'tabernaculo:convite-de-instalar-dispensado'],
			['convite_de_lembrete_dispensado', 'tabernaculo:convite-de-lembrete-dispensado'],
			['boas_vindas_vistas', 'tabernaculo:boas-vindas-vistas'],
			['swipe_tooltip_dispensado', 'tabernaculo:deslize-de-capitulo-usado']
		];
		for (const [doFlutter, daV2] of preferencias) {
			const valor = boolDoFlutter(armazem, doFlutter);
			if (valor != null) gravarSeVazio(armazem, daV2, boolV2(valor));
		}

		armazem.setItem(chaveDaMigracao, String(Date.now()));
		return true;
	} catch {
		// Armazenamento indisponível ou dado torto não impede o app de
		// abrir; sem marca, a próxima abertura tenta de novo.
		return false;
	}
}
