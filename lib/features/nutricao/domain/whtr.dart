/// N38 (Documento Mestre v9.2.1, decisão 67, regra 16) — WHtR opcional
/// (relação cintura-altura = cintura ÷ altura, ambas em cm).
///
/// Cálculo PURO, sem I/O: as faixas e o limite de IMC vêm do banco
/// (`faixas_whtr` e `configuracoes_sistema.cliente_whtr_imc_limite_faixa`) e
/// chegam aqui como parâmetro — este arquivo NÃO tem nenhum limiar próprio
/// (regra 16). Nada é persistido: o índice é derivado na leitura (G.9) a
/// partir de campos que a anamnese JÁ coleta (`circunferencia_cintura_cm`,
/// `altura_cm`, `peso_kg`).
library;

/// Uma linha de `faixas_whtr`: intervalo semiaberto
/// `[limiteInferior, limiteSuperior)`; `limiteSuperior == null` = faixa
/// aberta ("a partir de ..."). O [rotulo] é DESCRITIVO (a faixa numérica),
/// nunca linguagem de risco/alerta (Parte 5.0).
class FaixaWhtr {
  const FaixaWhtr({
    required this.limiteInferior,
    required this.limiteSuperior,
    required this.rotulo,
    required this.fonte,
  });

  factory FaixaWhtr.fromJson(Map<String, dynamic> json) => FaixaWhtr(
        limiteInferior: (json['limite_inferior'] as num).toDouble(),
        limiteSuperior: (json['limite_superior'] as num?)?.toDouble(),
        rotulo: json['rotulo'] as String,
        fonte: json['fonte'] as String,
      );

  final double limiteInferior;
  final double? limiteSuperior;
  final String rotulo;
  final String fonte;

  bool contem(double valor) => valor >= limiteInferior && (limiteSuperior == null || valor < limiteSuperior!);
}

/// Referência lida do banco: as faixas ativas da versão mais recente e o
/// limite de IMC a partir do qual a faixa é omitida.
class ReferenciaWhtr {
  const ReferenciaWhtr({required this.faixas, required this.imcLimiteFaixa});

  final List<FaixaWhtr> faixas;
  final double imcLimiteFaixa;
}

/// Resultado exibível. [faixa] é `null` quando: IMC >= limite da fonte
/// (o número continua, a faixa é omitida) ou o valor está abaixo da
/// primeira faixa semeada (a fonte não dá classificação — regra 23: não
/// inventar).
class ResultadoWhtr {
  const ResultadoWhtr({required this.valor, required this.faixa, required this.faixaOmitidaPorImc});

  /// Já arredondado a 2 casas: é o valor exibido, e é ele que define a
  /// faixa (evita mostrar "0,50" dentro da faixa "0,40 a 0,49").
  final double valor;
  final FaixaWhtr? faixa;
  final bool faixaOmitidaPorImc;
}

/// IMC = peso (kg) ÷ altura (m)². `null` se peso/altura não forem positivos.
double? calcularImc({required double pesoKg, required double alturaCm}) {
  if (pesoKg <= 0 || alturaCm <= 0) return null;
  final alturaM = alturaCm / 100;
  return pesoKg / (alturaM * alturaM);
}

/// WHtR = cintura ÷ altura. Devolve `null` (nada é exibido) quando não há
/// cintura ou altura válida — nunca um valor inventado.
///
/// Se [imc] for `null` (peso inválido) a faixa também é omitida: sem poder
/// confirmar IMC < limite, o app não aplica uma faixa que a fonte só valida
/// para esse público.
ResultadoWhtr? calcularWhtr({
  required double? cinturaCm,
  required double? alturaCm,
  required double? imc,
  required ReferenciaWhtr referencia,
}) {
  if (cinturaCm == null || alturaCm == null || cinturaCm <= 0 || alturaCm <= 0) return null;

  final valor = double.parse((cinturaCm / alturaCm).toStringAsFixed(2));
  final omitidaPorImc = imc == null || imc >= referencia.imcLimiteFaixa;
  if (omitidaPorImc) return ResultadoWhtr(valor: valor, faixa: null, faixaOmitidaPorImc: true);

  FaixaWhtr? faixa;
  for (final f in referencia.faixas) {
    if (f.contem(valor)) {
      faixa = f;
      break;
    }
  }
  return ResultadoWhtr(valor: valor, faixa: faixa, faixaOmitidaPorImc: false);
}
