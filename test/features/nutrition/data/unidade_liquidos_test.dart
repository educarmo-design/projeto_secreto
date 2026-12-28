import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:atleta_gamificacao/core/i18n/i18n_manager.dart';
import 'package:atleta_gamificacao/features/nutrition/data/models/alimento_encontrado_model.dart';
import 'package:atleta_gamificacao/features/nutrition/data/models/prato_refeicao_extracao_model.dart';
import 'package:atleta_gamificacao/features/nutrition/presentation/controllers/confirmacao_prato_controller.dart';
import 'package:atleta_gamificacao/features/nutrition/presentation/pages/confirmacao_prato_page.dart';

/// Líquidos em ml e "sem dado" sem cálculo (teste no aparelho, 28/12/2026).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async => i18n.initialize('pt'));

  Map<String, dynamic> item(String nome, Map<String, dynamic> extras) => {
        'nome': nome,
        'nome_identificado': nome,
        'medida': 'copo',
        'quantidade': 1,
        'gramas_estimados': 200,
        'calorias': 122,
        'proteinas_g': 6,
        'carboidratos_g': 9,
        'gorduras_g': 6,
        'confianca': 0.9,
        ...extras,
      };

  const liquido = {'categoria_consumo': 'liquido_frio', 'unidade_medida_padrao': 'ml'};

  testWidgets('copo de leite, suco, café e água de coco exibem ml', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ConfirmacaoPratoPage(
          extracao: PratoRefeicaoExtracaoModel(
            itens: [
              for (final nome in ['Leite, integral', 'Uva, suco', 'Café, coado', 'Coco, água de'])
                ItemPratoExtraidoModel.fromJson(item(nome, liquido)),
            ],
            itensNaoReconhecidos: const [],
            possivelFotoDeTela: false,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('200ml', skipOffstage: false), findsWidgets);
    expect(find.textContaining('200g', skipOffstage: false), findsNothing);
  });

  test('o registro salvo guarda a unidade e reaberto continua ml', () {
    final controller = ConfirmacaoPratoController(
      PratoRefeicaoExtracaoModel(
        itens: [ItemPratoExtraidoModel.fromJson(item('Leite, integral', liquido))],
        itensNaoReconhecidos: const [],
        possivelFotoDeTela: false,
      ),
    );
    addTearDown(controller.dispose);

    final salvo = (controller.payloadRevisado()['itens'] as List).first as Map<String, dynamic>;
    final reaberto = ItemPratoExtraidoModel.fromJson(salvo);
    expect(reaberto.unidadeMedidaPadrao, 'ml');
    expect(reaberto.categoriaConsumo, 'liquido_frio');
  });

  test('busca manual: unidade vem do catálogo', () {
    Map<String, dynamic> json(Map<String, dynamic> extras) => {
          'id': 'a',
          'nome_taco': 'x',
          'calorias_kcal_100g': 61,
          'proteinas_g_100g': 3,
          'carboidratos_g_100g': 4,
          'gorduras_g_100g': 3,
          'similarity': 1,
          ...extras,
        };
    expect(AlimentoEncontradoModel.fromJson(json(liquido)).unidade, 'ml');
    expect(AlimentoEncontradoModel.fromJson(json(const {})).unidade, 'g');
  });

  testWidgets('item sem dado nutricional não oferece Resolver nem vira 0 kcal', (tester) async {
    final semDado = ItemPratoNaoReconhecidoModel.fromJson(const {
      'nome': 'coco verde',
      'medida': 'copo',
      'motivo': 'sem_dado_nutricional',
      'alimento_casado': 'Coco, verde, cru',
      ...liquido,
    });
    final extracao = PratoRefeicaoExtracaoModel(
      itens: const [],
      itensNaoReconhecidos: [semDado],
      possivelFotoDeTela: false,
    );

    final controller = ConfirmacaoPratoController(extracao);
    addTearDown(controller.dispose);
    controller.resolverComPesoManual(semDado, 200);
    expect(controller.value.itens, isEmpty);
    expect(controller.value.itensNaoReconhecidos, hasLength(1));

    await tester.pumpWidget(MaterialApp(home: ConfirmacaoPratoPage(extracao: extracao)));
    await tester.pumpAndSettle();
    expect(find.text('Sem dado nutricional na fonte para este alimento'), findsOneWidget);
    expect(find.text('Resolver'), findsNothing);
  });
}
