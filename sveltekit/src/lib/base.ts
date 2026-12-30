// Prefixo do deploy: vazio rodando local, /tabernaculo-v2 no site.
export const base = (import.meta.env.VITE_BASE_PATH as string | undefined) ?? '';
