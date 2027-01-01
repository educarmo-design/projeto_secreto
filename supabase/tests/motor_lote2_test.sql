-- Lote 2 com usuário sintético (período atual e anterior). Termina SEMPRE em
-- raise exception: nada fica gravado. Sucesso = mensagem com "LOTE2_OK".
--   supabase db query --linked -f supabase/tests/motor_lote2_test.sql
do $$
declare
  u uuid := gen_random_uuid();
  k integer;
  d date;
  atual boolean;
  v_aval jsonb;
  v_ids text[];
  v_falta text[];
  v_textos jsonb;
  v_t record;
  v_dir text;
  v_q integer := 0;
begin
  insert into auth.users (id, email) values (u, 'lote2-' || u || '@teste.invalid');
  for k in 1..60 loop
    d := current_date - k;
    atual := k <= 30;
    insert into public.metricas_saude_diarias
      (usuario_id_anonimo, data_referencia, passos, distancia_metros, andares_subidos, minutos_sono,
       sono_profundo_minutos, fc_repouso, sono_offset_minutos, origem)
    values (u, d,
      case when atual then 3000 + k * 200 else 12000 end,
      case when not atual then 10000 when extract(isodow from d) >= 6 then 3000 else 6000 end,
      case when atual then 5 else 20 end,
      -- noite de sexta (data = sábado) mais longa
      case when not atual then 480 when extract(isodow from d) = 6 then 500 else 420 end,
      case when atual then 60 else 90 end,
      case when atual then 55 else 60 end, -180, 'teste');
    -- quartas: duas corridas (curta e longa)
    if atual and extract(isodow from d) = 3 then
      insert into public.atividades_fisicas_treinos (usuario_id, tipo_atividade_codigo, inicio_atividade, fim_atividade, fc_media, origem)
      values (u, 'RUNNING', d + interval '12 hours', d + interval '12 hours 20 min', 120, 'teste'),
             (u, 'RUNNING', d + interval '18 hours', d + interval '19 hours 10 min', 150, 'teste');
    end if;
    if atual and extract(isodow from d) = 2 and v_q = 0 then
      v_q := 1;
      insert into public.atividades_fisicas_treinos (usuario_id, tipo_atividade_codigo, inicio_atividade, fim_atividade, origem)
      values (u, 'PILATES', d + interval '12 hours', d + interval '13 hours', 'teste');
    end if;
    if not atual and k <= 46 then
      insert into public.atividades_fisicas_treinos (usuario_id, tipo_atividade_codigo, inicio_atividade, fim_atividade, origem)
      values (u, 'RUNNING', d + interval '12 hours', d + interval '13 hours', 'teste');
    end if;
  end loop;
  insert into public.atividades_fisicas_treinos (usuario_id, tipo_atividade_codigo, inicio_atividade, fim_atividade, origem)
  values (u, 'RUNNING', current_date - 75 + interval '12 hours', current_date - 75 + interval '13 hours', 'teste');

  perform set_config('request.jwt.claims', json_build_object('sub', u, 'role', 'authenticated')::text, true);
  set local role authenticated;
  v_aval := public.motor_avaliar_gates();
  select array_agg(c ->> 'template_id') into v_ids from jsonb_array_elements(v_aval -> 'candidatos') c;
  select array_agg(x) into v_falta from unnest(array[
    'N2-DIS-001','N2-AND-001','N2-SON-001','N2-SON-002','N2-FCR-001','N2-TRE-001','N2-TRE-002',
    'N3-PAS-501','N3-SON-302','N3-DIS-201','N3-PAS-701','N3-TRE-701','N3-TRE-201','N3-TRE-301',
    'N3-TRE-401','N3-TRE-501','N3-FCM-401','N3-VOL-001']) x
   where not x = any(v_ids);
  if v_falta is not null then
    raise exception 'LOTE2_FALHA: sem candidato %, descartados=%', v_falta, v_aval -> 'descartados';
  end if;
  reset role;
  select jsonb_object_agg(c ->> 'template_id', public.motor_renderizar(c) -> 'pt' ->> 'corpo') into v_textos
    from jsonb_array_elements(v_aval -> 'candidatos') c
   where (c ->> 'prioridade')::int between 31 and 48;

  -- fontes misturadas nos dois períodos: sono profundo e FC não comparam
  update public.metricas_saude_diarias set origem = 'outra'
   where usuario_id_anonimo = u and data_referencia = current_date - 40;
  set local role authenticated;
  if exists (select 1 from jsonb_array_elements(public.motor_avaliar_gates() -> 'candidatos') c
              where c ->> 'template_id' in ('N2-SON-002', 'N2-FCR-001')) then
    raise exception 'LOTE2_FALHA: comparou fontes diferentes';
  end if;
  reset role;

  for v_t in select template_id, titulo_i18n from public.templates_descobertas
              where (parametros ->> 'prioridade')::int between 31 and 48 loop
    for v_dir in select jsonb_object_keys(v_t.titulo_i18n -> 'pt') loop
        perform public.motor_renderizar(jsonb_build_object('template_id', v_t.template_id, 'direcao', v_dir,
          'valores', '{"a":412,"b":465,"dif":53,"a_n":21,"b_n":8,"dias":30,"n":20,"min":35,"max":56,"n_fora":5,"pct":70,"dia":"noite:3","sequencia":7,"limiar":7000,"pausa":3,"uteis":12,"no_dia":8,"modalidade":"modalidade:corrida","h_a":440,"mod_a":"modalidade:corrida","h_b":190,"mod_b":"modalidade:pilates"}'::jsonb,
          'dispersao', '{"a_min":300,"a_max":500,"b_min":350,"b_max":560}'::jsonb));
    end loop;
  end loop;

  if has_function_privilege('anon', 'public.motor_calcular_lote2(text,jsonb,date,date)', 'execute')
     or has_function_privilege('anon', 'public.motor_treinos(date,date)', 'execute') then
    raise exception 'LOTE2_FALHA: anon executa função';
  end if;

  raise exception 'LOTE2_OK textos=%', v_textos;
end $$;
