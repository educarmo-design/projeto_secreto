// search-food — "Cérebro da Busca" (Nutrição Semântica, Adendo v5.1 §A.3/§C.3).
//
// Recebe um termo de busca livre (`{"query": "..."}`), gera o embedding dele
// via Gemini (gemini-embedding-001) e devolve os alimentos de `alimentos_referencia`
// mais próximos por similaridade de cosseno, consultando a RPC `match_alimentos`
// (20260729120000_create_match_alimentos.sql).
//
// Simétrico com scripts/seed_food_embeddings.ts, que gera o embedding do
// CATÁLOGO com o mesmo modelo: aqui, o embedding do TERMO DE BUSCA usa
// a mesma API — os dois lados geram embeddings comparáveis para busca
// de similaridade de cosseno eficaz.

import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';
import { lerChaveSecreta } from '../_shared/chaves_supabase.ts';
import { registrarIncidenteSaldoGemini } from '../_shared/incidente_saldo_gemini.ts';

const CORS_HEADERS: Record<string, string> = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type, x-request-id',
  'Access-Control-Expose-Headers': 'x-request-id',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
};

// N20 (Regra 16/20, Parte 0) — nome do modelo NUNCA hardcoded: vem da secret
// EMBEDDING_MODEL_NAME, com o valor vigente como fallback só para não
// quebrar um ambiente local que ainda não configurou a secret. O mesmo nome
// de secret é lido por scripts/seed_food_embeddings.ts (catálogo) e por
// extract-metric-photo/index.ts (fallback semântico do Passo 2) — os três
// PRECISAM concordar (Regra 20: "seed e runtime usam o mesmo modelo").
// Trocar a secret sem re-rodar o seed deixa os vetores incomparáveis; ver
// coluna alimentos_referencia.embedding_model (20260807200000), que é
// exatamente o que detecta esse descompasso.
const MODELO_EMBEDDING = Deno.env.get('EMBEDDING_MODEL_NAME') || 'gemini-embedding-001';
const GEMINI_EMBED_ENDPOINT = `https://generativelanguage.googleapis.com/v1beta/models/${MODELO_EMBEDDING}:embedContent`;
const DIMENSOES_EMBEDDING = 768;

// RELATÓRIO 20260902_0001 — mesma mitigação de latência aplicada em
// extract-metric-photo/index.ts (`TIMEOUT_EMBEDDING_MS`): embedding de um
// termo de busca curto é um payload leve, 15s já é generoso.
const TIMEOUT_EMBEDDING_MS = 15_000;

/** `Number(env) || fallback` trataria um valor configurado como "0" como ausente — helper explícito em vez disso. */
function envFloat(nome: string, valorPadrao: number): number {
  const bruto = Deno.env.get(nome);
  if (bruto === undefined || bruto === '') return valorPadrao;
  const numero = Number(bruto);
  return Number.isFinite(numero) ? numero : valorPadrao;
}

// Fixos no servidor, não configuráveis pelo CLIENTE (não vêm do payload da
// requisição) — mas configuráveis via secret do servidor (Regra 16): um
// match_count alto pedido pelo chamador custaria uma consulta cara sem
// benefício de UX (a tela só mostra um punhado de sugestões); um threshold
// baixo demais devolveria "sinônimos" sem relação nenhuma. Ajustar estes
// dois valores é decisão de produto, não de payload de requisição — por
// isso secret de servidor, não parâmetro de request.
//
// HISTÓRICO DO THRESHOLD: calibrado em 0.68 em 30/jul contra "sushi"/"pizza"
// (fora do catálogo TACO) casando errado. Depois, testes de campo com
// extract-metric-photo mostraram o oposto — 0.68 rejeitava casos válidos
// como "carne bovina em cubos" (0.58) — e BUSCA_SEMANTICA_THRESHOLD lá foi
// baixado para 0.55. R20 (Mestre v7.0) aceita esse risco conscientemente
// (falso-positivo ocasional) em troca de mais cobertura, mitigado pelo
// aviso de baixa confiança + edição manual do usuário na tela de
// confirmação. Os dois endpoints agora usam o MESMO padrão (0.55) — a
// divergência entre eles (0.68 aqui vs 0.55 lá) era ela própria um bug de
// Regra 20, não uma escolha deliberada.
const MATCH_THRESHOLD_PADRAO = envFloat('SEARCH_FOOD_MATCH_THRESHOLD', 0.55);
const MATCH_COUNT_PADRAO = 5;

const QUERY_MAX_LEN = 200;

/**
 * Normaliza um termo de busca para consulta no cache.
 * Mesmo normalizador usado em alimentos_referencia/aliases: lowercase + sem acentos.
 */
function normalizarTermoBusca(termo: string): string {
  return termo
    .toLowerCase()
    .normalize('NFD')
    .replace(/[̀-ͯ]/g, ''); // Remove diacríticos
}

class ErroHttp extends Error {
  constructor(readonly status: number, mensagem: string) {
    super(mensagem);
  }
}

/// N45 (decisão 93, R44) — HTTP 402 do Gemini: saldo pré-pago esgotado ou
/// pagamento pendente. Não é retentado e chega ao app com mensagem própria
/// (nunca "erro de servidor" genérico — Regras 15 e 23).
class ErroSaldoGemini extends ErroHttp {
  constructor(mensagem: string) {
    super(402, mensagem);
  }
}

// Texto para o USUÁRIO FINAL: neutro, sem citar faturamento (a causa vai só
// para o admin via `incidente_gemini_402`) e sem fingir servidor ocupado.
const MENSAGEM_SALDO_GEMINI_ESGOTADO =
  'O reconhecimento automático por IA está temporariamente indisponível no momento. Você pode registrar manualmente ou usar suas refeições favoritas.';

interface SearchFoodRequest {
  query: string;
}

export function validarRequisicao(corpo: unknown): SearchFoodRequest {
  if (typeof corpo !== 'object' || corpo === null) {
    throw new ErroHttp(400, 'Corpo da requisição deve ser um objeto JSON.');
  }
  const { query } = corpo as Record<string, unknown>;
  if (typeof query !== 'string' || query.trim().length === 0) {
    throw new ErroHttp(400, '"query" é obrigatório e deve ser um texto não vazio.');
  }
  const queryLimpa = query.trim();
  if (queryLimpa.length > QUERY_MAX_LEN) {
    throw new ErroHttp(400, `"query" excede o tamanho máximo de ${QUERY_MAX_LEN} caracteres.`);
  }
  return { query: queryLimpa };
}

/** Reescala para norma L2 = 1 — ver nota de cabeçalho: outputDimensionality (Matryoshka) não devolve o vetor já normalizado. */
function normalizarL2(values: number[]): number[] {
  const norma = Math.sqrt(values.reduce((soma, v) => soma + v * v, 0));
  if (norma === 0) return values;
  return values.map((v) => v / norma);
}

export type ChamadorEmbedding = (texto: string) => Promise<number[]>;

/// Assina a chamada real ao Gemini, injetável para teste — assim
/// index_test.ts exercita todo o handler sem tocar a rede nem precisar de
/// GEMINI_API_KEY (mesma filosofia do `chamarGemini` falso de
/// extract-metric-photo/index.ts).
export function criarChamadorEmbeddingReal(apiKey: string, timeoutMs = TIMEOUT_EMBEDDING_MS): ChamadorEmbedding {
  return async (texto: string) => {
    const abortController = new AbortController();
    const timeoutId = setTimeout(() => abortController.abort(), timeoutMs);

    let resposta: Response;
    try {
      resposta = await fetch(`${GEMINI_EMBED_ENDPOINT}?key=${apiKey}`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        // BUG CORRIGIDO (N20): faltava `taskType`/`outputDimensionality` — a
        // função rodava, não dava erro nenhum, só devolvia busca ruim em
        // silêncio (o par assimétrico documentado no cabeçalho deste arquivo e
        // em match_alimentos nunca saía de verdade na requisição real; só o
        // teste que já cobria isso — index_test.ts — é que provava a
        // ausência). Mesmo corpo de requisição já usado (correto) em
        // extract-metric-photo/index.ts.
        body: JSON.stringify({
          model: `models/${MODELO_EMBEDDING}`,
          content: { parts: [{ text: texto }] },
          taskType: 'RETRIEVAL_QUERY',
          outputDimensionality: DIMENSOES_EMBEDDING,
        }),
        signal: abortController.signal,
      });
    } catch (erro) {
      if (erro instanceof DOMException && erro.name === 'AbortError') {
        throw new ErroHttp(504, `Gemini embedContent não respondeu em ${timeoutMs}ms.`);
      }
      throw erro;
    } finally {
      clearTimeout(timeoutId);
    }

    if (!resposta.ok) {
      const corpoErro = await resposta.text();
      if (resposta.status === 402) {
        throw new ErroSaldoGemini(`Gemini embedContent respondeu 402 (saldo/faturamento): ${corpoErro.slice(0, 300)}`);
      }
      throw new ErroHttp(502, `Gemini embedContent falhou (HTTP ${resposta.status}): ${corpoErro}`);
    }

    const json = await resposta.json();
    const values = json?.embedding?.values as number[] | undefined;
    if (!values || values.length !== DIMENSOES_EMBEDDING) {
      throw new ErroHttp(
        502,
        `Embedding do Gemini com formato inesperado: esperava ${DIMENSOES_EMBEDDING} dimensões, recebeu ${values?.length ?? 0}.`,
      );
    }

    return normalizarL2(values);
  };
}

// ============================================================================
// Contrato mínimo do cliente Supabase que este handler usa — mesmo padrão de
// manage-professional-link/garmin-gateway/calculate-recovery-mode: permite ao
// index_test.ts injetar um admin falso em memória sem simular a SDK inteira.
// ============================================================================
type ErroSupabase = { message: string } | null;

const COLUNAS_ALIMENTO =
  'id, nome_taco, aliases, calorias_kcal_100g, proteinas_g_100g, carboidratos_g_100g, gorduras_g_100g, fibra_100, sodio_100, grupo_nova, grupo_fao, categoria_consumo, unidade_medida_padrao';

/** Falso quando a fonte não informa energia/macros (o app não aceita nulo). */
export function temMacros(a: {
  calorias_kcal_100g: unknown;
  proteinas_g_100g: unknown;
  carboidratos_g_100g: unknown;
  gorduras_g_100g: unknown;
}): boolean {
  return [a.calorias_kcal_100g, a.proteinas_g_100g, a.carboidratos_g_100g, a.gorduras_g_100g]
    .every((v) => v !== null && v !== undefined);
}

export interface AlimentoEncontrado {
  id: string;
  nome_taco: string;
  aliases: string[];
  calorias_kcal_100g: number;
  proteinas_g_100g: number;
  carboidratos_g_100g: number;
  gorduras_g_100g: number;
  /// N30/N39 — nulos quando o catálogo não informa.
  fibra_100: number | null;
  sodio_100: number | null;
  grupo_nova: number | null;
  grupo_fao: number | null;
  /// g ou ml: quem decide a unidade exibida é o catálogo (regra 16).
  categoria_consumo?: string | null;
  unidade_medida_padrao?: string | null;
  similarity: number;
}

export interface SupabaseAdminLike {
  auth: {
    getUser(jwt: string): Promise<{
      data: { user: { id: string } | null };
      error: ErroSupabase;
    }>;
  };
  from(table: string): {
    select(columns: string): {
      eq(column: string, value: string): Promise<{ data: unknown[] | null; error: ErroSupabase }>;
      contains(column: string, values: string[]): Promise<{ data: unknown[] | null; error: ErroSupabase }>;
      in(column: string, values: string[]): Promise<{ data: unknown[] | null; error: ErroSupabase }>;
    };
    insert(data: unknown): Promise<{ data: unknown | null; error: ErroSupabase }>;
  };
  rpc(
    fn: string,
    params: Record<string, unknown>,
  ): Promise<{ data: AlimentoEncontrado[] | null; error: ErroSupabase }>;
}

interface HandlerDeps {
  supabaseAdmin?: SupabaseAdminLike;
  chamarEmbedding?: ChamadorEmbedding;
  /// N45 — sinaliza o admin (Painel Web) num 402. Injetável para teste.
  registrarIncidenteSaldo?: () => Promise<unknown>;
}

export function createHandler(deps: HandlerDeps = {}) {
  // Regra 22 — wrapper fino: log de CONCLUSÃO (duração, status, tamanho do
  // corpo) + eco do X-Request-Id, sem importar qual `return` interno saiu.
  return async function handleRequest(req: Request): Promise<Response> {
    const inicio = Date.now();
    const resposta = await processarRequest(req);
    const duracaoMs = Date.now() - inicio;
    let tamanhoCorpo = 'desconhecido';
    try {
      tamanhoCorpo = String((await resposta.clone().text()).length);
    } catch {
      // Best-effort — o log nunca derruba a resposta real.
    }
    const requestId = req.headers.get('X-Request-Id') ?? crypto.randomUUID();
    console.log(
      `[search-food] CONCLUSÃO: request_id=${requestId} duracao=${duracaoMs}ms status=${resposta.status} tamanho_corpo=${tamanhoCorpo}bytes`,
    );
    try {
      resposta.headers.set('X-Request-Id', requestId);
    } catch {
      // Headers imutáveis — o log acima já carrega o id.
    }
    return resposta;
  };

  async function processarRequest(req: Request): Promise<Response> {
    if (req.method === 'OPTIONS') {
      return new Response('ok', { headers: CORS_HEADERS });
    }
    if (req.method !== 'POST') {
      return jsonResponse({ error: 'Método não suportado — use POST.' }, 405);
    }

    let corpoBruto: unknown;
    try {
      corpoBruto = await req.json();
    } catch {
      return jsonResponse({ error: 'JSON inválido no corpo da requisição.' }, 400);
    }

    let requisicao: SearchFoodRequest;
    try {
      requisicao = validarRequisicao(corpoBruto);
    } catch (erro) {
      if (erro instanceof ErroHttp) {
        return jsonResponse({ error: erro.message }, erro.status);
      }
      return jsonResponse({ error: mensagemDeErro(erro) }, 400);
    }

    const jwt = req.headers.get('Authorization')?.replace(/^Bearer\s+/i, '');
    if (!jwt) {
      return jsonResponse({ error: 'Token de autenticação ausente.' }, 401);
    }

    let admin: SupabaseAdminLike;
    if (deps.supabaseAdmin) {
      admin = deps.supabaseAdmin;
    } else {
      const supabaseUrl = Deno.env.get('SUPABASE_URL');
      const chaveSecreta = lerChaveSecreta();
      if (!supabaseUrl || !chaveSecreta) {
        console.error('search-food: SUPABASE_URL/chave secreta do projeto não configuradas.');
        return jsonResponse({ error: 'Configuração do servidor incompleta.' }, 500);
      }
      // A chave secreta vive só aqui dentro, no processo da Edge Function.
      admin = createClient(supabaseUrl, chaveSecreta) as unknown as SupabaseAdminLike;
    }

    const { data: userData, error: erroAuth } = await admin.auth.getUser(jwt);
    if (erroAuth || !userData.user) {
      return jsonResponse({ error: 'Sessão inválida ou expirada.' }, 401);
    }

    try {
      const termoNormalizado = normalizarTermoBusca(requisicao.query);

      // Etapa 0: apelido exato de UM só alimento vale mais que cache/semântica
      // (o cache guardava "arroz" -> arroz cru). Empate segue o fluxo normal.
      const { data: porApelido, error: erroApelido } = await admin
        .from('alimentos_referencia')
        .select(COLUNAS_ALIMENTO)
        .contains('aliases', [termoNormalizado.trim()]);
      if (erroApelido) {
        console.warn(`⚠️ Erro ao consultar apelidos: ${erroApelido.message} — continuando`);
      } else if (porApelido?.length === 1 && temMacros(porApelido[0] as AlimentoEncontrado)) {
        const alimento = { ...(porApelido[0] as AlimentoEncontrado), similarity: 1.0 };
        return jsonResponse({ results: [alimento], cache_hit: false }, 200);
      }

      // Etapa 1: Consultar cache de sinônimos
      console.log(`🔍 Buscando "${requisicao.query}" no cache...`);
      const { data: cacheData, error: erroCache } = await admin
        .from('cache_sinonimos_alimentos')
        .select('alimento_id, contagem_hits')
        .eq('termo_buscado', termoNormalizado);

      if (erroCache) {
        console.warn(`⚠️ Erro ao consultar cache: ${erroCache.message} — continuando com busca semântica`);
      } else if (cacheData && cacheData.length > 0) {
        // Cache hit! Buscar o alimento cached
        const { alimento_id, contagem_hits } = cacheData[0] as {
          alimento_id: string;
          contagem_hits: number;
        };

        console.log(`✅ Cache hit! termo="${termoNormalizado}" → alimento="${alimento_id}" (hits=${contagem_hits})`);

        // Buscar os dados completos do alimento para retornar
        const { data: alimentoData, error: erroAlimento } = await admin
          .from('alimentos_referencia')
          .select(COLUNAS_ALIMENTO)
          .eq('id', alimento_id);

        // Alimento sem energia na fonte não é oferecido (cai na busca semântica).

        if (!erroAlimento && alimentoData && alimentoData.length > 0 && temMacros(alimentoData[0] as AlimentoEncontrado)) {
          const alimento = alimentoData[0] as AlimentoEncontrado & { similarity?: number };
          // Adicionar similaridade como 1.0 para cache hits (matches perfeitos)
          alimento.similarity = 1.0;

          // Atualizar contador de hits assincronamente (não bloqueia resposta)
          admin
            .from('cache_sinonimos_alimentos')
            .insert([
              {
                termo_buscado: termoNormalizado,
                alimento_id,
                contagem_hits: contagem_hits + 1,
                ultimo_hit_em: new Date().toISOString(),
              },
            ])
            .catch((err) => console.warn(`⚠️ Erro ao atualizar contador de cache hits: ${err}`));

          return jsonResponse({ results: [alimento], cache_hit: true }, 200);
        }
      }

      // Etapa 2: Cache miss — gerar embedding e buscar
      console.log(`📝 Cache miss para "${requisicao.query}" — gerando embedding...`);

      const chamarEmbedding =
        deps.chamarEmbedding ??
        (() => {
          const apiKey = Deno.env.get('GEMINI_API_KEY');
          if (!apiKey) {
            throw new ErroHttp(500, 'GEMINI_API_KEY não configurada no servidor.');
          }
          return criarChamadorEmbeddingReal(apiKey);
        })();

      const vetor = await chamarEmbedding(requisicao.query);

      // `vector` não é um array nativo do Postgres — PostgREST não converte
      // um array JSON puro para ele. A string "[v1,v2,...]" (exatamente o
      // que JSON.stringify de um array de números produz) funciona porque
      // pgvector aceita esse texto como entrada literal — mesma técnica já
      // confirmada contra o banco real em scripts/seed_food_embeddings.ts
      // (lá, para UPDATE de coluna; aqui, para parâmetro de RPC).
      const { data, error } = await admin.rpc('match_alimentos', {
        query_embedding: JSON.stringify(vetor),
        match_threshold: MATCH_THRESHOLD_PADRAO,
        match_count: MATCH_COUNT_PADRAO,
      });
      if (error) {
        throw new Error(`Erro ao consultar match_alimentos: ${error.message}`);
      }

      const comDado = ((data ?? []) as AlimentoEncontrado[]).filter(temMacros);

      // match_alimentos não devolve a unidade; busca à parte.
      if (comDado.length > 0) {
        const { data: unidades, error: erroUnidades } = await admin
          .from('alimentos_referencia')
          .select('id, categoria_consumo, unidade_medida_padrao')
          .in('id', comDado.map((a) => a.id));
        if (erroUnidades) {
          throw new Error(`Erro ao consultar unidades: ${erroUnidades.message}`);
        }
        for (const alimento of comDado) {
          Object.assign(alimento, ((unidades ?? []) as { id: string }[]).find((u) => u.id === alimento.id));
        }
      }

      // Etapa 3: Gravar primeiro resultado no cache para futuras buscas
      if (comDado.length > 0) {
        const primeiroResultado = comDado[0];
        console.log(`💾 Cachando resultado: "${requisicao.query}" → "${primeiroResultado.nome_taco}"`);

        await admin.from('cache_sinonimos_alimentos').insert([
          {
            termo_buscado: termoNormalizado,
            alimento_id: primeiroResultado.id,
            contagem_hits: 1,
          },
        ]);
      }

      return jsonResponse({ results: comDado, cache_hit: false }, 200);
    } catch (erro) {
      if (erro instanceof ErroSaldoGemini) {
        console.error('search-food:', erro.message);
        // N45: sinal persistido para o admin (best-effort, nunca lança).
        await (deps.registrarIncidenteSaldo ??
          (() => registrarIncidenteSaldoGemini(Deno.env.get('SUPABASE_URL'), lerChaveSecreta())))();
        return jsonResponse({ error: MENSAGEM_SALDO_GEMINI_ESGOTADO }, 402);
      }
      if (erro instanceof ErroHttp) {
        return jsonResponse({ error: erro.message }, erro.status);
      }
      console.error('search-food:', mensagemDeErro(erro));
      return jsonResponse({ error: 'Erro ao buscar alimentos.' }, 500);
    }
  };
}

function jsonResponse(body: unknown, status: number): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...CORS_HEADERS, 'Content-Type': 'application/json' },
  });
}

function mensagemDeErro(erro: unknown): string {
  return erro instanceof Error ? erro.message : 'Erro desconhecido.';
}

if (import.meta.main) {
  Deno.serve(createHandler());
}
