// Suíte de testes de extract-metric-photo — Passo 1 do F10 (extrator de
// glicosímetro + tubulação Zero Storage) e Passo 2 (extrator de prato de
// comida — "IA traduz, backend calcula", A.2).
//
// Rodar com:
//   deno test --allow-env supabase/functions/extract-metric-photo/index_test.ts
//
// Camadas, como nas irmãs (garmin-gateway / calculate-recovery-mode):
//   (a) as funções puras de glicosímetro (`parseRespostaGemini`/
//       `avaliarLeitura`) — sem I/O, 100% determinísticas;
//   (b) as funções puras de prato (`parseRespostaGeminiPrato`,
//       `encontrarAlimento`/`encontrarMedida`, `calcularPrato`) — idem, com
//       um catálogo fixo em memória, sem tocar o banco;
//   (c) o handler HTTP completo, com autenticador/Gemini/catálogo falsos —
//       rede (fetch), GEMINI_API_KEY e banco nunca são tocados.

import { assertEquals, assertAlmostEquals, assertNotEquals, assertStringIncludes } from '@std/assert';
import { pareceLiquido, macrosDaLinha,
  avaliarLeitura,
  avaliarLeituraBalanca,
  avaliarLeituraPressao,
  avaliarLeituraRotulo,
  calcularPrato,
  createHandler,
  criarChamadorEmbeddingReal,
  criarChamadorGeminiComFallback,
  criarChamadorGeminiReal,
  encontrarAlimento,
  ErroHttp,
  ErroSaldoGemini,
  encontrarMedida,
  normalizarTexto,
  parseRespostaGemini,
  parseRespostaGeminiBalanca,
  parseRespostaGeminiPrato,
  parseRespostaGeminiPressao,
  parseRespostaGeminiRotulo,
  resolverComBuscaSemantica,
  resolverModeloParaTipo,
  type AlimentoCatalogo,
  type AutenticadorLike,
  type BuscaSemanticaLike,
  type CatalogoAlimentosLike,
  type ChamadorEmbedding,
  type ChamadorGemini,
  type ExtracaoGlicose,
  type ExtracaoItemPrato,
} from './index.ts';

// ============================================================================
// (a) parseRespostaGemini — parsing robusto de saída não-confiável (A.5)
// ============================================================================
Deno.test('parseRespostaGemini: JSON limpo e legível', () => {
  const r = parseRespostaGemini(
    '{"legivel":true,"valor_mg_dl":117,"confianca":0.96,"possivel_foto_de_tela":false,"motivo":null}',
  );
  assertEquals(r.legivel, true);
  assertEquals(r.valorMgDl, 117);
  assertEquals(r.confianca, 0.96);
  assertEquals(r.possivelFotoDeTela, false);
});

Deno.test('parseRespostaGemini: remove cercas de markdown ```json```', () => {
  const r = parseRespostaGemini(
    '```json\n{"legivel":true,"valor_mg_dl":90,"confianca":0.8,"possivel_foto_de_tela":false,"motivo":null}\n```',
  );
  assertEquals(r.legivel, true);
  assertEquals(r.valorMgDl, 90);
});

Deno.test('parseRespostaGemini: texto sujo/não-JSON vira ilegível (não lança)', () => {
  const r = parseRespostaGemini('desculpe, não consegui analisar a imagem');
  assertEquals(r.legivel, false);
  assertEquals(r.valorMgDl, null);
  assertEquals(r.motivo, 'json_invalido');
});

Deno.test('parseRespostaGemini: confiança fora de 0..1 é grampeada', () => {
  assertEquals(parseRespostaGemini('{"legivel":true,"confianca":5}').confianca, 1);
  assertEquals(parseRespostaGemini('{"legivel":true,"confianca":-3}').confianca, 0);
  assertEquals(parseRespostaGemini('{"legivel":true}').confianca, 0);
});

Deno.test('parseRespostaGemini: valor não-numérico é descartado (nunca chuta)', () => {
  const r = parseRespostaGemini('{"legivel":true,"valor_mg_dl":"cento e dez","confianca":0.9}');
  assertEquals(r.valorMgDl, null);
});

// ============================================================================
// (b) avaliarLeitura — a palavra final é do backend (A.2/A.5)
// ============================================================================
function extracao(over: Partial<ExtracaoGlicose> = {}): ExtracaoGlicose {
  return {
    legivel: true,
    valorMgDl: 117,
    confianca: 0.95,
    possivelFotoDeTela: false,
    motivo: null,
    ...over,
  };
}

Deno.test('avaliarLeitura: leitura boa é aceita e arredondada', () => {
  const a = avaliarLeitura(extracao({ valorMgDl: 116.7 }));
  assertEquals(a.aceita, true);
  assertEquals(a.glicoseMgDl, 117);
});

Deno.test('avaliarLeitura: modelo declara ilegível -> rejeita', () => {
  const a = avaliarLeitura(extracao({ legivel: false, motivo: 'foto borrada' }));
  assertEquals(a.aceita, false);
  assertEquals(a.motivo, 'foto borrada');
});

Deno.test('avaliarLeitura: confiança abaixo do piso -> rejeita', () => {
  const a = avaliarLeitura(extracao({ confianca: 0.5 }));
  assertEquals(a.aceita, false);
  assertEquals(a.motivo, 'confianca_baixa');
});

Deno.test('avaliarLeitura: número fora da faixa plausível -> rejeita', () => {
  assertEquals(avaliarLeitura(extracao({ valorMgDl: 1100 })).aceita, false);
  assertEquals(avaliarLeitura(extracao({ valorMgDl: 1100 })).motivo, 'fora_da_faixa');
  // 5.5 mmol/L confundido com mg/dL cairia abaixo de 20 -> rejeitado (seguro).
  assertEquals(avaliarLeitura(extracao({ valorMgDl: 5.5 })).aceita, false);
});

Deno.test('avaliarLeitura: legível sem número -> rejeita', () => {
  const a = avaliarLeitura(extracao({ valorMgDl: null }));
  assertEquals(a.aceita, false);
  assertEquals(a.motivo, 'sem_numero');
});

Deno.test('avaliarLeitura: foto de tela é propagada, não bloqueia (Passo 1)', () => {
  const a = avaliarLeitura(extracao({ possivelFotoDeTela: true }));
  assertEquals(a.aceita, true);
  assertEquals(a.possivelFotoDeTela, true);
});

// ============================================================================
// (a.2) parseRespostaGeminiBalanca / avaliarLeituraBalanca (Passo 3)
// ============================================================================
Deno.test('parseRespostaGeminiBalanca: JSON limpo e legível', () => {
  const r = parseRespostaGeminiBalanca(
    '{"legivel":true,"peso_kg":72.4,"confianca":0.95,"possivel_foto_de_tela":false,"motivo":null}',
  );
  assertEquals(r.legivel, true);
  assertEquals(r.pesoKg, 72.4);
});

Deno.test('parseRespostaGeminiBalanca: texto sujo vira ilegível (não lança)', () => {
  const r = parseRespostaGeminiBalanca('desculpe, não consegui ler a balança');
  assertEquals(r.legivel, false);
  assertEquals(r.pesoKg, null);
  assertEquals(r.motivo, 'json_invalido');
});

Deno.test('avaliarLeituraBalanca: leitura boa é aceita e arredondada a 1 casa', () => {
  const a = avaliarLeituraBalanca({
    legivel: true,
    pesoKg: 72.45,
    confianca: 0.9,
    possivelFotoDeTela: false,
    motivo: null,
  });
  assertEquals(a.aceita, true);
  assertEquals(a.pesoKg, 72.5);
});

Deno.test('avaliarLeituraBalanca: confiança abaixo do piso -> rejeita', () => {
  const a = avaliarLeituraBalanca({
    legivel: true,
    pesoKg: 70,
    confianca: 0.5,
    possivelFotoDeTela: false,
    motivo: null,
  });
  assertEquals(a.aceita, false);
  assertEquals(a.motivo, 'confianca_baixa');
});

Deno.test('avaliarLeituraBalanca: peso fora da faixa plausível -> rejeita (ex.: erro de casa decimal)', () => {
  const a = avaliarLeituraBalanca({
    legivel: true,
    pesoKg: 705, // provável "70.5" lido sem o ponto
    confianca: 0.9,
    possivelFotoDeTela: false,
    motivo: null,
  });
  assertEquals(a.aceita, false);
  assertEquals(a.motivo, 'fora_da_faixa');
});

// ============================================================================
// (a.3) parseRespostaGeminiPressao / avaliarLeituraPressao (Passo 3)
// ============================================================================
Deno.test('parseRespostaGeminiPressao: JSON limpo e legível, com pulso', () => {
  const r = parseRespostaGeminiPressao(
    '{"legivel":true,"sistolica_mmhg":120,"diastolica_mmhg":80,"pulso_bpm":72,"confianca":0.9,"possivel_foto_de_tela":false,"motivo":null}',
  );
  assertEquals(r.sistolicaMmhg, 120);
  assertEquals(r.diastolicaMmhg, 80);
  assertEquals(r.pulsoBpm, 72);
});

Deno.test('parseRespostaGeminiPressao: pulso ausente vira null, não derruba os outros campos', () => {
  const r = parseRespostaGeminiPressao(
    '{"legivel":true,"sistolica_mmhg":120,"diastolica_mmhg":80,"pulso_bpm":null,"confianca":0.9,"possivel_foto_de_tela":false,"motivo":null}',
  );
  assertEquals(r.pulsoBpm, null);
  assertEquals(r.sistolicaMmhg, 120);
});

Deno.test('avaliarLeituraPressao: leitura boa com pulso é aceita e arredondada', () => {
  const a = avaliarLeituraPressao({
    legivel: true,
    sistolicaMmhg: 119.6,
    diastolicaMmhg: 79.4,
    pulsoBpm: 71.6,
    confianca: 0.9,
    possivelFotoDeTela: false,
    motivo: null,
  });
  assertEquals(a.aceita, true);
  assertEquals(a.sistolicaMmhg, 120);
  assertEquals(a.diastolicaMmhg, 79);
  assertEquals(a.pulsoBpm, 72);
});

Deno.test('avaliarLeituraPressao: sem pulso legível ainda aceita sistólica/diastólica (A.6 — não descarta dado bom por campo secundário ausente)', () => {
  const a = avaliarLeituraPressao({
    legivel: true,
    sistolicaMmhg: 120,
    diastolicaMmhg: 80,
    pulsoBpm: null,
    confianca: 0.9,
    possivelFotoDeTela: false,
    motivo: null,
  });
  assertEquals(a.aceita, true);
  assertEquals(a.pulsoBpm, undefined);
});

Deno.test('avaliarLeituraPressao: sistólica/diastólica ausentes -> rejeita', () => {
  const a = avaliarLeituraPressao({
    legivel: true,
    sistolicaMmhg: null,
    diastolicaMmhg: null,
    pulsoBpm: null,
    confianca: 0.9,
    possivelFotoDeTela: false,
    motivo: null,
  });
  assertEquals(a.aceita, false);
  assertEquals(a.motivo, 'sem_numero');
});

Deno.test('avaliarLeituraPressao: sistólica <= diastólica -> rejeita como inconsistente', () => {
  const a = avaliarLeituraPressao({
    legivel: true,
    sistolicaMmhg: 80,
    diastolicaMmhg: 120, // invertido — erro de leitura
    pulsoBpm: null,
    confianca: 0.9,
    possivelFotoDeTela: false,
    motivo: null,
  });
  assertEquals(a.aceita, false);
  assertEquals(a.motivo, 'inconsistente');
});

Deno.test('avaliarLeituraPressao: valores fora da faixa plausível -> rejeita', () => {
  const a = avaliarLeituraPressao({
    legivel: true,
    sistolicaMmhg: 500,
    diastolicaMmhg: 80,
    pulsoBpm: null,
    confianca: 0.9,
    possivelFotoDeTela: false,
    motivo: null,
  });
  assertEquals(a.aceita, false);
  assertEquals(a.motivo, 'fora_da_faixa');
});

// ============================================================================
// (a.4) parseRespostaGeminiRotulo / avaliarLeituraRotulo (Passo 3)
// ============================================================================
Deno.test('parseRespostaGeminiRotulo: JSON limpo com todos os campos', () => {
  const r = parseRespostaGeminiRotulo(
    '{"legivel":true,"porcao_descricao":"30 g","calorias_kcal":150,"proteinas_g":3,"carboidratos_g":20,"gorduras_g":6,"ingredientes_principais":["farinha de trigo","acucar","oleo de palma"],"confianca":0.9,"possivel_foto_de_tela":false,"motivo":null}',
  );
  assertEquals(r.caloriasKcal, 150);
  assertEquals(r.ingredientesPrincipais, ['farinha de trigo', 'acucar', 'oleo de palma']);
});

Deno.test('parseRespostaGeminiRotulo: ingredientes é capado em MAX_INGREDIENTES_ROTULO (10)', () => {
  const ingredientes = Array.from({ length: 25 }, (_, i) => `ingrediente${i}`);
  const r = parseRespostaGeminiRotulo(
    JSON.stringify({ legivel: true, confianca: 0.9, calorias_kcal: 100, ingredientes_principais: ingredientes }),
  );
  assertEquals(r.ingredientesPrincipais.length, 10);
  assertEquals(r.ingredientesPrincipais[0], 'ingrediente0');
});

Deno.test('parseRespostaGeminiRotulo: campo nutricional ausente no rótulo vira null, não derruba os outros', () => {
  const r = parseRespostaGeminiRotulo(
    '{"legivel":true,"calorias_kcal":150,"confianca":0.9}',
  );
  assertEquals(r.caloriasKcal, 150);
  assertEquals(r.gordurasG, null);
});

Deno.test('avaliarLeituraRotulo: leitura boa é aceita com macros arredondados', () => {
  const a = avaliarLeituraRotulo({
    legivel: true,
    porcaoDescricao: '30 g',
    caloriasKcal: 150.4,
    proteinasG: 3.26,
    carboidratosG: 20,
    gordurasG: 6,
    ingredientesPrincipais: ['acucar'],
    confianca: 0.9,
    possivelFotoDeTela: false,
    motivo: null,
  });
  assertEquals(a.aceita, true);
  assertEquals(a.caloriasKcal, 150);
  assertEquals(a.proteinasG, 3.3);
});

Deno.test('avaliarLeituraRotulo: legível mas sem nenhum macro numérico -> rejeita (extração não achou nada de verdade)', () => {
  const a = avaliarLeituraRotulo({
    legivel: true,
    porcaoDescricao: null,
    caloriasKcal: null,
    proteinasG: null,
    carboidratosG: null,
    gordurasG: null,
    ingredientesPrincipais: [],
    confianca: 0.9,
    possivelFotoDeTela: false,
    motivo: null,
  });
  assertEquals(a.aceita, false);
  assertEquals(a.motivo, 'sem_numero');
});

Deno.test('avaliarLeituraRotulo: calorias absurdas (fora do teto de sanidade) -> rejeita', () => {
  const a = avaliarLeituraRotulo({
    legivel: true,
    porcaoDescricao: null,
    caloriasKcal: 50000,
    proteinasG: null,
    carboidratosG: null,
    gordurasG: null,
    ingredientesPrincipais: [],
    confianca: 0.9,
    possivelFotoDeTela: false,
    motivo: null,
  });
  assertEquals(a.aceita, false);
  assertEquals(a.motivo, 'fora_da_faixa');
});

// ============================================================================
// (a.5) Model Routing — resolverModeloParaTipo (ver bloco no topo do arquivo)
// ============================================================================
Deno.test('resolverModeloParaTipo: OCR simples (glicosímetro/balança/pressão) usa o nível LITE', () => {
  assertEquals(resolverModeloParaTipo('glicosimetro'), 'gemini-flash-lite-latest');
  assertEquals(resolverModeloParaTipo('balanca'), 'gemini-flash-lite-latest');
  assertEquals(resolverModeloParaTipo('pressaoArterial'), 'gemini-flash-lite-latest');
});

// RELATÓRIO 20260825_0005 — foto do prato migrou de CORE pra LITE (achado
// em investigação ao vivo do RELATÓRIO 20260825_0004: CORE com
// disponibilidade instável no free tier, LITE nunca falhou nem com
// imagem real). Rótulo nutricional continua em CORE (OCR de macros
// impressos — dígito errado importa mais do que "esqueceu uma azeitona
// no prato").
Deno.test('resolverModeloParaTipo: foto do prato usa o nível LITE (disponibilidade > raciocínio de cena)', () => {
  assertEquals(resolverModeloParaTipo('pratoRefeicao'), 'gemini-flash-lite-latest');
});

Deno.test('resolverModeloParaTipo: rótulo nutricional (OCR estruturado) usa o nível CORE', () => {
  assertEquals(resolverModeloParaTipo('rotulo'), 'gemini-flash-latest');
});

Deno.test('resolverModeloParaTipo: tipo desconhecido cai em CORE por padrão (mais seguro que LITE)', () => {
  assertEquals(resolverModeloParaTipo('tipo-futuro-nao-classificado'), 'gemini-flash-latest');
});

Deno.test('resolverModeloParaTipo: GEMINI_MODEL_LITE sobrescreve o padrão do nível lite', () => {
  Deno.env.set('GEMINI_MODEL_LITE', 'modelo-lite-customizado');
  try {
    assertEquals(resolverModeloParaTipo('glicosimetro'), 'modelo-lite-customizado');
  } finally {
    Deno.env.delete('GEMINI_MODEL_LITE');
  }
});

Deno.test('resolverModeloParaTipo: GEMINI_MODEL_CORE sobrescreve o padrão do nível core', () => {
  Deno.env.set('GEMINI_MODEL_CORE', 'modelo-core-customizado');
  try {
    // 'rotulo' é o único tipo em CORE desde a migração de pratoRefeicao
    // pra LITE (RELATÓRIO 20260825_0005).
    assertEquals(resolverModeloParaTipo('rotulo'), 'modelo-core-customizado');
  } finally {
    Deno.env.delete('GEMINI_MODEL_CORE');
  }
});

// ============================================================================
// (b) parseRespostaGeminiPrato — parsing robusto (A.5, aplicado ao prato)
// ============================================================================
Deno.test('parseRespostaGeminiPrato: JSON limpo com itens', () => {
  const r = parseRespostaGeminiPrato(
    '{"itens":[{"nome":"arroz","medida":"colher de sopa","quantidade":2,"confianca":0.9}],"possivel_foto_de_tela":false}',
  );
  assertEquals(r.itens.length, 1);
  assertEquals(r.itens[0].nome, 'arroz');
  assertEquals(r.itens[0].medida, 'colher de sopa');
  assertEquals(r.itens[0].quantidade, 2);
  assertEquals(r.itens[0].confianca, 0.9);
});

Deno.test('parseRespostaGeminiPrato: prato vazio é resultado legítimo (não erro)', () => {
  const r = parseRespostaGeminiPrato('{"itens":[],"possivel_foto_de_tela":false}');
  assertEquals(r.itens.length, 0);
});

Deno.test('parseRespostaGeminiPrato: texto sujo vira lista vazia (não lança)', () => {
  const r = parseRespostaGeminiPrato('desculpe, não é uma foto de comida');
  assertEquals(r.itens.length, 0);
  assertEquals(r.possivelFotoDeTela, false);
});

Deno.test('parseRespostaGeminiPrato: item sem nome ou sem medida é descartado', () => {
  const r = parseRespostaGeminiPrato(
    '{"itens":[{"nome":"","medida":"unidade","quantidade":1,"confianca":0.9},{"nome":"ovo","medida":"","quantidade":1,"confianca":0.9}]}',
  );
  assertEquals(r.itens.length, 0);
});

Deno.test('parseRespostaGeminiPrato: quantidade ausente assume 1 (campo simplesmente não veio)', () => {
  const r = parseRespostaGeminiPrato(
    '{"itens":[{"nome":"ovo","medida":"unidade","confianca":0.9}]}',
  );
  assertEquals(r.itens[0].quantidade, 1);
});

// RELATÓRIO 20260901_0002 (achado do teste físico, "café com leite" — Regra
// 23): campo AUSENTE (acima) é diferente de campo PRESENTE mas inválido —
// o modelo respondeu e não conseguiu decidir uma quantidade (0), ou
// respondeu um valor sem sentido (negativo/NaN). O comportamento ANTIGO
// tratava os dois casos como "assume 1", arbitrando silenciosamente um
// consumo que ninguém mediu. Agora vira `0` — sentinela que
// `calcularPrato`/`resolverComBuscaSemantica` tratam como item NÃO
// RESOLVIDO (ver testes abaixo), nunca como "1x calculado".
Deno.test('parseRespostaGeminiPrato: quantidade presente mas 0 NÃO assume 1 — vira sentinela de "não informada"', () => {
  const r = parseRespostaGeminiPrato(
    '{"itens":[{"nome":"cafe com leite","medida":"xicara","quantidade":0,"confianca":0.8}]}',
  );
  assertEquals(r.itens[0].quantidade, 0);
});

Deno.test('parseRespostaGeminiPrato: quantidade negativa/NaN também vira a sentinela (nunca um valor inventado)', () => {
  const negativa = parseRespostaGeminiPrato(
    '{"itens":[{"nome":"cafe com leite","medida":"xicara","quantidade":-1,"confianca":0.8}]}',
  );
  assertEquals(negativa.itens[0].quantidade, 0);

  const naoNumerica = parseRespostaGeminiPrato(
    '{"itens":[{"nome":"cafe com leite","medida":"xicara","quantidade":"muito","confianca":0.8}]}',
  );
  assertEquals(naoNumerica.itens[0].quantidade, 0);
});

Deno.test('parseRespostaGeminiPrato: quantidade absurda é grampeada (teto de sanidade)', () => {
  const r = parseRespostaGeminiPrato(
    '{"itens":[{"nome":"arroz","medida":"colher de sopa","quantidade":500,"confianca":0.9}]}',
  );
  assertEquals(r.itens[0].quantidade, 20);
});

// RELATÓRIO 20260831_0001 — ACHADO durante a investigação do bug de escala:
// o teto de sanidade de quantidade (20) é certo pra CONTAGEM de medida
// caseira, mas o mesmo campo `quantidade` também carrega o valor em
// GRAMAS/MILILITROS quando o usuário escreve o peso explicitamente
// ("300 gramas de arroz" -> medida="gramas", quantidade=300, confirmado
// chamando o Gemini de verdade). Aplicar o teto de 20 igual pros dois
// casos capava "300 gramas" pra "20 gramas" silenciosamente — a causa
// raiz real do bug de escala reportado, mais fundamental que o
// `encontrarMedida` (ver testes de "unidade bruta" abaixo).
Deno.test('parseRespostaGeminiPrato: unidade bruta (gramas/ml) usa um teto de sanidade bem maior, não 20', () => {
  const r = parseRespostaGeminiPrato(
    '{"itens":[{"nome":"arroz","medida":"gramas","quantidade":300,"confianca":0.9}]}',
  );
  assertEquals(r.itens[0].quantidade, 300); // preservado, não capado pra 20
});

Deno.test('parseRespostaGeminiPrato: unidade bruta também tem teto de sanidade (contra número absurdo/alucinado)', () => {
  const r = parseRespostaGeminiPrato(
    '{"itens":[{"nome":"arroz","medida":"gramas","quantidade":999999,"confianca":0.9}]}',
  );
  assertEquals(r.itens[0].quantidade, 5000); // QUANTIDADE_MAXIMA_UNIDADE_BRUTA_GRAMAS_OU_ML
});

Deno.test('parseRespostaGeminiPrato: medida caseira comum continua com o teto de 20, mesmo perto do valor de unidade bruta', () => {
  const r = parseRespostaGeminiPrato(
    '{"itens":[{"nome":"arroz","medida":"colher de sopa","quantidade":300,"confianca":0.9}]}',
  );
  assertEquals(r.itens[0].quantidade, 20); // "300 colheres de sopa" continua absurdo, teto original preservado
});

Deno.test('parseRespostaGeminiPrato: nunca inclui campo de calorias/gramas do Gemini (A.2)', () => {
  // Mesmo que o modelo desobedeça e mande "calorias" no item, o parser só lê
  // nome/medida/quantidade/confianca — o campo extra é ignorado, nunca usado.
  const r = parseRespostaGeminiPrato(
    '{"itens":[{"nome":"arroz","medida":"colher de sopa","quantidade":1,"confianca":0.9,"calorias":9999}]}',
  );
  assertEquals(Object.keys(r.itens[0]).includes('calorias'), false);
});

// ============================================================================
// (b) normalizarTexto / encontrarAlimento / encontrarMedida
// ============================================================================
Deno.test('normalizarTexto: remove acento e caixa', () => {
  assertEquals(normalizarTexto('Arroz Branco'), 'arroz branco');
  assertEquals(normalizarTexto('Concha Média'), 'concha media');
  assertEquals(normalizarTexto('  Feijão  '), 'feijao');
});

const CATALOGO_TESTE: AlimentoCatalogo[] = [
  {
    id: 'arroz-id',
    nomeTaco: 'Arroz, branco, cozido',
    aliases: ['arroz', 'arroz branco', 'arroz cozido'],
    caloriasKcal100g: 128,
    proteinasG100g: 2.5,
    carboidratosG100g: 28.1,
    gordurasG100g: 0.2,
    medidas: [
      { medida: 'colher de sopa', gramas: 25 },
      { medida: 'escumadeira', gramas: 90 },
    ],
  },
  {
    id: 'feijao-id',
    nomeTaco: 'Feijão, carioca, cozido',
    aliases: ['feijao', 'feijao carioca'],
    caloriasKcal100g: 76,
    proteinasG100g: 4.8,
    carboidratosG100g: 13.6,
    gordurasG100g: 0.5,
    medidas: [{ medida: 'concha média', gramas: 80 }],
  },
];

Deno.test('encontrarAlimento: casa por alias exato, ignorando acento/caixa', () => {
  const a = encontrarAlimento(CATALOGO_TESTE, 'Arroz');
  assertEquals(a?.id, 'arroz-id');
});

Deno.test('encontrarAlimento: casa por substring quando não há exato', () => {
  const a = encontrarAlimento(CATALOGO_TESTE, 'arroz branco soltinho');
  assertEquals(a?.id, 'arroz-id');
});

Deno.test('encontrarAlimento: alimento fora do catálogo -> null (nunca chuta)', () => {
  assertEquals(encontrarAlimento(CATALOGO_TESTE, 'lasanha'), null);
});

// RELATÓRIO 20260908_0001 (auditoria 20260902_0003 + decisão do fundador):
// Regra Anti-Sequestro + falha visível em empate — testes novos.
Deno.test('encontrarAlimento: alias de 1 palavra NUNCA sequestra busca composta (Regra Anti-Sequestro)', () => {
  const catalogo: AlimentoCatalogo[] = [
    {
      id: 'laranja-suco-id',
      nomeTaco: 'Laranja, lima, suco',
      aliases: ['suco'], // alias solto, 1 palavra — mesmo padrão do bug real
      caloriasKcal100g: 45,
      proteinasG100g: 0.5,
      carboidratosG100g: 10,
      gordurasG100g: 0.1,
      medidas: [],
    },
  ];
  // ACHADO ORIGINAL (RELATÓRIO 20260902_0002/0003): "suco de abacaxi"
  // continha "suco" como substring e "sequestrava" o match pra laranja,
  // mesmo sem "abacaxi" existir em lugar nenhum do catálogo. Com a
  // blindagem, um alias de 1 palavra não participa mais dos passos
  // 2/3 (prefixo/substring) — o resultado correto é null (alimento não
  // encontrado), não mais um chute silencioso.
  assertEquals(encontrarAlimento(catalogo, 'suco de abacaxi'), null);
  // O alias de 1 palavra continua funcionando normalmente no MATCH EXATO
  // (passo 1) — só perde poder nos passos 2/3, nunca no passo 1.
  assertEquals(encontrarAlimento(catalogo, 'suco')?.id, 'laranja-suco-id');
});

Deno.test('encontrarAlimento: empate em match exato (2 alimentos com o mesmo alias) -> null, nunca arbitra', () => {
  // Mesmo padrão real de produção: "carne", "peixe", "salgado" e
  // "acompanhamento" foram deliberadamente MANTIDOS ambíguos no catálogo
  // (decisão do fundador) — é esta blindagem do algoritmo, não curadoria
  // de dado, que impede o antigo `.find()` de arbitrar um dos dois.
  const catalogo: AlimentoCatalogo[] = [
    {
      id: 'a',
      nomeTaco: 'Carne, bovina, contrafilé, grelhado',
      aliases: ['carne'],
      caloriasKcal100g: 200,
      proteinasG100g: 30,
      carboidratosG100g: 0,
      gordurasG100g: 10,
      medidas: [],
    },
    {
      id: 'b',
      nomeTaco: 'Carne, bovina, maminha, crua',
      aliases: ['carne'],
      caloriasKcal100g: 150,
      proteinasG100g: 25,
      carboidratosG100g: 0,
      gordurasG100g: 5,
      medidas: [],
    },
  ];
  assertEquals(encontrarAlimento(catalogo, 'carne'), null);
});

Deno.test('encontrarAlimento: leite resolve único depois da curadoria (só 1 linha tem o alias)', () => {
  // Mesmo padrão real pós-curadoria (RELATÓRIO 20260908_0001): "leite" só
  // fica cadastrado em "Leite, de vaca, integral" — as outras variações
  // (cabra, desnatado) perdem o alias, então não há mais ambiguidade
  // nenhuma pra resolver (nem precisa da blindagem de empate aqui).
  const catalogo: AlimentoCatalogo[] = [
    {
      id: 'integral-id',
      nomeTaco: 'Leite, de vaca, integral',
      aliases: ['leite', 'leite integral'],
      caloriasKcal100g: 61,
      proteinasG100g: 3.2,
      carboidratosG100g: 4.5,
      gordurasG100g: 3.3,
      medidas: [],
    },
    {
      id: 'cabra-id',
      nomeTaco: 'Leite, de cabra',
      aliases: [], // alias "leite" removido daqui pela curadoria
      caloriasKcal100g: 69,
      proteinasG100g: 3.5,
      carboidratosG100g: 4.4,
      gordurasG100g: 4.1,
      medidas: [],
    },
  ];
  assertEquals(encontrarAlimento(catalogo, 'leite')?.id, 'integral-id');
});

Deno.test('encontrarAlimento: empate em "começa com" -> null (2 alimentos diferentes, nenhum alias)', () => {
  const catalogo: AlimentoCatalogo[] = [
    {
      id: 'a',
      nomeTaco: 'Banana, prata, crua',
      aliases: [],
      caloriasKcal100g: 1,
      proteinasG100g: 1,
      carboidratosG100g: 1,
      gordurasG100g: 1,
      medidas: [],
    },
    {
      id: 'b',
      nomeTaco: 'Banana, nanica, crua',
      aliases: [],
      caloriasKcal100g: 1,
      proteinasG100g: 1,
      carboidratosG100g: 1,
      gordurasG100g: 1,
      medidas: [],
    },
  ];
  // "banana" não bate exato em nenhum nomeTaco — cai pro passo 2 ("começa
  // com"), onde as 2 linhas empatam igualmente.
  assertEquals(encontrarAlimento(catalogo, 'banana'), null);
});

Deno.test('encontrarAlimento: empate em substring -> null (2 alimentos diferentes contidos no texto buscado)', () => {
  const catalogo: AlimentoCatalogo[] = [
    {
      id: 'a',
      nomeTaco: 'Frango',
      aliases: [],
      caloriasKcal100g: 1,
      proteinasG100g: 1,
      carboidratosG100g: 1,
      gordurasG100g: 1,
      medidas: [],
    },
    {
      id: 'b',
      nomeTaco: 'Peixe',
      aliases: [],
      caloriasKcal100g: 1,
      proteinasG100g: 1,
      carboidratosG100g: 1,
      gordurasG100g: 1,
      medidas: [],
    },
  ];
  // O texto buscado CONTÉM os dois nomeTaco como substring — nem exato
  // (passo 1) nem prefixo (passo 2, nenhum nomeTaco é mais longo que o
  // texto todo), só o passo 3 (substring) encontra os dois, empatados.
  assertEquals(encontrarAlimento(catalogo, 'frango ao molho de peixe'), null);
});

Deno.test('encontrarMedida: medida é escopada ao alimento (mesma "colher" pesa diferente)', () => {
  const arroz = CATALOGO_TESTE[0];
  const feijao = CATALOGO_TESTE[1];
  assertEquals(encontrarMedida(arroz, 'colher de sopa')?.gramas, 25);
  // RELATÓRIO 20260830_0001 (N27, Regra 23 — "falhar visível, nunca
  // arbitrar"): feijão não tem "colher de sopa" cadastrada. Até esta
  // correção (F46, "FIX 31/jul") a função caía no fallback pra "primeira
  // medida disponível" (concha média) — teste ANTIGO validava esse chute
  // como comportamento correto (o próprio anti-padrão que a Regra 24
  // descreve: teste documentando bug em vez de behavior correto).
  // Comportamento correto: nunca pega emprestado o peso da colher de sopa
  // do arroz (25g), e nem arbitra a única medida que o feijão TEM — devolve
  // null, deixando quem chama (`calcularPrato`) marcar o item como não
  // resolvido.
  assertEquals(encontrarMedida(feijao, 'colher de sopa'), null);
});

// ============================================================================
// (b.1) encontrarMedida — unidades BRUTAS (RELATÓRIO 20260831_0001)
//
// Causa raiz do bug relatado ("300 gramas de sorvete" dava calorias muito
// maiores que o esperado): confirmado chamando o Gemini de verdade que
// "300 gramas de X" sempre volta medida="gramas"/quantidade=300 — e NENHUM
// alimento do catálogo real tem uma medida caseira chamada "grama"
// cadastrada, então isso sempre caía num fallback (primeira medida
// disponível ou peso genérico), multiplicando um peso-por-unidade ERRADO
// pela quantidade 300. Unidade bruta agora é resolvida ANTES de qualquer
// tentativa de casar por nome contra a tabela de medidas caseiras.
// ============================================================================
Deno.test('encontrarMedida: unidade bruta "gramas"/"g" resolve 1g por unidade, mesmo sem estar cadastrada no alimento', () => {
  const arroz = CATALOGO_TESTE[0]; // só tem "colher de sopa"/"escumadeira" — nunca "grama"
  assertEquals(encontrarMedida(arroz, 'gramas'), { medida: 'gramas', gramas: 1 });
  assertEquals(encontrarMedida(arroz, 'g'), { medida: 'g', gramas: 1 });
  assertEquals(encontrarMedida(arroz, 'Gramas'), { medida: 'Gramas', gramas: 1 }); // normalização de caixa não afeta o resultado
});

Deno.test('encontrarMedida: unidade bruta "kg"/"quilo"/"quilograma" resolve 1000g por unidade', () => {
  const arroz = CATALOGO_TESTE[0];
  assertEquals(encontrarMedida(arroz, 'kg')?.gramas, 1000);
  assertEquals(encontrarMedida(arroz, 'quilo')?.gramas, 1000);
  assertEquals(encontrarMedida(arroz, 'quilograma')?.gramas, 1000);
});

Deno.test('encontrarMedida: unidade bruta "ml"/"litro" resolve 1g/1000g por unidade (mesma convenção de líquidos)', () => {
  const arroz = CATALOGO_TESTE[0];
  assertEquals(encontrarMedida(arroz, 'ml')?.gramas, 1);
  assertEquals(encontrarMedida(arroz, 'litro')?.gramas, 1000);
});

Deno.test('encontrarMedida: unidade bruta nunca cai no fallback de medida caseira (preserva o texto original)', () => {
  const arroz = CATALOGO_TESTE[0];
  // O texto ORIGINAL pedido é preservado em `medida` (não vira "colher de
  // sopa" nem qualquer medida do catálogo) — só o `gramas` é a taxa de
  // conversão universal.
  const resultado = encontrarMedida(arroz, 'gramas');
  assertEquals(resultado?.medida, 'gramas');
  assertNotEquals(resultado?.medida, 'colher de sopa');
});

// ============================================================================
// (b) calcularPrato — o ÚNICO lugar que produz um número nutricional (A.2)
// ============================================================================
function itemExtraido(over: Partial<ExtracaoItemPrato> = {}): ExtracaoItemPrato {
  return { nome: 'arroz', medida: 'colher de sopa', quantidade: 2, confianca: 0.9, ...over };
}

Deno.test('calcularPrato: regra de três exata para um item casado', () => {
  const r = calcularPrato([itemExtraido()], CATALOGO_TESTE);
  assertEquals(r.itens.length, 1);
  const item = r.itens[0];
  // 2 colheres de sopa = 50g de arroz. 128 kcal/100g * 50g = 64 kcal.
  // Macros arredondados a 1 casa decimal (arredondar(v, 1)).
  assertEquals(item.gramasEstimados, 50);
  assertEquals(item.calorias, 64);
  assertAlmostEquals(item.proteinasG, 1.3, 0.001); // 2.5/100 * 50 = 1.25 -> 1.3
  assertAlmostEquals(item.carboidratosG, 14.1, 0.001); // 28.1/100 * 50 = 14.05 -> 14.1
  assertAlmostEquals(item.gordurasG, 0.1, 0.001); // 0.2/100 * 50 = 0.1
});

Deno.test('calcularPrato: soma totais de múltiplos itens casados', () => {
  const r = calcularPrato(
    [itemExtraido({ nome: 'arroz', medida: 'colher de sopa', quantidade: 2 }),
     itemExtraido({ nome: 'feijao', medida: 'concha média', quantidade: 1 })],
    CATALOGO_TESTE,
  );
  // arroz: 64 kcal (acima) + feijão: 80g * 76/100 = 60.8 -> arredonda p/ 61
  assertEquals(r.totais.calorias, 64 + 61);
  assertEquals(r.itensNaoReconhecidos.length, 0);
});

Deno.test('calcularPrato: alimento não encontrado vai para itensNaoReconhecidos, não é inventado', () => {
  const r = calcularPrato([itemExtraido({ nome: 'lasanha', medida: 'fatia' })], CATALOGO_TESTE);
  assertEquals(r.itens.length, 0);
  assertEquals(r.itensNaoReconhecidos.length, 1);
  assertEquals(r.itensNaoReconhecidos[0].motivo, 'alimento_nao_encontrado');
  assertEquals(r.totais.calorias, 0);
});

Deno.test('calcularPrato: medida não cadastrada -> item fica não resolvido, carregando o alimento já casado (N27, Regra 23)', () => {
  const r = calcularPrato(
    [itemExtraido({ nome: 'feijao', medida: 'xícara' })], // feijão só tem "concha média" no catálogo de teste
    CATALOGO_TESTE,
  );
  // RELATÓRIO 20260830_0001 (N27): "xícara" não bate com a única medida
  // cadastrada do feijão ("concha média"). Antes desta correção (F46,
  // "FIX 31/jul") o item caía no fallback e virava um item CALCULADO com
  // um peso que o usuário nunca confirmou — teste antigo validava esse
  // comportamento como certo. Comportamento correto: fica NÃO RESOLVIDO,
  // sem inventar peso nenhum.
  assertEquals(r.itens.length, 0);
  assertEquals(r.itensNaoReconhecidos.length, 1);
  const naoReconhecido = r.itensNaoReconhecidos[0];
  assertEquals(naoReconhecido.motivo, 'medida_nao_encontrada');
  // Preserva o texto ORIGINAL pedido (para exibição) — nunca troca por
  // uma medida que o usuário não pediu.
  assertEquals(naoReconhecido.medida, 'xícara');
  // O ALIMENTO já foi casado (só a medida que faltou) — o contrato carrega
  // macros + as medidas que o feijão REALMENTE tem, para o Flutter
  // oferecer escolha manual sem um novo round-trip ao servidor.
  assertEquals(naoReconhecido.alimentoCasado, 'Feijão, carioca, cozido');
  assertEquals(naoReconhecido.caloriasKcal100g, 76);
  assertEquals(naoReconhecido.medidasDisponiveis?.length, 1);
  assertEquals(naoReconhecido.medidasDisponiveis?.[0].medida, 'concha média');
  assertEquals(naoReconhecido.medidasDisponiveis?.[0].gramas, 80);
  // Item não resolvido não contamina o total da refeição.
  assertEquals(r.totais.calorias, 0);
});

Deno.test('calcularPrato: medida vazia vai para itensNaoReconhecidos', () => {
  // Nota (RELATÓRIO 20260830_0001, N27): esta já não é a única forma de
  // `encontrarMedida` devolver null (ver teste acima) — qualquer medida
  // que não case, vazia ou não, agora vira item não resolvido.
  const r = calcularPrato([itemExtraido({ nome: 'feijao', medida: '' })], CATALOGO_TESTE);
  assertEquals(r.itens.length, 0);
  assertEquals(r.itensNaoReconhecidos[0].motivo, 'medida_nao_encontrada');
});

// RELATÓRIO 20260901_0002 (achado do teste físico, "café com leite") —
// alimento E medida casam normalmente, mas a quantidade veio inválida
// (0/negativa) — item não pode virar um cálculo de "0 kcal" (pareceria
// medição real), tem que ficar não resolvido, com o alimento já
// enriquecido pra resolução manual (mesmo padrão do N27).
Deno.test('calcularPrato: quantidade 0 (presente mas inválida) fica não resolvida, mesmo com alimento e medida OK', () => {
  const r = calcularPrato(
    [itemExtraido({ nome: 'arroz', medida: 'colher de sopa', quantidade: 0 })],
    CATALOGO_TESTE,
  );
  assertEquals(r.itens.length, 0);
  assertEquals(r.itensNaoReconhecidos.length, 1);
  const naoReconhecido = r.itensNaoReconhecidos[0];
  assertEquals(naoReconhecido.motivo, 'quantidade_nao_informada');
  assertEquals(naoReconhecido.alimentoCasado, 'Arroz, branco, cozido');
  assertEquals(naoReconhecido.caloriasKcal100g, 128);
  assertEquals(naoReconhecido.medidasDisponiveis?.length, 2);
  // Item não resolvido não contamina o total — nunca "0 kcal" como se
  // fosse uma medição real.
  assertEquals(r.totais.calorias, 0);
});

Deno.test('calcularPrato: quantidade inválida é checada ANTES do casamento de medida (nem tenta casar)', () => {
  // "xícara" não existe nas medidas do arroz — se a checagem de medida
  // rodasse primeiro, o motivo seria medida_nao_encontrada; a quantidade
  // inválida deve vencer, porque é o problema mais fundamental do item.
  const r = calcularPrato(
    [itemExtraido({ nome: 'arroz', medida: 'xícara', quantidade: -5 })],
    CATALOGO_TESTE,
  );
  assertEquals(r.itensNaoReconhecidos[0].motivo, 'quantidade_nao_informada');
});

Deno.test('calcularPrato: prato sem itens dá totais zerados (não é erro)', () => {
  const r = calcularPrato([], CATALOGO_TESTE);
  assertEquals(r.itens.length, 0);
  assertEquals(r.totais.calorias, 0);
});

// RELATÓRIO 20260831_0001 — ACEITE literal do bug reportado: "300 gramas de
// X" retorna os macros matematicamente exatos (3 * macros_por_100g), regra
// de três aplicada uma única vez.
Deno.test('calcularPrato: "300 gramas de arroz" dá exatamente 3x os macros por 100g (ACEITE do bug de escala)', () => {
  const r = calcularPrato(
    [{ nome: 'arroz', medida: 'gramas', quantidade: 300, confianca: 0.95 }],
    CATALOGO_TESTE,
  );
  assertEquals(r.itensNaoReconhecidos.length, 0);
  assertEquals(r.itens.length, 1);
  const item = r.itens[0];
  assertEquals(item.gramasEstimados, 300);
  // Arroz de teste: 128 kcal/100g, 2.5g prot/100g, 28.1g carb/100g, 0.2g gord/100g.
  assertEquals(item.calorias, 384); // 128 * 3
  assertAlmostEquals(item.proteinasG, 7.5, 0.001); // 2.5 * 3
  assertAlmostEquals(item.carboidratosG, 84.3, 0.001); // 28.1 * 3
  assertAlmostEquals(item.gordurasG, 0.6, 0.001); // 0.2 * 3
  // Não é uma estimativa categorizada — é a conversão exata de um número
  // que o próprio usuário informou.
  assertEquals(item.quantidadeEstimada, undefined);
});

Deno.test('calcularPrato: unidade bruta em kg também aplica a regra de três uma única vez', () => {
  const r = calcularPrato(
    [{ nome: 'feijao', medida: 'kg', quantidade: 0.3, confianca: 0.9 }], // 0.3kg = 300g
    CATALOGO_TESTE,
  );
  assertEquals(r.itens[0].gramasEstimados, 300);
  assertEquals(r.itens[0].calorias, 228); // feijão de teste: 76 kcal/100g * 300g = 228
});

// ============================================================================
// (b.1.1) categoria_incompativel — RELATÓRIO 20261015_0003 (RCA bugs de
// registro alimentar, Bug 1): "copo de suco de manga/abacaxi" casava com a
// fruta CRUA/polpa congelada (categoria_consumo='peso_livre' no catálogo
// real de produção, confirmado por consulta direta) — nenhuma entrada de
// suco dedicada existe para essas frutas. Fixture abaixo reproduz
// exatamente o catálogo real: "Manga, polpa, congelada" tem o alias "suco
// de manga congelado" mas é classificada como peso_livre/g (achado real);
// "Abacaxi, cru" não tem nenhum alias de suco, só casa por semântica.
// ============================================================================
const CATALOGO_LIQUIDOS_TESTE: AlimentoCatalogo[] = [
  // Espelha "Manga, polpa, congelada" do catálogo real: categoria_consumo
  // ausente (peso_livre), MAS o próprio alias já diz "suco de manga
  // congelado" — `categoriaEfetiva` deve achar isso nos aliases do
  // alimento, não só no texto que o usuário descreveu.
  {
    id: 'manga-polpa-id',
    nomeTaco: 'Manga, polpa, congelada',
    aliases: ['polpa de manga', 'manga congelada', 'suco de manga congelado'],
    caloriasKcal100g: 60,
    proteinasG100g: 0.5,
    carboidratosG100g: 15,
    gordurasG100g: 0.1,
    medidas: [{ medida: 'xícara', gramas: 120 }], // nunca tem "copo" cadastrado
  },
  // Espelha "Abacaxi, cru": sólido, SEM nenhum alias de suco — o sinal de
  // líquido só pode vir do texto que o usuário/IA descreveu ("suco de
  // abacaxi"), nunca do nome do alimento casado.
  {
    id: 'abacaxi-cru-id',
    nomeTaco: 'Abacaxi, cru',
    aliases: ['abacaxi', 'abacaxi fresco'],
    caloriasKcal100g: 50,
    proteinasG100g: 0.5,
    carboidratosG100g: 13,
    gordurasG100g: 0.1,
    medidas: [{ medida: 'copo', gramas: 165 }], // "copo" EXISTE — passaria direto sem a correção
  },
  // Já corretamente classificado como líquido pelo catálogo — controle
  // negativo: nunca deve ser desviado para itensNaoReconhecidos.
  {
    id: 'suco-laranja-id',
    nomeTaco: 'Suco de laranja, natural',
    aliases: ['suco de laranja', 'suco natural'],
    categoriaConsumo: 'liquido_frio',
    unidadeMedidaPadrao: 'ml',
    caloriasKcal100g: 37,
    proteinasG100g: 0.5,
    carboidratosG100g: 8.7,
    gordurasG100g: 0.1,
    medidas: [{ medida: 'copo', gramas: 250 }],
  },
];

Deno.test('calcularPrato: "suco de manga" (casado com polpa congelada, alias diz "suco") vira categoria_incompativel, nunca calcula como fruta sólida', () => {
  const r = calcularPrato(
    [{ nome: 'suco de manga', medida: 'copo', quantidade: 1, confianca: 0.9 }],
    CATALOGO_LIQUIDOS_TESTE,
  );
  assertEquals(r.itens.length, 0); // NUNCA calculado com as macros da polpa sólida
  assertEquals(r.itensNaoReconhecidos.length, 1);
  const item = r.itensNaoReconhecidos[0];
  assertEquals(item.motivo, 'categoria_incompativel');
  assertEquals(item.alimentoCasado, 'Manga, polpa, congelada');
  // A tela de resolução manual precisa oferecer "ml", não "g".
  assertEquals(item.categoriaConsumo, 'liquido_frio');
  assertEquals(item.unidadeMedidaPadrao, 'ml');
  // Nunca oferece a medida "xícara" cadastrada pra fruta SÓLIDA (120g) —
  // escolhê-la reproduziria o mesmo cálculo errado que este fix evita.
  assertEquals(item.medidasDisponiveis, undefined);
  assertEquals(r.totais.calorias, 0);
});

Deno.test('calcularPrato: "suco de abacaxi fresco" (casado por substring com fruta crua, SEM alias de suco) também vira categoria_incompativel, mesmo com "copo" cadastrado', () => {
  // "abacaxi fresco" (alias de 2+ palavras, elegível a substring desde a
  // correção anti-sequestro de ae2722b) precisa estar no texto descrito
  // pra casar léxico — "suco de abacaxi" sozinho (sem alias nenhum de
  // suco em "Abacaxi, cru") fica genuinamente `alimento_nao_encontrado`
  // no passo léxico, igual confirmado em producao (RELATÓRIO 20260908_0001);
  // esse mesmo caso via busca SEMÂNTICA está coberto no teste de
  // `resolverComBuscaSemantica` abaixo.
  const r = calcularPrato(
    [{ nome: 'suco de abacaxi fresco', medida: 'copo', quantidade: 1, confianca: 0.9 }],
    CATALOGO_LIQUIDOS_TESTE,
  );
  // ACHADO REAL antes desta correção: "copo" bate (165g cadastrados) e o
  // item passava direto, calculado com as macros do abacaxi CRU — dosagem
  // errada em gramas sem aviso nenhum. Agora nunca chega a tentar casar a
  // medida: a incompatibilidade de categoria é checada ANTES.
  assertEquals(r.itens.length, 0);
  assertEquals(r.itensNaoReconhecidos.length, 1);
  const item = r.itensNaoReconhecidos[0];
  assertEquals(item.motivo, 'categoria_incompativel');
  assertEquals(item.alimentoCasado, 'Abacaxi, cru');
  assertEquals(item.categoriaConsumo, 'liquido_frio');
  assertEquals(item.unidadeMedidaPadrao, 'ml');
  // "copo" (165g) é calibrado pra pedaços sólidos de abacaxi — nunca
  // oferecido aqui, mesmo estando cadastrado para esse alimento.
  assertEquals(item.medidasDisponiveis, undefined);
});

Deno.test('calcularPrato: alimento JÁ classificado como líquido pelo catálogo calcula normalmente, nunca vira categoria_incompativel', () => {
  const r = calcularPrato(
    [{ nome: 'suco de laranja', medida: 'copo', quantidade: 1, confianca: 0.9 }],
    CATALOGO_LIQUIDOS_TESTE,
  );
  assertEquals(r.itensNaoReconhecidos.length, 0);
  assertEquals(r.itens.length, 1);
  assertEquals(r.itens[0].categoriaConsumo, 'liquido_frio');
  assertEquals(r.itens[0].unidadeMedidaPadrao, 'ml');
  assertEquals(r.itens[0].gramasEstimados, 250);
});

Deno.test('calcularPrato: alimento sólido descrito sem termo de líquido continua em gramas (restrição — não quebrar sólidos)', () => {
  // "xícara de manga" (fruta/polpa, sem "suco" no texto descrito) não deve
  // ser desviado — mesmo a xícara sendo um recipiente, sem termo de
  // líquido no nome descrito a classificação sólida do catálogo prevalece.
  const r = calcularPrato(
    [{ nome: 'manga congelada', medida: 'xícara', quantidade: 1, confianca: 0.9 }],
    CATALOGO_LIQUIDOS_TESTE,
  );
  assertEquals(r.itensNaoReconhecidos.length, 0);
  assertEquals(r.itens.length, 1);
  assertEquals(r.itens[0].categoriaConsumo, undefined);
  assertEquals(r.itens[0].unidadeMedidaPadrao, undefined);
});

Deno.test(
  'calcularPrato: RCA 20261016_0003 (Bug 2, 2ª rodada) — "copo"/"garrafa" SEM estar cadastrado pro alimento ' +
    'resolve via recipiente de líquido genérico (200ml/500ml), nunca mais "medida não cadastrada"',
  () => {
    // ACHADO REAL confirmado pelo fundador em device: "suco de laranja" só
    // tem "copo" (250g) cadastrado no catálogo real — mas o MESMO problema
    // valeria pra "taça"/"caneca"/"garrafa"/qualquer outro recipiente comum
    // não cadastrado especificamente. "garrafa" não existe nas medidas de
    // CATALOGO_LIQUIDOS_TESTE pro suco de laranja (só "copo", 250g) — antes
    // desta correção isso caía em medida_nao_encontrada; agora resolve
    // direto, 500ml (aproximação de densidade~1, mesma do resto do app).
    const r = calcularPrato(
      [{ nome: 'suco de laranja', medida: 'garrafa', quantidade: 1, confianca: 0.9 }],
      CATALOGO_LIQUIDOS_TESTE,
    );
    assertEquals(r.itensNaoReconhecidos.length, 0);
    assertEquals(r.itens.length, 1);
    assertEquals(r.itens[0].gramasEstimados, 500);
    assertEquals(r.itens[0].categoriaConsumo, 'liquido_frio');
    assertEquals(r.itens[0].unidadeMedidaPadrao, 'ml');
  },
);

Deno.test(
  'calcularPrato: recipiente genérico NUNCA se aplica a alimento sólido, mesmo sem a medida cadastrada (restrição — não arbitrar sólidos)',
  () => {
    // "manga congelada" (sólida) + "garrafa" (nem cadastrada pro alimento,
    // nem um recipiente de líquido aplicável — o alimento não é líquido) —
    // tem que continuar falhando visível, nunca inventar um volume.
    const r = calcularPrato(
      [{ nome: 'manga congelada', medida: 'garrafa', quantidade: 1, confianca: 0.9 }],
      CATALOGO_LIQUIDOS_TESTE,
    );
    assertEquals(r.itens.length, 0);
    assertEquals(r.itensNaoReconhecidos.length, 1);
    assertEquals(r.itensNaoReconhecidos[0].motivo, 'medida_nao_encontrada');
  },
);

Deno.test('calcularPrato: "medida_nao_encontrada" também promove a líquido/ml quando o alimento casado é líquido (recipiente fora até do fallback genérico)', () => {
  // "jarra" não é nem uma medida cadastrada pro suco de laranja nem um
  // recipiente do fallback genérico (FATORES_RECIPIENTE_LIQUIDO_ML) —
  // continua caindo em medida_nao_encontrada, mas com a categoria/unidade
  // corretas pra tela de resolução manual oferecer "ml".
  const r = calcularPrato(
    [{ nome: 'suco de laranja', medida: 'jarra', quantidade: 1, confianca: 0.9 }],
    CATALOGO_LIQUIDOS_TESTE,
  );
  assertEquals(r.itens.length, 0);
  assertEquals(r.itensNaoReconhecidos.length, 1);
  const item = r.itensNaoReconhecidos[0];
  assertEquals(item.motivo, 'medida_nao_encontrada');
  assertEquals(item.categoriaConsumo, 'liquido_frio');
  assertEquals(item.unidadeMedidaPadrao, 'ml');
});

// ============================================================================
// (b.2) resolverComBuscaSemantica — fallback do casamento léxico (Missão F45)
// ============================================================================
function naoReconhecido(
  over: Partial<{ nome: string; medida: string; quantidade: number; confianca: number }> = {},
): { nome: string; medida: string; quantidade: number; confianca: number; motivo: 'alimento_nao_encontrado' } {
  return {
    nome: 'bifinho',
    medida: 'colher de sopa',
    quantidade: 2,
    confianca: 0.7,
    motivo: 'alimento_nao_encontrado',
    ...over,
  };
}

function chamadorEmbeddingFixo(vetor: number[] = [0.1]): ChamadorEmbedding {
  return () => Promise.resolve(vetor);
}

Deno.test('resolverComBuscaSemantica: sem match nenhum -> item continua não reconhecido', async () => {
  const semMatch: BuscaSemanticaLike = { buscar: () => Promise.resolve([]) };
  const r = await resolverComBuscaSemantica(
    [naoReconhecido()],
    CATALOGO_TESTE,
    chamadorEmbeddingFixo(),
    semMatch,
  );
  assertEquals(r.resolvidos.length, 0);
  assertEquals(r.aindaNaoReconhecidos.length, 1);
  assertEquals(r.aindaNaoReconhecidos[0].motivo, 'alimento_nao_encontrado');
});

Deno.test('resolverComBuscaSemantica: match encontrado e medida existe -> resolve com origem semântica', async () => {
  const comMatch: BuscaSemanticaLike = {
    buscar: () => Promise.resolve([{ id: 'arroz-id', similarity: 0.81 }]),
  };
  const r = await resolverComBuscaSemantica(
    [naoReconhecido({ nome: 'bifinho', medida: 'colher de sopa', quantidade: 2 })],
    CATALOGO_TESTE,
    chamadorEmbeddingFixo(),
    comMatch,
  );
  assertEquals(r.aindaNaoReconhecidos.length, 0);
  assertEquals(r.resolvidos.length, 1);
  const item = r.resolvidos[0];
  assertEquals(item.alimentoCasado, 'Arroz, branco, cozido');
  assertEquals(item.nomeIdentificado, 'bifinho');
  assertEquals(item.origemCasamento, 'semantico');
  assertEquals(item.similaridade, 0.81);
  assertEquals(item.gramasEstimados, 50);
  assertEquals(item.calorias, 64);
});

Deno.test('resolverComBuscaSemantica: id devolvido pela RPC não existe mais no catálogo carregado -> defensivo, não quebra', async () => {
  const idFantasma: BuscaSemanticaLike = {
    buscar: () => Promise.resolve([{ id: 'id-que-nao-existe', similarity: 0.9 }]),
  };
  const r = await resolverComBuscaSemantica(
    [naoReconhecido()],
    CATALOGO_TESTE,
    chamadorEmbeddingFixo(),
    idFantasma,
  );
  assertEquals(r.resolvidos.length, 0);
  assertEquals(r.aindaNaoReconhecidos.length, 1);
});

Deno.test('resolverComBuscaSemantica: match acha o alimento mas a medida não casa -> fica não resolvido, não arbitra (N27)', async () => {
  const feijaoMatch: BuscaSemanticaLike = {
    buscar: () => Promise.resolve([{ id: 'feijao-id', similarity: 0.77 }]),
  };
  const r = await resolverComBuscaSemantica(
    [naoReconhecido({ nome: 'feijaozinho', medida: 'xícara' })], // feijão só tem "concha média"
    CATALOGO_TESTE,
    chamadorEmbeddingFixo(),
    feijaoMatch,
  );
  // RELATÓRIO 20260830_0001 (N27): antes desta correção (F46, "FIX
  // 31/jul") a busca semântica achava o feijão e a falta de "xícara"
  // cadastrada caía no fallback, virando um item CALCULADO. Comportamento
  // correto: fica não resolvido — o alimento FOI achado (por isso o
  // `motivo` muda de 'alimento_nao_encontrado', como o item entrou, para
  // 'medida_nao_encontrada'), carregando o contexto pra resolução manual.
  assertEquals(r.resolvidos.length, 0);
  assertEquals(r.aindaNaoReconhecidos.length, 1);
  const naoReconhecido2 = r.aindaNaoReconhecidos[0];
  assertEquals(naoReconhecido2.motivo, 'medida_nao_encontrada');
  assertEquals(naoReconhecido2.medida, 'xícara');
  assertEquals(naoReconhecido2.alimentoCasado, 'Feijão, carioca, cozido');
  assertEquals(naoReconhecido2.medidasDisponiveis?.length, 1);
  assertEquals(naoReconhecido2.medidasDisponiveis?.[0].medida, 'concha média');
});

Deno.test('resolverComBuscaSemantica: medida vazia -> fica não resolvido, com o alimento já casado no contexto', async () => {
  // Nota (RELATÓRIO 20260830_0001, N27): medida vazia já não é o único
  // jeito de cair aqui (ver teste acima) — continua coberta porque
  // `encontrarMedida` também recusa medida vazia antes de tentar casar.
  const feijaoMatch: BuscaSemanticaLike = {
    buscar: () => Promise.resolve([{ id: 'feijao-id', similarity: 0.77 }]),
  };
  const r = await resolverComBuscaSemantica(
    [naoReconhecido({ nome: 'feijaozinho', medida: '' })],
    CATALOGO_TESTE,
    chamadorEmbeddingFixo(),
    feijaoMatch,
  );
  assertEquals(r.resolvidos.length, 0);
  assertEquals(r.aindaNaoReconhecidos.length, 1);
  assertEquals(r.aindaNaoReconhecidos[0].motivo, 'medida_nao_encontrada');
  assertEquals(r.aindaNaoReconhecidos[0].alimentoCasado, 'Feijão, carioca, cozido');
});

Deno.test(
  'resolverComBuscaSemantica: "suco de abacaxi" casado por similaridade com a fruta CRUA vira categoria_incompativel, nunca calcula',
  async () => {
    // ACHADO REAL (RELATÓRIO 20261015_0003): "suco de abacaxi" não bate
    // por léxico (sem alias de suco em "Abacaxi, cru") — exatamente o
    // cenário em que a busca semântica assume, achando a fruta por
    // similaridade pura. Antes desta correção, isso calculava macros da
    // fruta crua pra uma dose de suco, sem avisar nada.
    const abacaxiMatch: BuscaSemanticaLike = {
      buscar: () => Promise.resolve([{ id: 'abacaxi-cru-id', similarity: 0.74 }]),
    };
    const r = await resolverComBuscaSemantica(
      [naoReconhecido({ nome: 'suco de abacaxi', medida: 'copo', quantidade: 1 })],
      CATALOGO_LIQUIDOS_TESTE,
      chamadorEmbeddingFixo(),
      abacaxiMatch,
    );
    assertEquals(r.resolvidos.length, 0); // NUNCA calculado com as macros da fruta sólida
    assertEquals(r.aindaNaoReconhecidos.length, 1);
    const item = r.aindaNaoReconhecidos[0];
    assertEquals(item.motivo, 'categoria_incompativel');
    assertEquals(item.alimentoCasado, 'Abacaxi, cru');
    assertEquals(item.categoriaConsumo, 'liquido_frio');
    assertEquals(item.unidadeMedidaPadrao, 'ml');
  },
);

Deno.test('resolverComBuscaSemantica: item com motivo medida_nao_encontrada nunca tenta busca semântica', async () => {
  let chamou = false;
  const buscaEspiada: BuscaSemanticaLike = {
    buscar: () => {
      chamou = true;
      return Promise.resolve([]);
    },
  };
  const r = await resolverComBuscaSemantica(
    [{ ...naoReconhecido(), motivo: 'medida_nao_encontrada' as const }],
    CATALOGO_TESTE,
    chamadorEmbeddingFixo(),
    buscaEspiada,
  );
  assertEquals(chamou, false);
  assertEquals(r.aindaNaoReconhecidos.length, 1);
  assertEquals(r.aindaNaoReconhecidos[0].motivo, 'medida_nao_encontrada');
});

// RELATÓRIO 20260901_0002 — mesma checagem de quantidade inválida, agora no
// caminho da busca semântica (alimento só é achado DEPOIS do primeiro
// passo, então a checagem de `calcularPrato` nunca rodou pra este item).
Deno.test('resolverComBuscaSemantica: alimento achado mas quantidade inválida -> não resolvido, não calcula', async () => {
  const arrozMatch: BuscaSemanticaLike = {
    buscar: () => Promise.resolve([{ id: 'arroz-id', similarity: 0.81 }]),
  };
  const r = await resolverComBuscaSemantica(
    [naoReconhecido({ nome: 'arrozinho', medida: 'colher de sopa', quantidade: 0 })],
    CATALOGO_TESTE,
    chamadorEmbeddingFixo(),
    arrozMatch,
  );
  assertEquals(r.resolvidos.length, 0);
  assertEquals(r.aindaNaoReconhecidos.length, 1);
  const naoReconhecidoResultado = r.aindaNaoReconhecidos[0];
  assertEquals(naoReconhecidoResultado.motivo, 'quantidade_nao_informada');
  assertEquals(naoReconhecidoResultado.alimentoCasado, 'Arroz, branco, cozido');
});

// ============================================================================
// (c) Handler HTTP — com auth/Gemini/catálogo falsos (sem rede, sem API key)
// ============================================================================
const AUTH_OK: AutenticadorLike = {
  auth: {
    getUser: () =>
      Promise.resolve({ data: { user: { id: 'user-1' } }, error: null }),
  },
};

const AUTH_FALHA: AutenticadorLike = {
  auth: {
    getUser: () =>
      Promise.resolve({ data: { user: null }, error: { message: 'jwt inválido' } }),
  },
};

function geminiRespondendo(json: string): ChamadorGemini {
  return () => Promise.resolve(json);
}

const CATALOGO_FALSO: CatalogoAlimentosLike = {
  carregar: () => Promise.resolve(CATALOGO_TESTE),
};

function reqComImagem(headers: Record<string, string>): Request {
  // Corpo mínimo não-vazio; o conteúdo real não importa porque o Gemini é fake.
  return new Request('http://localhost/extract-metric-photo', {
    method: 'POST',
    headers: { Authorization: 'Bearer x', ...headers },
    body: new Uint8Array([1, 2, 3, 4]),
  });
}

// RELATÓRIO 20260824_0003 — Método 1 (descritivo): o corpo é a descrição
// digitada em UTF-8, não binário — diferente de `reqComImagem`.
function reqComTexto(headers: Record<string, string>, texto: string): Request {
  return new Request('http://localhost/extract-metric-photo', {
    method: 'POST',
    headers: { Authorization: 'Bearer x', ...headers },
    body: new TextEncoder().encode(texto),
  });
}

Deno.test('handler: OPTIONS responde CORS', async () => {
  const res = await createHandler()(
    new Request('http://localhost', { method: 'OPTIONS' }),
  );
  assertEquals(res.status, 200);
  assertEquals(res.headers.get('Access-Control-Allow-Methods'), 'POST, OPTIONS');
});

Deno.test('handler: sem Authorization -> 401', async () => {
  const res = await createHandler({ autenticador: AUTH_OK })(
    new Request('http://localhost', {
      method: 'POST',
      headers: { 'X-Tipo-Aparelho': 'glicosimetro' },
      body: new Uint8Array([1]),
    }),
  );
  assertEquals(res.status, 401);
});

Deno.test('handler: JWT inválido -> 401', async () => {
  const res = await createHandler({ autenticador: AUTH_FALHA })(
    reqComImagem({ 'X-Tipo-Aparelho': 'glicosimetro' }),
  );
  assertEquals(res.status, 401);
});

Deno.test('handler: tipo desconhecido -> 400', async () => {
  const res = await createHandler({ autenticador: AUTH_OK })(
    reqComImagem({ 'X-Tipo-Aparelho': 'termometro' }),
  );
  assertEquals(res.status, 400);
});

// A antiga "tipo conhecido mas ainda não implementado -> 422" (usava
// 'balanca' como exemplo) não existe mais como caso possível: todo tipo em
// TIPOS_CONHECIDOS tem extrator implementado agora (Passo 3). O caminho
// 422 `extrator_nao_implementado` continua existindo no código para um
// tipo futuro que seja adicionado a TIPOS_CONHECIDOS antes do extrator
// correspondente — só não há, hoje, nenhum valor de X-Tipo-Aparelho que
// exercite esse caminho.

Deno.test('handler: corpo vazio -> 400', async () => {
  const res = await createHandler({ autenticador: AUTH_OK })(
    new Request('http://localhost', {
      method: 'POST',
      headers: { Authorization: 'Bearer x', 'X-Tipo-Aparelho': 'glicosimetro' },
      body: new Uint8Array([]),
    }),
  );
  assertEquals(res.status, 400);
});

Deno.test('handler: leitura boa -> 200 com glicose_jejum', async () => {
  const res = await createHandler({
    autenticador: AUTH_OK,
    chamarGemini: geminiRespondendo(
      '{"legivel":true,"valor_mg_dl":117,"confianca":0.96,"possivel_foto_de_tela":false,"motivo":null}',
    ),
  })(reqComImagem({ 'X-Tipo-Aparelho': 'glicosimetro' }));

  assertEquals(res.status, 200);
  const body = await res.json();
  assertEquals(body.glicose_jejum, 117);
  assertEquals(body.confianca, 0.96);
  assertEquals(body.tipo_captura, 'glicosimetro');
});

Deno.test('handler: leitura duvidosa -> 422 leitura_ilegivel (pede outra foto)', async () => {
  const res = await createHandler({
    autenticador: AUTH_OK,
    chamarGemini: geminiRespondendo(
      '{"legivel":false,"valor_mg_dl":null,"confianca":0.2,"possivel_foto_de_tela":false,"motivo":"reflexo no visor"}',
    ),
  })(reqComImagem({ 'X-Tipo-Aparelho': 'glicosimetro' }));

  assertEquals(res.status, 422);
  const body = await res.json();
  assertEquals(body.error, 'leitura_ilegivel');
});

Deno.test('handler: número absurdo do modelo -> 422 (não grava dado errado)', async () => {
  const res = await createHandler({
    autenticador: AUTH_OK,
    chamarGemini: geminiRespondendo(
      '{"legivel":true,"valor_mg_dl":9999,"confianca":0.99,"possivel_foto_de_tela":false,"motivo":null}',
    ),
  })(reqComImagem({ 'X-Tipo-Aparelho': 'glicosimetro' }));

  assertEquals(res.status, 422);
});

Deno.test('handler: Gemini devolve texto sujo -> 422 (fallback de parsing)', async () => {
  const res = await createHandler({
    autenticador: AUTH_OK,
    chamarGemini: geminiRespondendo('não foi possível ler a imagem'),
  })(reqComImagem({ 'X-Tipo-Aparelho': 'glicosimetro' }));

  assertEquals(res.status, 422);
});

// ============================================================================
// (c.2) Handler HTTP — balanca (Passo 3)
// ============================================================================
Deno.test('handler: balança, leitura boa -> 200 com peso_kg', async () => {
  const res = await createHandler({
    autenticador: AUTH_OK,
    chamarGemini: geminiRespondendo(
      '{"legivel":true,"peso_kg":72.4,"confianca":0.9,"possivel_foto_de_tela":false,"motivo":null}',
    ),
  })(reqComImagem({ 'X-Tipo-Aparelho': 'balanca' }));

  assertEquals(res.status, 200);
  const body = await res.json();
  assertEquals(body.peso_kg, 72.4);
  assertEquals(body.tipo_captura, 'balanca');
});

Deno.test('handler: balança, leitura ilegível -> 422', async () => {
  const res = await createHandler({
    autenticador: AUTH_OK,
    chamarGemini: geminiRespondendo(
      '{"legivel":false,"peso_kg":null,"confianca":0.1,"possivel_foto_de_tela":false,"motivo":"visor apagado"}',
    ),
  })(reqComImagem({ 'X-Tipo-Aparelho': 'balanca' }));

  assertEquals(res.status, 422);
  const body = await res.json();
  assertEquals(body.error, 'leitura_ilegivel');
});

Deno.test('handler: balança usa o modelo LITE (roteamento por complexidade)', async () => {
  let urlChamada = '';
  const restaurar = stubFetch(((input: RequestInfo | URL) => {
    urlChamada = String(input);
    return Promise.resolve(
      new Response(
        JSON.stringify({
          candidates: [
            {
              content: {
                parts: [
                  {
                    text: '{"legivel":true,"peso_kg":70,"confianca":0.9,"possivel_foto_de_tela":false,"motivo":null}',
                  },
                ],
              },
            },
          ],
        }),
        { status: 200 },
      ),
    );
  }) as typeof fetch);

  try {
    Deno.env.set('GEMINI_API_KEY', 'fake-key');
    const res = await createHandler({ autenticador: AUTH_OK })(
      reqComImagem({ 'X-Tipo-Aparelho': 'balanca' }),
    );
    assertEquals(res.status, 200);
    assertStringIncludes(urlChamada, 'gemini-flash-lite-latest:generateContent');
  } finally {
    Deno.env.delete('GEMINI_API_KEY');
    restaurar();
  }
});

// ============================================================================
// (c.3) Handler HTTP — pressaoArterial (Passo 3)
// ============================================================================
Deno.test('handler: pressão, leitura boa -> 200 com sistólica/diastólica/fc_repouso', async () => {
  const res = await createHandler({
    autenticador: AUTH_OK,
    chamarGemini: geminiRespondendo(
      '{"legivel":true,"sistolica_mmhg":120,"diastolica_mmhg":80,"pulso_bpm":72,"confianca":0.9,"possivel_foto_de_tela":false,"motivo":null}',
    ),
  })(reqComImagem({ 'X-Tipo-Aparelho': 'pressaoArterial' }));

  assertEquals(res.status, 200);
  const body = await res.json();
  assertEquals(body.pressao_sistolica, 120);
  assertEquals(body.pressao_diastolica, 80);
  assertEquals(body.fc_repouso, 72);
  assertEquals(body.tipo_captura, 'pressaoArterial');
});

Deno.test('handler: pressão sem pulso legível -> 200 sem a chave fc_repouso (nunca null/zero inventado)', async () => {
  const res = await createHandler({
    autenticador: AUTH_OK,
    chamarGemini: geminiRespondendo(
      '{"legivel":true,"sistolica_mmhg":120,"diastolica_mmhg":80,"pulso_bpm":null,"confianca":0.9,"possivel_foto_de_tela":false,"motivo":null}',
    ),
  })(reqComImagem({ 'X-Tipo-Aparelho': 'pressaoArterial' }));

  assertEquals(res.status, 200);
  const body = await res.json();
  assertEquals('fc_repouso' in body, false);
});

Deno.test('handler: pressão, leitura ilegível -> 422', async () => {
  const res = await createHandler({
    autenticador: AUTH_OK,
    chamarGemini: geminiRespondendo(
      '{"legivel":false,"sistolica_mmhg":null,"diastolica_mmhg":null,"pulso_bpm":null,"confianca":0.1,"possivel_foto_de_tela":false,"motivo":"reflexo no visor"}',
    ),
  })(reqComImagem({ 'X-Tipo-Aparelho': 'pressaoArterial' }));

  assertEquals(res.status, 422);
});

// ============================================================================
// (c.4) Handler HTTP — rotulo (Passo 3)
// ============================================================================
Deno.test('handler: rótulo, leitura boa -> 200 com macros e ingredientes', async () => {
  const res = await createHandler({
    autenticador: AUTH_OK,
    chamarGemini: geminiRespondendo(
      '{"legivel":true,"porcao_descricao":"30 g","calorias_kcal":150,"proteinas_g":3,"carboidratos_g":20,"gorduras_g":6,"ingredientes_principais":["acucar","farinha de trigo"],"confianca":0.9,"possivel_foto_de_tela":false,"motivo":null}',
    ),
  })(reqComImagem({ 'X-Tipo-Aparelho': 'rotulo' }));

  assertEquals(res.status, 200);
  const body = await res.json();
  assertEquals(body.calorias_kcal, 150);
  assertEquals(body.ingredientes_principais, ['acucar', 'farinha de trigo']);
  assertEquals(body.tipo_captura, 'rotulo');
});

Deno.test('handler: rótulo, leitura ilegível -> 422', async () => {
  const res = await createHandler({
    autenticador: AUTH_OK,
    chamarGemini: geminiRespondendo(
      '{"legivel":false,"confianca":0.1,"possivel_foto_de_tela":false,"motivo":"nao e um rotulo nutricional","ingredientes_principais":[]}',
    ),
  })(reqComImagem({ 'X-Tipo-Aparelho': 'rotulo' }));

  assertEquals(res.status, 422);
});

Deno.test('handler: rótulo usa o modelo CORE (roteamento por complexidade)', async () => {
  let urlChamada = '';
  const restaurar = stubFetch(((input: RequestInfo | URL) => {
    urlChamada = String(input);
    return Promise.resolve(
      new Response(
        JSON.stringify({
          candidates: [
            {
              content: {
                parts: [{ text: '{"legivel":true,"calorias_kcal":100,"confianca":0.9,"possivel_foto_de_tela":false,"motivo":null}' }],
              },
            },
          ],
        }),
        { status: 200 },
      ),
    );
  }) as typeof fetch);

  try {
    Deno.env.set('GEMINI_API_KEY', 'fake-key');
    const res = await createHandler({ autenticador: AUTH_OK })(
      reqComImagem({ 'X-Tipo-Aparelho': 'rotulo' }),
    );
    assertEquals(res.status, 200);
    assertStringIncludes(urlChamada, 'gemini-flash-latest:generateContent');
  } finally {
    Deno.env.delete('GEMINI_API_KEY');
    restaurar();
  }
});

// ============================================================================
// (d) Handler HTTP — pratoRefeicao (Passo 2 do F10)
// ============================================================================
Deno.test('handler: prato reconhecido -> 200 com macros calculados pelo backend', async () => {
  const res = await createHandler({
    autenticador: AUTH_OK,
    catalogoAlimentos: CATALOGO_FALSO,
    chamarGemini: geminiRespondendo(
      '{"itens":[{"nome":"arroz","medida":"colher de sopa","quantidade":2,"confianca":0.9}],"possivel_foto_de_tela":false}',
    ),
  })(reqComImagem({ 'X-Tipo-Aparelho': 'pratoRefeicao' }));

  assertEquals(res.status, 200);
  const body = await res.json();
  assertEquals(body.tipo_captura, 'pratoRefeicao');
  assertEquals(body.itens.length, 1);
  assertEquals(body.itens[0].nome, 'Arroz, branco, cozido');
  assertEquals(body.itens[0].gramas_estimados, 50);
  assertEquals(body.itens[0].calorias, 64);
  assertEquals(body.totais.calorias, 64);
  assertEquals(body.itens_nao_reconhecidos.length, 0);
});

Deno.test('handler: prato com múltiplos itens soma totais corretamente', async () => {
  const res = await createHandler({
    autenticador: AUTH_OK,
    catalogoAlimentos: CATALOGO_FALSO,
    chamarGemini: geminiRespondendo(
      '{"itens":[' +
        '{"nome":"arroz","medida":"colher de sopa","quantidade":2,"confianca":0.9},' +
        '{"nome":"feijao","medida":"concha média","quantidade":1,"confianca":0.85}' +
        '],"possivel_foto_de_tela":false}',
    ),
  })(reqComImagem({ 'X-Tipo-Aparelho': 'pratoRefeicao' }));

  assertEquals(res.status, 200);
  const body = await res.json();
  assertEquals(body.itens.length, 2);
  assertEquals(body.totais.calorias, 64 + 61);
});

// RELATÓRIO 20260901_0002 — reproduz o achado do teste físico ("foto de
// café com leite retorna quantidade 0") pelo pipeline HTTP completo: o
// Gemini identificou alimento E medida, mas não conseguiu decidir "quantas
// xícaras" — item precisa travar pra resolução manual, nunca virar "0 kcal"
// silenciosamente, e não pode impedir o resto do prato de ser registrado.
Deno.test('handler: foto com quantidade 0 (ex. "café com leite") trava o item pra resolução manual, resto do prato segue normal', async () => {
  const res = await createHandler({
    autenticador: AUTH_OK,
    catalogoAlimentos: CATALOGO_FALSO,
    chamarGemini: geminiRespondendo(
      '{"itens":[' +
        '{"nome":"arroz","medida":"colher de sopa","quantidade":2,"confianca":0.9},' +
        '{"nome":"feijao","medida":"concha média","quantidade":0,"confianca":0.6}' +
        '],"possivel_foto_de_tela":false}',
    ),
  })(reqComImagem({ 'X-Tipo-Aparelho': 'pratoRefeicao' }));

  assertEquals(res.status, 200);
  const body = await res.json();
  // Arroz (quantidade válida) segue normal.
  assertEquals(body.itens.length, 1);
  assertEquals(body.itens[0].nome, 'Arroz, branco, cozido');
  assertEquals(body.totais.calorias, 64); // só o arroz — feijão não contamina
  // Feijão (quantidade 0) fica não resolvido, enriquecido pra resolução manual.
  assertEquals(body.itens_nao_reconhecidos.length, 1);
  const naoReconhecido = body.itens_nao_reconhecidos[0];
  assertEquals(naoReconhecido.motivo, 'quantidade_nao_informada');
  assertEquals(naoReconhecido.alimento_casado, 'Feijão, carioca, cozido');
  assertEquals(naoReconhecido.medidas_disponiveis?.length, 1);
});

// Busca semântica falsa: injetável tanto para "nenhum match" (fica em
// itens_nao_reconhecidos mesmo depois de tentar) quanto para "achou X"
// (resolve o item). `chamarEmbedding` falso nunca toca a rede — devolve um
// vetor fixo, o conteúdo não importa porque quem decide o casamento é
// `buscaSemantica.buscar`, também falso.
function chamarEmbeddingFalso(): ChamadorEmbedding {
  return () => Promise.resolve(new Array(768).fill(0.01));
}

const BUSCA_SEMANTICA_SEM_MATCH: BuscaSemanticaLike = {
  buscar: () => Promise.resolve([]),
};

function buscaSemanticaEncontrando(id: string, similarity: number): BuscaSemanticaLike {
  return { buscar: () => Promise.resolve([{ id, similarity }]) };
}

Deno.test('handler: alimento fora do catálogo (léxico E semântico) não derruba a requisição — vai para itens_nao_reconhecidos', async () => {
  const res = await createHandler({
    autenticador: AUTH_OK,
    catalogoAlimentos: CATALOGO_FALSO,
    chamarGemini: geminiRespondendo(
      '{"itens":[{"nome":"lasanha","medida":"fatia","quantidade":1,"confianca":0.7}],"possivel_foto_de_tela":false}',
    ),
    chamarEmbedding: chamarEmbeddingFalso(),
    buscaSemantica: BUSCA_SEMANTICA_SEM_MATCH,
  })(reqComImagem({ 'X-Tipo-Aparelho': 'pratoRefeicao' }));

  assertEquals(res.status, 200); // A.6: não é erro, o usuário decide depois (Passo 3)
  const body = await res.json();
  assertEquals(body.itens.length, 0);
  assertEquals(body.itens_nao_reconhecidos.length, 1);
  assertEquals(body.itens_nao_reconhecidos[0].motivo, 'alimento_nao_encontrado');
});

Deno.test('handler: casamento léxico falha mas busca semântica acha o alimento — item é calculado normalmente', async () => {
  const res = await createHandler({
    autenticador: AUTH_OK,
    catalogoAlimentos: CATALOGO_FALSO,
    chamarGemini: geminiRespondendo(
      '{"itens":[{"nome":"bifinho","medida":"colher de sopa","quantidade":2,"confianca":0.7}],"possivel_foto_de_tela":false}',
    ),
    chamarEmbedding: chamarEmbeddingFalso(),
    // "bifinho" não bate com nada de CATALOGO_TESTE por alias/substring —
    // só a busca semântica (falsa aqui) resolve, apontando pro arroz-id
    // (escolha arbitrária de teste; o que importa é provar o fluxo).
    buscaSemantica: buscaSemanticaEncontrando('arroz-id', 0.81),
  })(reqComImagem({ 'X-Tipo-Aparelho': 'pratoRefeicao' }));

  assertEquals(res.status, 200);
  const body = await res.json();
  assertEquals(body.itens.length, 1);
  assertEquals(body.itens_nao_reconhecidos.length, 0);
  const item = body.itens[0];
  assertEquals(item.nome, 'Arroz, branco, cozido');
  assertEquals(item.nome_identificado, 'bifinho');
  assertEquals(item.origem_casamento, 'semantico');
  assertEquals(item.similaridade, 0.81);
  // Mesma regra de três de sempre: 2 colheres de sopa = 50g de arroz.
  assertEquals(item.gramas_estimados, 50);
  assertEquals(item.calorias, 64);
  assertEquals(body.totais.calorias, 64);
});

Deno.test('handler: busca semântica acha o alimento mas a medida não casa -> fica em itens_nao_reconhecidos, não entra calculado (N27)', async () => {
  const res = await createHandler({
    autenticador: AUTH_OK,
    catalogoAlimentos: CATALOGO_FALSO,
    chamarGemini: geminiRespondendo(
      // "xícara" não está cadastrada nas medidas do feijão em CATALOGO_TESTE.
      // RELATÓRIO 20260830_0001 (N27, Regra 23): antes desta correção
      // (F46, "FIX 31/jul") isso caía no fallback pra "concha média" e o
      // item entrava calculado, como se o usuário tivesse confirmado
      // aquele peso. Agora fica não resolvido, visível pro usuário.
      '{"itens":[{"nome":"feijaozinho","medida":"xícara","quantidade":1,"confianca":0.7}],"possivel_foto_de_tela":false}',
    ),
    chamarEmbedding: chamarEmbeddingFalso(),
    buscaSemantica: buscaSemanticaEncontrando('feijao-id', 0.77),
  })(reqComImagem({ 'X-Tipo-Aparelho': 'pratoRefeicao' }));

  assertEquals(res.status, 200);
  const body = await res.json();
  assertEquals(body.itens.length, 0);
  assertEquals(body.itens_nao_reconhecidos.length, 1);
  const naoReconhecido = body.itens_nao_reconhecidos[0];
  assertEquals(naoReconhecido.motivo, 'medida_nao_encontrada');
  // Texto ORIGINAL pedido, preservado para exibição.
  assertEquals(naoReconhecido.medida, 'xícara');
  // O alimento JÁ foi achado (busca semântica) — contrato leva o
  // suficiente pro Flutter resolver manualmente sem novo round-trip.
  assertEquals(naoReconhecido.alimento_casado, 'Feijão, carioca, cozido');
  assertEquals(naoReconhecido.medidas_disponiveis?.length, 1);
  assertEquals(naoReconhecido.medidas_disponiveis?.[0].medida, 'concha média');
  assertEquals(naoReconhecido.medidas_disponiveis?.[0].gramas, 80);
  // Item não resolvido não contamina o total da refeição.
  assertEquals(body.totais.calorias, 0);
});

Deno.test('handler: tudo casa por alias — busca semântica nunca é chamada (caminho comum fica barato)', async () => {
  let chamouEmbedding = false;
  let chamouBusca = false;

  const res = await createHandler({
    autenticador: AUTH_OK,
    catalogoAlimentos: CATALOGO_FALSO,
    chamarGemini: geminiRespondendo(
      '{"itens":[{"nome":"arroz","medida":"colher de sopa","quantidade":2,"confianca":0.9}],"possivel_foto_de_tela":false}',
    ),
    chamarEmbedding: () => {
      chamouEmbedding = true;
      return Promise.resolve(new Array(768).fill(0));
    },
    buscaSemantica: {
      buscar: () => {
        chamouBusca = true;
        return Promise.resolve([]);
      },
    },
  })(reqComImagem({ 'X-Tipo-Aparelho': 'pratoRefeicao' }));

  assertEquals(res.status, 200);
  assertEquals(chamouEmbedding, false);
  assertEquals(chamouBusca, false);
});

Deno.test('handler: prato vazio (Gemini não identificou nada) -> 200 com listas vazias', async () => {
  const res = await createHandler({
    autenticador: AUTH_OK,
    catalogoAlimentos: CATALOGO_FALSO,
    chamarGemini: geminiRespondendo('{"itens":[],"possivel_foto_de_tela":false}'),
  })(reqComImagem({ 'X-Tipo-Aparelho': 'pratoRefeicao' }));

  assertEquals(res.status, 200);
  const body = await res.json();
  assertEquals(body.itens.length, 0);
  assertEquals(body.totais.calorias, 0);
});

Deno.test('handler: Gemini nunca recebe/usa o catálogo — prompt não muda por alimento', async () => {
  // Guarda de regressão para A.2: o chamador do Gemini não recebe o catálogo
  // como parâmetro em nenhum lugar da assinatura ChamadorGemini — só
  // base64/mimeType/systemPrompt/userText. Este teste falha de compilação
  // (não de asserção) se algum dia alguém tentar passar o catálogo para lá.
  let prompts = 0;
  const res = await createHandler({
    autenticador: AUTH_OK,
    catalogoAlimentos: CATALOGO_FALSO,
    chamarGemini: (params) => {
      prompts += 1;
      // O prompt de prato PROÍBE calorias/gramas — checagem de regressão de
      // que o servidor está usando o prompt certo para este tipo.
      if (!params.systemPrompt.toLowerCase().includes('forbidden')) {
        throw new Error('prompt de prato deveria proibir cálculo nutricional');
      }
      return Promise.resolve('{"itens":[],"possivel_foto_de_tela":false}');
    },
  })(reqComImagem({ 'X-Tipo-Aparelho': 'pratoRefeicao' }));

  assertEquals(res.status, 200);
  assertEquals(prompts, 1);
});

// ============================================================================
// (d.2) Handler HTTP — Registro de Refeição por TEXTO e ÁUDIO (RELATÓRIO
// 20260824_0003, Documento Mestre — 4 métodos de captura). Mesmo cálculo/
// casamento de `pratoRefeicao` (não reduplicado) — só a entrada muda.
// ============================================================================

Deno.test('handler: prato por TEXTO reconhecido -> 200 com macros calculados pelo backend', async () => {
  const res = await createHandler({
    autenticador: AUTH_OK,
    catalogoAlimentos: CATALOGO_FALSO,
    chamarGemini: geminiRespondendo(
      '{"itens":[{"nome":"arroz","medida":"colher de sopa","quantidade":2,"confianca":0.9}]}',
    ),
  })(reqComTexto({ 'X-Tipo-Aparelho': 'pratoRefeicaoTexto' }, 'arroz 2 colheres'));

  assertEquals(res.status, 200);
  const body = await res.json();
  assertEquals(body.tipo_captura, 'pratoRefeicaoTexto');
  assertEquals(body.itens.length, 1);
  assertEquals(body.itens[0].nome, 'Arroz, branco, cozido');
  assertEquals(body.itens[0].calorias, 64);
});

// RELATÓRIO 20260831_0001 — reproduz o formato REAL que o Gemini devolve
// pra "300 gramas de X" (confirmado chamando a API de verdade nesta
// investigação: `medida: "gramas"`, `quantidade: 300`) através do pipeline
// HTTP completo, não só das funções puras — garante que o bug não
// reaparece em nenhuma camada entre o parsing e a resposta.
Deno.test('handler: "300 gramas de arroz" (unidade bruta) dá exatamente 3x os macros por 100g, não um múltiplo arbitrário', async () => {
  const res = await createHandler({
    autenticador: AUTH_OK,
    catalogoAlimentos: CATALOGO_FALSO,
    chamarGemini: geminiRespondendo(
      '{"itens":[{"nome":"arroz","medida":"gramas","quantidade":300,"confianca":1.0}]}',
    ),
  })(reqComTexto({ 'X-Tipo-Aparelho': 'pratoRefeicaoTexto' }, '300 gramas de arroz'));

  assertEquals(res.status, 200);
  const body = await res.json();
  assertEquals(body.itens_nao_reconhecidos.length, 0);
  assertEquals(body.itens.length, 1);
  assertEquals(body.itens[0].gramas_estimados, 300);
  assertEquals(body.itens[0].calorias, 384); // 128 kcal/100g * 300g, nunca 128*3*algo
  assertEquals(body.totais.calorias, 384);
});

Deno.test('handler: prato por TEXTO com corpo vazio -> 400', async () => {
  const res = await createHandler({ autenticador: AUTH_OK, catalogoAlimentos: CATALOGO_FALSO })(
    reqComTexto({ 'X-Tipo-Aparelho': 'pratoRefeicaoTexto' }, '   '),
  );
  assertEquals(res.status, 400);
});

Deno.test('handler: prato por TEXTO nunca manda inlineData pro Gemini (sem imagem/áudio)', async () => {
  let recebeuBase64 = false;
  const res = await createHandler({
    autenticador: AUTH_OK,
    catalogoAlimentos: CATALOGO_FALSO,
    chamarGemini: (params) => {
      recebeuBase64 = params.base64 !== undefined;
      assertStringIncludes(params.userText, 'arroz e feijão');
      return Promise.resolve('{"itens":[]}');
    },
  })(reqComTexto({ 'X-Tipo-Aparelho': 'pratoRefeicaoTexto' }, 'arroz e feijão'));

  assertEquals(res.status, 200);
  assertEquals(recebeuBase64, false);
});

Deno.test('handler: prato por TEXTO usa o modelo LITE (nível de complexidade)', async () => {
  let urlChamada = '';
  const restaurar = stubFetch(((input: RequestInfo | URL) => {
    urlChamada = String(input);
    return Promise.resolve(
      new Response(JSON.stringify({ candidates: [{ content: { parts: [{ text: '{"itens":[]}' }] } }] }), { status: 200 }),
    );
  }) as typeof fetch);

  try {
    Deno.env.set('GEMINI_API_KEY', 'fake-key');
    const res = await createHandler({ autenticador: AUTH_OK, catalogoAlimentos: CATALOGO_FALSO })(
      reqComTexto({ 'X-Tipo-Aparelho': 'pratoRefeicaoTexto' }, 'arroz'),
    );
    assertEquals(res.status, 200);
    assertStringIncludes(urlChamada, 'gemini-flash-lite-latest:generateContent');
  } finally {
    Deno.env.delete('GEMINI_API_KEY');
    restaurar();
  }
});

Deno.test('handler: prato por ÁUDIO reconhecido -> 200, áudio manda inlineData (nunca gravado)', async () => {
  let mimeRecebido: string | undefined;
  const res = await createHandler({
    autenticador: AUTH_OK,
    catalogoAlimentos: CATALOGO_FALSO,
    chamarGemini: (params) => {
      mimeRecebido = params.mimeType;
      return Promise.resolve(
        '{"itens":[{"nome":"arroz","medida":"colher de sopa","quantidade":2,"confianca":0.9}]}',
      );
    },
  })(reqComImagem({ 'X-Tipo-Aparelho': 'pratoRefeicaoAudio', 'X-Image-Mime': 'audio/mp4' }));

  assertEquals(res.status, 200);
  const body = await res.json();
  assertEquals(body.tipo_captura, 'pratoRefeicaoAudio');
  assertEquals(body.itens[0].calorias, 64);
  assertEquals(mimeRecebido, 'audio/mp4');
});

Deno.test('resolverModeloParaTipo: registro de refeição por texto/áudio usa o nível LITE', () => {
  assertEquals(resolverModeloParaTipo('pratoRefeicaoTexto'), 'gemini-flash-lite-latest');
  assertEquals(resolverModeloParaTipo('pratoRefeicaoAudio'), 'gemini-flash-lite-latest');
});

// ============================================================================
// (e) Regressão do bug de 22/jul/2026 — 404 "model not found" (ver
// RELATÓRIO DE FIM DE TAREFA). criarChamadorGeminiReal é a única função que
// monta a URL de verdade contra a API do Gemini; stuba `fetch` global para
// confirmar (1) que o nome do modelo passado entra na URL — nunca um valor
// fixo esquecido em outro lugar do arquivo — e (2) que um 404 vem com o
// nome do modelo na mensagem de erro, para o próximo bug desse tipo aparecer
// já com a causa no log, sem precisar caçar no corpo da resposta.
// ============================================================================
function stubFetch(handler: typeof fetch): () => void {
  const original = globalThis.fetch;
  globalThis.fetch = handler;
  return () => {
    globalThis.fetch = original;
  };
}

// RELATÓRIO 20260902_0001 (mitigação de latência) — stub que nunca resolve
// sozinho, só reage ao `AbortSignal` que o próprio código de produção
// manda (`signal: abortController.signal`) — mesmo comportamento do
// `fetch` real quando abortado (rejeita com `DOMException` "AbortError").
// Simula fielmente "o Gemini não respondeu a tempo": o teste injeta um
// `timeoutPorTentativaMs` de poucos milissegundos (via `opcoes`), então o
// próprio `setTimeout` do código de produção dispara o abort sozinho,
// rápido — nenhum teste espera os 22,5s reais.
function stubFetchQueSoResolveComAbort(): { handler: typeof fetch; chamadas: { signal?: AbortSignal }[] } {
  const chamadas: { signal?: AbortSignal }[] = [];
  const handler = ((_input: RequestInfo | URL, init?: RequestInit) => {
    chamadas.push({ signal: init?.signal ?? undefined });
    return new Promise<Response>((_resolve, reject) => {
      init?.signal?.addEventListener('abort', () => {
        reject(new DOMException('The operation was aborted.', 'AbortError'));
      });
    });
  }) as typeof fetch;
  return { handler, chamadas };
}

Deno.test('criarChamadorGeminiReal: usa o modelo recebido por parâmetro na URL (nunca hardcoded)', async () => {
  let urlChamada = '';
  const restaurar = stubFetch(((input: RequestInfo | URL) => {
    urlChamada = String(input);
    return Promise.resolve(
      new Response(
        JSON.stringify({ candidates: [{ content: { parts: [{ text: '{}' }] } }] }),
        { status: 200 },
      ),
    );
  }) as typeof fetch);

  try {
    const chamar = criarChamadorGeminiReal('fake-key', 'gemini-1.5-flash');
    await chamar({ base64: 'YQ==', mimeType: 'image/jpeg', systemPrompt: 'x', userText: 'y' });
    assertStringIncludes(urlChamada, '/models/gemini-1.5-flash:generateContent');
  } finally {
    restaurar();
  }
});

Deno.test('criarChamadorGeminiReal: 404 do Gemini vira ErroHttp 502 com o nome do modelo na mensagem', async () => {
  const restaurar = stubFetch((() =>
    Promise.resolve(
      new Response(
        '{"error":{"code":404,"message":"models/gemini-pro-vision is not found"}}',
        { status: 404 },
      ),
    )) as typeof fetch);

  try {
    const chamar = criarChamadorGeminiReal('fake-key', 'gemini-pro-vision');
    let erro: unknown;
    try {
      await chamar({ base64: 'YQ==', mimeType: 'image/jpeg', systemPrompt: 'x', userText: 'y' });
    } catch (e) {
      erro = e;
    }
    assertEquals(erro instanceof Error, true);
    assertStringIncludes((erro as Error).message, 'gemini-pro-vision');
    assertStringIncludes((erro as Error).message, '404');
  } finally {
    restaurar();
  }
});

// RELATÓRIO 20260824_0001 — achado real em device: 503 "high demand" do
// Gemini (modelo CORE) virava 502 definitivo na hora, sem nenhuma
// tentativa nova — mesmo erro transitório batido pela curadoria em massa
// do catálogo na véspera (RELATÓRIO 20260823_0004).
Deno.test('criarChamadorGeminiReal: 503 transitório retenta e devolve sucesso na 2ª tentativa', async () => {
  let chamadas = 0;
  const restaurar = stubFetch((() => {
    chamadas++;
    if (chamadas === 1) {
      return Promise.resolve(
        new Response('{"error":{"code":503,"message":"high demand"}}', { status: 503 }),
      );
    }
    return Promise.resolve(
      new Response(
        JSON.stringify({ candidates: [{ content: { parts: [{ text: '{"ok":true}' }] } }] }),
        { status: 200 },
      ),
    );
  }) as typeof fetch);

  try {
    const chamar = criarChamadorGeminiReal('fake-key', 'gemini-flash-latest');
    const texto = await chamar({ base64: 'YQ==', mimeType: 'image/jpeg', systemPrompt: 'x', userText: 'y' });
    assertEquals(texto, '{"ok":true}');
    assertEquals(chamadas, 2);
  } finally {
    restaurar();
  }
});

// RELATÓRIO 20260824_0002 — CORREÇÃO DA CORREÇÃO: 429 é cota
// (`RESOURCE_EXHAUSTED`, geralmente diária no free tier — confirmado
// contra a chave real do projeto nesta tarefa), NUNCA instabilidade
// transitória. Retentar em segundos não ajuda uma cota diária — só
// desperdiça tempo e cota. Comportamento correto: falha na 1ª tentativa,
// sem sleep nenhum (ao contrário do 503, que continua retentando).
Deno.test('criarChamadorGeminiReal: 429 (cota) falha na 1ª tentativa, sem retry', async () => {
  let chamadas = 0;
  const restaurar = stubFetch((() => {
    chamadas++;
    return Promise.resolve(
      new Response(
        '{"error":{"code":429,"status":"RESOURCE_EXHAUSTED","message":"quota exceeded"}}',
        { status: 429 },
      ),
    );
  }) as typeof fetch);

  try {
    const chamar = criarChamadorGeminiReal('fake-key', 'gemini-flash-latest');
    let erro: unknown;
    try {
      await chamar({ base64: 'YQ==', mimeType: 'image/jpeg', systemPrompt: 'x', userText: 'y' });
    } catch (e) {
      erro = e;
    }
    assertEquals(erro instanceof Error, true);
    assertStringIncludes((erro as Error).message, '429');
    assertEquals((erro as ErroHttp).status, 429);
    assertEquals(chamadas, 1); // nenhum retry — cota não se resolve em segundos
  } finally {
    restaurar();
  }
});

// RELATÓRIO 20260902_0001 — mitigação de latência: timeout por TENTATIVA
// (`AbortController`), não mais um `fetch` sem limite próprio nenhum. Ver
// achado real em 20260901_0003 (Gemini variando de ~2s a 43s+ na mesma
// chamada, mesmo dia).
Deno.test('criarChamadorGeminiReal: timeout por tentativa aborta e retenta, sucede na 2ª', async () => {
  const { handler, chamadas } = stubFetchQueSoResolveComAbort();
  let vezes = 0;
  const restaurar = stubFetch(((input: RequestInfo | URL, init?: RequestInit) => {
    vezes++;
    if (vezes === 1) return handler(input, init); // 1ª tentativa: trava até abortar
    return Promise.resolve(
      new Response(
        JSON.stringify({ candidates: [{ content: { parts: [{ text: '{"ok":true}' }] } }] }),
        { status: 200 },
      ),
    );
  }) as typeof fetch);

  try {
    const chamar = criarChamadorGeminiReal('fake-key', 'gemini-flash-latest', {
      timeoutPorTentativaMs: 5, // não espera os 22,5s reais — só prova o mecanismo
      backoffBaseMs: 1, // idem pro backoff entre tentativas
    });
    const texto = await chamar({ base64: 'YQ==', mimeType: 'image/jpeg', systemPrompt: 'x', userText: 'y' });
    assertEquals(texto, '{"ok":true}');
    assertEquals(vezes, 2); // 1ª abortou, 2ª sucedeu
    assertEquals(chamadas.length, 1); // só a 1ª passou pelo stub que trava
  } finally {
    restaurar();
  }
});

Deno.test('criarChamadorGeminiReal: timeout em TODAS as tentativas vira ErroHttp 504 (não 502)', async () => {
  const { handler } = stubFetchQueSoResolveComAbort();
  const restaurar = stubFetch(handler);

  try {
    const chamar = criarChamadorGeminiReal('fake-key', 'gemini-flash-latest', {
      maxTentativas: 2, // não precisa das 3 reais pra provar o comportamento
      timeoutPorTentativaMs: 5,
      backoffBaseMs: 1,
    });
    let erro: unknown;
    try {
      await chamar({ base64: 'YQ==', mimeType: 'image/jpeg', systemPrompt: 'x', userText: 'y' });
    } catch (e) {
      erro = e;
    }
    assertEquals(erro instanceof ErroHttp, true);
    // 504 (Gateway Timeout), não 502 — o cliente Flutter (RELATÓRIO
    // 20260901_0003) só trata 503/504 como "servidor ocupado"; um timeout
    // de verdade precisa desse status pra não virar "erro no servidor"
    // genérico.
    assertEquals((erro as ErroHttp).status, 504);
    assertStringIncludes((erro as Error).message, 'não respondeu em 5ms');
  } finally {
    restaurar();
  }
});

Deno.test('criarChamadorEmbeddingReal: timeout vira ErroHttp 504 (não trava esperando pra sempre)', async () => {
  const { handler } = stubFetchQueSoResolveComAbort();
  const restaurar = stubFetch(handler);

  try {
    const chamar = criarChamadorEmbeddingReal('fake-key', 5); // timeoutMs=5, não os 15s reais
    let erro: unknown;
    try {
      await chamar('arroz');
    } catch (e) {
      erro = e;
    }
    assertEquals(erro instanceof ErroHttp, true);
    assertEquals((erro as ErroHttp).status, 504);
    assertStringIncludes((erro as Error).message, 'não respondeu em 5ms');
  } finally {
    restaurar();
  }
});

Deno.test('criarChamadorGeminiComFallback: cota no modelo primário cai pro fallback e devolve sucesso', async () => {
  const modelosChamados: string[] = [];
  const restaurar = stubFetch(((input: RequestInfo | URL) => {
    const url = String(input);
    if (url.includes('/models/gemini-flash-latest:')) {
      modelosChamados.push('gemini-flash-latest');
      return Promise.resolve(
        new Response('{"error":{"code":429,"status":"RESOURCE_EXHAUSTED"}}', { status: 429 }),
      );
    }
    modelosChamados.push('gemini-flash-lite-latest');
    return Promise.resolve(
      new Response(
        JSON.stringify({ candidates: [{ content: { parts: [{ text: '{"do_fallback":true}' }] } }] }),
        { status: 200 },
      ),
    );
  }) as typeof fetch);

  try {
    const chamar = criarChamadorGeminiComFallback('fake-key', 'gemini-flash-latest', 'gemini-flash-lite-latest');
    const texto = await chamar({ base64: 'YQ==', mimeType: 'image/jpeg', systemPrompt: 'x', userText: 'y' });
    assertEquals(texto, '{"do_fallback":true}');
    assertEquals(modelosChamados, ['gemini-flash-latest', 'gemini-flash-lite-latest']);
  } finally {
    restaurar();
  }
});

Deno.test('criarChamadorGeminiComFallback: sem fallback configurado (null), cota propaga direto', async () => {
  let chamadas = 0;
  const restaurar = stubFetch((() => {
    chamadas++;
    return Promise.resolve(
      new Response('{"error":{"code":429,"status":"RESOURCE_EXHAUSTED"}}', { status: 429 }),
    );
  }) as typeof fetch);

  try {
    const chamar = criarChamadorGeminiComFallback('fake-key', 'gemini-flash-lite-latest', null);
    let erro: unknown;
    try {
      await chamar({ base64: 'YQ==', mimeType: 'image/jpeg', systemPrompt: 'x', userText: 'y' });
    } catch (e) {
      erro = e;
    }
    assertEquals((erro as ErroHttp).status, 429);
    assertEquals(chamadas, 1);
  } finally {
    restaurar();
  }
});

// RELATÓRIO 20260825_0003 — substitui o teste antigo ("5xx esgotado nunca
// tenta o fallback"): achado real em device (foto ainda dava
// TimeoutException mesmo com os fixes de 20260824) mostrou que restringir
// o fallback só a cota deixava o CORE bater as 3 tentativas inteiras
// contra si mesmo (cada uma uma chamada de visão inteira) antes de
// desistir — tempo demais, e cota demais no free tier (20/dia). Agora
// QUALQUER falha do primário tenta o fallback, se configurado — e o
// primário ganha só 1 tentativa quando existe fallback (não retenta
// contra si mesmo, poupa cota e tempo).
Deno.test('criarChamadorGeminiComFallback: 5xx esgotado no primário cai pro fallback com sucesso (mesmo espírito da cota)', async () => {
  const modelosChamados: string[] = [];
  const restaurar = stubFetch(((input: RequestInfo | URL) => {
    const url = String(input);
    if (url.includes('/models/gemini-flash-latest:')) {
      modelosChamados.push('gemini-flash-latest');
      return Promise.resolve(new Response('{"error":{"code":503}}', { status: 503 }));
    }
    modelosChamados.push('gemini-flash-lite-latest');
    return Promise.resolve(
      new Response(
        JSON.stringify({ candidates: [{ content: { parts: [{ text: '{"do_fallback":true}' }] } }] }),
        { status: 200 },
      ),
    );
  }) as typeof fetch);

  try {
    const chamar = criarChamadorGeminiComFallback('fake-key', 'gemini-flash-latest', 'gemini-flash-lite-latest');
    const texto = await chamar({ base64: 'YQ==', mimeType: 'image/jpeg', systemPrompt: 'x', userText: 'y' });
    assertEquals(texto, '{"do_fallback":true}');
    // Só 1 chamada no primário (não retenta contra si mesmo quando existe
    // fallback — poupa cota do modelo restrito) + 1 no fallback.
    assertEquals(modelosChamados, ['gemini-flash-latest', 'gemini-flash-lite-latest']);
  } finally {
    restaurar();
  }
});

Deno.test('criarChamadorGeminiComFallback: primário E fallback falham (5xx) -> propaga o erro do fallback', async () => {
  let chamadasPrimario = 0;
  let chamadasFallback = 0;
  const restaurar = stubFetch(((input: RequestInfo | URL) => {
    const url = String(input);
    if (url.includes('/models/gemini-flash-latest:')) {
      chamadasPrimario++;
      return Promise.resolve(new Response('{"error":{"code":503}}', { status: 503 }));
    }
    chamadasFallback++;
    return Promise.resolve(new Response('{"error":{"code":503}}', { status: 503 }));
  }) as typeof fetch);

  try {
    const chamar = criarChamadorGeminiComFallback('fake-key', 'gemini-flash-latest', 'gemini-flash-lite-latest');
    let erro: unknown;
    try {
      await chamar({ base64: 'YQ==', mimeType: 'image/jpeg', systemPrompt: 'x', userText: 'y' });
    } catch (e) {
      erro = e;
    }
    assertEquals((erro as ErroHttp).status, 502);
    assertEquals(chamadasPrimario, 1); // não retenta o primário — já tinha fallback
    // Fallback é o "último recurso" — mantém o orçamento cheio de retry
    // (MAX_TENTATIVAS_VISAO) já que não sobra mais ninguém pra tentar.
    assertEquals(chamadasFallback, 3);
  } finally {
    restaurar();
  }
});

Deno.test('criarChamadorGeminiComFallback: sem fallback (null), 5xx retenta o orçamento cheio (último recurso)', async () => {
  let chamadas = 0;
  const restaurar = stubFetch((() => {
    chamadas++;
    return Promise.resolve(new Response('{"error":{"code":503}}', { status: 503 }));
  }) as typeof fetch);

  try {
    const chamar = criarChamadorGeminiComFallback('fake-key', 'gemini-flash-lite-latest', null);
    let erro: unknown;
    try {
      await chamar({ base64: 'YQ==', mimeType: 'image/jpeg', systemPrompt: 'x', userText: 'y' });
    } catch (e) {
      erro = e;
    }
    assertEquals((erro as ErroHttp).status, 502);
    // Sem fallback pra cair, o próprio primário é o "último recurso" —
    // mantém o orçamento cheio de retry, não só 1 tentativa.
    assertEquals(chamadas, 3);
  } finally {
    restaurar();
  }
});

// N45 (decisão 93, R44) — HTTP 402 do Gemini: saldo pré-pago esgotado ou
// pagamento pendente. O saldo é da CONTA DE FATURAMENTO: CORE e LITE falham
// igual. Logo: 1 única tentativa, nunca fallback de modelo, erro próprio.
const RESPOSTA_402 =
  '{"error":{"code":402,"status":"PAYMENT_REQUIRED","message":"prepayment credits depleted"}}';

Deno.test('N45 criarChamadorGeminiReal: 402 falha na 1ª tentativa, sem retry, com erro próprio (não 429/502)', async () => {
  let chamadas = 0;
  const restaurar = stubFetch((() => {
    chamadas++;
    return Promise.resolve(new Response(RESPOSTA_402, { status: 402 }));
  }) as typeof fetch);

  try {
    const chamar = criarChamadorGeminiReal('fake-key', 'gemini-flash-latest');
    let erro: unknown;
    try {
      await chamar({ base64: 'YQ==', mimeType: 'image/jpeg', systemPrompt: 'x', userText: 'y' });
    } catch (e) {
      erro = e;
    }
    assertEquals(erro instanceof ErroSaldoGemini, true);
    assertEquals((erro as ErroHttp).status, 402);
    assertStringIncludes((erro as Error).message, '402');
    assertEquals(chamadas, 1); // nenhum retry — saldo não volta em segundos
  } finally {
    restaurar();
  }
});

Deno.test('N45 criarChamadorGeminiComFallback: 402 no primário NÃO cai pro LITE (1 chamada só, modelo primário)', async () => {
  const modelosChamados: string[] = [];
  const restaurar = stubFetch(((url: string | URL | Request) => {
    modelosChamados.push(String(url).match(/models\/([^:]+):/)?.[1] ?? '?');
    return Promise.resolve(new Response(RESPOSTA_402, { status: 402 }));
  }) as typeof fetch);

  try {
    const chamar = criarChamadorGeminiComFallback('fake-key', 'gemini-flash-latest', 'gemini-flash-lite-latest');
    let erro: unknown;
    try {
      await chamar({ base64: 'YQ==', mimeType: 'image/jpeg', systemPrompt: 'x', userText: 'y' });
    } catch (e) {
      erro = e;
    }
    assertEquals(erro instanceof ErroSaldoGemini, true);
    assertEquals((erro as ErroHttp).status, 402);
    assertEquals(modelosChamados, ['gemini-flash-latest']); // LITE nunca chamado
  } finally {
    restaurar();
  }
});

Deno.test('N45 criarChamadorGeminiComFallback: sem fallback configurado, 402 também é 1 tentativa só', async () => {
  let chamadas = 0;
  const restaurar = stubFetch((() => {
    chamadas++;
    return Promise.resolve(new Response(RESPOSTA_402, { status: 402 }));
  }) as typeof fetch);

  try {
    const chamar = criarChamadorGeminiComFallback('fake-key', 'gemini-flash-lite-latest', null);
    let erro: unknown;
    try {
      await chamar({ base64: 'YQ==', mimeType: 'image/jpeg', systemPrompt: 'x', userText: 'y' });
    } catch (e) {
      erro = e;
    }
    assertEquals((erro as ErroHttp).status, 402);
    assertEquals(chamadas, 1); // com 3 tentativas disponíveis, ainda assim só 1
  } finally {
    restaurar();
  }
});

Deno.test('N45 criarChamadorEmbeddingReal: 402 vira erro próprio de saldo', async () => {
  const restaurar = stubFetch((() => Promise.resolve(new Response(RESPOSTA_402, { status: 402 }))) as typeof fetch);
  try {
    let erro: unknown;
    try {
      await criarChamadorEmbeddingReal('fake-key')('arroz');
    } catch (e) {
      erro = e;
    }
    assertEquals(erro instanceof ErroSaldoGemini, true);
    assertEquals((erro as ErroHttp).status, 402);
  } finally {
    restaurar();
  }
});

Deno.test('N45 handler: 402 do Gemini -> HTTP 402 com mensagem neutra (sem faturamento, nunca "ocupado") e incidente registrado para o admin', async () => {
  let incidentes = 0;
  const res = await createHandler({
    autenticador: AUTH_OK,
    chamarGemini: () => Promise.reject(new ErroSaldoGemini('Gemini respondeu 402')),
    registrarIncidenteSaldo: () => {
      incidentes++;
      return Promise.resolve(true);
    },
  })(reqComImagem({ 'X-Tipo-Aparelho': 'glicosimetro', 'X-Request-Id': 'req-n45-teste' }));

  assertEquals(res.status, 402);
  const body = await res.json();
  assertStringIncludes(body.error, 'indisponível');
  assertStringIncludes(body.error, 'favoritas');
  assertEquals(/faturamento|cr[eé]dito|saldo/i.test(body.error), false); // causa só para o admin
  assertEquals(/ocupado|rede|internet/i.test(body.error), false);
  assertEquals(incidentes, 1);
  // Regra 22: eco do X-Request-Id na resposta.
  assertEquals(res.headers.get('X-Request-Id'), 'req-n45-teste');
});

Deno.test('N45 handler: prato com 402 também responde 402 (mesmo caminho dos 4 métodos de refeição)', async () => {
  const res = await createHandler({
    autenticador: AUTH_OK,
    chamarGemini: () => Promise.reject(new ErroSaldoGemini('Gemini respondeu 402')),
    catalogoAlimentos: CATALOGO_FALSO,
    registrarIncidenteSaldo: () => Promise.resolve(true),
  })(reqComImagem({ 'X-Tipo-Aparelho': 'pratoRefeicao' }));

  assertEquals(res.status, 402);
  assertStringIncludes((await res.json()).error, 'indisponível');
});

Deno.test('N45 handler: resposta sem X-Request-Id do cliente ganha um gerado (Regra 22)', async () => {
  const res = await createHandler({
    autenticador: AUTH_OK,
    chamarGemini: geminiRespondendo(
      '{"legivel":false,"valor_mg_dl":null,"confianca":0.2,"possivel_foto_de_tela":false,"motivo":"x"}',
    ),
  })(reqComImagem({ 'X-Tipo-Aparelho': 'glicosimetro' }));

  assertEquals((res.headers.get('X-Request-Id') ?? '').length > 0, true);
});

Deno.test('N45 handler: erro que NÃO é 402 (502) não registra incidente de saldo', async () => {
  let incidentes = 0;
  const res = await createHandler({
    autenticador: AUTH_OK,
    chamarGemini: () => Promise.reject(new ErroHttp(502, 'falha qualquer')),
    registrarIncidenteSaldo: () => {
      incidentes++;
      return Promise.resolve(true);
    },
  })(reqComImagem({ 'X-Tipo-Aparelho': 'glicosimetro' }));

  assertEquals(res.status, 502);
  assertEquals(incidentes, 0);
});

Deno.test('calcularPrato: N30/N39 — fibra e sódio pela regra de três; o que o catálogo não informa fica ausente, nunca zero', () => {
  const catalogo: AlimentoCatalogo[] = [
    { ...CATALOGO_TESTE[0], fibra100: 1.6, sodio100: 0, grupoNova: 1, grupoFao: 0 },
    CATALOGO_TESTE[1],
  ];
  const { itens } = calcularPrato(
    [
      { nome: 'arroz', medida: 'colher de sopa', quantidade: 4, confianca: 0.9 },
      { nome: 'feijao', medida: 'concha média', quantidade: 1, confianca: 0.9 },
    ],
    catalogo,
  );
  assertEquals(itens[0].fibraG, 1.6);
  assertEquals(itens[0].sodioMg, 0);
  assertEquals(itens[0].grupoNova, 1);
  assertEquals(itens[0].grupoFao, 0);
  for (const campo of ['fibraG', 'sodioMg', 'grupoNova', 'grupoFao']) {
    assertEquals(campo in itens[1], false, campo);
  }
});

Deno.test('calcularPrato: N30/N39 — item sem medida leva os valores por 100 g para a resolução manual', () => {
  const catalogo: AlimentoCatalogo[] = [{ ...CATALOGO_TESTE[0], fibra100: 1.6, grupoFao: 1 }];
  const { itensNaoReconhecidos } = calcularPrato(
    [{ nome: 'arroz', medida: 'balde', quantidade: 1, confianca: 0.9 }],
    catalogo,
  );
  assertEquals(itensNaoReconhecidos[0].fibra100, 1.6);
  assertEquals(itensNaoReconhecidos[0].grupoFao, 1);
  assertEquals('sodio100' in itensNaoReconhecidos[0], false);
});

Deno.test('macrosDaLinha: nulo na fonte nunca vira zero', () => {
  const m = macrosDaLinha({
    calorias_kcal_100g: null,
    proteinas_g_100g: null,
    carboidratos_g_100g: null,
    gorduras_g_100g: null,
  });
  assertEquals(m.semDadoNutricional, true);
  assertEquals(Number.isNaN(m.caloriasKcal100g), true);
  assertEquals('semDadoNutricional' in macrosDaLinha({
    calorias_kcal_100g: 0,
    proteinas_g_100g: 0,
    carboidratos_g_100g: 0,
    gorduras_g_100g: 0,
  }), false);
});

Deno.test('calcularPrato: alimento sem macros na fonte casa, mas não é calculado', () => {
  const catalogo: AlimentoCatalogo[] = [{ ...CATALOGO_TESTE[0], semDadoNutricional: true }];
  const { itens, itensNaoReconhecidos, totais } = calcularPrato(
    [{ nome: 'arroz', medida: 'colher de sopa', quantidade: 1, confianca: 0.9 }],
    catalogo,
  );
  assertEquals(itens.length, 0);
  assertEquals(totais.calorias, 0);
  assertEquals(itensNaoReconhecidos[0].motivo, 'sem_dado_nutricional');
  assertEquals(itensNaoReconhecidos[0].alimentoCasado, CATALOGO_TESTE[0].nomeTaco);
  assertEquals('caloriasKcal100g' in itensNaoReconhecidos[0], false);
});

Deno.test('calcularPrato: líquidos saem em ml; sem dado também informa a unidade', () => {
  const leite: AlimentoCatalogo = {
    ...CATALOGO_TESTE[0],
    id: 'leite-id',
    nomeTaco: 'Leite, integral',
    aliases: ['leite', 'copo de leite'],
    categoriaConsumo: 'liquido_frio',
    unidadeMedidaPadrao: 'ml',
    medidas: [{ medida: 'copo', gramas: 200 }],
  };
  for (const nome of ['leite', 'copo de leite']) {
    const { itens } = calcularPrato([{ nome, medida: 'copo', quantidade: 1, confianca: 1 }], [leite]);
    assertEquals(itens[0].unidadeMedidaPadrao, 'ml');
  }
  const { itensNaoReconhecidos } = calcularPrato(
    [{ nome: 'leite', medida: 'copo', quantidade: 1, confianca: 1 }],
    [{ ...leite, semDadoNutricional: true }],
  );
  assertEquals(itensNaoReconhecidos[0].unidadeMedidaPadrao, 'ml');
});

Deno.test('líquido é palavra inteira: chá sim; charque, chantilly, chamuça e chapa não', () => {
  for (const sim of ['chá', 'cha', 'xícara de chá', 'Chá, mate', 'chazinho', 'sucos', 'água de coco']) {
    assertEquals(pareceLiquido(sim), true, sim);
  }
  for (const nao of ['charque', 'chantilly', 'chamuça', 'chapa', 'bolacha', 'pão na chapa']) {
    assertEquals(pareceLiquido(nao), false, nao);
  }
});

Deno.test('arroz, arroz cru, feijao e feijoada casam com a linha certa (apelidos pós-migration)', () => {
  const linha = (nomeTaco: string, aliases: string[]): AlimentoCatalogo => ({
    ...CATALOGO_TESTE[0],
    id: nomeTaco,
    nomeTaco,
    aliases,
  });
  const catalogo = [
    linha('Arroz, tipo 1, cozido', ['arroz', 'arroz branco', 'arroz cozido']),
    linha('Arroz, tipo 1, cru', ['arroz cru']),
    linha('Arroz, tipo 2, cozido', ['arroz tipo 2']),
    linha('Feijão, carioca, cozido', ['feijao', 'feijao cozido']),
    linha('Feijão, preto, cozido', ['feijao preto']),
    linha('Feijoada', ['feijoada']),
  ];
  for (const [termo, nome] of [
    ['arroz', 'Arroz, tipo 1, cozido'],
    ['arroz cru', 'Arroz, tipo 1, cru'],
    ['feijao', 'Feijão, carioca, cozido'],
    ['feijão', 'Feijão, carioca, cozido'],
    ['feijoada', 'Feijoada'],
  ]) {
    assertEquals(encontrarAlimento(catalogo, termo)?.nomeTaco, nome, termo);
  }
});
