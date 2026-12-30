<script lang="ts">
	import Conversas from '../../../conversas/+page.svelte';
	import type { PageProps } from './$types';

	let { data }: PageProps = $props();
</script>

<!-- Conversa específica (/:persona/conversa/:id do Flutter). -->
<Conversas personaSlug="felipe-ambrozini" conversaIdInicial={data.id} />
