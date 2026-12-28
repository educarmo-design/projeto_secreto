import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:atleta_gamificacao/core/i18n/i18n_manager.dart';
import 'package:atleta_gamificacao/features/nutrition/data/models/alimento_encontrado_model.dart';
import 'package:atleta_gamificacao/features/nutrition/data/models/perfil_nutricional.dart';
import 'package:atleta_gamificacao/features/nutrition/data/models/prato_refeicao_extracao_model.dart';
import 'package:atleta_gamificacao/features/nutrition/presentation/controllers/confirmacao_prato_controller.dart';
import 'package:atleta_gamificacao/features/nutrition/presentation/widgets/perfil_nutricional_resumo.dart';

/// N30 + N39 — fibra, sódio, NOVA e grupo FAO no app.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async => i18n.initialize('pt'));

  Map<String, dynamic> alimento([Map<String, dynamic> extras = const {}]) => {
        'id': 'a',
        'nome_taco': 'Arroz',
        'calorias_kcal_100g': 128,
        'proteinas_g_100g': 2.5,
        'carboidratos_g_100g': 28,
        'gorduras_g_100g': 0.2,
        'similarity': 1,
        ...extras,
      };

  Map<String, dynamic> item([Map<String, dynamic> extras = const {}]) => {
        'nome': 'Arroz',
        'nome_identificado': 'arroz',
        'medida': 'colher',
        'quantidade': 2,
        'gramas_estimados': 100,
        'calorias': 100,
        'proteinas_g': 1,
        'carboidratos_g': 1,
        'gorduras_g': 1,
        'confianca': 0.9,
        ...extras,
      };

  group('leitura do servidor', () {
    test('busca: campos presentes, inclusive grupo FAO 0', () {
      final a = AlimentoEncontradoModel.fromJson(
        alimento({'fibra_100': 1.6, 'sodio_100': 0, 'grupo_nova': 1, 'grupo_fao': 0}),
      );
      expect([a.fibra100, a.sodio100, a.grupoNova, a.grupoFao], [1.6, 0.0, 1, 0]);
    });

    test('busca: nulo ou ausente continua nulo, nunca zero', () {
      for (final json in [alimento(), alimento({'fibra_100': null, 'sodio_100': null, 'grupo_nova': null, 'grupo_fao': null})]) {
        final a = AlimentoEncontradoModel.fromJson(json);
        expect([a.fibra100, a.sodio100, a.grupoNova, a.grupoFao], [null, null, null, null]);
      }
    });

    test('item do prato e item não reconhecido', () {
      final i = ItemPratoExtraidoModel.fromJson(
        item({'fibra_g': 1.6, 'sodio_mg': 3, 'grupo_nova': 1, 'grupo_fao': 1}),
      );
      expect([i.fibraG, i.sodioMg, i.grupoNova, i.grupoFao], [1.6, 3.0, 1, 1]);
      expect(ItemPratoExtraidoModel.fromJson(item()).fibraG, isNull);

      final n = ItemPratoNaoReconhecidoModel.fromJson(
        const {'nome': 'x', 'medida': 'y', 'motivo': 'medida_nao_encontrada', 'fibra_100': 8.5, 'grupo_fao': 2},
      );
      expect([n.fibra100, n.sodio100, n.grupoFao], [8.5, null, 2]);
    });
  });

  group('PerfilNutricional', () {
    test('soma só o que tem dado e declara a cobertura', () {
      final p = PerfilNutricional.de(const [
        ItemNutricional(calorias: 60, fibraG: 2, sodioMg: 10, grupoNova: 1, grupoFao: 2),
        ItemNutricional(calorias: 20, grupoNova: 4, grupoFao: 0),
        ItemNutricional(calorias: 20),
      ], itensSemDado: 1);

      expect([p.totalItens, p.itensComFibra, p.itensComSodio, p.itensComGrupo], [4, 1, 1, 2]);
      expect(p.fibraG, 2);
      // Sobre as calorias TOTAIS, com a parcela classificada ao lado.
      expect(p.percentualInNatura, 60);
      expect(p.percentualClassificado, 80);
      expect(p.gruposFao, {2});
    });

    test('sem nenhuma classificação não publica percentual', () {
      final p = PerfilNutricional.de(const [ItemNutricional(calorias: 100)]);
      expect(p.percentualInNatura, isNull);
      expect(p.percentualClassificado, isNull);
    });
  });

  test('prato: proporcional à quantidade e gravado no payload; sem dado não grava a chave', () {
    final controller = ConfirmacaoPratoController(
      PratoRefeicaoExtracaoModel(
        itens: [
          ItemPratoExtraidoModel.fromJson(item({'fibra_g': 4, 'grupo_nova': 1})),
          ItemPratoExtraidoModel.fromJson(item()),
        ],
        itensNaoReconhecidos: const [],
        possivelFotoDeTela: false,
      ),
    );
    addTearDown(controller.dispose);

    final salvos = (controller.payloadRevisado()['itens'] as List).cast<Map<String, dynamic>>();
    expect(salvos.first['fibra_g'], 4);
    expect(salvos.first['grupo_nova'], 1);
    expect(salvos.last.containsKey('fibra_g'), isFalse);
    expect(salvos.last.containsKey('sodio_mg'), isFalse);
    // O registro salvo relê os mesmos valores (soma do dia).
    expect(ItemNutricional.fromJson(salvos.first).fibraG, 4);
    expect(controller.value.itens.first.comQuantidade(1).fibraG, 2);
  });

  testWidgets('resumo mostra cobertura e "sem dado", sem meta', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PerfilNutricionalResumo(
            perfil: PerfilNutricional.de(const [
              ItemNutricional(calorias: 100, fibraG: 3, grupoNova: 1, grupoFao: 2),
              ItemNutricional(calorias: 100),
            ]),
          ),
        ),
      ),
    );

    expect(find.text('Fibra: 3.0 g (dado em 1 de 2 itens)'), findsOneWidget);
    expect(find.text('Sódio: sem dado'), findsOneWidget);
    expect(find.text('In natura: 50% das calorias (classificadas: 50%)'), findsOneWidget);
    expect(find.text('Grupos alimentares: Leguminosas (classificados 1 de 2 itens)'), findsOneWidget);
  });
}
