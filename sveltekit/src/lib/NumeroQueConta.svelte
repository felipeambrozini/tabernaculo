<script lang="ts">
	import { untrack } from 'svelte';
	// Número de progresso que conta até o valor novo quando ele muda
	// (TabernaculoNumeroQueConta): a abertura já mostra o valor final, sem
	// contar desde zero, e com animações reduzidas a troca é na hora. O
	// leitor de tela ouve só o valor final, nunca os passos da contagem.
	import { reduzMovimento } from '#lib/movimento.ts';

	let {
		valor,
		formato
	}: {
		valor: number;
		formato?: (valor: number) => string;
	} = $props();

	let mostrado = $state(untrack(() => valor));
	let anterior = untrack(() => valor);
	let quadro = 0;

	const texto = (n: number) => (formato ? formato(n) : String(n));

	$effect(() => {
		const destino = valor;
		if (destino === anterior) {
			mostrado = destino;
			return;
		}
		const de = anterior;
		anterior = destino;
		cancelAnimationFrame(quadro);
		if (reduzMovimento()) {
			mostrado = destino;
			return;
		}
		const inicio = performance.now();
		const passo = (agora: number) => {
			const t = Math.min(1, (agora - inicio) / 300);
			const curva = 1 - Math.pow(1 - t, 3);
			mostrado = Math.round(de + (destino - de) * curva);
			if (t < 1) quadro = requestAnimationFrame(passo);
		};
		quadro = requestAnimationFrame(passo);
	});

	$effect(() => () => cancelAnimationFrame(quadro));
</script>

<span aria-label={texto(valor)}><span aria-hidden="true">{texto(mostrado)}</span></span>
