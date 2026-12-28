/**
 * Conversão dos campos brutos da TACO (N30/N39). Regra 23: o que a fonte não
 * informa vira nulo, nunca zero.
 */

/** Categorias sem fibra por natureza: ali o "NA" (não aplicável) da TACO é zero. */
const CATEGORIAS_SEM_FIBRA = new Set([
  'Carnes e derivados',
  'Pescados e frutos do mar',
  'Ovos e derivados',
  'Gorduras e óleos',
  'Leite e derivados',
]);

/** "Tr" é traço (abaixo do limite de quantificação) = 0. "*" e vazio = nulo. */
function numeroOuTraco(bruto: number | string): number | null {
  if (typeof bruto === 'number') return Math.max(bruto, 0);
  return bruto === 'Tr' ? 0 : null;
}

export function fibraPor100(bruto: number | string, categoria: string): number | null {
  if (bruto === 'NA' && CATEGORIAS_SEM_FIBRA.has(categoria)) return 0;
  return numeroOuTraco(bruto);
}

export function sodioPor100(bruto: number | string): number | null {
  return numeroOuTraco(bruto);
}

export interface Classificacao {
  grupoNova: number | null;
  grupoFao: number | null;
}

/** CSV `nome;grupo_nova;grupo_fao`; campo vazio = não classificado. */
export function lerClassificacao(csv: string): Map<string, Classificacao> {
  const [cabecalho, ...linhas] = csv.replace(/^\uFEFF/, '').split(/\r?\n/).filter((l) => l.trim() !== '');
  if (cabecalho !== 'nome;grupo_nova;grupo_fao') {
    throw new Error(`Cabeçalho inesperado no CSV de classificação: ${cabecalho}`);
  }
  const numero = (texto: string, min: number, max: number, linha: string): number | null => {
    if (texto === '') return null;
    const n = Number(texto);
    if (!Number.isInteger(n) || n < min || n > max) throw new Error(`Valor inválido no CSV: ${linha}`);
    return n;
  };
  return new Map(
    linhas.map((linha) => {
      const partes = linha.split(';');
      if (partes.length !== 3) throw new Error(`Linha inválida no CSV: ${linha}`);
      const [nome, nova, fao] = partes as [string, string, string];
      return [nome, { grupoNova: numero(nova, 1, 4, linha), grupoFao: numero(fao, 0, 10, linha) }];
    }),
  );
}
