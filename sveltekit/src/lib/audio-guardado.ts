// O MP3 baixado mora no cache tabernaculo-audios, com a URL remota como
// chave. O <audio> não lê o Cache Storage sozinho: sem este endereço
// local ele pede a URL à rede e o áudio baixado não toca sem internet.
// O blob também deixa avançar e voltar sem depender de Range.

/** Endereço local (blob:) do áudio baixado, ou null se não foi baixado. */
export async function enderecoGuardado(url: string): Promise<string | null> {
	try {
		const cache = await caches.open('tabernaculo-audios');
		const resposta = await cache.match(url);
		return resposta ? URL.createObjectURL(await resposta.blob()) : null;
	} catch {
		return null;
	}
}
