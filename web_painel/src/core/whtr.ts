/**
 * N38 (Documento Mestre v9.2.1, decisão 67, regra 16) — WHtR opcional
 * (relação cintura-altura = cintura ÷ altura, ambas em cm). Espelho de
 * `lib/features/nutricao/domain/whtr.dart` do app Flutter: mesma regra, mesmos
 * limites vindos do banco.
 *
 * Cálculo PURO: as faixas (`faixas_whtr`) e o limite de IMC
 * (`configuracoes_sistema.cliente_whtr_imc_limite_faixa`) chegam como
 * parâmetro — este arquivo NÃO tem limiar próprio (regra 16). Nada é
 * persistido: o índice é derivado na leitura (G.9).
 */

export const CHAVE_CONFIG_WHTR_IMC_LIMITE = 'cliente_whtr_imc_limite_faixa';

/** Linha de `faixas_whtr`: intervalo [limite_inferior, limite_superior); superior null = aberta. */
export interface FaixaWhtr {
  limite_inferior: number;
  limite_superior: number | null;
  rotulo: string;
  fonte: string;
}

export interface ReferenciaWhtr {
  faixas: FaixaWhtr[];
  imcLimiteFaixa: number;
}

export interface ResultadoWhtr {
  /** Arredondado a 2 casas: é o valor exibido e o que define a faixa. */
  valor: number;
  /** null = IMC >= limite da fonte (faixa omitida) ou abaixo da 1ª faixa semeada (a fonte não classifica). */
  faixa: FaixaWhtr | null;
  faixaOmitidaPorImc: boolean;
}

/** IMC = peso (kg) ÷ altura (m)². null se peso/altura não forem positivos. */
export function calcularImc(pesoKg: number | null, alturaCm: number | null): number | null {
  if (pesoKg === null || alturaCm === null || pesoKg <= 0 || alturaCm <= 0) return null;
  const alturaM = alturaCm / 100;
  return pesoKg / (alturaM * alturaM);
}

/**
 * null (nada é exibido) quando não há cintura/altura válida. IMC desconhecido
 * também omite a faixa: sem confirmar IMC < limite, não se aplica uma faixa
 * que a fonte só valida para esse público.
 */
export function calcularWhtr(
  cinturaCm: number | null,
  alturaCm: number | null,
  imc: number | null,
  referencia: ReferenciaWhtr,
): ResultadoWhtr | null {
  if (cinturaCm === null || alturaCm === null || cinturaCm <= 0 || alturaCm <= 0) return null;

  const valor = Number((cinturaCm / alturaCm).toFixed(2));
  if (imc === null || imc >= referencia.imcLimiteFaixa) {
    return { valor, faixa: null, faixaOmitidaPorImc: true };
  }

  const faixa =
    referencia.faixas.find((f) => valor >= f.limite_inferior && (f.limite_superior === null || valor < f.limite_superior)) ?? null;
  return { valor, faixa, faixaOmitidaPorImc: false };
}
