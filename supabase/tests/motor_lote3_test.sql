-- Lote 3 com usuário sintético (três janelas de 30 dias). Termina SEMPRE em
-- raise exception: nada fica gravado. Sucesso = mensagem com "LOTE3_OK".
--   supabase db query --linked -f supabase/tests/motor_lote3_test.sql
do $$
declare
  u uuid := gen_random_uuid();
  k integer;
  d date;
  w integer;           -- 1 = janela atual, 2 = anterior, 3 = a antes dela
  v_fds boolean;
  v_i timestamptz;
  v_passos integer;
  v_extra integer := 0;
  v_aval jsonb;
  v_ids text[];
  v_falta text[];
  v_textos jsonb;
  v_r jsonb;
  v_t record;
  v_dir text;

begin
  insert into auth.users (id, email) values (u, 'lote3-' || u || '@teste.invalid');
  for k in 1..90 loop
    d := current_date - k;
    w := (k - 1) / 30 + 1;
    v_fds := extract(isodow from d) >= 6;
    v_passos := case w when 1 then (case when v_fds then 15000 else 16000 end)
                       else (case when v_fds then 3000 else 6000 end) end;
    if w = 2 and not v_fds and v_extra < 6 then v_passos := 40000; v_extra := v_extra + 1; end if;
    -- atual: deita sempre 23h30; antes: alterna 22h e 00h
    v_i := (d::timestamp + case when w = 1 then interval '150 min'
                                when k % 2 = 0 then interval '60 min' else interval '180 min' end) at time zone 'UTC';
    insert into public.metricas_saude_diarias
      (usuario_id_anonimo, data_referencia, passos, minutos_sono, sono_profundo_minutos, sono_acordado_minutos,
       fc_repouso, sono_inicio, sono_fim, sono_offset_minutos, origem)
    values (u, d, v_passos, 420, case when w = 1 then 100 else 60 end, case when w = 1 then 30 else 60 end,
       case w when 1 then 55 when 2 then 58 else 62 end, v_i, v_i + interval '420 min', -180, 'teste');
  end loop;
  -- atual: 10 corridas de 30 min em dias seguidos
  insert into public.atividades_fisicas_treinos (usuario_id, tipo_atividade_codigo, inicio_atividade, fim_atividade, passos_totais, origem)
  select u, 'RUNNING', current_date - g + interval '12 hours', current_date - g + interval '12 hours 30 min', 2000, 'teste'
    from generate_series(1, 10) g;
  -- anterior: 14 sessões de 60 min, dia sim dia não (8 corridas, 6 de força)
  insert into public.atividades_fisicas_treinos (usuario_id, tipo_atividade_codigo, inicio_atividade, fim_atividade, origem)
  select u, case when g < 8 then 'RUNNING' else 'STRENGTH_TRAINING' end,
         current_date - (31 + g * 2) + interval '12 hours', current_date - (31 + g * 2) + interval '13 hours', 'teste'
    from generate_series(0, 13) g;

  perform set_config('request.jwt.claims', json_build_object('sub', u, 'role', 'authenticated')::text, true);
  set local role authenticated;
  v_aval := public.motor_avaliar_gates();
  select array_agg(c ->> 'template_id') into v_ids from jsonb_array_elements(v_aval -> 'candidatos') c;
  select array_agg(x) into v_falta from unnest(array[
    'N5-SON-001','N5-SON-009','N5-SON-008','N5-SON-010','N5-PAS-001','N5-PAS-002','N5-PAS-004',
    'N5-TRE-001','N5-VOL-001','N5-TRE-004','N5-FCR-001','N5-COO-001','N4-PAS-TRE-001','N3-INT-910']) x
   where not x = any(v_ids);
  if v_falta is not null then
    raise exception 'LOTE3_FALHA: sem candidato %, descartados=%', v_falta, v_aval -> 'descartados';
  end if;
  reset role;
  select jsonb_object_agg(c ->> 'template_id', public.motor_renderizar(c) -> 'pt' ->> 'corpo') into v_textos
    from jsonb_array_elements(v_aval -> 'candidatos') c where (c ->> 'prioridade')::int between 51 and 68;

  -- publica e grava a pergunta da biblioteca no cruzamento
  update public.configuracoes_sistema set valor = '99' where chave = 'motor_max_descobertas_por_dia';
  set local role authenticated;
  perform public.motor_selecionar_descoberta();
  if not exists (select 1 from public.descobertas_publicadas
                  where usuario_id = u and template_id = 'N4-PAS-TRE-001' and pergunta_id = 'P07') then
    raise exception 'LOTE3_FALHA: N4 sem pergunta_id';
  end if;

  -- pergunta desativada: o cruzamento some
  reset role;
  update public.perguntas_analiticas set ativo = false where pergunta_id = 'P07';
  set local role authenticated;
  if exists (select 1 from jsonb_array_elements(public.motor_avaliar_gates() -> 'candidatos') c
              where c ->> 'template_id' = 'N4-PAS-TRE-001') then
    raise exception 'LOTE3_FALHA: cruzou sem pergunta ativa';
  end if;
  reset role;
  update public.perguntas_analiticas set ativo = true where pergunta_id = 'P07';

  -- sem diferença entre os grupos: vale o N3-NEA-001, não o N4
  update public.atividades_fisicas_treinos set passos_totais = 0 where usuario_id = u;
  set local role authenticated;
  select c into v_r from jsonb_array_elements(public.motor_avaliar_gates() -> 'candidatos') c
   where c ->> 'template_id' = 'N3-NEA-001';
  if v_r is null then raise exception 'LOTE3_FALHA: sem NEA'; end if;
  reset role;
  v_textos := v_textos || jsonb_build_object('N3-NEA-001', public.motor_renderizar(v_r) -> 'pt' ->> 'corpo');

  -- passos do treino maiores que os do dia: nenhum dos dois publica
  update public.atividades_fisicas_treinos set passos_totais = 999999 where usuario_id = u;
  set local role authenticated;
  if exists (select 1 from jsonb_array_elements(public.motor_avaliar_gates() -> 'candidatos') c
              where c ->> 'template_id' in ('N3-NEA-001', 'N4-PAS-TRE-001')) then
    raise exception 'LOTE3_FALHA: usou passos inconsistentes';
  end if;

  -- qualidade: 3 dias sem nada, 3 só com passos e uma segunda fonte
  reset role;
  delete from public.metricas_saude_diarias where usuario_id_anonimo = u and data_referencia >= current_date - 3;
  update public.metricas_saude_diarias set minutos_sono = null
   where usuario_id_anonimo = u and data_referencia between current_date - 6 and current_date - 4;
  update public.metricas_saude_diarias set origem = 'outra'
   where usuario_id_anonimo = u and data_referencia = current_date - 20;
  set local role authenticated;
  v_aval := public.motor_avaliar_gates();
  reset role;
  if (select count(*) from jsonb_array_elements(v_aval -> 'candidatos') c
       where c ->> 'template_id' in ('SUP-003', 'SUP-005', 'SUP-017')) <> 3 then
    raise exception 'LOTE3_FALHA: suporte, descartados=%', v_aval -> 'descartados';
  end if;
  if exists (select 1 from jsonb_array_elements(v_aval -> 'candidatos') c where c ->> 'template_id' like 'N5-%') then
    raise exception 'LOTE3_FALHA: comparou fontes diferentes';
  end if;
  v_textos := v_textos || (select jsonb_object_agg(c ->> 'template_id', public.motor_renderizar(c) -> 'pt' ->> 'corpo')
    from jsonb_array_elements(v_aval -> 'candidatos') c where c ->> 'template_id' like 'SUP-%');
  -- SUPORTE nunca é publicado
  if exists (select 1 from public.descobertas_publicadas where usuario_id = u and template_id like 'SUP-%') then
    raise exception 'LOTE3_FALHA: SUPORTE virou cartão';
  end if;
  set local role authenticated;
  perform public.motor_selecionar_descoberta();
  if exists (select 1 from public.descobertas_publicadas where usuario_id = u and template_id like 'SUP-%') then
    raise exception 'LOTE3_FALHA: SUPORTE virou cartão';
  end if;
  reset role;

  -- cada direção de cada template do lote renderiza nos 3 idiomas
  for v_t in select template_id, titulo_i18n from public.templates_descobertas
              where (parametros ->> 'prioridade')::int between 51 and 68 loop
    for v_dir in select jsonb_object_keys(v_t.titulo_i18n -> 'pt') loop
      perform public.motor_renderizar(jsonb_build_object('template_id', v_t.template_id, 'direcao', v_dir,
        'valores', '{"antes":62,"depois":31,"a_n":21,"b_n":28,"dias":30,"min_a":1380,"max_a":1440,"min_b":1350,"max_b":1400,"top":6,"modalidade":"Modalidade:corrida","m_a":62,"m_b":58,"m_c":55,"var_a":68,"var_b":31,"dif":1700,"passos":4100,"horas":150,"n":20,"min":30,"max":600}'::jsonb,
        'dispersao', '{"a_min":3000,"a_max":9000,"b_min":2000,"b_max":8000}'::jsonb));
    end loop;
  end loop;

  if has_function_privilege('anon', 'public.motor_calcular_lote3(text,jsonb,date,date)', 'execute')
     or has_function_privilege('anon', 'public.motor_noites(date,date)', 'execute')
     or has_function_privilege('anon', 'public.motor_uma_fonte(date,date)', 'execute') then
    raise exception 'LOTE3_FALHA: anon executa função';
  end if;

  raise exception 'LOTE3_OK textos=%', v_textos;
end $$;
