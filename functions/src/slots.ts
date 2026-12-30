// Os slots do lembrete: horário, interruptor e texto de cada um. Sem
// Firestore nem FCM, para o teste importar o JS compilado.
import {ehBissexto} from "./regras";

interface PromessaDia {
  t: string;
  r: string;
}

export type DiaConteudo = {
  m?: string;
  n?: string;
  p?: PromessaDia;
  l?: string;
  lb?: string;
  /** A leitura do plano cronológico, comum e bissexta. */
  lc?: string;
  lcb?: string;
  /** A leitura do plano de Gênesis a Apocalipse, comum e bissexta. */
  lg?: string;
  lgb?: string;
  /** O Intérprete: as passagens da manhã e da noite. */
  im?: string;
  in?: string;
};

export interface DadosDoLembrete {
  /** Firebase Installation ID: destinatário atual do push. */
  fid?: string;
  /** Token FCM de documentos gravados antes da migração para FID. */
  token?: string;
  minutosManha: number;
  /** Ausente em documentos antigos: herda da manhã. */
  minutosPromessas?: number;
  /** Ausente em documentos antigos: herda da manhã. */
  minutosLeitura?: number;
  minutosNoite: number;
  /**
   * Ausentes no cadastro de versões antigas do app, que não sabem abrir O
   * Intérprete: sem eles o slot não é enviado, em vez de herdar um horário.
   */
  minutosInterpreteManha?: number;
  minutosInterpreteNoite?: number;
  /**
   * O plano anual escolhido para o ano corrente ("tabernaculo",
   * "cronologico" ou "genesis_apocalipse"). Ausente em cadastros antigos:
   * vale o cronograma de sempre.
   */
  planoAnual?: string;
  fuso: string;
  ultimoEnvioManha?: string;
  ultimoEnvioPromessas?: string;
  ultimoEnvioLeitura?: string;
  ultimoEnvioNoite?: string;
  ultimoEnvioInterpreteManha?: string;
  ultimoEnvioInterpreteNoite?: string;
}

type CampoUltimoEnvio =
  | "ultimoEnvioManha"
  | "ultimoEnvioPromessas"
  | "ultimoEnvioLeitura"
  | "ultimoEnvioNoite"
  | "ultimoEnvioInterpreteManha"
  | "ultimoEnvioInterpreteNoite";

export interface DefinicaoDoSlot {
  chave: string;
  campoUltimoEnvio: CampoUltimoEnvio;
  /** Interruptores em config/recursos: o slot só sai com todos ligados. */
  interruptores: string[];
  titulo: string;
  /** Vazio quando o cadastro não tem o horário do slot. */
  minutos: (d: DadosDoLembrete) => number | undefined;
  /** Texto do push, ou vazio quando o dia não tem conteúdo do slot. */
  corpo: (
    conteudo: DiaConteudo,
    ano: number,
    dados?: DadosDoLembrete,
  ) => string | undefined;
}

export const SLOTS: DefinicaoDoSlot[] = [
  {
    chave: "manha",
    campoUltimoEnvio: "ultimoEnvioManha",
    interruptores: ["manhaAtivo"],
    titulo: "Devocional da Manhã",
    minutos: (d) => d.minutosManha,
    corpo: (c) => c.m ? `Venha ler a reflexão para sua manhã em ${c.m}` : undefined,
  },
  {
    chave: "promessas",
    campoUltimoEnvio: "ultimoEnvioPromessas",
    interruptores: ["promessasAtivo"],
    titulo: "Promessas de Deus",
    minutos: (d) => d.minutosPromessas ?? d.minutosManha,
    corpo: (c) => c.p?.r ?
      `Venha ler a Promessa de Deus para o seu dia em ${c.p.r}` : undefined,
  },
  {
    chave: "leitura",
    campoUltimoEnvio: "ultimoEnvioLeitura",
    interruptores: ["cronogramaAtivo"],
    titulo: "Leitura do Dia",
    minutos: (d) => d.minutosLeitura ?? d.minutosManha,
    corpo: (c, ano, dados) => {
      const bissexto = ehBissexto(ano);
      // A leitura anunciada é a do plano escolhido para o ano; cadastro sem
      // escolha (versão antiga do app) anuncia o cronograma de sempre.
      switch (dados?.planoAnual) {
      case "cronologico":
        return bissexto ? (c.lcb ?? c.lc) : c.lc;
      case "genesis_apocalipse":
        return bissexto ? (c.lgb ?? c.lg) : c.lg;
      default:
        return bissexto ? (c.lb ?? c.l) : c.l;
      }
    },
  },
  {
    chave: "noite",
    campoUltimoEnvio: "ultimoEnvioNoite",
    interruptores: ["noiteAtivo"],
    titulo: "Devocional da Noite",
    minutos: (d) => d.minutosNoite,
    corpo: (c) => c.n ? `Venha ler a reflexão para sua noite em ${c.n}` : undefined,
  },
  // O Intérprete mora dentro de Manhã e de Noite: com o período desligado no
  // painel, a leitura dele também sai do ar.
  {
    chave: "interprete_manha",
    campoUltimoEnvio: "ultimoEnvioInterpreteManha",
    interruptores: ["interpreteAtivo", "manhaAtivo"],
    titulo: "O Intérprete da Manhã",
    minutos: (d) => d.minutosInterpreteManha,
    corpo: (c) => c.im ?
      `Venha ler os comentários de Spurgeon para sua manhã em ${c.im}` : undefined,
  },
  {
    chave: "interprete_noite",
    campoUltimoEnvio: "ultimoEnvioInterpreteNoite",
    interruptores: ["interpreteAtivo", "noiteAtivo"],
    titulo: "O Intérprete da Noite",
    minutos: (d) => d.minutosInterpreteNoite,
    corpo: (c) => c.in ?
      `Venha ler os comentários de Spurgeon para sua noite em ${c.in}` : undefined,
  },
];
