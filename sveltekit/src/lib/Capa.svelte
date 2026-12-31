<script lang="ts">
	// Capa de obra (capa_de_obra.dart): fade de 200 ms só quando a capa
	// baixou agora, em cache nasce pronta; no computador inclina de leve
	// seguindo o mouse e ganha o fio do metal no hover, sem sombra nem
	// zoom. Da estante para o sumário ela voa sozinha, o título não voa:
	// quem liga o voo é o layout, pelo data-capa-voando, só nesse caminho.
	import { reduzMovimento } from '#lib/movimento.ts';

	let {
		src,
		alt = '',
		classe = '',
		slug,
		raio = 4,
		inclinavel = true,
		carregamento
	}: {
		src: string;
		alt?: string;
		classe?: string;
		/** Slug da obra, quando a capa pode voar da estante ao sumário. */
		slug?: string;
		raio?: number;
		inclinavel?: boolean;
		carregamento?: 'lazy' | 'eager';
	} = $props();

	let carregada = $state(false);
	let pronta = $state(false);
	let inclinacao = $state('');

	function aoCarregar() {
		carregada = true;
	}

	function conferirCache(img: HTMLImageElement) {
		if (img.complete && img.naturalWidth > 0) {
			pronta = true;
			carregada = true;
		}
	}

	function aoMover(evento: PointerEvent) {
		if (!inclinavel || reduzMovimento()) return;
		if (!window.matchMedia('(hover: hover) and (pointer: fine)').matches) return;
		const alvo = evento.currentTarget as HTMLElement;
		const caixa = alvo.getBoundingClientRect();
		const x = ((evento.clientX - caixa.left) / caixa.width - 0.5) * 2;
		const y = ((evento.clientY - caixa.top) / caixa.height - 0.5) * 2;
		inclinacao = `perspective(600px) rotateY(${x * 2.86}deg) rotateX(${-y * 2.86}deg)`;
	}
</script>

<span
	class="capa-moldura"
	style="border-radius: {raio}px; {inclinacao ? `transform: ${inclinacao};` : ''}"
	onpointermove={aoMover}
	onpointerleave={() => (inclinacao = '')}
	role="presentation"
>
	<img
		class={[classe, "capa-imagem", { carregada, pronta }]}
		{src}
		{alt}
		loading={carregamento}
		data-capa-voando={slug}
		onload={aoCarregar}
		{@attach conferirCache}
	/>
</span>

<style>
	.capa-moldura {
		position: relative;
		display: inline-block;
		line-height: 0;
		transition: transform 150ms cubic-bezier(0.33, 1, 0.68, 1);
		transform-style: preserve-3d;
	}
	.capa-moldura::after {
		content: '';
		position: absolute;
		inset: 0;
		border-radius: inherit;
		pointer-events: none;
		box-shadow: inset 0 0 0 1px rgb(from var(--metal) r g b / 0);
		background: rgb(from var(--metal) r g b / 0);
		transition:
			box-shadow 140ms cubic-bezier(0.33, 1, 0.68, 1),
			background-color 140ms cubic-bezier(0.33, 1, 0.68, 1);
	}
	@media (hover: hover) and (pointer: fine) {
		.capa-moldura:hover::after {
			box-shadow: inset 0 0 0 1px rgb(from var(--metal) r g b / 0.65);
			background: rgb(from var(--metal) r g b / 0.05);
		}
	}
	.capa-moldura:active::after {
		box-shadow: inset 0 0 0 1px rgb(from var(--metal) r g b / 0.9);
		background: rgb(from var(--metal) r g b / 0.12);
	}
	.capa-imagem {
		opacity: 0;
		transition: opacity 200ms cubic-bezier(0.33, 1, 0.68, 1);
	}
	.capa-imagem.carregada {
		opacity: 1;
	}
	.capa-imagem.pronta {
		transition: none;
	}
	@media (prefers-reduced-motion: reduce) {
		.capa-moldura {
			transform: none !important;
		}
		.capa-imagem {
			transition: none;
		}
	}
</style>
