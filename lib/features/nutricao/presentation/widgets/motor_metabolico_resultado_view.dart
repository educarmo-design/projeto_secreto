import 'package:flutter/material.dart';

import '../../../../core/i18n/i18n_manager.dart';
import '../../../../core/theme/app_theme.dart';
import '../../data/repositories/meta_bem_estar_repository.dart';

/// RELATÓRIO 20261103_0001 — extraído de `ResultadoMotorMetabolicoPage`
/// (Seção A, "Resultados Calculados") pra ser reaproveitado por
/// [AnamneseDetalhesPage] 100% leitura: "ao final da Tela de Detalhes,
/// garanta a exibição completa dos resultados dos cálculos do Motor
/// Metabólico (...) exatamente como apresentados na Tela de Resultado da
/// Avaliação" — mesmo código, mesmos textos, nenhuma duplicação.
///
/// `mostrarMacrosRecomendados` (default `false`) — `ResultadoMotorMetabolicoPage`
/// já apresenta a distribuição de macros via o seletor INTERATIVO da Seção
/// B (`_buildProtocoloSelector`, continua lá, intocado); `AnamneseDetalhesPage`
/// não tem formulário nenhum (Restrição: 100% leitura), então pede `true`
/// pra ver a MESMA distribuição num card estático, sem chips/seleção.
class MotorMetabolicoResultadoView extends StatelessWidget {
  const MotorMetabolicoResultadoView({
    super.key,
    required this.resultado,
    this.mostrarMacrosRecomendados = false,
    this.somenteManutencao = false,
  });

  final MotorMetabolicoV1Resultado resultado;
  final bool mostrarMacrosRecomendados;

  /// N31 / Parte 5.0 — no app avulso (sem profissional) só a recomendação de
  /// MANUTENÇÃO (TDEE) pode aparecer; o card de déficit é omitido por
  /// inteiro. Default `false` = comportamento anterior, usado pelo histórico
  /// ([AnamneseDetalhesPage]) e por qualquer fluxo com profissional.
  final bool somenteManutencao;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          i18n.tr('nutricao.resultado_motor_secao_calculo_titulo'),
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 4),
        Text(
          i18n.tr('nutricao.resultado_motor_secao_calculo_aviso'),
          style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.mutedText),
        ),
        const SizedBox(height: 16),
        Text(i18n.tr('nutricao.resultado_motor_media_label'), style: Theme.of(context).textTheme.titleMedium),
        Text(
          resultado.tdeeMedio == null
              ? i18n.tr('nutricao.resultado_motor_sem_dado')
              : '${resultado.tdeeMedio!.round()} kcal',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        if (resultado.tmb != null) ...[
          const SizedBox(height: 16),
          Text(i18n.tr('nutricao.resultado_motor_tmb_label'), style: Theme.of(context).textTheme.titleSmall),
          Text('${resultado.tmb!.round()} kcal', style: Theme.of(context).textTheme.bodyMedium),
        ],
        const SizedBox(height: 16),
        _buildQualidade(context, resultado.qualidade),
        if (resultado.energiaRecomendacao != null &&
            (!somenteManutencao || resultado.energiaRecomendacao!.estrategia == 'manutencao')) ...[
          const SizedBox(height: 16),
          _buildEnergiaRecomendacao(context, resultado.energiaRecomendacao!),
        ],
        if (mostrarMacrosRecomendados && resultado.macrosRecomendados != null) ...[
          const SizedBox(height: 16),
          _buildMacrosRecomendadosEstatico(context, resultado.macrosRecomendados!),
        ],
        if (resultado.avisos.isNotEmpty) ...[
          const SizedBox(height: 12),
          for (final aviso in resultado.avisos)
            Text('• $aviso', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.mutedText)),
        ],
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.error.withValues(alpha: 0.08),
            border: Border.all(color: AppColors.error),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            i18n.tr('nutricao.resultado_motor_aviso_disclaimer'),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.error, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }

  Widget _buildQualidade(BuildContext context, QualidadeMotorResultado qualidade) {
    final cor = switch (qualidade.score) {
      'alta' => AppColors.success,
      'media' => AppColors.warning,
      _ => AppColors.error,
    };
    final rotulo = i18n.tr('nutricao.resultado_motor_qualidade_score_${qualidade.score}');
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cor.withValues(alpha: 0.08),
        border: Border.all(color: cor),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(i18n.tr('nutricao.resultado_motor_qualidade_titulo'), style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(color: cor, borderRadius: BorderRadius.circular(12)),
                child: Text(
                  rotulo,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(color: Colors.white),
                ),
              ),
            ],
          ),
          for (final motivo in qualidade.motivos)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                '• ${i18n.tr('nutricao.resultado_motor_qualidade_motivo_$motivo')}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
        ],
      ),
    );
  }

  /// "Definição da Meta Energética V1.0" (RELATÓRIO 20260919_0001/
  /// 20260920_0001) — manutenção ou déficit calculado pela tabela
  /// multicritério. RELATÓRIO 20261103_0001 — sem o botão "Usar este
  /// valor em Calorias" (removido por pedido do fundador em
  /// `ResultadoMotorMetabolicoPage`; este widget nunca teve um, já que é
  /// 100% leitura desde o início).
  Widget _buildEnergiaRecomendacao(BuildContext context, EnergiaRecomendacaoResultado energia) {
    final descricao = energia.estrategia == 'manutencao'
        ? i18n.tr('nutricao.resultado_motor_energia_manutencao')
        : i18n.tr(
            'nutricao.resultado_motor_energia_deficit',
            params: {'percentual': ((energia.deficitPercentual ?? 0) * 100).round().toString()},
          );
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.mutedText.withValues(alpha: 0.4)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(i18n.tr('nutricao.resultado_motor_energia_titulo'), style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 4),
          Text('${energia.recomendacaoMediaDiaria.round()} kcal', style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 4),
          Text(descricao, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.mutedText)),
        ],
      ),
    );
  }

  /// RELATÓRIO 20261103_0002 (item 2 — "apresente os cálculos detalhados
  /// para cada um dos protocolos... nome, VET/Meta Calórica, distribuição
  /// em gramas E porcentagem... permita comparar ou navegar visualmente")
  /// — comparativo ESTÁTICO (sem `ChoiceChip`/seleção, esse seletor
  /// interativo continua só na Seção B de `ResultadoMotorMetabolicoPage`)
  /// de TODOS os protocolos que o Motor calculou pra este usuário
  /// (MACRO-001 a 004 — MACRO-005 é "personalizado pelo profissional",
  /// nunca vem com gramas calculadas pra este app, então nunca aparece
  /// aqui: filtrar por `proteinaG != null` já exclui ele + qualquer outro
  /// protocolo indisponível, sem precisar de uma lista hardcoded de
  /// exceções). Row horizontal rolável — "navegar visualmente" entre as
  /// opções sem ocupar a tela toda verticalmente.
  Widget _buildMacrosRecomendadosEstatico(BuildContext context, MacrosRecomendadosResultado macros) {
    final protocolosDisponiveis = [
      (codigo: 'MACRO-001', chaveLabel: 'resultado_motor_protocolo_001', protocolo: macros.macro001),
      (codigo: 'MACRO-002', chaveLabel: 'resultado_motor_protocolo_002', protocolo: macros.macro002),
      (codigo: 'MACRO-003', chaveLabel: 'resultado_motor_protocolo_003', protocolo: macros.macro003),
      (codigo: 'MACRO-004', chaveLabel: 'resultado_motor_protocolo_004', protocolo: macros.macro004),
    ].where((item) => item.protocolo.disponivel && item.protocolo.proteinaG != null).toList();

    if (protocolosDisponiveis.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(i18n.tr('nutricao.resultado_motor_protocolo_titulo'), style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 8),
        SizedBox(
          height: 200,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: protocolosDisponiveis.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, indice) {
              final item = protocolosDisponiveis[indice];
              return _buildCardProtocolo(context, item.codigo, i18n.tr('nutricao.${item.chaveLabel}'), macros.energiaAlvo, item.protocolo);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildCardProtocolo(
    BuildContext context,
    String codigo,
    String label,
    double energiaAlvo,
    MacroProtocoloResultado protocolo,
  ) {
    final proteinaG = protocolo.proteinaG ?? 0;
    final carboidratoG = protocolo.carboidratoG ?? 0;
    final gorduraG = protocolo.gorduraG ?? 0;
    int percentual(double gramas, double kcalPorGrama) =>
        energiaAlvo <= 0 ? 0 : ((gramas * kcalPorGrama / energiaAlvo) * 100).round();

    return Container(
      width: 240,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.mutedText.withValues(alpha: 0.3)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(codigo, style: Theme.of(context).textTheme.titleSmall),
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.mutedText),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 8),
          Text(
            i18n.tr('nutricao.resultado_motor_protocolo_vet_label'),
            style: Theme.of(context).textTheme.labelSmall?.copyWith(color: AppColors.mutedText),
          ),
          Text('${energiaAlvo.round()} kcal', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Text(
            i18n.tr('nutricao.resultado_motor_protocolo_macros_percentual', params: {
              'proteina': proteinaG.round().toString(),
              'proteinaPct': percentual(proteinaG, 4).toString(),
              'carbo': carboidratoG.round().toString(),
              'carboPct': percentual(carboidratoG, 4).toString(),
              'gordura': gorduraG.round().toString(),
              'gorduraPct': percentual(gorduraG, 9).toString(),
            }),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
