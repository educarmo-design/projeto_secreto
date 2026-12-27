import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/whtr.dart';
import '../models/anamnese_models.dart';

/// N09 (RELATÓRIO 20260811_0007) — Anamnese Nutricional Versionada,
/// self-service. Todo preenchimento é um INSERT novo em `anamneses`
/// (nunca UPDATE) — o trigger `anamneses_trg_versionar`
/// (`20260811240000_n09_anamnese_versionada_e_gaps_n06.sql`) vira o
/// `status_vigencia` da anamnese anterior do usuário para `historico`
/// automaticamente antes do INSERT completar. Esta classe nunca precisa
/// saber disso — só insere com o padrão da coluna (`ativo`).
class AnamneseRepository {
  AnamneseRepository({SupabaseClient? supabaseClient})
      : _supabase = supabaseClient ?? Supabase.instance.client;

  final SupabaseClient _supabase;

  /// Catálogo de comorbidades (`problemas_saude`) — leitura pública pra
  /// `authenticated`, curadoria só por Admin (AdminProblemasSaude.tsx).
  Future<List<CatalogoItem>> buscarProblemasSaude() async {
    final linhas = await _supabase.from('problemas_saude').select('id, nome').order('nome');

    return (linhas as List)
        .cast<Map<String, dynamic>>()
        .map((json) => CatalogoItem.fromJson(json))
        .toList();
  }

  /// Catálogo de alergias (`alergias`) — mesma tabela usada por
  /// `AdminAlergias.tsx`. `nome_exibicao` é a coluna certa (não `nome`,
  /// diferente de `problemas_saude`).
  Future<List<CatalogoItem>> buscarAlergias() async {
    final linhas = await _supabase.from('alergias').select('id, nome_exibicao').order('nome_exibicao');

    return (linhas as List)
        .cast<Map<String, dynamic>>()
        .map((json) => CatalogoItem.fromJson(json, campoNome: 'nome_exibicao'))
        .toList();
  }

  /// Dicionário de modalidades (`tipos_atividades_fisicas`) — mesma tabela
  /// usada por `atividades_fisicas_treinos`/`AdminAtividadesFisicas.tsx`.
  Future<List<TipoAtividadeItem>> buscarTiposAtividades() async {
    final linhas = await _supabase
        .from('tipos_atividades_fisicas')
        // `nome_codigo` (RELATÓRIO 20260922_0002) — necessário pra casar a
        // modalidade (texto) que `processar_medias_smartwatch` devolve com
        // o `id` (smallint) do catálogo.
        .select('id, nome_exibicao, nome_codigo')
        .order('nome_exibicao');

    return (linhas as List)
        .cast<Map<String, dynamic>>()
        .map(TipoAtividadeItem.fromJson)
        .toList();
  }

  /// RELATÓRIO 20260927_0001 (Item 4) — série de peso ao longo do tempo pro
  /// Gráfico de Linha do Histórico de Peso: [dataInicio]/[dataFim] são a
  /// MESMA janela de [buscarJanelaSmartwatch] (Anamnese Inicial → últimos
  /// 30 dias; Reavaliação → desde a última anamnese) — reaproveitada aqui
  /// em vez de uma 2ª regra de janela duplicada. Fonte: `metricas_saude_diarias`
  /// (1 leitura de peso por dia sincronizado do wearable/balança), NÃO as
  /// anamneses anteriores (que só têm 1 peso por avaliação, não uma série
  /// diária). Lista vazia (não erro) quando não há nenhuma leitura no período.
  Future<List<PontoPesoSerie>> buscarSeriePeso({required DateTime dataInicio, required DateTime dataFim}) async {
    final usuarioId = _supabase.auth.currentUser?.id;
    if (usuarioId == null) return const [];

    final linhas = await _supabase
        .from('metricas_saude_diarias')
        .select('data_referencia, peso_kg')
        .eq('usuario_id_anonimo', usuarioId)
        .not('peso_kg', 'is', null)
        .gte('data_referencia', _formatarDataIso(dataInicio))
        .lte('data_referencia', _formatarDataIso(dataFim))
        .order('data_referencia');

    return (linhas as List)
        .cast<Map<String, dynamic>>()
        .map((linha) => PontoPesoSerie(
              data: DateTime.parse(linha['data_referencia'] as String),
              pesoKg: (linha['peso_kg'] as num).toDouble(),
            ))
        .toList();
  }

  /// RELATÓRIO 20260922_0002 (Item 1 da tarefa de UI) — chama a RPC pura
  /// `iniciar_rascunho_anamnese` (RELATÓRIO 20260922_0001) só pela janela
  /// de tempo (sem anamnese anterior → últimos 30 dias; com anterior →
  /// desde a data dela), que alimenta [buscarMediasSmartwatch]. O
  /// "rascunho" (sexo/condições/alergias/restrições da última anamnese)
  /// não é consumido aqui — esta tela já pré-preenche esses campos por
  /// outras chamadas já existentes ([buscarAnamneseAtiva]/
  /// [buscarDadosFisicosAtuais]).
  Future<JanelaAnamnese> buscarJanelaSmartwatch() async {
    final usuarioId = _supabase.auth.currentUser?.id;
    if (usuarioId == null) throw StateError('Nenhum usuário logado.');

    final resultado = await _supabase.rpc('iniciar_rascunho_anamnese', params: {'p_usuario_id': usuarioId});
    return JanelaAnamnese.fromJson((resultado as Map<String, dynamic>)['janela'] as Map<String, dynamic>);
  }

  /// RELATÓRIO 20260922_0002 (Item 2 da tarefa de UI) — chama a RPC pura
  /// `processar_medias_smartwatch` (RELATÓRIO 20260922_0001). Nunca grava
  /// nada — o botão "Buscar dados do relógio" só abre a tela de revisão
  /// com o resultado; a gravação de verdade só acontece quando o usuário
  /// aceita itens específicos lá.
  Future<MediasSmartwatchResultado> buscarMediasSmartwatch({
    required DateTime dataInicio,
    required DateTime dataFim,
  }) async {
    final usuarioId = _supabase.auth.currentUser?.id;
    if (usuarioId == null) throw StateError('Nenhum usuário logado.');

    final resultado = await _supabase.rpc('processar_medias_smartwatch', params: {
      'p_usuario_id': usuarioId,
      'p_data_inicio': dataInicio.toIso8601String(),
      'p_data_fim': dataFim.toIso8601String(),
    });
    return MediasSmartwatchResultado.fromJson(resultado as Map<String, dynamic>);
  }

  /// A anamnese vigente do usuário logado (`status_vigencia = 'ativo'`),
  /// com as relações N:N já resolvidas — usada para pré-preencher a tela
  /// quando o usuário volta pra atualizar. `null` tanto pra "ninguém
  /// logado" quanto pra "nunca preencheu uma anamnese ainda" — os dois
  /// casos são "formulário em branco, pronto pra preencher" pra UI, não
  /// erro (mesma convenção de [PerfilUsuarioRepository]).
  ///
  /// RELATÓRIO 20260915_0003 — lê a Rotina por Dia da Semana de
  /// `anamneses_atividades_dias` (não mais de `anamneses_atividades`, que
  /// esta tela para de gravar a partir desta tarefa — ver
  /// [salvarAnamnese]).
  Future<AnamneseAtiva?> buscarAnamneseAtiva() async {
    final usuarioId = _supabase.auth.currentUser?.id;
    if (usuarioId == null) return null;

    final anamnese = await _supabase
        .from('anamneses')
        .select('id, objetivo_codigo, data_preenchimento')
        .eq('usuario_id', usuarioId)
        .eq('status_vigencia', 'ativo')
        .maybeSingle();

    if (anamnese == null) return null;
    final anamneseId = anamnese['id'] as String;

    final results = await Future.wait([
      _supabase.from('anamneses_problemas_saude').select('problema_saude_id').eq('anamnese_id', anamneseId),
      _supabase.from('anamneses_alergias').select('alergia_id').eq('anamnese_id', anamneseId),
      // Embed pra trazer o nome de exibição junto, sem N+1 — mesmo padrão
      // de TreinosHistoricoRepository.buscarUltimosTreinos.
      _supabase
          .from('anamneses_atividades_dias')
          .select('atividade_id, dia_semana, minutos, intensidade, tipos_atividades_fisicas(nome_exibicao)')
          .eq('anamnese_id', anamneseId),
    ]);

    final problemasSaude = (results[0] as List).cast<Map<String, dynamic>>();
    final alergias = (results[1] as List).cast<Map<String, dynamic>>();
    final atividades = (results[2] as List).cast<Map<String, dynamic>>();

    return AnamneseAtiva(
      objetivoCodigo: anamnese['objetivo_codigo'] as String,
      dataPreenchimento: DateTime.parse(anamnese['data_preenchimento'] as String),
      problemasSaudeIds: problemasSaude.map((linha) => linha['problema_saude_id'] as String).toList(),
      alergiaIds: alergias.map((linha) => linha['alergia_id'] as String).toList(),
      atividades: atividades.map((linha) {
        final tipoAtividade = linha['tipos_atividades_fisicas'];
        return AtividadeSelecionada(
          atividadeId: linha['atividade_id'] as int,
          nomeExibicao: tipoAtividade is Map
              ? (tipoAtividade['nome_exibicao'] as String? ?? '')
              : '',
          minutos: linha['minutos'] as int,
          diaSemana: linha['dia_semana'] as int,
          intensidade: linha['intensidade'] as String? ?? 'moderada',
        );
      }).toList(),
    );
  }

  /// RELATÓRIO 20260916_0001 (SSOT, docs/motor_metabolico.txt) — altura/peso
  /// NÃO vêm mais de `perfis_usuarios`/`metricas_saude_diarias`: vêm da
  /// ÚLTIMA ANAMNESE VÁLIDA (mais recente com os dois campos preenchidos,
  /// de qualquer `status_vigencia`) — mesma resolução que
  /// `calcular_motor_metabolico_v1` usa no banco. Usado só para PRÉ-PREENCHER
  /// o formulário com "o que foi confirmado da última vez" (o usuário ainda
  /// precisa CONFIRMAR/ALTERAR a cada nova anamnese, nunca é copiado
  /// silenciosamente — a UI trata isto como sugestão editável).
  /// `sexo_biologico` continua vindo de `perfis_usuarios` (não fazia parte
  /// do pedido de remoção desta tarefa).
  Future<DadosFisicosAtuais> buscarDadosFisicosAtuais() async {
    final usuarioId = _supabase.auth.currentUser?.id;
    if (usuarioId == null) return const DadosFisicosAtuais();

    final resultados = await Future.wait([
      _supabase.from('perfis_usuarios').select('sexo_biologico, data_nascimento').eq('id', usuarioId).maybeSingle(),
      _supabase
          .from('anamneses')
          .select('peso_kg, altura_cm')
          .eq('usuario_id', usuarioId)
          .not('peso_kg', 'is', null)
          .not('altura_cm', 'is', null)
          .order('data_preenchimento', ascending: false)
          .limit(1)
          .maybeSingle(),
    ]);

    final perfil = resultados[0];
    final ultimaAnamneseComDados = resultados[1];

    final dataNascimentoRaw = perfil?['data_nascimento'] as String?;
    return DadosFisicosAtuais(
      alturaCm: (ultimaAnamneseComDados?['altura_cm'] as num?)?.toDouble(),
      sexoBiologico: perfil?['sexo_biologico'] as String?,
      pesoKg: (ultimaAnamneseComDados?['peso_kg'] as num?)?.toDouble(),
      dataNascimento: dataNascimentoRaw == null ? null : DateTime.parse(dataNascimentoRaw),
    );
  }

  /// RELATÓRIO 20260917 (item 1 — "Captura Inteligente e Confirmação
  /// Obrigatória"): última leitura de `metricas_saude_diarias` (balança/
  /// wearable) — mostrada na tela como SUGESTÃO ("Dado lido da balança:
  /// X kg — Confirmar?"), NUNCA usada para preencher o campo sozinha. O
  /// usuário sempre confirma/edita antes de virar o valor oficial gravado
  /// em [salvarAnamnese] (docs/motor_metabolico.txt, Seção 1). `null` em
  /// ambos os campos do resultado = nada sincronizado ainda, não erro.
  Future<SugestaoBalanca> buscarSugestaoBalanca() async {
    final usuarioId = _supabase.auth.currentUser?.id;
    if (usuarioId == null) return const SugestaoBalanca();

    final linha = await _supabase
        .from('metricas_saude_diarias')
        .select('peso_kg, percentual_gordura, data_referencia')
        .eq('usuario_id_anonimo', usuarioId)
        .or('peso_kg.not.is.null,percentual_gordura.not.is.null')
        .order('data_referencia', ascending: false)
        .limit(1)
        .maybeSingle();

    if (linha == null) return const SugestaoBalanca();
    return SugestaoBalanca(
      pesoKg: (linha['peso_kg'] as num?)?.toDouble(),
      percentualGordura: (linha['percentual_gordura'] as num?)?.toDouble(),
      dataReferencia: DateTime.parse(linha['data_referencia'] as String),
    );
  }

  /// RELATÓRIO 20260922_0002 (Item 5, Widget de Validade do Dashboard) —
  /// `data_validade` da anamnese vigente (`status_vigencia = 'ativo'`).
  /// `null` = sem anamnese vigente ainda (widget de validade não aparece).
  Future<DateTime?> buscarDataValidadeAnamnese() async {
    final usuarioId = _supabase.auth.currentUser?.id;
    if (usuarioId == null) return null;

    final linha = await _supabase
        .from('anamneses')
        .select('data_validade')
        .eq('usuario_id', usuarioId)
        .eq('status_vigencia', 'ativo')
        .maybeSingle();

    final bruto = linha?['data_validade'] as String?;
    return bruto == null ? null : DateTime.parse(bruto);
  }

  /// RELATÓRIO 20260917 (item 3 — "Histórico de Avaliações"): todas as
  /// anamneses do usuário, de QUALQUER `status_vigencia`, mais recente
  /// primeiro — nenhuma é sobrescrita (Restrição da tarefa), então a
  /// lista inteira sempre existe intacta. Lista vazia (não erro) quando o
  /// usuário nunca preencheu nenhuma.
  Future<List<AnamneseHistoricoItem>> buscarHistoricoAnamneses() async {
    final usuarioId = _supabase.auth.currentUser?.id;
    if (usuarioId == null) return const [];

    final linhas = await _supabase
        .from('anamneses')
        .select('id, data_preenchimento, objetivo_codigo, peso_kg, altura_cm, status_vigencia')
        .eq('usuario_id', usuarioId)
        .order('data_preenchimento', ascending: false);

    return (linhas as List)
        .cast<Map<String, dynamic>>()
        .map(AnamneseHistoricoItem.fromJson)
        .toList();
  }

  /// Chave (NÃO o valor) em `configuracoes_sistema` do IMC a partir do qual a
  /// faixa do WHtR é omitida. `cliente_` = legível por usuário autenticado
  /// (policy `configuracoes_sistema_select_cliente`).
  static const chaveConfigWhtrImcLimite = 'cliente_whtr_imc_limite_faixa';

  /// N38 (regra 16) — faixas ativas do WHtR (versão mais recente) + limite de
  /// IMC, ambos do banco: o app não tem nenhum limiar próprio. Regra 23: se a
  /// leitura falhar, a exceção PROPAGA (o chamador mostra "faixa
  /// indisponível" em vez de chutar valores); config ausente/inválida também
  /// lança [StateError]. Faixas vazias NÃO é erro: o número sai sem faixa.
  Future<ReferenciaWhtr> buscarReferenciaWhtr() async {
    final configuracao = await _supabase
        .from('configuracoes_sistema')
        .select('valor')
        .eq('chave', chaveConfigWhtrImcLimite)
        .maybeSingle();
    final limite = double.tryParse((configuracao?['valor'] as String?)?.trim() ?? '');
    if (limite == null || limite <= 0) {
      throw StateError('Config "$chaveConfigWhtrImcLimite" ausente ou inválida: ${configuracao?['valor']}');
    }

    final linhas = (await _supabase
            .from('faixas_whtr')
            .select('limite_inferior, limite_superior, rotulo, fonte, versao')
            .eq('ativo', true)
            .order('versao', ascending: false)
            .order('limite_inferior', ascending: true) as List)
        .cast<Map<String, dynamic>>();
    if (linhas.isEmpty) return ReferenciaWhtr(faixas: const [], imcLimiteFaixa: limite);

    final versaoAtual = linhas.first['versao'];
    final faixas = linhas.where((l) => l['versao'] == versaoAtual).map(FaixaWhtr.fromJson).toList();
    return ReferenciaWhtr(faixas: faixas, imcLimiteFaixa: limite);
  }

  /// RELATÓRIO 20261016_0005 (item 2 — "Visualização do Histórico de
  /// Anamnese") — UMA anamnese específica, por id, com TODOS os campos
  /// (mesmo espírito de [buscarAnamneseAtiva], generalizado de "a vigente"
  /// para "qualquer uma do usuário"). `.eq('usuario_id', usuarioId)` é
  /// defesa em profundidade — a RLS de `anamneses` já restringe a leitura
  /// ao próprio dono (ou profissional vinculado ativo), mas aqui o
  /// `usuario_id` da SESSÃO (não o da linha) é quem decide, então o filtro
  /// evita que esta tela [AnamneseDetalhesPage, só paciente] abra por
  /// engano uma anamnese de outra pessoa que a RLS deixaria passar (ex.:
  /// um profissional vinculado usando este mesmo app, hipótese futura).
  /// `null` = id não existe, não pertence a este usuário, ou ninguém
  /// logado — tratado pela tela como "não encontrado", não erro.
  Future<AnamneseDetalheModel?> buscarAnamnesePorId(String anamneseId) async {
    final usuarioId = _supabase.auth.currentUser?.id;
    if (usuarioId == null) return null;

    final anamnese = await _supabase
        .from('anamneses')
        .select()
        .eq('id', anamneseId)
        .eq('usuario_id', usuarioId)
        .maybeSingle();
    if (anamnese == null) return null;

    final results = await Future.wait([
      _supabase
          .from('anamneses_problemas_saude')
          .select('problemas_saude(nome)')
          .eq('anamnese_id', anamneseId),
      _supabase
          .from('anamneses_alergias')
          .select('alergias(nome_exibicao)')
          .eq('anamnese_id', anamneseId),
      _supabase
          .from('anamneses_atividades_dias')
          .select('atividade_id, dia_semana, minutos, intensidade, tipos_atividades_fisicas(nome_exibicao)')
          .eq('anamnese_id', anamneseId),
      _supabase.from('anamneses_medicamentos').select('nome, dose, unidade, frequencia').eq('anamnese_id', anamneseId),
      _supabase.from('anamneses_suplementos').select('nome, dose, unidade, objetivo').eq('anamnese_id', anamneseId),
      _supabase
          .from('anamneses_exames_laboratoriais')
          .select('nome_exame, resultado, unidade')
          .eq('anamnese_id', anamneseId),
    ]);

    final problemasSaude = (results[0] as List).cast<Map<String, dynamic>>();
    final alergias = (results[1] as List).cast<Map<String, dynamic>>();
    final atividades = (results[2] as List).cast<Map<String, dynamic>>();
    final medicamentos = (results[3] as List).cast<Map<String, dynamic>>();
    final suplementos = (results[4] as List).cast<Map<String, dynamic>>();
    final exames = (results[5] as List).cast<Map<String, dynamic>>();

    String? camposParaTexto(Map<String, dynamic> linha, String chave) {
      final valor = linha[chave];
      return valor == null ? null : '$valor';
    }

    return AnamneseDetalheModel(
      id: anamnese['id'] as String,
      dataPreenchimento: DateTime.parse(anamnese['data_preenchimento'] as String),
      statusVigencia: anamnese['status_vigencia'] as String,
      objetivoCodigo: anamnese['objetivo_codigo'] as String,
      pesoKg: (anamnese['peso_kg'] as num).toDouble(),
      alturaCm: (anamnese['altura_cm'] as num).toDouble(),
      problemasSaudeNomes: problemasSaude
          .map((linha) => (linha['problemas_saude'] as Map<String, dynamic>?)?['nome'] as String?)
          .whereType<String>()
          .toList(),
      alergiasNomes: alergias
          .map((linha) => (linha['alergias'] as Map<String, dynamic>?)?['nome_exibicao'] as String?)
          .whereType<String>()
          .toList(),
      atividades: atividades.map((linha) {
        final tipoAtividade = linha['tipos_atividades_fisicas'];
        return AtividadeSelecionada(
          atividadeId: linha['atividade_id'] as int,
          nomeExibicao: tipoAtividade is Map ? (tipoAtividade['nome_exibicao'] as String? ?? '') : '',
          minutos: linha['minutos'] as int,
          diaSemana: linha['dia_semana'] as int,
          intensidade: linha['intensidade'] as String? ?? 'moderada',
        );
      }).toList(),
      medicamentos: medicamentos
          .map((linha) => ItemRepetivel(nome: linha['nome'] as String, campos: {
                if (camposParaTexto(linha, 'dose') != null) 'dose': camposParaTexto(linha, 'dose')!,
                if (linha['unidade'] != null) 'unidade': linha['unidade'] as String,
                if (linha['frequencia'] != null) 'frequencia': linha['frequencia'] as String,
              }))
          .toList(),
      suplementos: suplementos
          .map((linha) => ItemRepetivel(nome: linha['nome'] as String, campos: {
                if (camposParaTexto(linha, 'dose') != null) 'dose': camposParaTexto(linha, 'dose')!,
                if (linha['unidade'] != null) 'unidade': linha['unidade'] as String,
                if (linha['objetivo'] != null) 'objetivo': linha['objetivo'] as String,
              }))
          .toList(),
      exames: exames
          .map((linha) => ItemRepetivel(nome: linha['nome_exame'] as String, campos: {
                if (linha['resultado'] != null) 'resultado': linha['resultado'] as String,
                if (linha['unidade'] != null) 'unidade': linha['unidade'] as String,
              }))
          .toList(),
      complementares: dadosComplementaresDeJson(anamnese),
      resultadoMotorV1: anamnese['resultado_motor_v1'] as Map<String, dynamic>?,
    );
  }

  /// Bloco 4 (docs/motor_metabolico.txt, RELATÓRIO 20260918_0001) — "o
  /// sistema deve recuperar automaticamente informações históricas
  /// disponíveis". Chama a RPC pura `anamnese_historico_peso` (nunca
  /// persiste, reconstrói a partir das anamneses já existentes) — `null`
  /// em todos os campos quando o usuário nunca teve peso registrado antes.
  Future<HistoricoPeso> buscarHistoricoPeso() async {
    final usuarioId = _supabase.auth.currentUser?.id;
    if (usuarioId == null) return const HistoricoPeso();

    final resultado = await _supabase.rpc('anamnese_historico_peso', params: {'p_usuario_id': usuarioId});
    return HistoricoPeso.fromJson(resultado as Map<String, dynamic>);
  }

  /// Grava um preenchimento NOVO da anamnese: peso/altura confirmados vão
  /// DIRETO na própria linha de `anamneses` (RELATÓRIO 20260916_0001, SSOT
  /// — cada versão da anamnese é o snapshot oficial de peso/altura daquele
  /// momento, nunca mais um atributo permanente de `perfis_usuarios`, que
  /// perdeu as duas colunas nesta mesma tarefa) + upsert de `sexo_biologico`
  /// em `perfis_usuarios` (não fazia parte do pedido de remoção) + batch
  /// insert nas tabelas N:N (`anamneses_alergias`, `anamneses_problemas_saude`,
  /// `anamneses_atividades_dias`). Um `.insert()` por tabela com a lista
  /// inteira de linhas — diferente do bug histórico de "upsert destrutivo"
  /// (`_enviarLinhas`, RELATÓRIO 20260811_0001), que era um problema de
  /// `.upsert()` batch com colunas DIFERENTES por linha fazendo o
  /// PostgREST nulificar o que faltava; aqui é `.insert()` puro (nunca
  /// upsert) e toda linha de uma mesma chamada tem exatamente as mesmas
  /// colunas — o risco daquele bug não existe nesta gravação.
  ///
  /// A partir de 20260915_0003, PARA de gravar em `anamneses_atividades` (a
  /// tabela uniforme antiga) — grava só em `anamneses_atividades_dias`
  /// (RELATÓRIO 20260915_0002), que já é o que `gerar_sugestao_meta`/
  /// `calcular_motor_metabolico_v1` priorizam quando tem dado.
  /// `anamneses_atividades` fica órfã de novas gravações do app a partir de
  /// agora (permanece intocada no banco por compatibilidade retroativa das
  /// anamneses antigas, ver a migration).
  ///
  /// Lança [StateError] se ninguém estiver logado. Uma falha em qualquer
  /// chamada depois do INSERT principal deixa a anamnese "órfã" de parte
  /// das relações (sem transação client-side possível via PostgREST) —
  /// aceitável nesta v1 self-service porque o usuário sempre pode
  /// preencher de novo (o trigger versiona a tentativa anterior
  /// automaticamente); registrado como limitação conhecida, não corrigido
  /// nesta tarefa.
  /// RELATÓRIO 20260918_0001 (compliance total, Blocos 1-16) — `complementares`
  /// carrega os ~35 campos novos opcionais; todos viram colunas/tabelas
  /// novas da migration `20260918100000`. `dadosConfirmados: true` sempre
  /// (Seção 11 — "Confirme seus dados": esta função só é chamada a partir
  /// de [ConfirmarAnamnesePage], depois da revisão final; não existe outro
  /// caminho no app pra chegar aqui).
  /// RELATÓRIO 20261102_0003 — devolve o `id` da anamnese recém-criada
  /// (antes descartado, `Future<void>`) para o chamador poder navegar até
  /// [AnamneseDetalhesPage] dela ao concluir o fluxo.
  Future<String> salvarAnamnese({
    required String objetivoCodigo,
    required double alturaCm,
    required String sexoBiologico,
    required double pesoKg,
    required List<String> problemasSaudeIds,
    required List<String> alergiaIds,
    required List<AtividadeSelecionada> atividades,
    DadosComplementaresAnamnese complementares = const DadosComplementaresAnamnese(),
  }) async {
    final usuarioId = _supabase.auth.currentUser?.id;
    if (usuarioId == null) {
      throw StateError('Nenhum usuário logado.');
    }

    // Regra 23 (falhar visível, e ANTES de gravar qualquer coisa): a PK de
    // `anamneses_atividades_dias` é (anamnese_id, atividade_id, dia_semana);
    // duas linhas com a mesma atividade no mesmo dia derrubariam o INSERT em
    // lote DEPOIS de a anamnese já ter sido criada (deixando-a órfã). A tela
    // já deduplica na origem ([incorporarAtividade]); isto é a rede de
    // segurança contra qualquer caminho futuro que esqueça de fazer isso.
    final duplicadas = chavesDuplicadasDeAtividades(atividades);
    if (duplicadas.isNotEmpty) {
      throw ArgumentError(
        'Atividades duplicadas (mesma atividade no mesmo dia): '
        '${duplicadas.map((c) => 'atividade ${c.$1} / dia ${c.$2}').join('; ')}. '
        'Nada foi gravado.',
      );
    }

    await _supabase
        .from('perfis_usuarios')
        .upsert({'id': usuarioId, 'sexo_biologico': sexoBiologico}, onConflict: 'id');

    final hoje = DateTime.now();
    final dataReferencia = _formatarDataIso(hoje);

    final anamneseInserida = await _supabase
        .from('anamneses')
        .insert({
          'usuario_id': usuarioId,
          'objetivo_codigo': objetivoCodigo,
          'peso_kg': pesoKg,
          'altura_cm': alturaCm,
          'peso_data_medicao': dataReferencia,
          'peso_origem': 'usuario',
          'dados_confirmados': true,
          'confirmado_em': hoje.toIso8601String(),
          if (complementares.motivoAvaliacao != null) 'motivo_avaliacao': complementares.motivoAvaliacao,
          if (complementares.motivoAvaliacaoOutro != null) 'motivo_avaliacao_outro': complementares.motivoAvaliacaoOutro,
          if (complementares.objetivoOutro != null) 'objetivo_outro': complementares.objetivoOutro,
          'objetivos_secundarios': complementares.objetivosSecundarios,
          if (complementares.metaPesoDesejadoKg != null) 'meta_peso_desejado_kg': complementares.metaPesoDesejadoKg,
          if (complementares.metaPercentualGorduraDesejado != null)
            'meta_percentual_gordura_desejado': complementares.metaPercentualGorduraDesejado,
          if (complementares.metaMassaDesejadaKg != null) 'meta_massa_desejada_kg': complementares.metaMassaDesejadaKg,
          if (complementares.metaPrazo != null) 'meta_prazo': _formatarDataIso(complementares.metaPrazo!),
          if (complementares.metaOutroIndicador != null) 'meta_outro_indicador': complementares.metaOutroIndicador,
          if (complementares.percentualGordura != null) 'percentual_gordura': complementares.percentualGordura,
          if (complementares.massaGordaKg != null) 'massa_gorda_kg': complementares.massaGordaKg,
          if (complementares.massaMagraKg != null) 'massa_magra_kg': complementares.massaMagraKg,
          if (complementares.massaMuscularKg != null) 'massa_muscular_kg': complementares.massaMuscularKg,
          if (complementares.circunferenciaCinturaCm != null)
            'circunferencia_cintura_cm': complementares.circunferenciaCinturaCm,
          if (complementares.circunferenciaAbdominalCm != null)
            'circunferencia_abdominal_cm': complementares.circunferenciaAbdominalCm,
          if (complementares.metodoAvaliacaoComposicao != null)
            'metodo_avaliacao_composicao': complementares.metodoAvaliacaoComposicao,
          if (complementares.fonteComposicaoCorporal != null)
            'fonte_composicao_corporal': complementares.fonteComposicaoCorporal,
          if (complementares.houveAlteracaoPesoNaoPlanejada != null)
            'houve_alteracao_peso_nao_planejada': complementares.houveAlteracaoPesoNaoPlanejada,
          if (complementares.numeroRefeicoesDia != null) 'numero_refeicoes_dia': complementares.numeroRefeicoesDia,
          if (complementares.regularidadeAlimentar != null) 'regularidade_alimentar': complementares.regularidadeAlimentar,
          if (complementares.consumoUltraprocessados != null)
            'consumo_ultraprocessados': complementares.consumoUltraprocessados,
          if (complementares.preferenciasAlimentares != null)
            'preferencias_alimentares': complementares.preferenciasAlimentares,
          if (complementares.alimentosEvitados != null) 'alimentos_evitados': complementares.alimentosEvitados,
          'restricoes_alimentares': complementares.restricoesAlimentares,
          'intolerancias_alimentares': complementares.intolerancias,
          if (complementares.padraoAlimentarHabitual != null)
            'padrao_alimentar_habitual': complementares.padraoAlimentarHabitual,
          'restricoes_culturais_religiosas': complementares.restricoesCulturaisReligiosas,
          if (complementares.refeicoesDiariasHabituais.isNotEmpty)
            'refeicoes_diarias_habituais': complementares.refeicoesDiariasHabituais,
          if (complementares.rotinaDiaria != null) 'rotina_diaria': complementares.rotinaDiaria,
          if (complementares.atividadeOcupacional != null) 'atividade_ocupacional': complementares.atividadeOcupacional,
          if (complementares.horasSonoMedias != null) 'horas_sono_medias': complementares.horasSonoMedias,
          if (complementares.horarioDormirHabitual != null) 'horario_dormir_habitual': complementares.horarioDormirHabitual,
          if (complementares.horarioAcordarHabitual != null)
            'horario_acordar_habitual': complementares.horarioAcordarHabitual,
          if (complementares.qualidadeSonoPercebida != null)
            'qualidade_sono_percebida': complementares.qualidadeSonoPercebida,
          if (complementares.despertaresNoturnos != null) 'despertares_noturnos': complementares.despertaresNoturnos,
          if (complementares.sonoObservacoes != null) 'sono_observacoes': complementares.sonoObservacoes,
          if (complementares.possuiCondicaoSaude != null) 'possui_condicao_saude': complementares.possuiCondicaoSaude,
          if (complementares.blocoIdoso != null) 'bloco_idoso': complementares.blocoIdoso,
          if (complementares.blocoAtleta != null) 'bloco_atleta': complementares.blocoAtleta,
          if (complementares.blocoRecomposicao != null) 'bloco_recomposicao': complementares.blocoRecomposicao,
          if (complementares.blocoDiabetes != null) 'bloco_diabetes': complementares.blocoDiabetes,
          if (complementares.blocoDoencaRenal != null) 'bloco_doenca_renal': complementares.blocoDoencaRenal,
        })
        .select('id')
        .single();
    final anamneseId = anamneseInserida['id'] as String;

    if (problemasSaudeIds.isNotEmpty) {
      await _supabase.from('anamneses_problemas_saude').insert([
        for (final problemaSaudeId in problemasSaudeIds)
          {'anamnese_id': anamneseId, 'problema_saude_id': problemaSaudeId},
      ]);
    }

    if (alergiaIds.isNotEmpty) {
      await _supabase.from('anamneses_alergias').insert([
        for (final alergiaId in alergiaIds) {'anamnese_id': anamneseId, 'alergia_id': alergiaId},
      ]);
    }

    if (atividades.isNotEmpty) {
      await _supabase.from('anamneses_atividades_dias').insert([
        for (final atividade in atividades)
          {
            'anamnese_id': anamneseId,
            'atividade_id': atividade.atividadeId,
            'dia_semana': atividade.diaSemana,
            'minutos': atividade.minutos,
            'intensidade': atividade.intensidade,
          },
      ]);
    }

    if (complementares.medicamentos.isNotEmpty) {
      await _supabase.from('anamneses_medicamentos').insert([
        for (final item in complementares.medicamentos)
          {
            'anamnese_id': anamneseId,
            'nome': item.nome,
            if (item.campos['dose'] != null) 'dose': double.tryParse(item.campos['dose']!.replaceAll(',', '.')),
            if (item.campos['unidade'] != null) 'unidade': item.campos['unidade'],
            if (item.campos['frequencia'] != null) 'frequencia': item.campos['frequencia'],
          },
      ]);
    }

    if (complementares.suplementos.isNotEmpty) {
      await _supabase.from('anamneses_suplementos').insert([
        for (final item in complementares.suplementos)
          {
            'anamnese_id': anamneseId,
            'nome': item.nome,
            if (item.campos['dose'] != null) 'dose': double.tryParse(item.campos['dose']!.replaceAll(',', '.')),
            if (item.campos['unidade'] != null) 'unidade': item.campos['unidade'],
            if (item.campos['objetivo'] != null) 'objetivo': item.campos['objetivo'],
          },
      ]);
    }

    if (complementares.exames.isNotEmpty) {
      await _supabase.from('anamneses_exames_laboratoriais').insert([
        for (final item in complementares.exames)
          {
            'anamnese_id': anamneseId,
            'nome_exame': item.nome,
            if (item.campos['resultado'] != null) 'resultado': item.campos['resultado'],
            if (item.campos['unidade'] != null) 'unidade': item.campos['unidade'],
          },
      ]);
    }

    return anamneseId;
  }

  static String _formatarDataIso(DateTime data) {
    return '${data.year.toString().padLeft(4, '0')}-${data.month.toString().padLeft(2, '0')}-${data.day.toString().padLeft(2, '0')}';
  }
}
