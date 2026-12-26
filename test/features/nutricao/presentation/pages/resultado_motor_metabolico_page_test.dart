import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:atleta_gamificacao/core/i18n/i18n_manager.dart';
import 'package:atleta_gamificacao/features/nutricao/data/repositories/anamnese_repository.dart';
import 'package:atleta_gamificacao/features/nutricao/data/repositories/meta_bem_estar_repository.dart';
import 'package:atleta_gamificacao/features/nutricao/presentation/pages/anamnese_detalhes_page.dart';
import 'package:atleta_gamificacao/features/nutricao/presentation/pages/resultado_motor_metabolico_page.dart';
import 'package:atleta_gamificacao/features/vinculos/data/services/vinculos_service.dart';

class _MockRepository extends Mock implements MetaBemEstarRepository {}

class _MockAnamneseRepository extends Mock implements AnamneseRepository {}

class _MockVinculosService extends Mock implements VinculosService {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await i18n.initialize('pt');
    registerFallbackValue(0);
  });

  late _MockRepository repository;
  late _MockAnamneseRepository anamneseRepository;
  late _MockVinculosService vinculosService;
  late GlobalKey<NavigatorState> navigatorKey;

  setUp(() {
    repository = _MockRepository();
    anamneseRepository = _MockAnamneseRepository();
    vinculosService = _MockVinculosService();
    navigatorKey = GlobalKey<NavigatorState>();

    // RELATÓRIO 20261102_0003 — defaults seguros pra quando a navegação
    // ("Ver Resultado da Prescrição"/salvar meta/"Definir depois") monta
    // de verdade a [AnamneseDetalhesPage] por cima desta tela.
    when(() => anamneseRepository.buscarAnamnesePorId('anamnese-1')).thenAnswer((_) async => null);
  });

  Future<void> configurarViewportAlto(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
  }

  // `_irParaResultadoCompleto` (botão "Definir depois"/salvar com sucesso,
  // RELATÓRIO 20261102_0003) faz `pushReplacement` pra [AnamneseDetalhesPage]
  // — a home vira uma tela "vazia" e cada teste EMPILHA
  // [ResultadoMotorMetabolicoPage] por cima via `navigatorKey`, mesma
  // topologia de 2 rotas da produção (Anamnese → Resultado).
  Widget criarApp() {
    return MaterialApp(
      navigatorKey: navigatorKey,
      home: const Scaffold(body: SizedBox.shrink()),
    );
  }

  // N31 — `fluxoAvulso` (padrão `true`, como em produção): só manutenção e
  // sem chips de protocolo MACRO. Os testes do comportamento completo
  // (déficit + atalho de protocolos) passam `false` explicitamente.
  Future<void> abrirResultado(WidgetTester tester, {bool fluxoAvulso = true}) async {
    await tester.pumpWidget(criarApp());
    navigatorKey.currentState!.push(
      MaterialPageRoute<void>(
        builder: (_) => ResultadoMotorMetabolicoPage(
          fluxoAvulso: fluxoAvulso,
          anamneseId: 'anamnese-1',
          repository: repository,
          anamneseRepository: anamneseRepository,
          vinculosService: vinculosService,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('chama calcular_motor_metabolico_v1 e mostra TMB + TDEE médio (Seção A, só leitura) + disclaimer exato', (tester) async {
    when(() => repository.calcularMotorMetabolicoV1()).thenAnswer(
      (_) async => const MotorMetabolicoV1Resultado(
        tmb: 1774,
        tdeeMedio: 2200,
        formulaCodigo: 'TMB-001',
        estrategiaTdee: 'pal',
        avisos: [],
        qualidade: QualidadeMotorResultado(score: 'alta', motivos: []),
        energiaRecomendacao: null,
        macrosRecomendados: null,
        pesoKg: null,
        massaMagraKg: null,
      ),
    );

    await configurarViewportAlto(tester);
    await abrirResultado(tester);

    expect(find.text('Resultados Calculados'), findsOneWidget);
    expect(find.text('2200 kcal'), findsOneWidget);
    expect(find.text('1774 kcal'), findsOneWidget);
    expect(
      find.text(
        'Estas informações são meramente informativas, qualquer dúvida ou informações adicionais '
        'deverá procurar um profissional de saúde. Estas informações não são gravadas em sua metas '
        'Calóricas e de Nutrientes.',
      ),
      findsOneWidget,
    );
  });

  // RELATÓRIO 20261102_0003 (ACEITE 2) — botão de ação primária, sempre
  // visível na Seção A, independente de a Seção B (meta) ser preenchida.
  testWidgets('"Ver Resultado da Prescrição" abre o AnamneseDetalhesPage desta anamnese', (tester) async {
    when(() => repository.calcularMotorMetabolicoV1()).thenAnswer(
      (_) async => const MotorMetabolicoV1Resultado(
        tmb: 1774,
        tdeeMedio: 2200,
        formulaCodigo: 'TMB-001',
        estrategiaTdee: 'pal',
        avisos: [],
        qualidade: QualidadeMotorResultado(score: 'alta', motivos: []),
        energiaRecomendacao: null,
        macrosRecomendados: null,
        pesoKg: null,
        massaMagraKg: null,
      ),
    );

    await configurarViewportAlto(tester);
    await abrirResultado(tester);

    await tester.tap(find.widgetWithText(FilledButton, 'Ver Resultado da Prescrição'));
    await tester.pumpAndSettle();

    expect(find.byType(AnamneseDetalhesPage), findsOneWidget);

    // `push` (não `pushReplacement`) aqui — o usuário pode voltar e ainda
    // preencher/salvar a meta na Seção B, diferente dos outros 2 destinos
    // (salvar/"Definir depois", que concluem o fluxo): confirma que a
    // rota anterior continua na pilha, abaixo da atual.
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(ResultadoMotorMetabolicoPage), findsOneWidget);
  });

  testWidgets('sem tdee_medio (dados insuficientes), mostra "—" em vez de inventar um número', (tester) async {
    when(() => repository.calcularMotorMetabolicoV1()).thenAnswer(
      (_) async => const MotorMetabolicoV1Resultado(
        tmb: null,
        tdeeMedio: null,
        formulaCodigo: '—',
        estrategiaTdee: 'pal',
        avisos: ['sem_peso'],
        qualidade: QualidadeMotorResultado(score: 'baixa', motivos: ['dados_insuficientes_para_tmb']),
        energiaRecomendacao: null,
        macrosRecomendados: null,
        pesoKg: null,
        massaMagraKg: null,
      ),
    );

    await configurarViewportAlto(tester);
    await abrirResultado(tester);

    expect(find.text('—'), findsOneWidget);
    expect(find.text('• sem_peso'), findsOneWidget);
  });

  testWidgets('erro ao chamar a RPC mostra mensagem de erro com opção de tentar de novo', (tester) async {
    when(() => repository.calcularMotorMetabolicoV1()).thenThrow(Exception('RLS negou'));

    await abrirResultado(tester);

    expect(find.text('Não foi possível calcular sua avaliação agora. Tente novamente.'), findsOneWidget);
  });

  group('Seção B — Minha Meta Diária (editável, item 2 da tarefa)', () {
    setUp(() {
      when(() => repository.calcularMotorMetabolicoV1()).thenAnswer(
        (_) async => const MotorMetabolicoV1Resultado(
          tmb: 1774,
          tdeeMedio: 2200,
          formulaCodigo: 'TMB-001',
          estrategiaTdee: 'pal',
          avisos: [],
          qualidade: QualidadeMotorResultado(score: 'alta', motivos: []),
          energiaRecomendacao: null,
          macrosRecomendados: null,
          pesoKg: null,
          massaMagraKg: null,
        ),
      );
    });

    testWidgets('os 4 campos de meta começam EM BRANCO — o app nunca pré-calcula/preenche sozinho', (tester) async {
      await configurarViewportAlto(tester);
      await abrirResultado(tester);

      expect(find.text('Minha Meta Diária'), findsOneWidget);
      for (final campo in tester.widgetList<TextFormField>(find.byType(TextFormField))) {
        expect(campo.controller?.text, isEmpty);
      }
    });

    testWidgets('salvar sem preencher calorias mostra erro de validação, não chama o repositório', (tester) async {
      await configurarViewportAlto(tester);
      await abrirResultado(tester);

      await tester.tap(find.widgetWithText(FilledButton, 'Salvar Minha Meta'));
      await tester.pumpAndSettle();

      expect(find.text('Informe a meta de calorias'), findsOneWidget);
      verifyNever(() => repository.salvarMeta(
            caloriasAlvo: any(named: 'caloriasAlvo'),
            proteinaG: any(named: 'proteinaG'),
            carboG: any(named: 'carboG'),
            gorduraG: any(named: 'gorduraG'),
          ));
    });

    testWidgets('preenchendo a meta e salvando, chama salvarMeta com os valores DIGITADOS e vai pro Resultado Completo',
        (tester) async {
      when(() => repository.salvarMeta(
            caloriasAlvo: any(named: 'caloriasAlvo'),
            proteinaG: any(named: 'proteinaG'),
            carboG: any(named: 'carboG'),
            gorduraG: any(named: 'gorduraG'),
          )).thenAnswer((_) async {});

      await configurarViewportAlto(tester);
      await abrirResultado(tester);

      final campos = find.byType(TextFormField);
      await tester.enterText(campos.at(0), '1900');
      await tester.enterText(campos.at(1), '150');
      await tester.enterText(campos.at(2), '180');
      await tester.enterText(campos.at(3), '60');

      await tester.tap(find.widgetWithText(FilledButton, 'Salvar Minha Meta'));
      await tester.pumpAndSettle();

      // Note o valor digitado (1900) é DIFERENTE do TDEE médio calculado
      // (2200) — prova que a meta salva é a que o usuário escreveu, nunca
      // o número que o motor calculou (Restrição da tarefa).
      verify(() => repository.salvarMeta(
            caloriasAlvo: 1900,
            proteinaG: 150,
            carboG: 180,
            gorduraG: 60,
          )).called(1);
      // `_irParaResultadoCompleto` substitui esta tela por
      // [AnamneseDetalhesPage] (RELATÓRIO 20261102_0003, ACEITE 2) em
      // seguida ao sucesso — a tela some da pilha e a de resultado
      // completo (100% leitura, mesma anamnese) toma o lugar.
      expect(find.byType(ResultadoMotorMetabolicoPage), findsNothing);
      expect(find.byType(AnamneseDetalhesPage), findsOneWidget);
    });

    testWidgets('trava clínica (N08_TRAVA_CLINICA) mostra o modal vermelho compartilhado', (tester) async {
      when(() => repository.salvarMeta(
            caloriasAlvo: any(named: 'caloriasAlvo'),
            proteinaG: any(named: 'proteinaG'),
            carboG: any(named: 'carboG'),
            gorduraG: any(named: 'gorduraG'),
          )).thenThrow(
        MetaBloqueadaException(MotivoBloqueioN08.travaClinica, 'N08_TRAVA_CLINICA: ...'),
      );

      await configurarViewportAlto(tester);
      await abrirResultado(tester);

      await tester.enterText(find.byType(TextFormField).at(0), '5000');
      await tester.tap(find.widgetWithText(FilledButton, 'Salvar Minha Meta'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Meta fora da faixa de segurança'), findsOneWidget);

      await tester.tap(find.widgetWithText(FilledButton, 'Entendi'));
      await tester.pumpAndSettle();
    });

    testWidgets('"Definir depois" não chama salvarMeta, mas ainda vai pro Resultado Completo', (tester) async {
      await configurarViewportAlto(tester);
      await abrirResultado(tester);

      await tester.tap(find.widgetWithText(TextButton, 'Definir depois'));
      await tester.pumpAndSettle();

      verifyNever(() => repository.salvarMeta(
            caloriasAlvo: any(named: 'caloriasAlvo'),
            proteinaG: any(named: 'proteinaG'),
            carboG: any(named: 'carboG'),
            gorduraG: any(named: 'gorduraG'),
          ));
      // RELATÓRIO 20261102_0003 (ACEITE 2) — pular a meta não deixa o
      // usuário sem acesso ao resultado da anamnese: mesmo destino de
      // quando a meta É salva.
      expect(find.byType(AnamneseDetalhesPage), findsOneWidget);
    });
  });

  group('Seção A — Qualidade e Recomendação Energética (RELATÓRIO 20260920)', () {
    const resultadoComDeficit = MotorMetabolicoV1Resultado(
      tmb: 1700,
      tdeeMedio: 2000,
      formulaCodigo: 'TMB-001',
      estrategiaTdee: 'pal',
      avisos: [],
      qualidade: QualidadeMotorResultado(score: 'media', motivos: ['estrategia_fallback_pal']),
      energiaRecomendacao: EnergiaRecomendacaoResultado(
        estrategia: 'deficit_conservador',
        deficitPercentual: 0.12,
        deficitVersao: 'DEFICIT-002-multicriterio-v1',
        recomendacaoMediaDiaria: 1760,
      ),
      macrosRecomendados: null,
      pesoKg: 80,
      massaMagraKg: null,
    );

    // N31 (Regra 24: este teste afirmava que o déficit APARECIA na tela; com a
    // finalidade de bem-estar do app avulso (Parte 5.0) isso passou a ser o
    // comportamento ERRADO — o teste agora afirma o contrário, e o caso antigo
    // continua coberto abaixo para o fluxo com profissional).
    testWidgets('N31 — fluxo avulso: recomendação de DÉFICIT não aparece (TDEE e qualidade seguem)', (tester) async {
      when(() => repository.calcularMotorMetabolicoV1()).thenAnswer((_) async => resultadoComDeficit);

      await configurarViewportAlto(tester);
      await abrirResultado(tester);

      expect(find.text('2000 kcal'), findsOneWidget); // TDEE médio continua
      expect(find.text('Média'), findsOneWidget); // qualidade continua
      expect(find.text('1760 kcal'), findsNothing);
      expect(find.textContaining('Déficit'), findsNothing);
    });

    testWidgets('fluxo com profissional (fluxoAvulso: false): mostra o badge de qualidade e a recomendação de déficit', (tester) async {
      when(() => repository.calcularMotorMetabolicoV1()).thenAnswer((_) async => resultadoComDeficit);

      await configurarViewportAlto(tester);
      await abrirResultado(tester, fluxoAvulso: false);

      expect(find.text('Média'), findsOneWidget);
      expect(find.textContaining('Sem detalhamento de atividades'), findsOneWidget);
      expect(find.text('1760 kcal'), findsOneWidget);
      expect(find.textContaining('Déficit de 12%'), findsOneWidget);

      // RELATÓRIO 20261103_0001 — botão "Usar este valor em Calorias"
      // removido por pedido do fundador; o card fica só informativo, sem
      // nenhum atalho de cópia pro campo de Calorias da Seção B.
      expect(find.widgetWithText(TextButton, 'Usar este valor em Calorias'), findsNothing);
    });

    testWidgets('manutenção mostra a descrição correta, sem percentual de déficit', (tester) async {
      when(() => repository.calcularMotorMetabolicoV1()).thenAnswer(
        (_) async => const MotorMetabolicoV1Resultado(
          tmb: 1700,
          tdeeMedio: 2000,
          formulaCodigo: 'TMB-001',
          estrategiaTdee: 'pal',
          avisos: [],
          qualidade: QualidadeMotorResultado(score: 'alta', motivos: []),
          energiaRecomendacao: EnergiaRecomendacaoResultado(
            estrategia: 'manutencao',
            deficitPercentual: null,
            deficitVersao: null,
            recomendacaoMediaDiaria: 2000,
          ),
          macrosRecomendados: null,
          pesoKg: 80,
          massaMagraKg: null,
        ),
      );

      await configurarViewportAlto(tester);
      await abrirResultado(tester);

      expect(find.textContaining('Manutenção'), findsOneWidget);
    });
  });

  group('Seção B — Seletor de Protocolos de Macros (RELATÓRIO 20260920, item 3)', () {
    MotorMetabolicoV1Resultado montarResultadoComProtocolos({required bool macro003Disponivel}) {
      return MotorMetabolicoV1Resultado(
        tmb: 1700,
        tdeeMedio: 2000,
        formulaCodigo: 'TMB-001',
        estrategiaTdee: 'pal',
        avisos: const [],
        qualidade: const QualidadeMotorResultado(score: 'alta', motivos: []),
        energiaRecomendacao: null,
        pesoKg: 80,
        massaMagraKg: macro003Disponivel ? 60 : null,
        macrosRecomendados: MacrosRecomendadosResultado(
          energiaAlvo: 2000,
          macro001: const MacroProtocoloResultado(
            versao: 'MACRO-001-default-v1',
            disponivel: true,
            parametros: {'percentual_proteina': 0.25, 'percentual_carboidrato': 0.45, 'percentual_gordura': 0.30},
            proteinaG: 125,
            carboidratoG: 225,
            gorduraG: 66.7,
            validacaoSomaOk: true,
          ),
          macro002: const MacroProtocoloResultado(
            versao: 'MACRO-002-default-v1',
            disponivel: true,
            parametros: {'proteina_g_por_kg': 1.6, 'gordura_g_por_kg': 0.8},
            proteinaG: 128,
            carboidratoG: 228,
            gorduraG: 64,
            validacaoSomaOk: true,
          ),
          macro003: MacroProtocoloResultado(
            versao: 'MACRO-003-default-v1',
            disponivel: macro003Disponivel,
            parametros: macro003Disponivel
                ? const {'proteina_g_por_kg_mlg': 2.0, 'gordura_g_por_kg_peso': 0.8}
                : const {},
            proteinaG: macro003Disponivel ? 120 : null,
            carboidratoG: macro003Disponivel ? 236 : null,
            gorduraG: macro003Disponivel ? 64 : null,
            validacaoSomaOk: macro003Disponivel,
          ),
          // RELATÓRIO 20261103_0002 — MACRO-004 sempre disponível (sem
          // pré-requisito de composição corporal, diferente do MACRO-003).
          macro004: const MacroProtocoloResultado(
            versao: 'MACRO-004-default-v1',
            disponivel: true,
            parametros: {'proteina_g_por_kg': 2.2, 'gordura_percentual_minimo': 0.2},
            proteinaG: 176,
            carboidratoG: 169,
            gorduraG: 44.4,
            validacaoSomaOk: true,
          ),
          // MACRO-005 ("personalizado pelo profissional") nunca tem
          // gramas calculadas pra este app — mesmo formato da RPC real.
          macro005: const MacroProtocoloResultado(
            versao: 'MACRO-005-personalizado-v1',
            disponivel: true,
            parametros: {},
            proteinaG: null,
            carboidratoG: null,
            gorduraG: null,
            validacaoSomaOk: false,
          ),
        ),
      );
    }

    testWidgets('N31 — fluxo avulso: nenhum chip de protocolo MACRO e os 4 campos seguem em branco', (tester) async {
      when(() => repository.calcularMotorMetabolicoV1())
          .thenAnswer((_) async => montarResultadoComProtocolos(macro003Disponivel: true));

      await configurarViewportAlto(tester);
      await abrirResultado(tester);

      expect(find.byType(ChoiceChip), findsNothing);
      for (var i = 0; i < 4; i++) {
        expect(tester.widget<TextFormField>(find.byType(TextFormField).at(i)).controller?.text, isEmpty);
      }
    });

    testWidgets('selecionar MACRO-002 converte g/kg em gramas finais e preenche os 3 campos (editáveis)', (tester) async {
      when(() => repository.calcularMotorMetabolicoV1())
          .thenAnswer((_) async => montarResultadoComProtocolos(macro003Disponivel: true));

      await configurarViewportAlto(tester);
      await abrirResultado(tester, fluxoAvulso: false);

      await tester.enterText(find.byType(TextFormField).at(0), '2000');
      await tester.tap(find.widgetWithText(ChoiceChip, 'MACRO-002 · Proteína/gordura g/kg'));
      await tester.pump();

      // Proteína = 80 × 1.6 = 128g; Gordura = 80 × 0.8 = 64g;
      // Carboidrato = (2000 − 128×4 − 64×9) ÷ 4 = 228g.
      expect(tester.widget<TextFormField>(find.byType(TextFormField).at(1)).controller?.text, '128');
      expect(tester.widget<TextFormField>(find.byType(TextFormField).at(2)).controller?.text, '228');
      expect(tester.widget<TextFormField>(find.byType(TextFormField).at(3)).controller?.text, '64');

      // Os campos continuam editáveis — o usuário pode sobrescrever livremente.
      await tester.enterText(find.byType(TextFormField).at(1), '999');
      expect(tester.widget<TextFormField>(find.byType(TextFormField).at(1)).controller?.text, '999');
    });

    testWidgets('trocar Calorias com um protocolo já selecionado recalcula os gramas automaticamente', (tester) async {
      when(() => repository.calcularMotorMetabolicoV1())
          .thenAnswer((_) async => montarResultadoComProtocolos(macro003Disponivel: true));

      await configurarViewportAlto(tester);
      await abrirResultado(tester, fluxoAvulso: false);

      await tester.enterText(find.byType(TextFormField).at(0), '2000');
      await tester.tap(find.widgetWithText(ChoiceChip, 'MACRO-001 · Percentual energético'));
      await tester.pump();
      // 2000 × 0.45 ÷ 4 = 225g de carboidrato.
      expect(tester.widget<TextFormField>(find.byType(TextFormField).at(2)).controller?.text, '225');

      await tester.enterText(find.byType(TextFormField).at(0), '2400');
      await tester.pump();
      // 2400 × 0.45 ÷ 4 = 270g.
      expect(tester.widget<TextFormField>(find.byType(TextFormField).at(2)).controller?.text, '270');
    });

    testWidgets('MACRO-003 fica desabilitado quando a massa magra não está disponível', (tester) async {
      when(() => repository.calcularMotorMetabolicoV1())
          .thenAnswer((_) async => montarResultadoComProtocolos(macro003Disponivel: false));

      await configurarViewportAlto(tester);
      await abrirResultado(tester, fluxoAvulso: false);

      final chip = tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'MACRO-003 · Proteína por massa magra'));
      expect(chip.onSelected, isNull);
    });

    // RELATÓRIO 20261103_0002 (item 2) — MACRO-004 some disponível (sem
    // pré-requisito de massa magra, diferente do MACRO-003) junto do
    // seletor interativo da Seção B.
    testWidgets('selecionar MACRO-004 converte proteína prioritária + gordura mínima + carboidrato residual',
        (tester) async {
      when(() => repository.calcularMotorMetabolicoV1())
          .thenAnswer((_) async => montarResultadoComProtocolos(macro003Disponivel: true));

      await configurarViewportAlto(tester);
      await abrirResultado(tester, fluxoAvulso: false);

      await tester.enterText(find.byType(TextFormField).at(0), '2000');
      await tester.tap(find.widgetWithText(ChoiceChip, 'MACRO-004 · Proteína prioritária'));
      await tester.pump();

      // Proteína = 80 × 2.2 = 176g; Gordura = 2000 × 0.2 ÷ 9 = 44g;
      // Carboidrato = (2000 − 176×4 − 44.44×9) ÷ 4 = 224g.
      expect(tester.widget<TextFormField>(find.byType(TextFormField).at(1)).controller?.text, '176');
      expect(tester.widget<TextFormField>(find.byType(TextFormField).at(2)).controller?.text, '224');
      expect(tester.widget<TextFormField>(find.byType(TextFormField).at(3)).controller?.text, '44');
    });
  });

  // RELATÓRIO 20261103_0002 (item 2 — "apresente os cálculos detalhados
  // para cada protocolo... permita comparar ou navegar visualmente") —
  // comparativo ESTÁTICO na Seção A (leitura), diferente do seletor
  // interativo da Seção B (grupo acima).
  group('Seção A — Comparativo de Protocolos de Macros (RELATÓRIO 20261103_0002)', () {
    MotorMetabolicoV1Resultado montarResultadoComProtocolos({required bool macro003Disponivel}) {
      return MotorMetabolicoV1Resultado(
        tmb: 1700,
        tdeeMedio: 2000,
        formulaCodigo: 'TMB-001',
        estrategiaTdee: 'pal',
        avisos: const [],
        qualidade: const QualidadeMotorResultado(score: 'alta', motivos: []),
        energiaRecomendacao: null,
        pesoKg: 80,
        massaMagraKg: macro003Disponivel ? 60 : null,
        macrosRecomendados: MacrosRecomendadosResultado(
          energiaAlvo: 2000,
          macro001: const MacroProtocoloResultado(
            versao: 'MACRO-001-default-v1',
            disponivel: true,
            parametros: {},
            proteinaG: 125,
            carboidratoG: 225,
            gorduraG: 67,
            validacaoSomaOk: true,
          ),
          macro002: const MacroProtocoloResultado(
            versao: 'MACRO-002-default-v1',
            disponivel: true,
            parametros: {},
            proteinaG: 128,
            carboidratoG: 228,
            gorduraG: 64,
            validacaoSomaOk: true,
          ),
          macro003: MacroProtocoloResultado(
            versao: 'MACRO-003-default-v1',
            disponivel: macro003Disponivel,
            parametros: const {},
            proteinaG: macro003Disponivel ? 120 : null,
            carboidratoG: macro003Disponivel ? 236 : null,
            gorduraG: macro003Disponivel ? 64 : null,
            validacaoSomaOk: macro003Disponivel,
          ),
          macro004: const MacroProtocoloResultado(
            versao: 'MACRO-004-default-v1',
            disponivel: true,
            parametros: {},
            proteinaG: 176,
            carboidratoG: 169,
            gorduraG: 44,
            validacaoSomaOk: true,
          ),
          macro005: const MacroProtocoloResultado(
            versao: 'MACRO-005-personalizado-v1',
            disponivel: true,
            parametros: {},
            proteinaG: null,
            carboidratoG: null,
            gorduraG: null,
            validacaoSomaOk: false,
          ),
        ),
      );
    }

    testWidgets('mostra um card por protocolo disponível, com VET e gramas+porcentagem — MACRO-005 nunca aparece',
        (tester) async {
      when(() => repository.calcularMotorMetabolicoV1())
          .thenAnswer((_) async => montarResultadoComProtocolos(macro003Disponivel: true));

      await configurarViewportAlto(tester);
      await abrirResultado(tester);

      expect(find.text('MACRO-001'), findsOneWidget);
      expect(find.text('MACRO-002'), findsOneWidget);
      expect(find.text('MACRO-003'), findsOneWidget);
      expect(find.text('MACRO-004'), findsOneWidget);
      // MACRO-005 nunca tem gramas calculadas pra este app (personalizado
      // pelo profissional) — não aparece como card de comparação.
      expect(find.text('MACRO-005'), findsNothing);

      // VET repetido em cada card (mesma energia-alvo, RELATÓRIO
      // 20261103_0002) — 4 protocolos disponíveis = 4 ocorrências.
      expect(find.text('VET / Meta Calórica'), findsNWidgets(4));
      expect(find.text('2000 kcal'), findsWidgets);

      // MACRO-002: P 128g×4=512/2000=26%; C 228g×4=912/2000=46%; G 64g×9=576/2000=29%.
      expect(find.text('P 128g (26%) · C 228g (46%) · G 64g (29%)'), findsOneWidget);
    });

    testWidgets('sem massa magra, MACRO-003 não aparece no comparativo (continua desabilitado na Seção B)',
        (tester) async {
      when(() => repository.calcularMotorMetabolicoV1())
          .thenAnswer((_) async => montarResultadoComProtocolos(macro003Disponivel: false));

      await configurarViewportAlto(tester);
      await abrirResultado(tester);

      expect(find.text('MACRO-001'), findsOneWidget);
      expect(find.text('MACRO-003'), findsNothing);
      expect(find.text('MACRO-004'), findsOneWidget);
    });
  });
}
