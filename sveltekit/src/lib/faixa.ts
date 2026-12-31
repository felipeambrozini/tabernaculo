/**
 * Faixa pedida no endereço: ?v=16, ?v=16-18 ou ?versiculos=16. Sem
 * versículo (ou torto), zero nos dois; fim menor que o começo cai nele.
 */
export function faixaDoEndereco(parametros: URLSearchParams): { de: number; ate: number } {
	const [inicio, fim] = (parametros.get('v') ?? parametros.get('versiculos') ?? '')
		.split('-')
		.map(Number);
	const de = inicio || 0;
	return { de, ate: fim >= de ? fim : de };
}
