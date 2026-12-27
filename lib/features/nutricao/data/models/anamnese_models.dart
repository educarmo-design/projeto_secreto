// N09 (RELATÓRIO 20260811_0007) — Anamnese Nutricional Versionada,
// self-service. Modelos leves, espelho tipado das colunas fixas, mesmo
// espírito de `TreinoModel`/`HealthPayloadModel`: sem mapa genérico solto
// pela UI.

/// Um item de catálogo simples id/nome — reusado para `problemas_saude` e
/// `alergias` (que, apesar de ter `nome_exibicao` em vez de `nome` na
/// coluna, representa o mesmo conceito pra esta tela).
class CatalogoItem {
  final String id;
  final String nome;

  const CatalogoItem({required this.id, required this.nome});

  factory CatalogoItem.fromJson(Map<String, dynamic> json, {String campoNome = 'nome'}) {
    return CatalogoItem(id: json['id'] as String, nome: json[campoNome] as String);
  }
}

/// Uma modalidade de `tipos_atividades_fisicas` — `id` é `smallint` no
/// banco (int no Dart, sem perda: smallint cabe inteiro em int nativo).
class TipoAtividadeItem {
  final int id;
  final String nomeExibicao;

  /// RELATÓRIO 20260922_0002 — `nome_codigo` (ex.: "RUNNING"), o mesmo
  /// valor que `atividades_fisicas_treinos.tipo_atividade_codigo` usa —
  /// necessário pra casar a modalidade que `processar_medias_smartwatch`
  /// devolve (texto) com o `id` (smallint) que `AtividadeSelecionada`
  /// exige pra gravar em `anamneses_atividades_dias`.
  final String nomeCodigo;

  const TipoAtividadeItem({required this.id, required this.nomeExibicao, required this.nomeCodigo});

  factory TipoAtividadeItem.fromJson(Map<String, dynamic> json) {
    return TipoAtividadeItem(
      id: json['id'] as int,
      nomeExibicao: json['nome_exibicao'] as String,
      nomeCodigo: json['nome_codigo'] as String? ?? '',
    );
  }
}

/// RELATÓRIO 20260922_0002 (Item 1 da tarefa de UI) — janela de tempo
/// devolvida por `iniciar_rascunho_anamnese` (RELATÓRIO 20260922_0001):
/// alimenta o botão "Buscar dados do relógio" (`processar_medias_smartwatch`
/// usa exatamente esse período).
class JanelaAnamnese {
  final DateTime dataInicio;
  final DateTime dataFim;

  const JanelaAnamnese({required this.dataInicio, required this.dataFim});

  factory JanelaAnamnese.fromJson(Map<String, dynamic> json) {
    return JanelaAnamnese(
      dataInicio: DateTime.parse(json['data_inicio'] as String),
      dataFim: DateTime.parse(json['data_fim'] as String),
    );
  }
}

/// Uma métrica diária agregada (`processar_medias_smartwatch.metricas_diarias.*`)
/// — média calculada só com os dias que tiveram dado + a % de
/// confiabilidade (dias com dado ÷ dias do período) que o backend calcula.
/// `null` em [media] = nenhum dia do período teve esse dado.
class MetricaConfiabilidade {
  final double? media;
  final int diasComDado;
  final double percentualConfiabilidade;

  const MetricaConfiabilidade({required this.media, required this.diasComDado, required this.percentualConfiabilidade});

  factory MetricaConfiabilidade.fromJson(Map<String, dynamic> json) {
    return MetricaConfiabilidade(
      media: (json['media'] as num?)?.toDouble(),
      diasComDado: json['dias_com_dado'] as int? ?? 0,
      percentualConfiabilidade: (json['percentual_confiabilidade'] as num?)?.toDouble() ?? 0,
    );
  }
}

/// Uma modalidade agregada num dia da semana específico
/// (`atividades_por_dia_semana[dow][]`) — o backend NÃO devolve uma % de
/// confiabilidade pra isto (só as métricas diárias têm; ver
/// [MetricaConfiabilidade]) — [semanasDoPeriodo]/[ocorrenciasTotais] ficam
/// visíveis como contexto de suporte estatístico, sem inventar uma
/// porcentagem que o backend não calculou.
class AtividadeSmartwatch {
  final String modalidadeCodigo;
  final int diaSemana;
  final int ocorrenciasTotais;
  final double duracaoTotalMinutos;
  final int semanasDoPeriodo;
  final double mediaDuracaoMinutosPorSemana;

  /// RELATÓRIO 20260927_0001 (Item 1c) — "tempo total ÷ nº de ocorrências
  /// daquela modalidade naquele dia" (fórmula literal do QA). Já existia no
  /// backend desde `20260922_0001`, mas nunca tinha sido parseada/exibida
  /// em nenhuma tela — achado real desta tarefa, corrigido aqui.
  final double duracaoMediaPorSessaoMinutos;

  const AtividadeSmartwatch({
    required this.modalidadeCodigo,
    required this.diaSemana,
    required this.ocorrenciasTotais,
    required this.duracaoTotalMinutos,
    required this.semanasDoPeriodo,
    required this.mediaDuracaoMinutosPorSemana,
    required this.duracaoMediaPorSessaoMinutos,
  });

  factory AtividadeSmartwatch.fromJson(Map<String, dynamic> json, int diaSemana) {
    return AtividadeSmartwatch(
      modalidadeCodigo: json['modalidade'] as String,
      diaSemana: diaSemana,
      ocorrenciasTotais: json['ocorrencias_totais'] as int? ?? 0,
      duracaoTotalMinutos: (json['duracao_total_minutos'] as num?)?.toDouble() ?? 0,
      semanasDoPeriodo: json['semanas_do_periodo'] as int? ?? 0,
      mediaDuracaoMinutosPorSemana: (json['media_duracao_minutos_por_semana'] as num?)?.toDouble() ?? 0,
      duracaoMediaPorSessaoMinutos: (json['duracao_media_por_sessao_minutos'] as num?)?.toDouble() ?? 0,
    );
  }
}

/// `processar_medias_smartwatch.carga_atleta` — mesma observação de
/// [AtividadeSmartwatch]: sem % de confiabilidade própria no backend.
class CargaAtletaSmartwatch {
  final double horasTotaisPeriodo;
  final double semanasNoPeriodo;
  final double mediaSemanalHoras;

  const CargaAtletaSmartwatch({required this.horasTotaisPeriodo, required this.semanasNoPeriodo, required this.mediaSemanalHoras});

  factory CargaAtletaSmartwatch.fromJson(Map<String, dynamic> json) {
    return CargaAtletaSmartwatch(
      horasTotaisPeriodo: (json['horas_totais_periodo'] as num?)?.toDouble() ?? 0,
      semanasNoPeriodo: (json['semanas_no_periodo'] as num?)?.toDouble() ?? 0,
      mediaSemanalHoras: (json['media_semanal_horas'] as num?)?.toDouble() ?? 0,
    );
  }
}

/// Resultado completo de `processar_medias_smartwatch` (RELATÓRIO
/// 20260922_0001) — Item 2 da tarefa de UI: alimenta a tela de revisão
/// (`RevisaoSmartwatchPage`), nunca grava nada sozinho.
class MediasSmartwatchResultado {
  final Map<String, MetricaConfiabilidade> metricas;
  final Map<int, List<AtividadeSmartwatch>> atividadesPorDiaSemana;

  /// RELATÓRIO 20260927_0001 (Item 1c) — "tempo total do dia ÷ nº de
  /// ocorrências daquele dia", agregado somando TODAS as modalidades do
  /// dia da semana (complementar a [AtividadeSmartwatch.duracaoMediaPorSessaoMinutos],
  /// que é por modalidade). `null` = nenhuma atividade naquele dia da semana.
  final Map<int, double?> duracaoMediaPorSessaoDia;

  final CargaAtletaSmartwatch cargaAtleta;

  const MediasSmartwatchResultado({
    required this.metricas,
    required this.atividadesPorDiaSemana,
    required this.duracaoMediaPorSessaoDia,
    required this.cargaAtleta,
  });

  factory MediasSmartwatchResultado.fromJson(Map<String, dynamic> json) {
    final metricasBrutas = (json['metricas_diarias'] as Map<String, dynamic>?) ?? const {};
    final atividadesBrutas = (json['atividades_por_dia_semana'] as Map<String, dynamic>?) ?? const {};
    final duracaoDiaBruta = (json['duracao_media_por_sessao_dia'] as Map<String, dynamic>?) ?? const {};

    return MediasSmartwatchResultado(
      metricas: metricasBrutas.map((chave, valor) => MapEntry(chave, MetricaConfiabilidade.fromJson(valor as Map<String, dynamic>))),
      atividadesPorDiaSemana: {
        for (var dia = 0; dia <= 6; dia++)
          dia: ((atividadesBrutas['$dia'] as List?) ?? const [])
              .map((item) => AtividadeSmartwatch.fromJson(item as Map<String, dynamic>, dia))
              .toList(),
      },
      duracaoMediaPorSessaoDia: {
        for (var dia = 0; dia <= 6; dia++) dia: (duracaoDiaBruta['$dia'] as num?)?.toDouble(),
      },
      cargaAtleta: CargaAtletaSmartwatch.fromJson((json['carga_atleta'] as Map<String, dynamic>?) ?? const {}),
    );
  }

  bool get temAlgumDado =>
      metricas.values.any((m) => m.media != null) || atividadesPorDiaSemana.values.any((lista) => lista.isNotEmpty);
}

/// Uma atividade escolhida na Rotina de Atividades da anamnese, já
/// amarrada a um dia da semana específico — grava em
/// `anamneses_atividades_dias` (RELATÓRIO 20260915_0002/20260915_0003),
/// não mais na `anamneses_atividades` uniforme antiga (ver o comentário de
/// [AnamneseRepository.salvarAnamnese]). `diaSemana` segue a convenção do
/// Postgres (`extract(dow from date)`): 0 = domingo, 6 = sábado — mesma da
/// coluna `anamneses_atividades_dias.dia_semana`. `nomeExibicao` vem junto
/// só para a UI não precisar re-consultar o catálogo pra mostrar a linha.
class AtividadeSelecionada {
  final int atividadeId;
  final String nomeExibicao;
  final int minutos;
  final int diaSemana;

  /// Bloco 6 (docs/motor_metabolico.txt) — "leve" | "moderada" | "alta".
  /// Obrigatório por pedido explícito do fundador (RELATÓRIO 20260918_0001)
  /// — mesmo CHECK constraint em `anamneses_atividades_dias.intensidade`.
  final String intensidade;

  const AtividadeSelecionada({
    required this.atividadeId,
    required this.nomeExibicao,
    required this.minutos,
    required this.diaSemana,
    required this.intensidade,
  });

  /// Igualdade por valor — necessária para a comparação de "já adicionada"
  /// em [AnamneseSelfServicePage] (a MESMA atividade pode se repetir em
  /// dias diferentes, então a igualdade inclui `diaSemana`) e para
  /// `verify()` de testes comparar listas por conteúdo, não por identidade
  /// de instância.
  @override
  bool operator ==(Object other) =>
      other is AtividadeSelecionada &&
      other.atividadeId == atividadeId &&
      other.nomeExibicao == nomeExibicao &&
      other.minutos == minutos &&
      other.diaSemana == diaSemana &&
      other.intensidade == intensidade;

  @override
  int get hashCode => Object.hash(atividadeId, nomeExibicao, minutos, diaSemana, intensidade);

  /// Chave primária da linha em `anamneses_atividades_dias`:
  /// `(anamnese_id, atividade_id, dia_semana)`. Duas [AtividadeSelecionada]
  /// com a MESMA chave não podem ir no mesmo INSERT (`duplicate key value
  /// violates unique constraint "anamneses_atividades_dias_pkey"`), mesmo
  /// que minutos/intensidade difiram — por isso a igualdade por valor acima
  /// (que inclui minutos/intensidade) NÃO serve para detectar duplicidade.
  (int atividadeId, int diaSemana) get chave => (atividadeId, diaSemana);
}

/// Insere [nova] em [lista] garantindo uma única linha por
/// [AtividadeSelecionada.chave]. Se já existe uma linha com a mesma
/// atividade no mesmo dia, ela é SUBSTITUÍDA por [nova] (a última escolha
/// explícita do usuário vence — ex.: aceitar na revisão do smartwatch uma
/// atividade que já havia sido adicionada à mão) e a função devolve `true`
/// (houve substituição); senão adiciona e devolve `false`.
bool incorporarAtividade(List<AtividadeSelecionada> lista, AtividadeSelecionada nova) {
  final indice = lista.indexWhere((a) => a.chave == nova.chave);
  if (indice == -1) {
    lista.add(nova);
    return false;
  }
  lista[indice] = nova;
  return true;
}

/// Chaves `(atividadeId, diaSemana)` que aparecem mais de uma vez em
/// [atividades]; lista vazia = payload válido para `anamneses_atividades_dias`.
List<(int atividadeId, int diaSemana)> chavesDuplicadasDeAtividades(Iterable<AtividadeSelecionada> atividades) {
  final vistas = <(int, int)>{};
  final duplicadas = <(int, int)>{};
  for (final atividade in atividades) {
    if (!vistas.add(atividade.chave)) duplicadas.add(atividade.chave);
  }
  return duplicadas.toList();
}

/// Bloco 9/10/11 (docs/motor_metabolico.txt) — item repetível de
/// Medicamento/Suplemento/Exame. Os 3 blocos compartilham a mesma forma
/// "lista de cartões com nome + poucos campos opcionais", então usam o
/// MESMO modelo genérico em vez de 3 classes quase idênticas — `campos`
/// guarda só o que aquele bloco específico preenche (chaves diferentes por
/// bloco, ver [AnamneseRepository.salvarAnamnese]).
class ItemRepetivel {
  final String nome;
  final Map<String, String> campos;

  const ItemRepetivel({required this.nome, this.campos = const {}});

  @override
  bool operator ==(Object other) =>
      other is ItemRepetivel &&
      other.nome == nome &&
      _mapasIguais(other.campos, campos);

  static bool _mapasIguais(Map<String, String> a, Map<String, String> b) {
    if (a.length != b.length) return false;
    for (final chave in a.keys) {
      if (a[chave] != b[chave]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(nome, Object.hashAllUnordered(campos.entries.map((e) => Object.hash(e.key, e.value))));
}

/// RELATÓRIO 20260927_0001 (Item 4) — um ponto da série de peso ao longo do
/// tempo (`metricas_saude_diarias.peso_kg`, um por dia sincronizado),
/// usado só pelo Gráfico de Linha do Histórico de Peso — diferente de
/// [HistoricoPeso] (agregados pontuais tipo "peso há 30 dias"), que
/// continua vindo da RPC `anamnese_historico_peso`.
class PontoPesoSerie {
  final DateTime data;
  final double pesoKg;

  const PontoPesoSerie({required this.data, required this.pesoKg});
}

/// Bloco 4 (docs/motor_metabolico.txt) — resultado da RPC
/// `anamnese_historico_peso`, só leitura, nunca editável pela tela ("esses
/// dados são históricos e não devem ser confundidos com o peso oficial da
/// nova Anamnese").
class HistoricoPeso {
  final double? pesoAtual;
  final double? pesoAnterior;
  final double? peso30Dias;
  final double? peso3Meses;
  final double? peso6Meses;
  final double? peso12Meses;
  final double? maiorPeso;
  final double? menorPeso;
  final double? variacaoPercentual;

  const HistoricoPeso({
    this.pesoAtual,
    this.pesoAnterior,
    this.peso30Dias,
    this.peso3Meses,
    this.peso6Meses,
    this.peso12Meses,
    this.maiorPeso,
    this.menorPeso,
    this.variacaoPercentual,
  });

  factory HistoricoPeso.fromJson(Map<String, dynamic> json) {
    double? numOu(String chave) => (json[chave] as num?)?.toDouble();
    return HistoricoPeso(
      pesoAtual: numOu('peso_atual'),
      pesoAnterior: numOu('peso_anterior'),
      peso30Dias: numOu('peso_30_dias'),
      peso3Meses: numOu('peso_3_meses'),
      peso6Meses: numOu('peso_6_meses'),
      peso12Meses: numOu('peso_12_meses'),
      maiorPeso: numOu('maior_peso'),
      menorPeso: numOu('menor_peso'),
      variacaoPercentual: numOu('variacao_percentual'),
    );
  }

  bool get temAlgumDado => pesoAtual != null || pesoAnterior != null;
}

/// Todos os campos novos da Anamnese (RELATÓRIO 20260918_0001, compliance
/// total com docs/motor_metabolico.txt Blocos 1-16) que não existiam antes
/// desta tarefa — agrupados num objeto só pra não estourar a assinatura de
/// [AnamneseRepository.salvarAnamnese] com 30+ parâmetros nomeados soltos.
/// Todo campo é opcional (`null`/lista vazia = não preenchido) — nenhum
/// bloco condicional é obrigatório para todo mundo (Seção 15/9, "adaptativa").
class DadosComplementaresAnamnese {
  // Bloco 1 — Contexto da avaliação
  final String? motivoAvaliacao;
  final String? motivoAvaliacaoOutro;

  // Bloco 2 — Objetivos
  final String? objetivoOutro;
  final List<String> objetivosSecundarios;
  final double? metaPesoDesejadoKg;
  final double? metaPercentualGorduraDesejado;
  final double? metaMassaDesejadaKg;
  final DateTime? metaPrazo;
  final String? metaOutroIndicador;

  // Bloco 3 — Antropometria (composição corporal)
  final double? percentualGordura;
  final double? massaGordaKg;
  final double? massaMagraKg;
  final double? massaMuscularKg;
  final double? circunferenciaCinturaCm;
  final double? circunferenciaAbdominalCm;
  final String? metodoAvaliacaoComposicao;
  final String? fonteComposicaoCorporal;

  // Bloco 4 — Histórico de peso (pergunta, não o histórico em si)
  final String? houveAlteracaoPesoNaoPlanejada;

  // Bloco 5 — Alimentação
  //
  // RELATÓRIO 20260927_0001 (Item 1a) — `horariosRefeicoesHabituais`/
  // `refeicoesForaDeCasa` REMOVIDOS (não só descontinuados): viraram
  // redundantes com `horario`/`foraDeCasa` DENTRO de cada elemento de
  // [refeicoesDiariasHabituais] (RELATÓRIO 20260922_0001) — dois lugares
  // pra dizer a mesma coisa. As colunas correspondentes em `anamneses`
  // também foram removidas (migration `20260927100000`).
  final int? numeroRefeicoesDia;
  final String? regularidadeAlimentar;
  final String? consumoUltraprocessados;
  final String? preferenciasAlimentares;
  final String? alimentosEvitados;
  final List<String> restricoesAlimentares;
  final List<String> intolerancias;
  final String? padraoAlimentarHabitual;

  /// RELATÓRIO 20260922_0002 (Item 1 da tarefa de UI) — mesma mecânica
  /// visual/de preenchimento da lista de Alergias, gravada como `text[]`
  /// livre (não há tabela-catálogo, ao contrário de Alergias).
  final List<String> restricoesCulturaisReligiosas;

  /// RELATÓRIO 20260922_0002 (Item 3) — array de refeições habituais,
  /// grava direto em `anamneses.refeicoes_diarias_habituais` (jsonb).
  /// Cada mapa: `{numero_refeicao, horario, fora_de_casa, descricao_texto,
  /// kcal?, proteina_g?, carboidrato_g?, gordura_g?}` — os 4 últimos só
  /// presentes quando a IA de refeições (reutilizada, RELATÓRIO
  /// 20260824_0003) conseguiu interpretar o texto livre.
  final List<Map<String, dynamic>> refeicoesDiariasHabituais;

  // Seção 5 + Bloco 6 (atividade não estruturada)
  final String? rotinaDiaria;
  final String? atividadeOcupacional;

  // Bloco 7 — Sono
  final double? horasSonoMedias;
  final String? horarioDormirHabitual; // "HH:mm"
  final String? horarioAcordarHabitual; // "HH:mm"
  final String? qualidadeSonoPercebida;
  final int? despertaresNoturnos;
  final String? sonoObservacoes;

  // Bloco 8 — Condições de saúde
  final bool? possuiCondicaoSaude;

  // Bloco 12 — Blocos condicionais
  final Map<String, dynamic>? blocoIdoso;
  final Map<String, dynamic>? blocoAtleta;
  final Map<String, dynamic>? blocoRecomposicao;
  final Map<String, dynamic>? blocoDiabetes;
  final Map<String, dynamic>? blocoDoencaRenal;

  // Blocos 9/10/11 — Medicamentos, Suplementos, Exames
  final List<ItemRepetivel> medicamentos;
  final List<ItemRepetivel> suplementos;
  final List<ItemRepetivel> exames;

  const DadosComplementaresAnamnese({
    this.motivoAvaliacao,
    this.motivoAvaliacaoOutro,
    this.objetivoOutro,
    this.objetivosSecundarios = const [],
    this.metaPesoDesejadoKg,
    this.metaPercentualGorduraDesejado,
    this.metaMassaDesejadaKg,
    this.metaPrazo,
    this.metaOutroIndicador,
    this.percentualGordura,
    this.massaGordaKg,
    this.massaMagraKg,
    this.massaMuscularKg,
    this.circunferenciaCinturaCm,
    this.circunferenciaAbdominalCm,
    this.metodoAvaliacaoComposicao,
    this.fonteComposicaoCorporal,
    this.houveAlteracaoPesoNaoPlanejada,
    this.numeroRefeicoesDia,
    this.regularidadeAlimentar,
    this.consumoUltraprocessados,
    this.preferenciasAlimentares,
    this.alimentosEvitados,
    this.restricoesAlimentares = const [],
    this.intolerancias = const [],
    this.padraoAlimentarHabitual,
    this.restricoesCulturaisReligiosas = const [],
    this.refeicoesDiariasHabituais = const [],
    this.rotinaDiaria,
    this.atividadeOcupacional,
    this.horasSonoMedias,
    this.horarioDormirHabitual,
    this.horarioAcordarHabitual,
    this.qualidadeSonoPercebida,
    this.despertaresNoturnos,
    this.sonoObservacoes,
    this.possuiCondicaoSaude,
    this.blocoIdoso,
    this.blocoAtleta,
    this.blocoRecomposicao,
    this.blocoDiabetes,
    this.blocoDoencaRenal,
    this.medicamentos = const [],
    this.suplementos = const [],
    this.exames = const [],
  });
}

/// Seção 11 (docs/motor_metabolico.txt) — "Confirme seus dados": tudo que
/// [AnamneseSelfServicePage] coletou, ainda não enviado, a caminho de
/// [ConfirmarAnamnesePage]. Só um carregador de dados entre as duas telas —
/// a gravação de verdade só acontece quando o usuário toca "Confirmar e
/// Enviar" lá (nunca antes).
class AnamneseRascunho {
  final String objetivoCodigo;
  final double alturaCm;
  final String sexoBiologico;
  final double pesoKg;
  final int? idade;
  final List<CatalogoItem> problemasSaudeSelecionados;
  final List<CatalogoItem> alergiasSelecionadas;
  final List<AtividadeSelecionada> atividades;
  final DadosComplementaresAnamnese complementares;

  const AnamneseRascunho({
    required this.objetivoCodigo,
    required this.alturaCm,
    required this.sexoBiologico,
    required this.pesoKg,
    required this.problemasSaudeSelecionados,
    required this.alergiasSelecionadas,
    required this.atividades,
    required this.complementares,
    this.idade,
  });
}

/// A anamnese `status_vigencia = 'ativo'` do usuário logado, já com as
/// relações N:N resolvidas — usada para PRÉ-PREENCHER a tela quando o
/// usuário volta para atualizar (o app nunca faz UPDATE nela; salvar de
/// novo cria uma linha nova e o trigger do banco versiona a antiga para
/// "historico" automaticamente, ver [AnamneseRepository.salvarAnamnese]).
/// `alturaCm`/`sexoBiologico`/`pesoKg` vêm de fora da tabela `anamneses`
/// (de `perfis_usuarios`/`metricas_saude_diarias`, ver
/// [AnamneseRepository.buscarDadosFisicosAtuais]) — agrupados aqui só para
/// a tela pré-preencher tudo de uma vez com um único objeto.
class AnamneseAtiva {
  final String objetivoCodigo;
  final DateTime dataPreenchimento;
  final List<String> problemasSaudeIds;
  final List<String> alergiaIds;
  final List<AtividadeSelecionada> atividades;

  const AnamneseAtiva({
    required this.objetivoCodigo,
    required this.dataPreenchimento,
    required this.problemasSaudeIds,
    required this.alergiaIds,
    required this.atividades,
  });
}

/// Altura/peso/sexo atuais do usuário — RELATÓRIO 20260916_0001 (SSOT):
/// altura/peso vêm da ÚLTIMA ANAMNESE com os dois campos preenchidos (não
/// mais de `perfis_usuarios`/`metricas_saude_diarias` diretamente), sexo
/// continua de `perfis_usuarios`. Usado só para PRÉ-PREENCHER a seção de
/// dados físicos da anamnese como sugestão editável — `null` em qualquer
/// campo é "ainda não informado", não erro.
class DadosFisicosAtuais {
  final double? alturaCm;
  final String? sexoBiologico;
  final double? pesoKg;

  /// RELATÓRIO 20260918_0001 — usada só pra decidir se o Bloco 12.1 (Idoso)
  /// deve ser oferecido (idade >= 60) e pra exibir "Idade" na tela de
  /// confirmação; nunca perguntada de novo aqui (já existe em
  /// `perfis_usuarios.data_nascimento`, coletada no cadastro).
  final DateTime? dataNascimento;

  const DadosFisicosAtuais({this.alturaCm, this.sexoBiologico, this.pesoKg, this.dataNascimento});

  int? get idade {
    final nascimento = dataNascimento;
    if (nascimento == null) return null;
    final hoje = DateTime.now();
    var anos = hoje.year - nascimento.year;
    if (hoje.month < nascimento.month || (hoje.month == nascimento.month && hoje.day < nascimento.day)) {
      anos--;
    }
    return anos;
  }
}

/// RELATÓRIO 20260917 (item 1 — "Captura Inteligente") — leitura mais
/// recente de `metricas_saude_diarias` (balança/wearable), mostrada como
/// SUGESTÃO distinta do valor que vai compor o snapshot oficial da
/// Anamnese (docs/motor_metabolico.txt, Seção 1: "a leitura da balança
/// continua existindo como dado de origem, mas só passa a ser dado
/// antropométrico oficial após confirmação"). `null` em qualquer campo =
/// aquele dado não foi sincronizado ainda, não erro.
class SugestaoBalanca {
  final double? pesoKg;
  final double? percentualGordura;
  final DateTime? dataReferencia;

  const SugestaoBalanca({this.pesoKg, this.percentualGordura, this.dataReferencia});

  bool get temAlgumDado => pesoKg != null || percentualGordura != null;
}

/// RELATÓRIO 20260917 (item 3 — "Histórico de Avaliações") — uma linha do
/// histórico de anamneses do usuário (qualquer `status_vigencia`), mais
/// recente primeiro. Só os campos que a tela de histórico mostra — peso e
/// altura já vêm da própria anamnese (SSOT), sem precisar de outra tabela.
class AnamneseHistoricoItem {
  final String id;
  final DateTime dataPreenchimento;
  final String objetivoCodigo;
  final double? pesoKg;
  final double? alturaCm;
  final String statusVigencia;

  const AnamneseHistoricoItem({
    required this.id,
    required this.dataPreenchimento,
    required this.objetivoCodigo,
    required this.statusVigencia,
    this.pesoKg,
    this.alturaCm,
  });

  factory AnamneseHistoricoItem.fromJson(Map<String, dynamic> json) {
    return AnamneseHistoricoItem(
      id: json['id'] as String,
      dataPreenchimento: DateTime.parse(json['data_preenchimento'] as String),
      objetivoCodigo: json['objetivo_codigo'] as String,
      statusVigencia: json['status_vigencia'] as String,
      pesoKg: (json['peso_kg'] as num?)?.toDouble(),
      alturaCm: (json['altura_cm'] as num?)?.toDouble(),
    );
  }
}

/// RELATÓRIO 20261103_0002 (item 1 — "Detalhamento de Calorias e
/// Nutrientes no Histórico") — leitura tipada de UM elemento de
/// [DadosComplementaresAnamnese.refeicoesDiariasHabituais] (jsonb cru,
/// `{numero_refeicao, horario, fora_de_casa, descricao_texto, kcal?,
/// proteina_g?, carboidrato_g?, gordura_g?}`). `kcal`/`proteinaG`/
/// `carboidratoG`/`gorduraG` continuam `null` quando a chave nem existe
/// no mapa (refeição nunca passou pela IA, inclusive em anamneses
/// antigas, de antes desta tarefa) — nunca um valor inventado.
class RefeicaoHabitualResumo {
  final int numeroRefeicao;
  final String? horario;
  final bool foraDeCasa;
  final String? descricaoTexto;
  final double? kcal;
  final double? proteinaG;
  final double? carboidratoG;
  final double? gorduraG;

  const RefeicaoHabitualResumo({
    required this.numeroRefeicao,
    this.horario,
    this.foraDeCasa = false,
    this.descricaoTexto,
    this.kcal,
    this.proteinaG,
    this.carboidratoG,
    this.gorduraG,
  });

  factory RefeicaoHabitualResumo.fromJson(Map<String, dynamic> json) {
    return RefeicaoHabitualResumo(
      numeroRefeicao: (json['numero_refeicao'] as num).toInt(),
      horario: json['horario'] as String?,
      foraDeCasa: json['fora_de_casa'] as bool? ?? false,
      descricaoTexto: json['descricao_texto'] as String?,
      kcal: (json['kcal'] as num?)?.toDouble(),
      proteinaG: (json['proteina_g'] as num?)?.toDouble(),
      carboidratoG: (json['carboidrato_g'] as num?)?.toDouble(),
      gorduraG: (json['gordura_g'] as num?)?.toDouble(),
    );
  }
}

/// RELATÓRIO 20261016_0005 (item 2 — "Visualização do Histórico de
/// Anamnese") — leitura completa, SOMENTE LEITURA, de UMA anamnese
/// específica (qualquer `status_vigencia`), via [AnamneseRepository.buscarAnamnesePorId].
/// As colunas espelham exatamente o que [AnamneseRepository.salvarAnamnese]
/// grava (mesmos nomes de coluna — ver aquele método para a lista
/// completa) — nenhum campo novo inventado, nenhum cálculo: é o snapshot
/// cru daquela avaliação. `problemasSaude`/`alergias`/`atividades` já vêm
/// com nome de exibição resolvido (mesmo padrão de [AnamneseAtiva]), não
/// só o id.
class AnamneseDetalheModel {
  final String id;
  final DateTime dataPreenchimento;
  final String statusVigencia;
  final String objetivoCodigo;
  final double pesoKg;
  final double alturaCm;

  final List<String> problemasSaudeNomes;
  final List<String> alergiasNomes;
  final List<AtividadeSelecionada> atividades;
  final List<ItemRepetivel> medicamentos;
  final List<ItemRepetivel> suplementos;
  final List<ItemRepetivel> exames;

  final DadosComplementaresAnamnese complementares;

  /// RELATÓRIO 20261103_0001 (item 3 — "resultados dos cálculos do Motor
  /// Metabólico ao final da Tela de Detalhes") — snapshot cru de
  /// `anamneses.resultado_motor_v1` (JSON exato devolvido por
  /// `calcular_motor_metabolico_v1` no momento em que uma Meta foi salva
  /// para esta anamnese, Gap Crítico do RELATÓRIO 20260917_0001). `null`
  /// até a primeira meta ser salva pra esta anamnese — a RPC do motor em
  /// si nunca escreve nada sozinha (ME-005/ME-006). Fica como JSON cru
  /// aqui (não como `MotorMetabolicoV1Resultado` já parseado) pra não
  /// acoplar este modelo de dados ao repositório de metas — quem lê isto
  /// ([AnamneseDetalhesPage]) decide como parsear.
  final Map<String, dynamic>? resultadoMotorV1;

  const AnamneseDetalheModel({
    required this.id,
    required this.dataPreenchimento,
    required this.statusVigencia,
    required this.objetivoCodigo,
    required this.pesoKg,
    required this.alturaCm,
    required this.problemasSaudeNomes,
    required this.alergiasNomes,
    required this.atividades,
    required this.medicamentos,
    required this.suplementos,
    required this.exames,
    required this.complementares,
    this.resultadoMotorV1,
  });

  /// RELATÓRIO 20261103_0002 (item 1) — leitura tipada de
  /// `complementares.refeicoesDiariasHabituais` (jsonb cru), na ordem em
  /// que foram preenchidas (`numero_refeicao`).
  List<RefeicaoHabitualResumo> get refeicoesHabituais =>
      complementares.refeicoesDiariasHabituais.map(RefeicaoHabitualResumo.fromJson).toList();
}

/// Leitura inversa de [AnamneseRepository.salvarAnamnese] — os mesmos
/// nomes de coluna daquele `.insert()`, agora lidos de volta (esta classe
/// nunca precisou disso antes: era só um carregador de payload de
/// escrita, nunca lida de volta do banco até esta tarefa).
DadosComplementaresAnamnese dadosComplementaresDeJson(Map<String, dynamic> json) {
  List<String> listaDeTexto(String chave) => (json[chave] as List?)?.cast<String>() ?? const [];

  return DadosComplementaresAnamnese(
      motivoAvaliacao: json['motivo_avaliacao'] as String?,
      motivoAvaliacaoOutro: json['motivo_avaliacao_outro'] as String?,
      objetivoOutro: json['objetivo_outro'] as String?,
      objetivosSecundarios: listaDeTexto('objetivos_secundarios'),
      metaPesoDesejadoKg: (json['meta_peso_desejado_kg'] as num?)?.toDouble(),
      metaPercentualGorduraDesejado: (json['meta_percentual_gordura_desejado'] as num?)?.toDouble(),
      metaMassaDesejadaKg: (json['meta_massa_desejada_kg'] as num?)?.toDouble(),
      metaPrazo: json['meta_prazo'] == null ? null : DateTime.parse(json['meta_prazo'] as String),
      metaOutroIndicador: json['meta_outro_indicador'] as String?,
      percentualGordura: (json['percentual_gordura'] as num?)?.toDouble(),
      massaGordaKg: (json['massa_gorda_kg'] as num?)?.toDouble(),
      massaMagraKg: (json['massa_magra_kg'] as num?)?.toDouble(),
      massaMuscularKg: (json['massa_muscular_kg'] as num?)?.toDouble(),
      circunferenciaCinturaCm: (json['circunferencia_cintura_cm'] as num?)?.toDouble(),
      circunferenciaAbdominalCm: (json['circunferencia_abdominal_cm'] as num?)?.toDouble(),
      metodoAvaliacaoComposicao: json['metodo_avaliacao_composicao'] as String?,
      fonteComposicaoCorporal: json['fonte_composicao_corporal'] as String?,
      houveAlteracaoPesoNaoPlanejada: json['houve_alteracao_peso_nao_planejada'] as String?,
      numeroRefeicoesDia: json['numero_refeicoes_dia'] as int?,
      regularidadeAlimentar: json['regularidade_alimentar'] as String?,
      consumoUltraprocessados: json['consumo_ultraprocessados'] as String?,
      preferenciasAlimentares: json['preferencias_alimentares'] as String?,
      alimentosEvitados: json['alimentos_evitados'] as String?,
      restricoesAlimentares: listaDeTexto('restricoes_alimentares'),
      intolerancias: listaDeTexto('intolerancias_alimentares'),
      padraoAlimentarHabitual: json['padrao_alimentar_habitual'] as String?,
      restricoesCulturaisReligiosas: listaDeTexto('restricoes_culturais_religiosas'),
      refeicoesDiariasHabituais: (json['refeicoes_diarias_habituais'] as List?)?.cast<Map<String, dynamic>>() ?? const [],
      rotinaDiaria: json['rotina_diaria'] as String?,
      atividadeOcupacional: json['atividade_ocupacional'] as String?,
      horasSonoMedias: (json['horas_sono_medias'] as num?)?.toDouble(),
      horarioDormirHabitual: json['horario_dormir_habitual'] as String?,
      horarioAcordarHabitual: json['horario_acordar_habitual'] as String?,
      qualidadeSonoPercebida: json['qualidade_sono_percebida'] as String?,
      despertaresNoturnos: json['despertares_noturnos'] as int?,
      sonoObservacoes: json['sono_observacoes'] as String?,
      possuiCondicaoSaude: json['possui_condicao_saude'] as bool?,
      blocoIdoso: json['bloco_idoso'] as Map<String, dynamic>?,
      blocoAtleta: json['bloco_atleta'] as Map<String, dynamic>?,
      blocoRecomposicao: json['bloco_recomposicao'] as Map<String, dynamic>?,
      blocoDiabetes: json['bloco_diabetes'] as Map<String, dynamic>?,
      blocoDoencaRenal: json['bloco_doenca_renal'] as Map<String, dynamic>?,
  );
}
