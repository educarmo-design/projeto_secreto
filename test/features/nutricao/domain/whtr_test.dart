import 'package:flutter_test/flutter_test.dart';

import 'package:atleta_gamificacao/features/nutricao/domain/whtr.dart';

/// N38 — as faixas e o limite de IMC são DADOS (regra 16): o teste os monta
/// espelhando o seed, porque `whtr.dart` não tem nenhum limiar próprio.
void main() {
  const referencia = ReferenciaWhtr(
    imcLimiteFaixa: 35,
    faixas: [
      FaixaWhtr(limiteInferior: 0.40, limiteSuperior: 0.50, rotulo: 'Faixa de 0,40 a 0,49', fonte: 'NICE NG7 (2022)'),
      FaixaWhtr(limiteInferior: 0.50, limiteSuperior: 0.60, rotulo: 'Faixa de 0,50 a 0,59', fonte: 'NICE NG7 (2022)'),
      FaixaWhtr(limiteInferior: 0.60, limiteSuperior: null, rotulo: 'Faixa a partir de 0,60', fonte: 'NICE NG7 (2022)'),
    ],
  );

  ResultadoWhtr? calcular({double? cintura = 90, double? altura = 180, double? imc = 25}) =>
      calcularWhtr(cinturaCm: cintura, alturaCm: altura, imc: imc, referencia: referencia);

  test('sem cintura (ou altura) nada é calculado', () {
    expect(calcular(cintura: null), isNull);
    expect(calcular(altura: null), isNull);
    expect(calcular(cintura: 0), isNull);
  });

  test('cintura ÷ altura cai na faixa certa (3 faixas)', () {
    expect(calcular(cintura: 79, altura: 180)!.faixa!.rotulo, 'Faixa de 0,40 a 0,49'); // 0,44
    expect(calcular(cintura: 90, altura: 180)!.faixa!.rotulo, 'Faixa de 0,50 a 0,59'); // 0,50
    expect(calcular(cintura: 120, altura: 180)!.faixa!.rotulo, 'Faixa a partir de 0,60'); // 0,67
  });

  test('fronteiras: valor exibido (2 casas) define a faixa', () {
    // 89,9 ÷ 180 = 0,4994 -> exibe 0,50 -> faixa 0,50-0,59 (não "0,40 a 0,49").
    final r = calcular(cintura: 89.9, altura: 180)!;
    expect(r.valor, 0.50);
    expect(r.faixa!.rotulo, 'Faixa de 0,50 a 0,59');
    expect(calcular(cintura: 108, altura: 180)!.faixa!.rotulo, 'Faixa a partir de 0,60'); // 0,60 exato
  });

  test('abaixo da primeira faixa: só o número, sem faixa inventada', () {
    final r = calcular(cintura: 70, altura: 180)!; // 0,39
    expect(r.valor, 0.39);
    expect(r.faixa, isNull);
    expect(r.faixaOmitidaPorImc, isFalse);
  });

  test('IMC >= limite: número continua, faixa omitida', () {
    final r = calcular(cintura: 120, altura: 180, imc: 35)!;
    expect(r.valor, 0.67);
    expect(r.faixa, isNull);
    expect(r.faixaOmitidaPorImc, isTrue);
    expect(calcular(cintura: 120, altura: 180, imc: 34.9)!.faixa, isNotNull);
  });

  test('IMC desconhecido: faixa omitida (não aplica faixa sem confirmar o público da fonte)', () {
    final r = calcular(imc: null)!;
    expect(r.faixa, isNull);
    expect(r.faixaOmitidaPorImc, isTrue);
  });

  test('o limite de IMC vem da referência, não do código', () {
    const outra = ReferenciaWhtr(imcLimiteFaixa: 30, faixas: []);
    final r = calcularWhtr(cinturaCm: 90, alturaCm: 180, imc: 31, referencia: outra)!;
    expect(r.faixaOmitidaPorImc, isTrue);
  });

  test('calcularImc', () {
    expect(calcularImc(pesoKg: 80, alturaCm: 180)!, closeTo(24.69, 0.01));
    expect(calcularImc(pesoKg: 0, alturaCm: 180), isNull);
    expect(calcularImc(pesoKg: 80, alturaCm: 0), isNull);
  });
}
