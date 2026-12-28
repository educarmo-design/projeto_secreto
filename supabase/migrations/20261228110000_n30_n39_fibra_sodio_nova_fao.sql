-- N30 + N39 (Documento Mestre v9.2.1, decisões 50, 80, 81, 82).
--
-- Quatro colunas em `alimentos_referencia`, todas NULÁVEIS: nulo = "a fonte
-- não informa / ainda não classificado" (regra 23), nunca zero.
--   fibra_100   g de fibra por 100 g
--   sodio_100   mg de sódio por 100 g
--   grupo_nova  1 a 4 (Monteiro et al.); a fronteira 3/4 em preparados fica nula
--   grupo_fao   1 a 10 (MDD-W); 0 = classificado, fora dos 10 grupos
-- A carga é feita por `web_painel/scripts/etl_carga_taco.ts`.

alter table public.alimentos_referencia
  add column fibra_100 numeric(7,2) check (fibra_100 >= 0),
  add column sodio_100 numeric(9,2) check (sodio_100 >= 0),
  add column grupo_nova smallint check (grupo_nova between 1 and 4),
  add column grupo_fao smallint check (grupo_fao between 0 and 10);

comment on column public.alimentos_referencia.fibra_100 is 'g de fibra por 100 g. Nulo = a fonte não informa.';
comment on column public.alimentos_referencia.sodio_100 is 'mg de sódio por 100 g. Nulo = a fonte não informa.';
comment on column public.alimentos_referencia.grupo_nova is 'Classificação NOVA 1-4. Nulo = não classificado.';
comment on column public.alimentos_referencia.grupo_fao is 'Grupo alimentar MDD-W 1-10; 0 = fora dos 10 grupos; nulo = não classificado.';

-- Leitura para autenticado; escrita só passa pelas policies de admin já
-- existentes. `anon` não tem policy nenhuma, e TRUNCATE ignora RLS.
revoke all on public.alimentos_referencia from anon, authenticated;
grant select, insert, update, delete on public.alimentos_referencia to authenticated;

-- O tipo de retorno muda, então `create or replace` não serve. Decisão 97:
-- SECURITY INVOKER, search_path vazio, nomes qualificados.
drop function public.match_alimentos(extensions.vector, double precision, integer);

create function public.match_alimentos(
  query_embedding extensions.vector(768),
  match_threshold double precision,
  match_count integer
)
returns table (
  id uuid,
  nome_taco text,
  aliases text[],
  calorias_kcal_100g numeric,
  proteinas_g_100g numeric,
  carboidratos_g_100g numeric,
  gorduras_g_100g numeric,
  fibra_100 numeric,
  sodio_100 numeric,
  grupo_nova smallint,
  grupo_fao smallint,
  similarity double precision
)
language sql
stable
security invoker
set search_path = ''
as $$
  select
    a.id,
    a.nome_taco,
    a.aliases,
    a.calorias_kcal_100g,
    a.proteinas_g_100g,
    a.carboidratos_g_100g,
    a.gorduras_g_100g,
    a.fibra_100,
    a.sodio_100,
    a.grupo_nova,
    a.grupo_fao,
    1 - (a.embedding operator(extensions.<=>) query_embedding) as similarity
  from public.alimentos_referencia a
  where a.embedding is not null
    and 1 - (a.embedding operator(extensions.<=>) query_embedding) > match_threshold
  order by a.embedding operator(extensions.<=>) query_embedding asc
  limit match_count;
$$;

revoke execute on function public.match_alimentos(extensions.vector, double precision, integer) from public, anon;
grant execute on function public.match_alimentos(extensions.vector, double precision, integer) to authenticated, service_role;
