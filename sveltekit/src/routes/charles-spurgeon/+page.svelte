<script lang="ts">
	import Conversas from '../conversas/+page.svelte';
</script>

<!-- Histórico da persona (/:persona do Flutter), sem redirect: a URL
     fica a da persona e o voltar/F5 reabrem esta tela. -->
<Conversas personaSlug="charles-spurgeon" historicoInicial />
