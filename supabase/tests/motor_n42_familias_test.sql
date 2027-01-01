-- Famílias da N42 com um usuário sintético. Termina SEMPRE em raise exception:
-- nada fica gravado. Sucesso = mensagem contendo "N42_OK".
--   supabase db query --linked -f supabase/tests/motor_n42_familias_test.sql
do $$
declare
  u uuid := gen_random_uuid();
  vazio uuid := gen_random_uuid();
  k integer;
  d date;
  v_min integer;
  v_ini_sono timestamptz;
  v_aval jsonb;
  v_ids text[];
  v_falta text[];
  v_r jsonb;
  v_t record;
  v_dir text;
  v_textos jsonb;
begin
  insert into auth.users (id, email) values (u, 'n42-' || u || '@teste.invalid'),
                                            (vazio, 'n42-' || vazio || '@teste.invalid');
  for k in 1..30 loop
    d := current_date - k;
    -- deitar sempre 23h (UTC-3); noite de domingo curta; fim de semana longo
    v_min := case extract(isodow from d) when 1 then 300 when 6 then 540 when 7 then 540
                  else 420 + (k % 5) * 15 end;
    v_ini_sono := (d::timestamp + interval '2 hours') at time zone 'UTC';
    insert into public.metricas_saude_diarias
      (usuario_id_anonimo, data_referencia, passos, minutos_sono, sono_inicio, sono_fim,
       sono_offset_minutos, calorias_totais, origem)
    values (u, d, case when extract(isodow from d) = 3 then 30000 else 3000 end, v_min,
            v_ini_sono, v_ini_sono + make_interval(mins => v_min), -180, 2400, 'teste');
    insert into public.coleta_diaria (usuario_id, atributo, data_coleta, criado_em, tipo_refeicao, origem, valor_jsonb)
    select u, 'refeicao', d, (d::timestamp + m.hora) at time zone 'UTC', m.tipo, 'teste',
           jsonb_build_object(
             'itens', jsonb_build_array(jsonb_build_object('nome', m.prato, 'calorias', m.kcal),
                                        jsonb_build_object('nome', 'extra ' || ((k + m.n) % 12), 'calorias', 30)),
             'totais', jsonb_build_object('calorias', m.kcal + 30, 'proteinas_g', m.prot))
      from (values (1, 'cafe_da_manha', interval '10 hours', 'pao', 150, 10),
                   (2, 'almoco', interval '15 hours', 'arroz', 600, 25),
                   (3, 'jantar', interval '23 hours', 'frango', 600, 60)) m(n, tipo, hora, prato, kcal, prot);
  end loop;
  insert into public.atividades_fisicas_treinos (usuario_id, tipo_atividade_codigo, inicio_atividade, fim_atividade, origem)
  select u, case when g <= 9 then 'RUNNING' else 'STRENGTH_TRAINING' end,
         (current_date - g) + interval '12 hours',
         (current_date - g) + interval '12 hours' + case when g <= 9 then interval '60 min' else interval '20 min' end,
         'teste'
    from generate_series(1, 11) g;
  insert into public.anamneses (usuario_id, objetivo_codigo, altura_cm, status_vigencia, resultado_motor_v1)
  values (u, 'reduzir_gordura_corporal', 170, 'ativo', '{"tdee_medio": 2000}');

  perform set_config('request.jwt.claims', json_build_object('sub', u, 'role', 'authenticated')::text, true);
  set local role authenticated;

  v_aval := public.motor_avaliar_gates();
  select array_agg(c ->> 'template_id') into v_ids from jsonb_array_elements(v_aval -> 'candidatos') c;
  select array_agg(x) into v_falta from unnest(array[
    'N3-SON-401','N3-PAS-101','N2-FOS-001','N3-PAS-201','N3-SON-202','N3-REP-101','N3-PRO-101',
    'N3-SON-402','N3-INT-901','N3-PAS-301','N3-SON-301','N3-TRE-801','N3-PAS-401','N1-PAS-001']) x
   where not x = any(v_ids);
  if v_falta is not null then
    raise exception 'N42_FALHA: sem candidato %, descartados=%', v_falta, v_aval -> 'descartados';
  end if;

  -- seleção publica (renderizando com os valores calculados) e não repete
  reset role;
  update public.configuracoes_sistema set valor = '99' where chave = 'motor_max_descobertas_por_dia';
  set local role authenticated;
  v_r := public.motor_selecionar_descoberta();
  if (public.motor_selecionar_descoberta() ->> 'publicadas')::int <> 0 then
    raise exception 'N42_FALHA: republicou';
  end if;
  if exists (select 1 from public.descobertas_publicadas where usuario_id = u and template_id = 'N1-PAS-001') then
    raise exception 'N42_FALHA: N1 virou cartão';
  end if;
  select jsonb_object_agg(template_id, texto_renderizado -> 'pt' ->> 'corpo') into v_textos
    from public.descobertas_publicadas where usuario_id = u;

  -- faixa habitual precisa de noites espalhadas
  reset role;
  update public.metricas_saude_diarias
     set minutos_sono = 360 + (((current_date - data_referencia) * 7) % 30) * 6
   where usuario_id_anonimo = u;
  set local role authenticated;
  select c into v_r from jsonb_array_elements(public.motor_avaliar_gates() -> 'candidatos') c
   where c ->> 'template_id' = 'N3-SON-501';
  if v_r is null then raise exception 'N42_FALHA: sem faixa habitual'; end if;
  reset role;
  v_textos := v_textos || jsonb_build_object('N3-SON-501', public.motor_renderizar(v_r) -> 'pt' ->> 'corpo',
    'N1-PAS-001', (select public.motor_renderizar(c) -> 'pt' ->> 'corpo'
                     from jsonb_array_elements(v_aval -> 'candidatos') c where c ->> 'template_id' = 'N1-PAS-001'));

  -- cada direção de cada template renderiza nos 3 idiomas (falha se sobrar variável)
  for v_t in select template_id, titulo_i18n from public.templates_descobertas
              where (parametros ->> 'prioridade')::int < 31 loop
    for v_dir in select jsonb_object_keys(v_t.titulo_i18n -> 'pt') loop
      perform public.motor_renderizar(jsonb_build_object('template_id', v_t.template_id, 'direcao', v_dir,
        'valores', '{"a":412,"b":465,"dif":53,"a_n":21,"b_n":8,"dias":30,"n":20,"n_dias":6,"n_resto":14,"passos_resto":5400,"declarado":2330,"medido":2640,"var_dormir":22,"var_acordar":47,"n_poucos":5,"n_total":34,"refeicao":"refeicao:jantar","g_ref":58,"g_dia":112,"min":320,"max":520,"horas":760,"n_fora":5,"pct":70,"dia":"dia:3","modalidade":"Modalidade:corrida","outras":["modalidade:musculacao","modalidade:caminhada"],"multiplo":4,"passos_total":234600,"km":176}'::jsonb,
        'dispersao', '{"a_min":300,"a_max":500,"b_min":350,"b_max":560,"min":300,"max":500}'::jsonb));
    end loop;
  end loop;

  -- sem dado nenhum: nada é candidato e nada quebra
  perform set_config('request.jwt.claims', json_build_object('sub', vazio, 'role', 'authenticated')::text, true);
  set local role authenticated;
  v_r := public.motor_avaliar_gates();
  if jsonb_array_length(v_r -> 'candidatos') <> 0 then
    raise exception 'N42_FALHA: candidato sem dado %', v_r -> 'candidatos';
  end if;

  reset role;
  if has_function_privilege('anon', 'public.motor_calcular_familia(text,jsonb,date,date)', 'execute')
     or has_function_privilege('anon', 'public.motor_rotulo(jsonb,text)', 'execute') then
    raise exception 'N42_FALHA: anon executa função';
  end if;

  raise exception 'N42_OK textos=%', v_textos;
end $$;
