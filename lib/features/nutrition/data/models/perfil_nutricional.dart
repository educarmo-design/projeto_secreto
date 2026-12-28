import 'package:flutter/foundation.dart';

/// Os dados de N30/N39 de um item de refeição. Nulo = o catálogo não informa
/// (ou o registro é anterior a estes campos) — nunca zero (regra 23).
@immutable
class ItemNutricional {
  final double calorias;
  final double? fibraG;
  final double? sodioMg;

  /// Classificação NOVA, 1 a 4.
  final int? grupoNova;

  /// Grupo MDD-W, 1 a 10; 0 = classificado, fora dos 10 grupos.
  final int? grupoFao;

  const ItemNutricional({this.calorias = 0, this.fibraG, this.sodioMg, this.grupoNova, this.grupoFao});

  /// Lê um item de `coleta_diaria.valor_jsonb.itens`.
  factory ItemNutricional.fromJson(Map<String, dynamic> json) => ItemNutricional(
        calorias: (json['calorias'] as num?)?.toDouble() ?? 0,
        fibraG: (json['fibra_g'] as num?)?.toDouble(),
        sodioMg: (json['sodio_mg'] as num?)?.toDouble(),
        grupoNova: (json['grupo_nova'] as num?)?.toInt(),
        grupoFao: (json['grupo_fao'] as num?)?.toInt(),
      );
}

/// Soma descritiva de um conjunto de itens (um prato ou um dia), sempre com a
/// cobertura: quantos itens / quanta caloria tinham o dado.
@immutable
class PerfilNutricional {
  final int totalItens;
  final int itensComFibra;
  final int itensComSodio;
  final int itensComGrupo;
  final double fibraG;
  final double sodioMg;
  final double caloriasTotais;
  final double caloriasClassificadas;
  final double caloriasInNatura;

  /// Grupos MDD-W presentes (1 a 10).
  final Set<int> gruposFao;

  const PerfilNutricional({
    this.totalItens = 0,
    this.itensComFibra = 0,
    this.itensComSodio = 0,
    this.itensComGrupo = 0,
    this.fibraG = 0,
    this.sodioMg = 0,
    this.caloriasTotais = 0,
    this.caloriasClassificadas = 0,
    this.caloriasInNatura = 0,
    this.gruposFao = const {},
  });

  /// [itensSemDado] conta o que entrou no registro mas não pôde ser calculado.
  /// [caloriasTotais] permite incluir calorias sem item (ex.: leitura de
  /// rótulo); se omitido, usa a soma dos itens.
  factory PerfilNutricional.de(
    Iterable<ItemNutricional> itens, {
    int itensSemDado = 0,
    double? caloriasTotais,
  }) {
    var total = itensSemDado;
    var comFibra = 0, comSodio = 0, comGrupo = 0;
    var fibra = 0.0, sodio = 0.0, soma = 0.0, classificadas = 0.0, inNatura = 0.0;
    final grupos = <int>{};
    for (final item in itens) {
      total++;
      soma += item.calorias;
      if (item.fibraG case final valor?) {
        comFibra++;
        fibra += valor;
      }
      if (item.sodioMg case final valor?) {
        comSodio++;
        sodio += valor;
      }
      if (item.grupoNova case final nova?) {
        classificadas += item.calorias;
        if (nova == 1) inNatura += item.calorias;
      }
      if (item.grupoFao case final grupo?) {
        comGrupo++;
        if (grupo >= 1) grupos.add(grupo);
      }
    }
    return PerfilNutricional(
      totalItens: total,
      itensComFibra: comFibra,
      itensComSodio: comSodio,
      itensComGrupo: comGrupo,
      fibraG: fibra,
      sodioMg: sodio,
      caloriasTotais: caloriasTotais ?? soma,
      caloriasClassificadas: classificadas,
      caloriasInNatura: inNatura,
      gruposFao: grupos,
    );
  }

  /// Parcela das calorias TOTAIS que vem de NOVA 1. Nulo sem classificação.
  int? get percentualInNatura => caloriasClassificadas > 0 && caloriasTotais > 0
      ? (caloriasInNatura / caloriasTotais * 100).round()
      : null;

  int? get percentualClassificado =>
      percentualInNatura == null ? null : (caloriasClassificadas / caloriasTotais * 100).round();
}
