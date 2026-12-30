<script lang="ts">
	// A espera de uma página inteira: a candeia do ícone do app, com a
	// chama tremulando, o mesmo desenho do TabernaculoCandeia do Flutter
	// (lib/widgets/candeia.dart). Com animações reduzidas a chama para.
</script>

<span class="candeia" role="status" aria-label="Carregando">
	<svg viewBox="466 612 92 130" width="34" height="48" aria-hidden="true">
		<path
			d="M466 706L558 706Q548 740 512 742Q476 740 466 706Z"
		/>
		<path class="chama" d="M512 612Q476 666 512 694Q548 666 512 612Z" />
	</svg>
</span>

<style>
	.candeia {
		display: inline-flex;
		color: var(--metal);
	}
	.candeia svg {
		fill: currentColor;
		overflow: visible;
	}
	.chama {
		transform-box: fill-box;
		transform-origin: 50% 100%;
		animation: tremular 2.4s ease-in-out infinite;
	}
	@keyframes tremular {
		30% {
			transform: scale(0.95, 1.06);
		}
		60% {
			transform: scale(1.03, 0.96);
		}
	}
	@media (prefers-reduced-motion: reduce) {
		.chama {
			animation: none;
		}
	}
</style>
