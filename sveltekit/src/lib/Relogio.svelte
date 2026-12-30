<script lang="ts">
	// O relógio de alterar horário do Flutter (showTimePicker do Material,
	// em folha_de_ajustes.dart): mostrador analógico de 24 horas com o
	// anel externo de 00 e 13 a 23 e o interno de 12 e 1 a 11, campos
	// grandes de hora e minuto, modo de teclado no canto e Cancelar/OK.
	// O botão que abre é o terciário da linha, com o horário em HH:mm.
	let {
		titulo,
		minutos,
		aoEscolher
	}: {
		titulo: string;
		minutos: number;
		aoEscolher: (minutos: number) => void;
	} = $props();

	let dialogo: HTMLDialogElement | undefined = $state();
	let campoHora: HTMLButtonElement | undefined = $state();
	let hora = $state(6);
	let minuto = $state(0);
	let modo = $state<'hora' | 'minuto'>('hora');
	let teclado = $state(false);
	let textoHora = $state('06');
	let textoMinuto = $state('00');
	let arrastando = $state(false);

	const dois = (valor: number) => String(valor).padStart(2, '0');
	const rotuloAtual = $derived(`${dois(Math.floor(minutos / 60))}:${dois(minutos % 60)}`);
	const horaDigitada = $derived(/^\d{1,2}$/.test(textoHora) ? Number(textoHora) : NaN);
	const minutoDigitado = $derived(/^\d{1,2}$/.test(textoMinuto) ? Number(textoMinuto) : NaN);
	const digitadoValido = $derived(
		horaDigitada >= 0 && horaDigitada <= 23 && minutoDigitado >= 0 && minutoDigitado <= 59
	);

	// Geometria do mostrador de 256: centro 128, anel externo a 104 do
	// centro e interno a 72, bolha do escolhido com raio 24 (18 no anel
	// interno, para não cobrir os vizinhos).
	const centro = 128;
	const raioExterno = 104;
	const raioInterno = 72;
	function ponto(anguloGraus: number, raio: number): { x: number; y: number } {
		const rad = ((anguloGraus - 90) * Math.PI) / 180;
		return { x: centro + raio * Math.cos(rad), y: centro + raio * Math.sin(rad) };
	}
	const horasExternas = [0, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23];
	const horasInternas = [12, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11];
	const minutosDoMostrador = [0, 5, 10, 15, 20, 25, 30, 35, 40, 45, 50, 55];
	const bolha = $derived.by(() => {
		if (modo === 'minuto') return { ...ponto(minuto * 6, raioExterno), r: 24 };
		const externa = hora === 0 || hora > 12;
		return {
			...ponto((hora % 12) * 30, externa ? raioExterno : raioInterno),
			r: externa ? 24 : 18
		};
	});

	function abrir() {
		hora = Math.floor(minutos / 60);
		minuto = minutos % 60;
		textoHora = dois(hora);
		textoMinuto = dois(minuto);
		modo = 'hora';
		teclado = false;
		dialogo?.showModal();
		campoHora?.focus();
	}

	function confirmar() {
		if (teclado) {
			if (!digitadoValido) return;
			aoEscolher(horaDigitada * 60 + minutoDigitado);
		} else {
			aoEscolher(hora * 60 + minuto);
		}
		dialogo?.close();
	}

	function alternarTeclado() {
		if (!teclado) {
			textoHora = dois(hora);
			textoMinuto = dois(minuto);
		} else if (digitadoValido) {
			hora = horaDigitada;
			minuto = minutoDigitado;
		}
		teclado = !teclado;
	}

	// Toque e arraste no mostrador: o ângulo escolhe o valor e, na hora,
	// a distância do centro escolhe o anel (externo 00/13-23, interno
	// 12/1-11), como no mostrador de 24 horas do Material.
	function escolherNoMostrador(evento: PointerEvent) {
		const alvo = evento.currentTarget as SVGSVGElement;
		const caixa = alvo.getBoundingClientRect();
		const x = ((evento.clientX - caixa.left) / caixa.width) * 256 - centro;
		const y = ((evento.clientY - caixa.top) / caixa.height) * 256 - centro;
		let angulo = (Math.atan2(y, x) * 180) / Math.PI + 90;
		if (angulo < 0) angulo += 360;
		if (modo === 'minuto') {
			minuto = Math.round(angulo / 6) % 60;
		} else {
			const posicao = Math.round(angulo / 30) % 12;
			const externa = Math.hypot(x, y) > (raioExterno + raioInterno) / 2;
			hora = externa ? horasExternas[posicao] : horasInternas[posicao];
		}
	}
</script>

<button
	class="horario-botao"
	type="button"
	aria-label="{titulo}, {rotuloAtual}. Alterar horário"
	aria-haspopup="dialog"
	title="Alterar horário de {titulo}"
	onclick={abrir}
>
	{rotuloAtual}
</button>

<dialog
	class="relogio"
	bind:this={dialogo}
	aria-label="Horário de {titulo}"
	onclick={(evento) => {
		if (evento.target === dialogo) dialogo?.close();
	}}
>
	<p class="ajuda">Horário de {titulo}</p>

	{#if teclado}
		<div class="campos">
			<span class="campo-digitado">
				<input
					class="entrada"
					type="text"
					inputmode="numeric"
					autocomplete="off"
					aria-label="Hora"
					aria-invalid={!digitadoValido}
					bind:value={textoHora}
					onfocus={(evento) => evento.currentTarget.select()}
				/>
				<span class="campo-rotulo">Hora</span>
			</span>
			<span class="dois-pontos" aria-hidden="true">:</span>
			<span class="campo-digitado">
				<input
					class="entrada"
					type="text"
					inputmode="numeric"
					autocomplete="off"
					aria-label="Minuto"
					aria-invalid={!digitadoValido}
					bind:value={textoMinuto}
					onfocus={(evento) => evento.currentTarget.select()}
				/>
				<span class="campo-rotulo">Minuto</span>
			</span>
		</div>
		{#if !digitadoValido}
			<p class="erro" role="alert">Insira um horário válido</p>
		{/if}
	{:else}
		<div class="campos">
			<button
				class={{ 'campo-grande': true, escolhido: modo === 'hora' }}
				type="button"
				bind:this={campoHora}
				aria-label="Hora, {dois(hora)}"
				aria-pressed={modo === 'hora'}
				onclick={() => (modo = 'hora')}
			>
				{dois(hora)}
			</button>
			<span class="dois-pontos" aria-hidden="true">:</span>
			<button
				class={{ 'campo-grande': true, escolhido: modo === 'minuto' }}
				type="button"
				aria-label="Minuto, {dois(minuto)}"
				aria-pressed={modo === 'minuto'}
				onclick={() => (modo = 'minuto')}
			>
				{dois(minuto)}
			</button>
		</div>

		<svg
			class="mostrador"
			viewBox="0 0 256 256"
			role="slider"
			tabindex="0"
			aria-label={modo === 'hora' ? 'Escolher a hora' : 'Escolher o minuto'}
			aria-valuemin={0}
			aria-valuemax={modo === 'hora' ? 23 : 59}
			aria-valuenow={modo === 'hora' ? hora : minuto}
			aria-valuetext={modo === 'hora' ? `${hora} horas` : `${minuto} minutos`}
			onpointerdown={(evento) => {
				arrastando = true;
				(evento.currentTarget as SVGSVGElement).setPointerCapture(evento.pointerId);
				escolherNoMostrador(evento);
			}}
			onpointermove={(evento) => {
				if (arrastando) escolherNoMostrador(evento);
			}}
			onpointerup={() => {
				arrastando = false;
				// Soltou a hora, o mostrador vira para os minutos, como no
				// Material; soltar o minuto não fecha nem confirma.
				if (modo === 'hora') modo = 'minuto';
			}}
			onpointercancel={() => (arrastando = false)}
			onkeydown={(evento) => {
				const passo = evento.key === 'ArrowRight' || evento.key === 'ArrowUp' ? 1 : evento.key === 'ArrowLeft' || evento.key === 'ArrowDown' ? -1 : 0;
				if (!passo) return;
				evento.preventDefault();
				if (modo === 'hora') hora = (hora + passo + 24) % 24;
				else minuto = (minuto + passo + 60) % 60;
			}}
		>
			<circle class="fundo-mostrador" cx={centro} cy={centro} r={centro} />
			<line class="ponteiro" x1={centro} y1={centro} x2={bolha.x} y2={bolha.y} />
			<circle class="bolha" cx={bolha.x} cy={bolha.y} r={bolha.r} />
			{#if modo === 'minuto' && minuto % 5 !== 0}
				<circle class="ponto-minuto" cx={bolha.x} cy={bolha.y} r="4" />
			{/if}
			<circle class="centro-mostrador" cx={centro} cy={centro} r="4" />
			{#if modo === 'hora'}
				{#each horasExternas as valor, indice (valor)}
					{const pos = $derived(ponto(indice * 30, raioExterno))}
					<text class={{ numero: true, escolhido: hora === valor }} x={pos.x} y={pos.y}>{dois(valor)}</text>
				{/each}
				{#each horasInternas as valor, indice (valor)}
					{const pos = $derived(ponto(indice * 30, raioInterno))}
					<text class={{ numero: true, interno: true, escolhido: hora === valor }} x={pos.x} y={pos.y}>{valor}</text>
				{/each}
			{:else}
				{#each minutosDoMostrador as valor, indice (valor)}
					{const pos = $derived(ponto(indice * 30, raioExterno))}
					<text class={{ numero: true, escolhido: minuto === valor }} x={pos.x} y={pos.y}>{dois(valor)}</text>
				{/each}
			{/if}
		</svg>
	{/if}

	<div class="rodape">
		<button
			class="modo-entrada"
			type="button"
			aria-label={teclado ? 'Usar o relógio' : 'Digitar o horário'}
			title={teclado ? 'Usar o relógio' : 'Digitar o horário'}
			onclick={alternarTeclado}
		>
			{#if teclado}
				<svg viewBox="0 0 24 24" width="24" height="24" fill="none" stroke="currentColor" stroke-width="1.8" aria-hidden="true">
					<circle cx="12" cy="12" r="9" />
					<path d="M12 7v5l3 2" stroke-linecap="round" />
				</svg>
			{:else}
				<svg viewBox="0 0 24 24" width="24" height="24" fill="none" stroke="currentColor" stroke-width="1.8" aria-hidden="true">
					<rect x="2.5" y="6" width="19" height="12" rx="2" />
					<path d="M6 10h.01M10 10h.01M14 10h.01M18 10h.01M7 14h10" stroke-linecap="round" stroke-width="2.4" />
				</svg>
			{/if}
		</button>
		<span class="acoes">
			<button class="botao-quieto" type="button" onclick={() => dialogo?.close()}>Cancelar</button>
			<button class="botao-quieto" type="button" disabled={teclado && !digitadoValido} onclick={confirmar}>OK</button>
		</span>
	</div>
</dialog>

<style>
	/* Botão terciário da linha de horário (TabernaculoBotaoTerciario). */
	.horario-botao {
		flex: none;
		min-width: 48px;
		min-height: 48px;
		padding: 8px 12px;
		border: 0;
		border-radius: 12px;
		background: transparent;
		color: var(--metal-claro);
		font-size: 14px;
		font-weight: 600;
		font-variant-numeric: tabular-nums;
		cursor: pointer;
		-webkit-tap-highlight-color: transparent;
	}
	.horario-botao:hover { background: rgb(from var(--metal) r g b / 0.05); }
	.horario-botao:active { background: rgb(from var(--metal) r g b / 0.12); }

	/* Diálogo do seletor: superfície do cartão, raio de diálogo da casa
	   (14, timePickerTheme), respiro de 24. */
	.relogio {
		width: min(328px, calc(100vw - 32px));
		margin: auto;
		padding: 24px;
		border: 0;
		border-radius: 14px;
		background: var(--superficie);
		color: var(--texto);
	}
	.relogio::backdrop { background: rgb(0 0 0 / 0.5); }
	.ajuda {
		margin: 0 0 20px;
		font-size: 12px;
		font-weight: 600;
		letter-spacing: 0.08em;
		text-transform: uppercase;
		color: var(--texto-suave);
	}
	.campos {
		display: flex;
		align-items: flex-start;
		justify-content: center;
		gap: 8px;
	}
	.campo-grande,
	.entrada {
		width: 96px;
		height: 80px;
		border: 0;
		border-radius: 8px;
		background: var(--superficie-alta);
		color: var(--texto-suave);
		font-size: 48px;
		line-height: 1;
		text-align: center;
		font-variant-numeric: tabular-nums;
		cursor: pointer;
	}
	.campo-grande.escolhido {
		background: rgb(from var(--metal) r g b / 0.22);
		color: var(--metal-claro);
	}
	.campo-digitado {
		display: grid;
		gap: 6px;
	}
	.entrada {
		color: var(--texto);
		cursor: text;
		outline: 1px solid var(--texto-suave);
	}
	.entrada:focus {
		outline: 2px solid var(--metal);
	}
	.entrada[aria-invalid='true'] {
		outline-color: var(--erro);
	}
	.campo-rotulo {
		font-size: 12px;
		color: var(--texto-suave);
	}
	.dois-pontos {
		display: grid;
		place-items: center;
		height: 80px;
		font-size: 48px;
		line-height: 1;
		color: var(--texto-suave);
	}
	.erro {
		margin: 12px 0 0;
		font-size: 13px;
		color: var(--erro);
	}
	.mostrador {
		display: block;
		width: 256px;
		max-width: 100%;
		height: auto;
		margin: 24px auto 0;
		touch-action: none;
		cursor: pointer;
		-webkit-tap-highlight-color: transparent;
	}
	.mostrador:focus-visible {
		outline: 2px solid var(--metal);
		outline-offset: 4px;
		border-radius: 50%;
	}
	.fundo-mostrador { fill: var(--superficie-alta); }
	.ponteiro {
		stroke: var(--metal);
		stroke-width: 2;
	}
	.bolha { fill: var(--metal); }
	.ponto-minuto { fill: var(--sobre-botao); }
	.centro-mostrador { fill: var(--metal); }
	.numero {
		fill: var(--texto);
		font-family: 'Montserrat', system-ui, sans-serif;
		font-size: 15px;
		text-anchor: middle;
		dominant-baseline: central;
		pointer-events: none;
		user-select: none;
	}
	.numero.interno {
		font-size: 13px;
		color: var(--texto-suave);
		fill: var(--texto-suave);
	}
	.numero.escolhido {
		fill: var(--sobre-botao);
		font-weight: 600;
	}
	.rodape {
		display: flex;
		align-items: center;
		justify-content: space-between;
		margin-top: 16px;
	}
	.modo-entrada {
		display: grid;
		place-items: center;
		width: 48px;
		height: 48px;
		margin-left: -12px;
		border: 0;
		border-radius: 999px;
		background: transparent;
		color: var(--metal);
		cursor: pointer;
	}
	.modo-entrada:hover { background: rgb(from var(--metal) r g b / 0.05); }
	.modo-entrada:active { background: rgb(from var(--metal) r g b / 0.12); }
	.acoes {
		display: flex;
		gap: 4px;
	}
	.botao-quieto:disabled {
		opacity: 0.38;
		cursor: default;
	}
</style>
