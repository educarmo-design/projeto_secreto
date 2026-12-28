/**
 * ETL — Carga Massiva da Tabela TACO (Missão F45, Adendo v5.1 §A.2/§A.3/§D).
 *
 * Popula `alimentos_referencia` com a base nutricional primária (596
 * alimentos reais, composição por 100g) — a mesma tabela que hoje só tem 8
 * linhas (5 do seed original + 3 de teste, ver 20260716120000/
 * seed_teste_alimentos.ts). Depois desta carga, o cálculo determinístico de
 * calorias/macros de `extract-metric-photo` (A.2: "IA traduz, backend
 * calcula") passa a ter um catálogo de verdade para casar, não só 8 itens de
 * amostra.
 *
 * FONTE DOS DADOS (`scripts/data/taco.json`): digitalização de terceiros da
 * Tabela Brasileira de Composição de Alimentos (TACO, NEPA/UNICAMP, 4ª
 * edição) — github.com/marcelosanto/tabela_taco (MIT). Não é o PDF oficial
 * baixado diretamente; validei antes de usar comparando várias linhas contra
 * valores já conhecidos. O arquivo vem trimado para os campos que o schema usa
 * (nome, calorias, macros) e, desde o N30/N39, também categoria, fibra e sódio
 * BRUTOS, como a fonte os escreve (número, "Tr", "NA", "*" ou vazio). Os 596
 * itens conferem com o TACO.json completo da mesma fonte. 1 nome duplicado
 * ("Maria mole") foi descartado na geração do arquivo.
 *
 * N30 + N39: `scripts/data/taco_classificacao.csv` (nome;grupo_nova;grupo_fao,
 * vazio = não classificado) é a fonte da classificação, inclusive dos itens do
 * catálogo que não vêm da TACO. Pode ser revisado/editado no Excel; rodar o
 * script de novo aplica as mudanças.
 *
 * Idempotente por nome (`nome_taco` não tem constraint `unique`): insere só o
 * que falta e, nos existentes, atualiza APENAS fibra_100, sodio_100,
 * grupo_nova e grupo_fao — nunca macros, aliases ou curadoria feita no Painel.
 * Fibra e sódio só são escritos em itens `fonte = 'taco'` presentes no arquivo;
 * os demais ficam nulos (não se inventa valor).
 *
 * Macros nulos no arquivo = a fonte não informa ("*"): nunca viram 0. Numa
 * linha já existente, o nulo só substitui o antigo "tudo zero" (erro da
 * geração original do arquivo); valor preenchido no Painel é preservado.
 * "NA" (sal) e "Tr" continuam 0.
 *
 * `embedding` nunca aparece no payload de insert — fica NULL, pronto para
 * `seed_food_embeddings.ts` processar depois.
 *
 * Como rodar:
 *   1. cd web_painel
 *   2. .env já configurado (VITE_SUPABASE_URL + SUPABASE_SERVICE_ROLE_KEY —
 *      ver scripts/seed_cloud.ts) cobre este script também.
 *   3. npm run etl:carga-taco              (aplica)
 *      npm run etl:carga-taco -- --conferir (só relata, não grava)
 */
import { config } from 'dotenv';
import { createClient, type SupabaseClient } from '@supabase/supabase-js';
import { lerChaveSecretaAdmin } from './lib/chaveSecretaSupabase';
import taco from './data/taco.json' with { type: 'json' };
import { lerClassificacao, fibraPor100, sodioPor100, type Classificacao } from './lib/tacoNutrientes';
import { readFileSync } from 'node:fs';

// A chave secreta vive em .env.local (nunca versionado); a URL, em .env.
config({ path: ['.env.local', '.env'], quiet: true });

const TAMANHO_LOTE = 200;

interface AlimentoTaco {
  nome: string;
  calorias: number | null;
  proteinas: number | null;
  carboidratos: number | null;
  gorduras: number | null;
  categoria: string;
  fibra: number | string;
  sodio: number | string;
}

function requireEnv(name: string): string {
  const value = process.env[name];
  if (!value) {
    throw new Error(
      `Variável de ambiente ${name} não configurada — veja as instruções no topo de scripts/etl_carga_taco.ts.`,
    );
  }
  return value;
}

/** Mesma lógica de seed_cloud.ts/seed_food_embeddings.ts: VITE_SUPABASE_URL no .env já vem com `/rest/v1/`; o client admin precisa só da origem. */
function baseSupabaseUrl(): string {
  return new URL(requireEnv('VITE_SUPABASE_URL')).origin;
}

/** Os quatro campos do N30/N39 para uma linha do banco. */
function camposNovos(
  nome: string,
  fonte: string,
  porNome: Map<string, AlimentoTaco>,
  classificacao: Map<string, Classificacao>,
) {
  const origem = fonte === 'taco' ? porNome.get(nome) : undefined;
  const classe = classificacao.get(nome);
  return {
    fibra_100: origem ? fibraPor100(origem.fibra, origem.categoria) : null,
    sodio_100: origem ? sodioPor100(origem.sodio) : null,
    grupo_nova: classe?.grupoNova ?? null,
    grupo_fao: classe?.grupoFao ?? null,
  };
}

interface LinhaExistente {
  id: string;
  nome_taco: string;
  fonte: string;
}

async function listarExistentes(admin: SupabaseClient): Promise<LinhaExistente[]> {
  const todas: LinhaExistente[] = [];
  for (let de = 0; ; de += 1000) {
    const { data, error } = await admin
      .from('alimentos_referencia')
      .select('id, nome_taco, fonte')
      .order('id')
      .range(de, de + 999);
    if (error) throw new Error(`select alimentos_referencia: ${error.message}`);
    todas.push(...(data as LinhaExistente[]));
    if (data.length < 1000) return todas;
  }
}

async function main() {
  const conferir = process.argv.includes('--conferir');
  const admin = createClient(baseSupabaseUrl(), lerChaveSecretaAdmin(), {
    auth: { autoRefreshToken: false, persistSession: false },
  });

  const todos = taco as AlimentoTaco[];
  const porNome = new Map(todos.map((a) => [a.nome, a]));
  const classificacao = lerClassificacao(
    readFileSync(new URL('./data/taco_classificacao.csv', import.meta.url), 'utf8'),
  );
  const existentes = await listarExistentes(admin);
  const nomes = new Set(existentes.map((e) => e.nome_taco));
  const novos = todos.filter((a) => !nomes.has(a.nome));
  const semClasse = existentes.filter((e) => !classificacao.has(e.nome_taco)).map((e) => e.nome_taco);

  console.log(`Arquivo: ${todos.length} | no banco: ${existentes.length} | a inserir: ${novos.length}`);
  if (semClasse.length > 0) {
    console.log(`Sem linha no CSV (ficam não classificados): ${semClasse.join(' | ')}`);
  }
  if (conferir) {
    console.log('--conferir: nada foi gravado.');
    return;
  }

  for (let i = 0; i < novos.length; i += TAMANHO_LOTE) {
    const { error } = await admin.from('alimentos_referencia').insert(
      novos.slice(i, i + TAMANHO_LOTE).map((a) => ({
        nome_taco: a.nome,
        aliases: [],
        fonte: 'taco',
        calorias_kcal_100g: a.calorias,
        proteinas_g_100g: a.proteinas,
        carboidratos_g_100g: a.carboidratos,
        gorduras_g_100g: a.gorduras,
        ...camposNovos(a.nome, 'taco', porNome, classificacao),
      })),
    );
    if (error) throw new Error(`insert alimentos_referencia: ${error.message}`);
  }

  // Um update por linha: cada uma tem valores próprios. 16 por vez.
  for (let i = 0; i < existentes.length; i += 16) {
    await Promise.all(
      existentes.slice(i, i + 16).map(async (e) => {
        const { error } = await admin
          .from('alimentos_referencia')
          .update(camposNovos(e.nome_taco, e.fonte, porNome, classificacao))
          .eq('id', e.id);
        if (error) throw new Error(`update ${e.nome_taco}: ${error.message}`);
      }),
    );
  }

  // Desfaz o "tudo zero" dos itens que a fonte não informa.
  const semMacros = new Set(todos.filter((a) => a.calorias === null).map((a) => a.nome));
  let anulados = 0;
  for (const e of existentes.filter((x) => x.fonte === 'taco' && semMacros.has(x.nome_taco))) {
    const { data, error } = await admin
      .from('alimentos_referencia')
      .update({
        calorias_kcal_100g: null,
        proteinas_g_100g: null,
        carboidratos_g_100g: null,
        gorduras_g_100g: null,
      })
      .eq('id', e.id)
      .eq('calorias_kcal_100g', 0)
      .eq('proteinas_g_100g', 0)
      .eq('carboidratos_g_100g', 0)
      .eq('gorduras_g_100g', 0)
      .select('id');
    if (error) throw new Error(`anular macros de ${e.nome_taco}: ${error.message}`);
    anulados += data.length;
  }
  console.log(`Macros sem dado na fonte: ${semMacros.size} no arquivo, ${anulados} linha(s) passaram de 0 para nulo.`);

  console.log(`Concluído: ${novos.length} inserido(s), ${existentes.length} atualizado(s).`);
  if (novos.length > 0) console.log('Próximo passo manual: npm run seed:food-embeddings.');
}

main().catch((err) => {
  console.error('ETL de carga da TACO falhou:', err instanceof Error ? err.message : err);
  console.error(
    'O script é idempotente (só insere nomes que ainda não existem) — corrija o problema e rode de novo; ele retoma de onde parou.',
  );
  process.exit(1);
});
