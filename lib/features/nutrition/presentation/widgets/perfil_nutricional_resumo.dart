import 'package:flutter/material.dart';

import '../../../../core/i18n/i18n_manager.dart';
import '../../data/models/perfil_nutricional.dart';

/// Fibra, sódio, in natura e grupos alimentares de um prato ou de um dia.
/// Só descreve (Parte 5.0 / decisão 50): sem meta, sem faixa, sem conselho.
/// A cobertura do dado aparece sempre (QLD-006).
class PerfilNutricionalResumo extends StatelessWidget {
  const PerfilNutricionalResumo({super.key, required this.perfil, this.style});

  final PerfilNutricional perfil;
  final TextStyle? style;

  String _linha(String chave, int comDado, String valor) => comDado == 0
      ? i18n.tr('perfil_nutricional.${chave}_sem_dado')
      : i18n.tr('perfil_nutricional.$chave', params: {
          'valor': valor,
          'com': comDado.toString(),
          'total': perfil.totalItens.toString(),
        });

  @override
  Widget build(BuildContext context) {
    if (perfil.totalItens == 0) return const SizedBox.shrink();

    final grupos = perfil.gruposFao.toList()..sort();
    final inNatura = perfil.percentualInNatura;
    final linhas = [
      _linha('fibra', perfil.itensComFibra, perfil.fibraG.toStringAsFixed(1)),
      _linha('sodio', perfil.itensComSodio, perfil.sodioMg.round().toString()),
      inNatura == null
          ? i18n.tr('perfil_nutricional.in_natura_sem_dado')
          : i18n.tr('perfil_nutricional.in_natura', params: {
              'valor': inNatura.toString(),
              'cobertura': perfil.percentualClassificado.toString(),
            }),
      _linha(
        'grupos',
        perfil.itensComGrupo,
        grupos.isEmpty
            ? i18n.tr('perfil_nutricional.nenhum_grupo')
            : grupos.map((g) => i18n.tr('perfil_nutricional.grupo.g$g')).join(', '),
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [for (final linha in linhas) Text(linha, style: style ?? Theme.of(context).textTheme.bodySmall)],
    );
  }
}
