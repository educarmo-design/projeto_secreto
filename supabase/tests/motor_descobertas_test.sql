-- Verificação do Motor de Descobertas (N41a-c). Não grava nada: o bloco termina
-- em exceção de propósito, que desfaz tudo e devolve o resultado na mensagem.
--   supabase db query --linked -f supabase/tests/motor_descobertas_test.sql
-- Passou se a mensagem contém "MOTOR_OK".
do $$
declare
  v_uid uuid;
  v_aval jsonb;
  v_p1 jsonb;
  v_p2 jsonb;
  v_textos jsonb;
  v_qtd int;
  v_negado boolean;
  v_tabela text;
  v_t record;
  v_dir text;
  v_render jsonb := '{}'::jsonb;
begin
  select id into strict v_uid from auth.users where email = 'atleta1000@teste.com';

  -- estrutura: 4 tabelas com RLS, 8 limiares, anon sem nada
  select count(*) into v_qtd from pg_catalog.pg_class c
   where c.relnamespace = 'public'::regnamespace and c.relrowsecurity
     and c.relname in ('templates_descobertas','perguntas_analiticas','limiares_praticos','descobertas_publicadas');
  if v_qtd <> 4 then raise exception 'FALHA: RLS em % de 4 tabelas', v_qtd; end if;
  if (select count(*) from public.limiares_praticos where indicador in ('sono','passos','fc_repouso','peso','energia','proteina','agua','duracao_treino')) <> 8 then raise exception 'FALHA: limiares'; end if;
  foreach v_tabela in array array['templates_descobertas','perguntas_analiticas','limiares_praticos','descobertas_publicadas'] loop
    if has_table_privilege('anon', 'public.' || v_tabela, 'select,insert,update,delete') then
      raise exception 'FALHA: anon acessa %', v_tabela;
    end if;
    if has_table_privilege('authenticated', 'public.' || v_tabela, 'insert,update,delete') then
      raise exception 'FALHA: cliente escreve em %', v_tabela;
    end if;
  end loop;
  if has_function_privilege('anon', 'public.motor_selecionar_descoberta()', 'execute')
     or has_function_privilege('anon', 'public.motor_avaliar_gates(date,integer)', 'execute') then
    raise exception 'FALHA: anon executa função do motor';
  end if;

  -- sessão simulada do usuário de teste
  perform set_config('request.jwt.claims', json_build_object('sub', v_uid, 'role', 'authenticated')::text, true);
  set local role authenticated;

  v_aval := public.motor_avaliar_gates();

  v_negado := false;
  begin
    insert into public.descobertas_publicadas (usuario_id) values (v_uid);
  exception when insufficient_privilege then v_negado := true;
  end;
  if not v_negado then raise exception 'FALHA: cliente conseguiu inserir descoberta'; end if;

  v_p1 := public.motor_selecionar_descoberta();
  v_p2 := public.motor_selecionar_descoberta();
  if (v_p2 ->> 'publicadas')::int <> 0 then raise exception 'FALHA: segunda execução publicou %', v_p2; end if;
  select jsonb_agg(jsonb_build_object('template', template_id, 'chave', semantic_key, 'pt', texto_renderizado -> 'pt'))
    into v_textos from public.descobertas_publicadas;

  -- anti-repetição além do limite diário: com o limite alto, cada chave sai uma vez
  reset role;
  update public.configuracoes_sistema set valor = '99' where chave = 'motor_max_descobertas_por_dia';
  set local role authenticated;
  perform public.motor_selecionar_descoberta();
  v_p2 := public.motor_selecionar_descoberta();
  if (v_p2 ->> 'publicadas')::int <> 0 then raise exception 'FALHA: republicou %', v_p2; end if;
  select jsonb_agg(jsonb_build_object('template', template_id, 'chave', semantic_key, 'pt', texto_renderizado -> 'pt'))
    into v_textos from public.descobertas_publicadas;
  if exists (select 1 from public.descobertas_publicadas where template_id like 'N1-%') then
    raise exception 'FALHA: N1 virou cartão';
  end if;

  -- limiar prático: subindo o de passos, o candidato de passos some
  reset role;
  update public.limiares_praticos set limiar_minimo = 1000000 where indicador = 'passos';
  set local role authenticated;
  if exists (select 1 from jsonb_array_elements(public.motor_avaliar_gates() -> 'candidatos') c
              where c ->> 'indicador' = 'passos'
                and c ->> 'familia' in ('periodo_anterior', 'estrato_semanal', 'dia_semana')) then
    raise exception 'FALHA: candidato abaixo do limiar apareceu';
  end if;

  -- todos os textos: cada template, cada direção (o renderizador falha se
  -- sobrar variável ou faltar texto em pt, en ou es)
  reset role;
  for v_t in select template_id, titulo_i18n from public.templates_descobertas
              where familia in ('media_periodo', 'periodo_anterior', 'estrato_semanal') loop
    for v_dir in select jsonb_object_keys(v_t.titulo_i18n -> 'pt') loop
      v_render := v_render || jsonb_build_object(v_t.template_id || ':' || v_dir, public.motor_renderizar(jsonb_build_object(
        'template_id', v_t.template_id, 'direcao', v_dir,
        'valores', '{"a":412,"b":465,"dif":53,"a_n":21,"b_n":8,"dias":30}'::jsonb,
        'dispersao', '{"a_min":300,"a_max":500,"b_min":350,"b_max":560}'::jsonb)) -> 'pt' ->> 'corpo');
    end loop;
  end loop;

  raise exception 'MOTOR_OK primeira=% descartados=% textos=% render=%', v_p1, v_aval -> 'descartados', v_textos, v_render;
end
$$;
