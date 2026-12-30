import { base } from '#lib/base.ts';
import { error, redirect } from '@sveltejs/kit';
import type { EntryGenerator, PageLoad } from './$types';

export const entries: EntryGenerator = () => {
	const datas: { data: string }[] = [];
	const diasPorMes = [31, 29, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31];
	diasPorMes.forEach((dias, indice) => {
		for (let dia = 1; dia <= dias; dia++) datas.push({ data: `${indice + 1}-${dia}` });
	});
	return datas;
};

export const load: PageLoad = ({ params, url }) => {
	if (params.data === 'manha' || params.data === 'noite' || params.data === 'promessas') {
		const data = url.searchParams.get('data');
		const livro = url.searchParams.get('livro');
		let destino = `${base}/devocional?leitura=${params.data}`;
		if (data) {
			const partes = data.split('-').map(Number);
			const dia = partes[0] > 31 ? partes[2] : partes[0];
			const mes = partes[1];
			if (dia && mes) destino = `${base}/devocional/${mes}-${dia}?leitura=${params.data}`;
		}
		if (livro) destino += `${destino.includes('?') ? '&' : '?'}livro=${encodeURIComponent(livro)}`;
		redirect(307, destino);
	}
	const [mes, dia] = params.data.split('-').map(Number);
	const diasPorMes = [31, 29, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31];
	if (!mes || !dia || mes < 1 || mes > 12 || dia < 1 || dia > diasPorMes[mes - 1]) {
		error(404, 'Data do devocional não encontrada.');
	}
	const data = new Date(2024, mes - 1, dia);
	return {
		chave: `${dia}-${mes}`,
		titulo: `Devocional de ${data.toLocaleDateString('pt-BR', { day: 'numeric', month: 'long' })}`
	};
};
