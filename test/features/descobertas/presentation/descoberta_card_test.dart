import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:atleta_gamificacao/core/i18n/i18n_manager.dart';
import 'package:atleta_gamificacao/features/descobertas/data/models/descoberta_model.dart';
import 'package:atleta_gamificacao/features/descobertas/presentation/widgets/descoberta_card.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() => i18n.initialize('pt'));

  Descoberta descoberta({String? procedencia}) => Descoberta.fromRow({
        'publicado_em': '2026-12-31T12:00:00Z',
        'texto_renderizado': {
          'pt': {
            'titulo': 'Você andou menos',
            'corpo': 'Você andou menos: 8.400 passos por dia, contra 9.700 antes.',
            'contexto': 'Últimos 30 dias.',
            'procedencia': procedencia,
          },
        },
      });

  Future<void> montar(WidgetTester tester, Future<Descoberta?> Function() carregar) async {
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: DescobertaCard(carregar: carregar))));
    await tester.pumpAndSettle();
  }

  testWidgets('mostra as 4 camadas e a data', (tester) async {
    await montar(tester, () async => descoberta(procedencia: 'Estudo X, em adultos.'));

    expect(find.text('Sua descoberta mais recente · 31/12/2026'), findsOneWidget);
    expect(find.text('Você andou menos'), findsOneWidget);
    expect(find.text('Você andou menos: 8.400 passos por dia, contra 9.700 antes.'), findsOneWidget);
    expect(find.text('Últimos 30 dias.'), findsOneWidget);
    expect(find.text('Estudo X, em adultos.'), findsOneWidget);
  });

  testWidgets('sem descoberta não desenha nada', (tester) async {
    await montar(tester, () async => null);

    expect(find.byType(Card), findsNothing);
    expect(find.byType(Text), findsNothing);
  });

  testWidgets('falha aparece na tela e dá para tentar de novo', (tester) async {
    var tentativas = 0;
    await montar(tester, () async {
      if (tentativas++ == 0) throw Exception('sem rede');
      return descoberta();
    });
    expect(find.text('Não foi possível carregar sua descoberta.'), findsOneWidget);

    await tester.tap(find.text('Tentar de novo'));
    await tester.pumpAndSettle();

    expect(find.text('Você andou menos'), findsOneWidget);
  });

  testWidgets('descoberta sem contexto é erro, não cartão pela metade', (tester) async {
    await montar(
      tester,
      () async => Descoberta(
        textos: const {'pt': {'titulo': 't', 'corpo': 'c'}},
        publicadoEm: DateTime(2026, 12, 31),
      ),
    );

    expect(find.text('Não foi possível carregar sua descoberta.'), findsOneWidget);
    expect(find.text('t'), findsNothing);
  });
}
