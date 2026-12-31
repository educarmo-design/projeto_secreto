-- Motor de Descobertas, fundação (Mestre v9.2.1, Parte D; N41a, N41b, N41c).
--
-- Segurança (decisão 97): funções SECURITY INVOKER, search_path vazio, EXECUTE
-- revogado de todos e concedido por papel. ÚNICA exceção, justificada:
-- motor_selecionar_descoberta() é SECURITY DEFINER, porque o cliente não pode
-- ter INSERT em descobertas_publicadas (D.4: só a seleção grava; senão o app
-- "publicaria" uma frase qualquer, fora da Regra 28). Ela não recebe
-- argumento: só trata de auth.uid().

-- ============================================================
-- N41a: as 4 tabelas
-- ============================================================
create table if not exists public.templates_descobertas (
  template_id         text primary key,
  nivel               text not null check (nivel in ('N1','N2','N3','N4','N5','SUPORTE')),
  familia             text not null,
  titulo_i18n         jsonb not null,  -- {locale: {direcao: texto}}
  corpo_i18n          jsonb not null,
  contexto_i18n       jsonb not null,
  procedencia_i18n    jsonb,           -- {locale: texto}
  dados_exigidos      jsonb not null default '[]'::jsonb,
  gate                text not null check (gate in ('G1','G2','G3','G4','G5')),
  parametros          jsonb not null default '{}'::jsonb,
  exige_profissional  boolean not null default false,
  semantic_key        text not null,
  cadencia_permitida  text[] not null default '{}',
  ativo               boolean not null default true,
  versao              integer not null default 1
);

create table if not exists public.perguntas_analiticas (
  pergunta_id            text primary key,
  versao                 integer not null default 1,
  status                 text not null check (status in ('aprovado_fundador','pendente_revisor')),
  texto_da_pergunta      text not null,
  indicador_a            text not null,
  indicador_b            text not null,
  definicao_grupo_a      text not null,
  definicao_grupo_b      text not null,
  unidade_analise        text not null,
  janela                 text not null,
  defasagem              text,
  n_minimo_a             integer not null,
  n_minimo_b             integer not null,
  cobertura_minima       numeric,
  medida_dispersao       text not null,
  limiar_pratico_minimo  numeric not null,
  fontes_permitidas      text[] not null default '{}',
  template_ids           text[] not null default '{}',
  revisor                text,
  aprovado_em            timestamptz,
  vigente_desde          date,
  vigente_ate            date,
  ativo                  boolean not null default false
);

create table if not exists public.limiares_praticos (
  indicador      text primary key,
  limiar_minimo  numeric not null check (limiar_minimo >= 0),
  unidade        text not null,
  justificativa  text,
  versao         integer not null default 1
);

create table if not exists public.descobertas_publicadas (
  id                uuid primary key default gen_random_uuid(),
  usuario_id        uuid not null references auth.users(id) on delete cascade,
  template_id       text not null references public.templates_descobertas(template_id),
  versao_template   integer not null,
  pergunta_id       text references public.perguntas_analiticas(pergunta_id),
  -- {locale: {titulo, corpo, contexto, procedencia}}: o texto exato exibido.
  texto_renderizado jsonb not null,
  valores           jsonb not null,
  janela_inicio     date not null,
  janela_fim        date not null,
  cobertura         numeric not null,
  dispersao         jsonb not null default '{}'::jsonb,
  semantic_key      text not null,
  publicado_em      timestamptz not null default now(),
  unique (usuario_id, semantic_key)
);
create index if not exists descobertas_publicadas_recente_idx
  on public.descobertas_publicadas (usuario_id, publicado_em desc);

alter table public.templates_descobertas  enable row level security;
alter table public.perguntas_analiticas   enable row level security;
alter table public.limiares_praticos      enable row level security;
alter table public.descobertas_publicadas enable row level security;

revoke all on public.templates_descobertas, public.perguntas_analiticas,
  public.limiares_praticos, public.descobertas_publicadas from anon, authenticated;
grant select on public.templates_descobertas, public.perguntas_analiticas,
  public.limiares_praticos, public.descobertas_publicadas to authenticated;

drop policy if exists templates_leitura on public.templates_descobertas;
create policy templates_leitura on public.templates_descobertas
  for select to authenticated using ((select auth.uid()) is not null);
drop policy if exists perguntas_leitura on public.perguntas_analiticas;
create policy perguntas_leitura on public.perguntas_analiticas
  for select to authenticated using ((select auth.uid()) is not null);
drop policy if exists limiares_leitura on public.limiares_praticos;
create policy limiares_leitura on public.limiares_praticos
  for select to authenticated using ((select auth.uid()) is not null);
drop policy if exists descobertas_do_proprio on public.descobertas_publicadas;
create policy descobertas_do_proprio on public.descobertas_publicadas
  for select to authenticated using ((select auth.uid()) = usuario_id);

-- Os 8 valores iniciais (D.2). "do nothing": preserva ajuste feito depois.
insert into public.limiares_praticos (indicador, limiar_minimo, unidade, justificativa) values
  ('sono',           20,   'min',    'Mestre v9.2.1 D.2'),
  ('passos',         1000, 'passos', 'Mestre v9.2.1 D.2'),
  ('fc_repouso',     3,    'bpm',    'Mestre v9.2.1 D.2'),
  ('peso',           0.5,  'kg',     'Mestre v9.2.1 D.2'),
  ('energia',        150,  'kcal',   'Mestre v9.2.1 D.2'),
  ('proteina',       15,   'g',      'Mestre v9.2.1 D.2'),
  ('agua',           300,  'ml',     'Mestre v9.2.1 D.2'),
  ('duracao_treino', 10,   'min',    'Mestre v9.2.1 D.2')
on conflict (indicador) do nothing;

insert into public.configuracoes_sistema (chave, valor, descricao)
values ('motor_max_descobertas_por_dia', '1', 'Motor de Descobertas: máximo de publicações por usuário por dia')
on conflict (chave) do nothing;

-- ============================================================
-- Primeiros templates (um por gate; três indicadores)
-- ============================================================
insert into public.templates_descobertas
  (template_id, nivel, familia, gate, semantic_key, dados_exigidos, parametros, cadencia_permitida,
   titulo_i18n, corpo_i18n, contexto_i18n)
values
('N1-SON-001', 'N1', 'media_periodo', 'G1', 'sono:media', '["sono"]',
 '{"indicador":"sono","formato":"duracao","min_dias":14,"prioridade":90}', '{dashboard}',
 '{"pt":{"valor":"Quanto você dormiu"},"en":{"valor":"How much you slept"},"es":{"valor":"Cuánto dormiste"}}',
 '{"pt":{"valor":"Você dormiu {a} por noite, em média."},"en":{"valor":"You slept {a} a night on average."},"es":{"valor":"Dormiste {a} por noche, en promedio."}}',
 '{"pt":{"valor":"Média de {a_n} noites com dado."},"en":{"valor":"Average of {a_n} nights with data."},"es":{"valor":"Promedio de {a_n} noches con dato."}}'),

('N2-PAS-001', 'N2', 'periodo_anterior', 'G2', 'passos:periodo_anterior', '["passos"]',
 '{"indicador":"passos","formato":"centena","min_dias":15,"max_dif_cobertura":0.2,"pct_min":0.10,"prioridade":30}', '{mensal}',
 '{"pt":{"mais":"Você andou mais","menos":"Você andou menos"},"en":{"mais":"You walked more","menos":"You walked less"},"es":{"mais":"Caminaste más","menos":"Caminaste menos"}}',
 '{"pt":{"mais":"Você andou mais: {a} passos por dia, contra {b} antes.","menos":"Você andou menos: {a} passos por dia, contra {b} antes."},"en":{"mais":"You walked more: {a} steps a day, up from {b}.","menos":"You walked less: {a} steps a day, down from {b}."},"es":{"mais":"Caminaste más: {a} pasos al día, frente a {b} antes.","menos":"Caminaste menos: {a} pasos al día, frente a {b} antes."}}',
 '{"pt":{"mais":"Últimos {dias} dias ({a_n} com dado, de {a_min} a {a_max}) e os {dias} anteriores ({b_n}, de {b_min} a {b_max}).","menos":"Últimos {dias} dias ({a_n} com dado, de {a_min} a {a_max}) e os {dias} anteriores ({b_n}, de {b_min} a {b_max})."},"en":{"mais":"Last {dias} days ({a_n} with data, {a_min} to {a_max}) and the {dias} before ({b_n}, {b_min} to {b_max}).","menos":"Last {dias} days ({a_n} with data, {a_min} to {a_max}) and the {dias} before ({b_n}, {b_min} to {b_max})."},"es":{"mais":"Últimos {dias} días ({a_n} con dato, de {a_min} a {a_max}) y los {dias} anteriores ({b_n}, de {b_min} a {b_max}).","menos":"Últimos {dias} días ({a_n} con dato, de {a_min} a {a_max}) y los {dias} anteriores ({b_n}, de {b_min} a {b_max})."}}'),

('N3-PAS-201', 'N3', 'estrato_semanal', 'G3', 'passos:util_x_fds', '["passos","calendario"]',
 '{"indicador":"passos","formato":"centena","min_a":8,"min_b":4,"pct_min":0.20,"prioridade":10}', '{semanal}',
 '{"pt":{"uteis":"Você anda mais durante a semana","fds":"Você anda mais no fim de semana"},"en":{"uteis":"You walk more on weekdays","fds":"You walk more on weekends"},"es":{"uteis":"Caminas más entre semana","fds":"Caminas más el fin de semana"}}',
 '{"pt":{"uteis":"Você anda mais durante a semana: {a} passos nos dias úteis contra {b} no sábado e domingo.","fds":"Você anda mais no fim de semana: {b} passos no sábado e domingo contra {a} nos dias úteis."},"en":{"uteis":"You walk more on weekdays: {a} steps against {b} on Saturday and Sunday.","fds":"You walk more on weekends: {b} steps on Saturday and Sunday against {a} on weekdays."},"es":{"uteis":"Caminas más entre semana: {a} pasos en días laborables frente a {b} el sábado y el domingo.","fds":"Caminas más el fin de semana: {b} pasos el sábado y el domingo frente a {a} en días laborables."}}',
 '{"pt":{"uteis":"{a_n} dias úteis (de {a_min} a {a_max}) e {b_n} de fim de semana (de {b_min} a {b_max}).","fds":"{a_n} dias úteis (de {a_min} a {a_max}) e {b_n} de fim de semana (de {b_min} a {b_max})."},"en":{"uteis":"{a_n} weekdays ({a_min} to {a_max}) and {b_n} weekend days ({b_min} to {b_max}).","fds":"{a_n} weekdays ({a_min} to {a_max}) and {b_n} weekend days ({b_min} to {b_max})."},"es":{"uteis":"{a_n} días laborables (de {a_min} a {a_max}) y {b_n} de fin de semana (de {b_min} a {b_max}).","fds":"{a_n} días laborables (de {a_min} a {a_max}) y {b_n} de fin de semana (de {b_min} a {b_max})."}}'),

('N3-SON-201', 'N3', 'estrato_semanal', 'G3', 'sono:util_x_fds', '["sono","calendario"]',
 '{"indicador":"sono","formato":"duracao","min_a":8,"min_b":4,"dif_min":30,"prioridade":20}', '{semanal}',
 '{"pt":{"fds":"Você dorme mais nos fins de semana","uteis":"Você dorme mais durante a semana"},"en":{"fds":"You sleep more on weekends","uteis":"You sleep more on weekdays"},"es":{"fds":"Duermes más los fines de semana","uteis":"Duermes más entre semana"}}',
 '{"pt":{"fds":"Você dorme {dif} a mais nos fins de semana: {b} contra {a} nos dias úteis.","uteis":"Você dorme {dif} a mais durante a semana: {a} contra {b} nos fins de semana."},"en":{"fds":"You sleep {dif} more on weekends: {b} against {a} on weekdays.","uteis":"You sleep {dif} more on weekdays: {a} against {b} on weekends."},"es":{"fds":"Duermes {dif} más los fines de semana: {b} frente a {a} entre semana.","uteis":"Duermes {dif} más entre semana: {a} frente a {b} los fines de semana."}}',
 '{"pt":{"fds":"{b_n} noites de fim de semana (de {b_min} a {b_max}) e {a_n} de dia útil (de {a_min} a {a_max}).","uteis":"{a_n} noites de dia útil (de {a_min} a {a_max}) e {b_n} de fim de semana (de {b_min} a {b_max})."},"en":{"fds":"{b_n} weekend nights ({b_min} to {b_max}) and {a_n} weekday nights ({a_min} to {a_max}).","uteis":"{a_n} weekday nights ({a_min} to {a_max}) and {b_n} weekend nights ({b_min} to {b_max})."},"es":{"fds":"{b_n} noches de fin de semana (de {b_min} a {b_max}) y {a_n} entre semana (de {a_min} a {a_max}).","uteis":"{a_n} noches entre semana (de {a_min} a {a_max}) y {b_n} de fin de semana (de {b_min} a {b_max})."}}'),

('N3-ENE-201', 'N3', 'estrato_semanal', 'G3', 'energia:util_x_fds', '["energia","calendario"]',
 '{"indicador":"energia","formato":"dezena","min_a":8,"min_b":4,"pct_min":0.15,"prioridade":25}', '{semanal}',
 '{"pt":{"fds":"Você registra mais calorias no fim de semana","uteis":"Você registra mais calorias durante a semana"},"en":{"fds":"You log more calories on weekends","uteis":"You log more calories on weekdays"},"es":{"fds":"Registras más calorías el fin de semana","uteis":"Registras más calorías entre semana"}}',
 '{"pt":{"fds":"Você registra {dif} kcal a mais por dia no fim de semana que nos dias úteis.","uteis":"Você registra {dif} kcal a mais por dia durante a semana que no fim de semana."},"en":{"fds":"You log {dif} kcal more a day on weekends than on weekdays.","uteis":"You log {dif} kcal more a day on weekdays than on weekends."},"es":{"fds":"Registras {dif} kcal más al día el fin de semana que entre semana.","uteis":"Registras {dif} kcal más al día entre semana que el fin de semana."}}',
 '{"pt":{"fds":"Só dias com registro: {a_n} úteis (de {a_min} a {a_max} kcal) e {b_n} de fim de semana (de {b_min} a {b_max} kcal).","uteis":"Só dias com registro: {a_n} úteis (de {a_min} a {a_max} kcal) e {b_n} de fim de semana (de {b_min} a {b_max} kcal)."},"en":{"fds":"Logged days only: {a_n} weekdays ({a_min} to {a_max} kcal) and {b_n} weekend days ({b_min} to {b_max} kcal).","uteis":"Logged days only: {a_n} weekdays ({a_min} to {a_max} kcal) and {b_n} weekend days ({b_min} to {b_max} kcal)."},"es":{"fds":"Solo días con registro: {a_n} laborables (de {a_min} a {a_max} kcal) y {b_n} de fin de semana (de {b_min} a {b_max} kcal).","uteis":"Solo días con registro: {a_n} laborables (de {a_min} a {a_max} kcal) y {b_n} de fin de semana (de {b_min} a {b_max} kcal)."}}')
on conflict (template_id) do nothing;

-- ============================================================
-- N41b: série diária, avaliador (dry-run) e renderizador
-- ============================================================

-- G1: só dia com registro válido (> 0). Ausência nunca vira zero. O filtro por
-- auth.uid() é explícito: a RLS de métricas também libera o profissional
-- vinculado, e aqui o dado é sempre o do próprio usuário.
create or replace function public.motor_serie(p_indicador text, p_inicio date, p_fim date)
returns table (dia date, valor numeric)
language sql stable security invoker set search_path = ''
as $$
  select m.data_referencia, m.passos::numeric
    from public.metricas_saude_diarias m
   where p_indicador = 'passos' and m.usuario_id_anonimo = (select auth.uid())
     and m.data_referencia between p_inicio and p_fim and m.passos > 0
  union all
  select m.data_referencia, m.minutos_sono::numeric
    from public.metricas_saude_diarias m
   where p_indicador = 'sono' and m.usuario_id_anonimo = (select auth.uid())
     and m.data_referencia between p_inicio and p_fim and m.minutos_sono > 0
  union all
  select c.data_coleta, sum((c.valor_jsonb -> 'totais' ->> 'calorias')::numeric)
    from public.coleta_diaria c
   where p_indicador = 'energia' and c.usuario_id = (select auth.uid())
     and c.atributo = 'refeicao' and c.data_coleta between p_inicio and p_fim
     and pg_catalog.jsonb_typeof(c.valor_jsonb -> 'totais' -> 'calorias') = 'number'
   group by c.data_coleta
  having sum((c.valor_jsonb -> 'totais' ->> 'calorias')::numeric) > 0
$$;

create or replace function public.motor_avaliar_gates(p_data_ref date default null, p_dias integer default 30)
returns jsonb
language plpgsql stable security invoker set search_path = ''
as $$
declare
  v_inicio_exec timestamptz := pg_catalog.clock_timestamp();
  v_fim date := coalesce(p_data_ref, current_date - 1);  -- D-1: dia fechado
  v_ini date;
  v_t record;
  v_lim numeric;
  v_ind text;
  v_a record;
  v_b record;
  v_direcao text;
  v_motivo text;
  v_dif numeric;
  v_chave text;
  v_candidatos jsonb := '[]'::jsonb;
  v_descartados jsonb := '[]'::jsonb;
  v_avaliados integer := 0;
begin
  if (select auth.uid()) is null then
    raise exception 'motor: sessão sem usuário' using errcode = '42501';
  end if;
  if p_dias is null or p_dias < 7 or p_dias > 366 then
    raise exception 'motor: janela inválida (7 a 366 dias)' using errcode = '22023';
  end if;
  v_ini := v_fim - (p_dias - 1);

  for v_t in
    select * from public.templates_descobertas t
     where t.ativo and not t.exige_profissional and t.gate in ('G1','G2','G3')
     order by t.template_id
  loop
    v_avaliados := v_avaliados + 1;
    v_ind := v_t.parametros ->> 'indicador';
    v_direcao := null;
    v_motivo := null;
    v_dif := null;
    select 0 as n, null::numeric as media, null::numeric as minimo, null::numeric as maximo into v_b;

    select l.limiar_minimo into v_lim from public.limiares_praticos l where l.indicador = v_ind;

    -- grupo A: janela inteira, período atual ou dias úteis
    select count(*)::int as n, avg(s.valor) as media, min(s.valor) as minimo, max(s.valor) as maximo
      into v_a
      from public.motor_serie(v_ind, v_ini, v_fim) s
     where v_t.familia <> 'estrato_semanal' or extract(isodow from s.dia) < 6;

    if v_lim is null then
      v_motivo := 'sem_limiar';
    elsif v_t.familia = 'media_periodo' then
      if v_a.n < (v_t.parametros ->> 'min_dias')::int then v_motivo := 'G1_poucos_dias';
      else v_direcao := 'valor';
      end if;
    elsif v_t.familia in ('periodo_anterior', 'estrato_semanal') then
      select count(*)::int as n, avg(s.valor) as media, min(s.valor) as minimo, max(s.valor) as maximo
        into v_b
        from public.motor_serie(
               v_ind,
               case when v_t.familia = 'periodo_anterior' then v_ini - p_dias else v_ini end,
               case when v_t.familia = 'periodo_anterior' then v_ini - 1 else v_fim end) s
       where v_t.familia <> 'estrato_semanal' or extract(isodow from s.dia) >= 6;

      if v_t.familia = 'periodo_anterior' then
        if v_a.n < (v_t.parametros ->> 'min_dias')::int or v_b.n < (v_t.parametros ->> 'min_dias')::int then
          v_motivo := 'G2_poucos_dias';
        elsif abs(v_a.n - v_b.n)::numeric / p_dias > (v_t.parametros ->> 'max_dif_cobertura')::numeric then
          v_motivo := 'G2_cobertura_desigual';
        end if;
      elsif v_a.n < (v_t.parametros ->> 'min_a')::int or v_b.n < (v_t.parametros ->> 'min_b')::int then
        v_motivo := 'G3_grupo_pequeno';
      end if;

      if v_motivo is null then
        v_dif := abs(v_a.media - v_b.media);
        if v_dif < greatest(
             v_lim,
             coalesce((v_t.parametros ->> 'dif_min')::numeric, 0),
             coalesce((v_t.parametros ->> 'pct_min')::numeric, 0) * least(v_a.media, v_b.media)) then
          v_motivo := 'abaixo_do_limiar';
        elsif v_t.familia = 'periodo_anterior' then
          v_direcao := case when v_a.media > v_b.media then 'mais' else 'menos' end;
        else
          v_direcao := case when v_a.media > v_b.media then 'uteis' else 'fds' end;
        end if;
      end if;
    else
      v_motivo := 'familia_nao_implementada';
    end if;

    if v_direcao is null then
      v_descartados := v_descartados
        || pg_catalog.jsonb_build_object('template_id', v_t.template_id, 'motivo', v_motivo);
      continue;
    end if;

    -- A chave não leva números: valor que muda não republica. Comparação entre
    -- períodos leva o mês (cadência do período comparado).
    v_chave := v_t.semantic_key || '|' || v_direcao || '|' || p_dias || 'd'
      || case when v_t.familia = 'periodo_anterior' then '|' || pg_catalog.to_char(v_fim, 'YYYY-MM') else '' end;

    v_candidatos := v_candidatos || pg_catalog.jsonb_build_object(
      'template_id', v_t.template_id,
      'versao', v_t.versao,
      'nivel', v_t.nivel,
      'gate', v_t.gate,
      'familia', v_t.familia,
      'indicador', v_ind,
      'direcao', v_direcao,
      'semantic_key', v_chave,
      'prioridade', coalesce((v_t.parametros ->> 'prioridade')::int, 100),
      'limiar', v_lim,
      'cobertura', pg_catalog.round(case v_t.familia
          when 'periodo_anterior' then (v_a.n + v_b.n)::numeric / (2 * p_dias)
          when 'estrato_semanal' then (v_a.n + v_b.n)::numeric / p_dias
          else v_a.n::numeric / p_dias end, 3),
      'valores', pg_catalog.jsonb_build_object(
          'a', pg_catalog.round(v_a.media, 1), 'b', pg_catalog.round(v_b.media, 1),
          'dif', pg_catalog.round(v_dif, 1), 'a_n', v_a.n, 'b_n', v_b.n, 'dias', p_dias),
      'dispersao', pg_catalog.jsonb_build_object(
          'a_min', v_a.minimo, 'a_max', v_a.maximo, 'b_min', v_b.minimo, 'b_max', v_b.maximo));
  end loop;

  -- Regra 22: conclusão, duração e candidatos avaliados.
  raise log 'motor_avaliar_gates: avaliados=% candidatos=% duracao_ms=%',
    v_avaliados, pg_catalog.jsonb_array_length(v_candidatos),
    pg_catalog.round(extract(epoch from pg_catalog.clock_timestamp() - v_inicio_exec) * 1000);

  return pg_catalog.jsonb_build_object(
    'janela', pg_catalog.jsonb_build_object('inicio', v_ini, 'fim', v_fim, 'dias', p_dias),
    'avaliados', v_avaliados,
    'candidatos', v_candidatos,
    'descartados', v_descartados);
end
$$;

-- Número em formato humano (regra de redação R7).
create or replace function public.motor_formatar(p_valor numeric, p_formato text, p_locale text)
returns text
language plpgsql immutable security invoker set search_path = ''
as $$
declare
  v_n numeric;
  v_t text;
begin
  if p_valor is null then return null; end if;
  if p_formato = 'duracao' then
    v_n := pg_catalog.round(p_valor);
    if v_n < 60 then
      return v_n::text || case p_locale when 'en' then ' minutes' else ' minutos' end;
    end if;
    return pg_catalog.div(v_n, 60)::text || 'h' || pg_catalog.lpad(pg_catalog.mod(v_n, 60)::text, 2, '0');
  end if;
  v_n := case p_formato
    when 'centena' then pg_catalog.round(p_valor, -2)
    when 'dezena' then pg_catalog.round(p_valor, -1)
    else pg_catalog.round(p_valor) end;
  v_t := pg_catalog.to_char(v_n, 'FM999,999,990');
  return case when p_locale = 'en' then v_t else pg_catalog.replace(v_t, ',', '.') end;
end
$$;

-- Título, corpo, contexto e procedência em pt/en/es, a partir do candidato.
-- Regra 30: a direção escolhe o TEXTO; variável só carrega número.
create or replace function public.motor_renderizar(p_candidato jsonb)
returns jsonb
language plpgsql stable security invoker set search_path = ''
as $$
declare
  v_t public.templates_descobertas%rowtype;
  v_direcao text := p_candidato ->> 'direcao';
  v_formato text;
  v_loc text;
  v_titulo text;
  v_corpo text;
  v_contexto text;
  v_chave text;
  v_valor text;
  v_saida jsonb := '{}'::jsonb;
begin
  select * into strict v_t from public.templates_descobertas t
   where t.template_id = p_candidato ->> 'template_id';
  v_formato := coalesce(v_t.parametros ->> 'formato', 'inteiro');

  foreach v_loc in array array['pt', 'en', 'es'] loop
    v_titulo := v_t.titulo_i18n -> v_loc ->> v_direcao;
    v_corpo := v_t.corpo_i18n -> v_loc ->> v_direcao;
    v_contexto := v_t.contexto_i18n -> v_loc ->> v_direcao;

    for v_chave, v_valor in
      select e.key, e.value
        from pg_catalog.jsonb_each_text((p_candidato -> 'valores') || (p_candidato -> 'dispersao')) e
    loop
      v_valor := public.motor_formatar(
        v_valor::numeric,
        case when v_chave in ('a_n', 'b_n', 'dias') then 'inteiro' else v_formato end,
        v_loc);
      if v_valor is not null then
        v_titulo := pg_catalog.replace(v_titulo, '{' || v_chave || '}', v_valor);
        v_corpo := pg_catalog.replace(v_corpo, '{' || v_chave || '}', v_valor);
        v_contexto := pg_catalog.replace(v_contexto, '{' || v_chave || '}', v_valor);
      end if;
    end loop;

    -- Regra 23: texto ausente ou variável sem valor não vai para a tela.
    if v_titulo is null or v_corpo is null or v_contexto is null
       or v_titulo || v_corpo || v_contexto ~ '\{[a-z_]+\}' then
      raise exception 'motor: template % incompleto (%, %)', v_t.template_id, v_loc, v_direcao;
    end if;

    v_saida := v_saida || pg_catalog.jsonb_build_object(v_loc, pg_catalog.jsonb_build_object(
      'titulo', v_titulo, 'corpo', v_corpo, 'contexto', v_contexto,
      'procedencia', v_t.procedencia_i18n ->> v_loc));
  end loop;
  return v_saida;
end
$$;

-- ============================================================
-- N41c: seleção e anti-repetição
-- ============================================================
-- Ordem só por critério declarado antes (Regra 28, proibição 3): família menos
-- recentemente publicada, depois prioridade do template. NUNCA pelo tamanho da
-- diferença. N1 e SUPORTE nunca são cartão.
create or replace function public.motor_selecionar_descoberta()
returns jsonb
language plpgsql volatile security definer set search_path = ''
as $$
declare
  v_uid uuid := (select auth.uid());
  v_avaliacao jsonb;
  v_c jsonb;
  v_max integer;
  v_hoje integer;
  v_publicadas integer := 0;
begin
  if v_uid is null then
    raise exception 'motor: sessão sem usuário' using errcode = '42501';
  end if;
  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtext('motor:' || v_uid::text));

  select c.valor::int into v_max from public.configuracoes_sistema c
   where c.chave = 'motor_max_descobertas_por_dia';
  if v_max is null then
    raise exception 'motor: motor_max_descobertas_por_dia não configurado';
  end if;

  select count(*)::int into v_hoje from public.descobertas_publicadas d
   where d.usuario_id = v_uid and d.publicado_em::date = current_date;
  if v_hoje >= v_max then
    return pg_catalog.jsonb_build_object('publicadas', 0, 'motivo', 'limite_do_dia');
  end if;

  v_avaliacao := public.motor_avaliar_gates();

  for v_c in
    select c.value
      from pg_catalog.jsonb_array_elements(v_avaliacao -> 'candidatos') c
     where c.value ->> 'nivel' not in ('N1', 'SUPORTE')
       and not exists (
             select 1 from public.descobertas_publicadas d
              where d.usuario_id = v_uid and d.semantic_key = c.value ->> 'semantic_key')
     order by (
             select max(d.publicado_em) from public.descobertas_publicadas d
               join public.templates_descobertas t on t.template_id = d.template_id
              where d.usuario_id = v_uid and t.semantic_key like (c.value ->> 'indicador') || ':%'
           ) asc nulls first,
           (c.value ->> 'prioridade')::int,
           c.value ->> 'template_id'
     limit (v_max - v_hoje)
  loop
    insert into public.descobertas_publicadas
      (usuario_id, template_id, versao_template, texto_renderizado, valores,
       janela_inicio, janela_fim, cobertura, dispersao, semantic_key)
    values
      (v_uid, v_c ->> 'template_id', (v_c ->> 'versao')::int, public.motor_renderizar(v_c), v_c -> 'valores',
       (v_avaliacao -> 'janela' ->> 'inicio')::date, (v_avaliacao -> 'janela' ->> 'fim')::date,
       (v_c ->> 'cobertura')::numeric, v_c -> 'dispersao', v_c ->> 'semantic_key')
    on conflict (usuario_id, semantic_key) do nothing;
    v_publicadas := v_publicadas + 1;
  end loop;

  raise log 'motor_selecionar_descoberta: publicadas=%', v_publicadas;
  return pg_catalog.jsonb_build_object('publicadas', v_publicadas);
end
$$;

revoke execute on function
  public.motor_serie(text, date, date),
  public.motor_avaliar_gates(date, integer),
  public.motor_formatar(numeric, text, text),
  public.motor_renderizar(jsonb),
  public.motor_selecionar_descoberta()
  from public, anon, authenticated;
grant execute on function
  public.motor_serie(text, date, date),
  public.motor_avaliar_gates(date, integer),
  public.motor_selecionar_descoberta()
  to authenticated;
