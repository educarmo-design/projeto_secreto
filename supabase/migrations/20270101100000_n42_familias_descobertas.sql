-- N42: famílias de cálculo e os 14 templates restantes do relatório inicial
-- (Catálogo v2.1, seções 8 e 12). Segurança (decisão 97): funções INVOKER,
-- search_path vazio, EXECUTE nominal. Nenhum SECURITY DEFINER novo.

insert into public.templates_descobertas
  (template_id, nivel, familia, gate, semantic_key, dados_exigidos, parametros, cadencia_permitida,
   titulo_i18n, corpo_i18n, contexto_i18n)
values
('N3-SON-401', 'N3', 'regularidade_sono', 'G3', 'sono:regularidade', '["sono_instantes"]',
 '{"indicador":"sono","formato":"duracao","min_dias":18,"dif_min":15,"prioridade":1}', '{dashboard}',
 '{"pt":{"dormir":"Você dorme mais no mesmo horário do que acorda","acordar":"Você acorda mais no mesmo horário do que dorme"},"en":{"dormir":"Your bedtime is steadier than your wake time","acordar":"Your wake time is steadier than your bedtime"},"es":{"dormir":"Te acuestas a una hora más regular de la que te levantas","acordar":"Te levantas a una hora más regular de la que te acuestas"}}',
 '{"pt":{"dormir":"Suas idas para a cama variaram {var_dormir}; seus despertares, {var_acordar}.","acordar":"Seus despertares variaram {var_acordar}; suas idas para a cama, {var_dormir}."},"en":{"dormir":"Your bedtimes varied by {var_dormir}; your wake times, by {var_acordar}.","acordar":"Your wake times varied by {var_acordar}; your bedtimes, by {var_dormir}."},"es":{"dormir":"Tu hora de acostarte varió {var_dormir}; la de despertar, {var_acordar}.","acordar":"Tu hora de despertar varió {var_acordar}; la de acostarte, {var_dormir}."}}',
 '{"pt":{"dormir":"Com base em {n} noites.","acordar":"Com base em {n} noites."},"en":{"dormir":"Based on {n} nights.","acordar":"Based on {n} nights."},"es":{"dormir":"Con base en {n} noches.","acordar":"Con base en {n} noches."}}'),

('N3-PAS-101', 'N3', 'concentracao_dias', 'G3', 'passos:concentracao', '["passos"]',
 '{"indicador":"passos","formato":"inteiro","formatos":{"passos_resto":"centena","min":"centena","max":"centena"},"min_dias":20,"max_fracao":0.3,"prioridade":2}', '{dashboard}',
 '{"pt":{"valor":"Metade dos seus passos vem de poucos dias"},"en":{"valor":"Half of your steps come from a few days"},"es":{"valor":"La mitad de tus pasos viene de pocos días"}}',
 '{"pt":{"valor":"Metade dos seus passos em {dias} dias veio de {n_dias} dias. Nos outros {n_resto}, você andou {passos_resto} por dia."},"en":{"valor":"Half of your steps over {dias} days came from {n_dias} days. On the other {n_resto}, you walked {passos_resto} a day."},"es":{"valor":"La mitad de tus pasos en {dias} días vino de {n_dias} días. En los otros {n_resto}, caminaste {passos_resto} al día."}}',
 '{"pt":{"valor":"Com base em {n} dias com dado, de {min} a {max} passos."},"en":{"valor":"Based on {n} days with data, {min} to {max} steps."},"es":{"valor":"Con base en {n} días con dato, de {min} a {max} pasos."}}'),

('N2-FOS-001', 'N2', 'declarado_medido', 'G2', 'energia:declarado_medido', '["anamnese","calorias_totais"]',
 '{"indicador":"energia","formato":"inteiro","formatos":{"min":"dezena","max":"dezena"},"min_dias":20,"prioridade":3}', '{dashboard}',
 '{"pt":{"valor":"Seu gasto declarado e o gasto medido"},"en":{"valor":"Your declared and measured energy use"},"es":{"valor":"Tu gasto declarado y el gasto medido"}}',
 '{"pt":{"valor":"Na anamnese, seu gasto diário foi estimado em {declarado} kcal. O relógio mediu {medido} kcal — uma diferença de {dif} kcal por dia."},"en":{"valor":"Your intake form estimated your daily energy use at {declarado} kcal. Your watch measured {medido} kcal — a difference of {dif} kcal a day."},"es":{"valor":"En la anamnesis, tu gasto diario se estimó en {declarado} kcal. El reloj midió {medido} kcal: una diferencia de {dif} kcal al día."}}',
 '{"pt":{"valor":"O valor da anamnese é estimativa a partir do que você declarou. O do relógio é a média de {n} dias, de {min} a {max} kcal."},"en":{"valor":"The form value is an estimate from what you declared. The watch value averages {n} days, {min} to {max} kcal."},"es":{"valor":"El valor de la anamnesis es una estimación de lo que declaraste. El del reloj es el promedio de {n} días, de {min} a {max} kcal."}}'),

('N3-SON-202', 'N3', 'horario_acordar', 'G3', 'sono:acordar_fds', '["sono_instantes","calendario"]',
 '{"indicador":"sono","formato":"duracao","formatos":{"a_min":"hora","a_max":"hora","b_min":"hora","b_max":"hora"},"min_semanas":4,"min_a":8,"dif_min":45,"prioridade":5}', '{dashboard}',
 '{"pt":{"tarde":"Você acorda mais tarde no fim de semana","cedo":"Você acorda mais cedo no fim de semana"},"en":{"tarde":"You wake up later on weekends","cedo":"You wake up earlier on weekends"},"es":{"tarde":"Te despiertas más tarde el fin de semana","cedo":"Te despiertas más temprano el fin de semana"}}',
 '{"pt":{"tarde":"No sábado e no domingo você acorda {dif} mais tarde — como se mudasse de fuso horário no fim de semana.","cedo":"No sábado e no domingo você acorda {dif} mais cedo que nos dias úteis."},"en":{"tarde":"On Saturday and Sunday you wake up {dif} later — as if you changed time zones for the weekend.","cedo":"On Saturday and Sunday you wake up {dif} earlier than on weekdays."},"es":{"tarde":"El sábado y el domingo te despiertas {dif} más tarde, como si cambiaras de huso horario el fin de semana.","cedo":"El sábado y el domingo te despiertas {dif} más temprano que entre semana."}}',
 '{"pt":{"tarde":"{n} fins de semana, acordando entre {b_min} e {b_max}; nos dias úteis, entre {a_min} e {a_max}.","cedo":"{n} fins de semana, acordando entre {b_min} e {b_max}; nos dias úteis, entre {a_min} e {a_max}."},"en":{"tarde":"{n} weekends, waking between {b_min} and {b_max}; on weekdays, between {a_min} and {a_max}.","cedo":"{n} weekends, waking between {b_min} and {b_max}; on weekdays, between {a_min} and {a_max}."},"es":{"tarde":"{n} fines de semana, despertando entre {b_min} y {b_max}; entre semana, entre {a_min} y {a_max}.","cedo":"{n} fines de semana, despertando entre {b_min} y {b_max}; entre semana, entre {a_min} y {a_max}."}}'),

('N3-REP-101', 'N3', 'repertorio', 'G3', 'alimentos:repertorio', '["refeicoes"]',
 '{"indicador":"alimentos","formato":"inteiro","min_dias":15,"min_alimentos":10,"prioridade":6}', '{dashboard}',
 '{"pt":{"valor":"Poucos alimentos respondem por metade do que você come"},"en":{"valor":"A few foods make up half of what you eat"},"es":{"valor":"Pocos alimentos suman la mitad de lo que comes"}}',
 '{"pt":{"valor":"{n_poucos} alimentos responderam por metade das suas calorias registradas. Você registrou {n_total} diferentes."},"en":{"valor":"{n_poucos} foods made up half of your logged calories. You logged {n_total} different ones."},"es":{"valor":"{n_poucos} alimentos sumaron la mitad de tus calorías registradas. Registraste {n_total} distintos."}}',
 '{"pt":{"valor":"Conta alimentos distintos, não refeições, em {n} dias com registro."},"en":{"valor":"Counts distinct foods, not meals, over {n} logged days."},"es":{"valor":"Cuenta alimentos distintos, no comidas, en {n} días con registro."}}'),

('N3-PRO-101', 'N3', 'proteina_refeicao', 'G3', 'proteina:refeicao', '["refeicoes"]',
 '{"indicador":"proteina","formato":"inteiro","min_dias":15,"min_parte":0.5,"prioridade":7}', '{dashboard}',
 '{"pt":{"valor":"Sua proteína se concentra numa refeição"},"en":{"valor":"Your protein is concentrated in one meal"},"es":{"valor":"Tu proteína se concentra en una comida"}}',
 '{"pt":{"valor":"Mais da metade da sua proteína vem {refeicao}: {g_ref} g dos {g_dia} g do dia."},"en":{"valor":"More than half of your protein comes from {refeicao}: {g_ref} g of {g_dia} g a day."},"es":{"valor":"Más de la mitad de tu proteína viene {refeicao}: {g_ref} g de los {g_dia} g del día."}}',
 '{"pt":{"valor":"Média de {n} dias com café da manhã, almoço e jantar registrados."},"en":{"valor":"Average of {n} days with breakfast, lunch and dinner logged."},"es":{"valor":"Promedio de {n} días con desayuno, almuerzo y cena registrados."}}'),

('N3-SON-402', 'N3', 'amplitude', 'G3', 'sono:amplitude', '["sono"]',
 '{"indicador":"sono","formato":"duracao","min_dias":18,"dif_min":150,"prioridade":8}', '{dashboard}',
 '{"pt":{"valor":"Suas noites são muito diferentes entre si"},"en":{"valor":"Your nights differ a lot from one another"},"es":{"valor":"Tus noches son muy distintas entre sí"}}',
 '{"pt":{"valor":"Suas noites variam bastante: a mais curta teve {min} e a mais longa, {max}."},"en":{"valor":"Your nights vary quite a bit: the shortest was {min} and the longest, {max}."},"es":{"valor":"Tus noches varían bastante: la más corta tuvo {min} y la más larga, {max}."}}',
 '{"pt":{"valor":"Com base em {n} noites com dado."},"en":{"valor":"Based on {n} nights with data."},"es":{"valor":"Con base en {n} noches con dato."}}'),

('N3-INT-901', 'N3', 'jejum_noturno', 'G3', 'refeicao:jejum_noturno', '["refeicoes_hora"]',
 '{"indicador":"refeicao","formato":"duracao","min_dias":15,"prioridade":9}', '{dashboard}',
 '{"pt":{"valor":"Seu jejum noturno real"},"en":{"valor":"Your real overnight fast"},"es":{"valor":"Tu ayuno nocturno real"}}',
 '{"pt":{"valor":"Entre sua última refeição e a primeira do dia seguinte passam {horas}, na maioria dos dias."},"en":{"valor":"Most days, {horas} pass between your last meal and the first one the next day."},"es":{"valor":"La mayoría de los días pasan {horas} entre tu última comida y la primera del día siguiente."}}',
 '{"pt":{"valor":"Mede o intervalo entre registros, de {min} a {max}, em {n} pares de dias seguidos."},"en":{"valor":"Measures the time between log entries, {min} to {max}, over {n} pairs of consecutive days."},"es":{"valor":"Mide el intervalo entre registros, de {min} a {max}, en {n} pares de días seguidos."}}'),

('N3-SON-501', 'N3', 'faixa_habitual', 'G3', 'sono:faixa', '["sono"]',
 '{"indicador":"sono","formato":"duracao","formatos":{"n_fora":"inteiro","pct":"inteiro"},"min_dias":18,"prioridade":10}', '{dashboard}',
 '{"pt":{"valor":"Sua faixa habitual de sono"},"en":{"valor":"Your usual sleep range"},"es":{"valor":"Tu rango habitual de sueño"}}',
 '{"pt":{"valor":"Na maioria das noites você dorme entre {min} e {max}. Foram {n_fora} noites fora dessa faixa."},"en":{"valor":"Most nights you sleep between {min} and {max}. {n_fora} nights fell outside that range."},"es":{"valor":"La mayoría de las noches duermes entre {min} y {max}. Hubo {n_fora} noches fuera de ese rango."}}',
 '{"pt":{"valor":"Faixa que cobre {pct}% das {n} noites com dado."},"en":{"valor":"Range covering {pct}% of {n} nights with data."},"es":{"valor":"Rango que cubre el {pct}% de {n} noches con dato."}}'),

('N3-PAS-301', 'N3', 'dia_semana', 'G3', 'passos:dia_mais_ativo', '["passos","calendario"]',
 '{"indicador":"passos","formato":"centena","sentido":"maior","recuo_dias":0,"min_ocorrencias":4,"pct_min":0.25,"prioridade":11}', '{dashboard}',
 '{"pt":{"valor":"Seu dia mais ativo da semana"},"en":{"valor":"Your most active day of the week"},"es":{"valor":"Tu día más activo de la semana"}}',
 '{"pt":{"valor":"{dia} é seu dia mais ativo: {a} passos, contra {b} nos outros dias."},"en":{"valor":"{dia} is your most active day: {a} steps, against {b} on other days."},"es":{"valor":"El {dia} es tu día más activo: {a} pasos, frente a {b} los otros días."}}',
 '{"pt":{"valor":"Média de {n} desses dias, de {a_min} a {a_max} passos."},"en":{"valor":"Average of {n} of these days, {a_min} to {a_max} steps."},"es":{"valor":"Promedio de {n} de esos días, de {a_min} a {a_max} pasos."}}'),

('N3-SON-301', 'N3', 'dia_semana', 'G3', 'sono:noite_mais_curta', '["sono","calendario"]',
 '{"indicador":"sono","formato":"duracao","sentido":"menor","rotulo_dia":"noite","recuo_dias":1,"min_ocorrencias":4,"dif_min":30,"prioridade":12}', '{dashboard}',
 '{"pt":{"valor":"A noite da semana em que você dorme menos"},"en":{"valor":"The night of the week you sleep least"},"es":{"valor":"La noche de la semana en que duermes menos"}}',
 '{"pt":{"valor":"Suas noites de {dia} são as mais curtas: {a}, contra {b} nas outras."},"en":{"valor":"Your {dia} nights are the shortest: {a}, against {b} on the others."},"es":{"valor":"Tus noches de {dia} son las más cortas: {a}, frente a {b} las demás."}}',
 '{"pt":{"valor":"Com base em {n} dessas noites, de {a_min} a {a_max}. A noite conta no dia em que começa."},"en":{"valor":"Based on {n} of these nights, {a_min} to {a_max}. A night counts on the day it starts."},"es":{"valor":"Con base en {n} de esas noches, de {a_min} a {a_max}. La noche cuenta en el día en que empieza."}}'),

('N3-TRE-801', 'N3', 'composicao_treino', 'G3', 'treino:composicao', '["treinos"]',
 '{"indicador":"treino","formato":"inteiro","min_sessoes":8,"prioridade":13}', '{dashboard}',
 '{"pt":{"uma":"A composição dos seus treinos","varias":"A composição dos seus treinos"},"en":{"uma":"What your workouts are made of","varias":"What your workouts are made of"},"es":{"uma":"La composición de tus entrenamientos","varias":"La composición de tus entrenamientos"}}',
 '{"pt":{"uma":"{modalidade} é {pct}% do seu tempo de treino; o restante é {outras}.","varias":"{modalidade} é {pct}% do seu tempo de treino; o resto se divide entre {outras}."},"en":{"uma":"{modalidade} is {pct}% of your training time; the rest is {outras}.","varias":"{modalidade} is {pct}% of your training time; the rest is split between {outras}."},"es":{"uma":"{modalidade} es el {pct}% de tu tiempo de entrenamiento; el resto es {outras}.","varias":"{modalidade} es el {pct}% de tu tiempo de entrenamiento; el resto se reparte entre {outras}."}}',
 '{"pt":{"uma":"Com base em {n} sessões.","varias":"Com base em {n} sessões."},"en":{"uma":"Based on {n} sessions.","varias":"Based on {n} sessions."},"es":{"uma":"Con base en {n} sesiones.","varias":"Con base en {n} sesiones."}}'),

('N3-PAS-401', 'N3', 'razao_extremos', 'G3', 'passos:extremos', '["passos"]',
 '{"indicador":"passos","formato":"dezena","formatos":{"multiplo":"inteiro"},"min_dias":20,"razao_min":3,"prioridade":14}', '{dashboard}',
 '{"pt":{"valor":"Seus dias são muito diferentes entre si"},"en":{"valor":"Your days differ a lot from one another"},"es":{"valor":"Tus días son muy distintos entre sí"}}',
 '{"pt":{"valor":"Seu dia mais ativo teve {multiplo} vezes mais passos que o mais parado: {max} contra {min}."},"en":{"valor":"Your most active day had {multiplo} times the steps of your quietest one: {max} against {min}."},"es":{"valor":"Tu día más activo tuvo {multiplo} veces más pasos que el más tranquilo: {max} frente a {min}."}}',
 '{"pt":{"valor":"Com base em {n} dias com dado."},"en":{"valor":"Based on {n} days with data."},"es":{"valor":"Con base en {n} días con dato."}}'),

('N1-PAS-001', 'N1', 'passos_km', 'G1', 'passos:total_km', '["passos","altura"]',
 '{"indicador":"passos","formato":"inteiro","formatos":{"passos_total":"centena"},"min_cobertura":0.6,"fator_passada":0.415,"prioridade":15}', '{dashboard}',
 '{"pt":{"valor":"Seus passos no período"},"en":{"valor":"Your steps over the period"},"es":{"valor":"Tus pasos en el período"}}',
 '{"pt":{"valor":"Você deu {passos_total} passos em {dias} dias — cerca de {km} quilômetros."},"en":{"valor":"You took {passos_total} steps in {dias} days — about {km} kilometres."},"es":{"valor":"Diste {passos_total} pasos en {dias} días: unos {km} kilómetros."}}',
 '{"pt":{"valor":"Com base em {n} dos {dias} dias; os quilômetros são estimados pela sua altura."},"en":{"valor":"Based on {n} of {dias} days; kilometres are estimated from your height."},"es":{"valor":"Con base en {n} de {dias} días; los kilómetros se estiman por tu altura."}}')
on conflict (template_id) do nothing;

-- prioridade = posição na lista do UAU (seção 12); os demais seguem depois
update public.templates_descobertas
   set parametros = parametros || '{"prioridade":4}'
 where template_id = 'N3-PAS-201';

-- N42: uma função para as famílias novas. Devolve {motivo} quando o dado não
-- basta (regra 23: nada é estimado para completar) ou {direcao, grupo, valores,
-- dispersao, cobertura}. Dia e refeição escolhidos são o próprio cálculo da
-- família; a escolha ENTRE descobertas continua fora daqui (regra 28).
create or replace function public.motor_calcular_familia(
  p_familia text, p_par jsonb, p_ini date, p_fim date)
returns jsonb
language plpgsql stable security invoker set search_path = ''
as $$
declare
  v_uid uuid := (select auth.uid());
  v_dias integer := p_fim - p_ini + 1;
  v_ind text := p_par ->> 'indicador';
  v_min integer := (p_par ->> 'min_dias')::int;
  r record;
  s record;
  v_n integer;
  v_x numeric;
  v_y numeric;
  v_off integer;
  v_lim numeric;
begin
  if v_uid is null then
    raise exception 'motor: sessão sem usuário' using errcode = '42501';
  end if;

  if p_familia = 'concentracao_dias' then
    with d as (
      select valor, sum(valor) over (order by valor desc, dia) as acum,
             row_number() over (order by valor desc, dia) as pos,
             sum(valor) over () as total
        from public.motor_serie(v_ind, p_ini, p_fim)),
    k as (select min(pos) as k from d where acum >= total * 0.5)
    select count(*)::int as n, max(k.k)::int as poucos,
           avg(d.valor) filter (where d.pos > k.k) as resto,
           min(d.valor) as mi, max(d.valor) as ma
      into r from d, k;
    if r.n < v_min then return '{"motivo":"G3_poucos_dias"}'; end if;
    if r.poucos < 2 or r.poucos > r.n * (p_par ->> 'max_fracao')::numeric then
      return '{"motivo":"sem_concentracao"}';
    end if;
    return pg_catalog.jsonb_build_object('direcao', 'valor',
      'cobertura', pg_catalog.round(r.n::numeric / v_dias, 3),
      'valores', pg_catalog.jsonb_build_object('n_dias', r.poucos, 'n_resto', r.n - r.poucos,
          'passos_resto', r.resto, 'n', r.n, 'dias', v_dias),
      'dispersao', pg_catalog.jsonb_build_object('min', r.mi, 'max', r.ma));

  elsif p_familia = 'repertorio' then
    with i as (
      select c.data_coleta as dia, it ->> 'nome' as nome, (it ->> 'calorias')::numeric as kcal
        from public.coleta_diaria c,
             pg_catalog.jsonb_array_elements(c.valor_jsonb -> 'itens') it
       where c.usuario_id = v_uid and c.atributo = 'refeicao'
         and c.data_coleta between p_ini and p_fim
         and it ->> 'nome' is not null and pg_catalog.jsonb_typeof(it -> 'calorias') = 'number'),
    a as (select nome, sum(kcal) as kcal from i group by nome),
    o as (select sum(kcal) over (order by kcal desc, nome) as acum,
                 row_number() over (order by kcal desc, nome) as pos,
                 sum(kcal) over () as total from a)
    select (select count(distinct dia) from i)::int as n_dias, count(*)::int as n_total,
           min(pos) filter (where acum >= total * 0.5)::int as poucos,
           max(total) as total
      into r from o;
    if r.n_dias < v_min then return '{"motivo":"G3_poucos_dias"}'; end if;
    if r.n_total < (p_par ->> 'min_alimentos')::int then return '{"motivo":"G3_poucos_alimentos"}'; end if;
    if coalesce(r.total, 0) <= 0 or r.poucos < 2 then return '{"motivo":"sem_concentracao"}'; end if;
    return pg_catalog.jsonb_build_object('direcao', 'valor',
      'cobertura', pg_catalog.round(r.n_dias::numeric / v_dias, 3),
      'valores', pg_catalog.jsonb_build_object('n_poucos', r.poucos, 'n_total', r.n_total,
          'n', r.n_dias, 'dias', v_dias));

  elsif p_familia = 'proteina_refeicao' then
    -- só dias com café, almoço e jantar registrados
    with m as (
      select c.data_coleta as dia, c.tipo_refeicao as tipo,
             sum((c.valor_jsonb -> 'totais' ->> 'proteinas_g')::numeric) as g
        from public.coleta_diaria c
       where c.usuario_id = v_uid and c.atributo = 'refeicao' and c.tipo_refeicao is not null
         and c.data_coleta between p_ini and p_fim
         and pg_catalog.jsonb_typeof(c.valor_jsonb -> 'totais' -> 'proteinas_g') = 'number'
       group by 1, 2),
    d as (select dia from m group by dia
           having count(*) filter (where tipo in ('cafe_da_manha', 'almoco', 'jantar')) = 3),
    t as (select tipo, sum(g) as g from m where dia in (select dia from d) group by tipo)
    select (select count(*) from d)::int as n, t.tipo,
           t.g / nullif((select count(*) from d), 0) as g_ref,
           (select sum(g) from t) / nullif((select count(*) from d), 0) as g_dia,
           t.g / nullif((select sum(g) from t), 0) as parte
      into r from t order by t.g desc, t.tipo limit 1;
    if coalesce(r.n, 0) < v_min then return '{"motivo":"G3_poucos_dias"}'; end if;
    if coalesce(r.parte, 0) <= (p_par ->> 'min_parte')::numeric then
      return '{"motivo":"sem_refeicao_dominante"}';
    end if;
    return pg_catalog.jsonb_build_object('direcao', 'valor', 'grupo', r.tipo,
      'cobertura', pg_catalog.round(r.n::numeric / v_dias, 3),
      'valores', pg_catalog.jsonb_build_object('refeicao', 'refeicao:' || r.tipo,
          'g_ref', r.g_ref, 'g_dia', r.g_dia, 'n', r.n, 'dias', v_dias));

  elsif p_familia = 'regularidade_sono' then
    -- hora local = instante + fuso gravado na noite. Ida para a cama contada a
    -- partir do meio-dia, para 23h50 e 00h10 ficarem a 20 minutos.
    with n as (
      select (m.sono_inicio at time zone 'UTC') + pg_catalog.make_interval(mins => m.sono_offset_minutos) as i,
             (m.sono_fim at time zone 'UTC') + pg_catalog.make_interval(mins => m.sono_offset_minutos) as f
        from public.metricas_saude_diarias m
       where m.usuario_id_anonimo = v_uid and m.data_referencia between p_ini and p_fim
         and m.sono_inicio is not null and m.sono_fim is not null and m.sono_offset_minutos is not null)
    select count(*)::int as n,
           pg_catalog.stddev_samp(mod((extract(hour from i) * 60 + extract(minute from i))::int + 720, 1440)) as vd,
           pg_catalog.stddev_samp((extract(hour from f) * 60 + extract(minute from f))::int) as va
      into r from n;
    if r.n < v_min then return '{"motivo":"G3_poucas_noites"}'; end if;
    if abs(r.vd - r.va) < (p_par ->> 'dif_min')::numeric then return '{"motivo":"abaixo_do_limiar"}'; end if;
    return pg_catalog.jsonb_build_object(
      'direcao', case when r.vd < r.va then 'dormir' else 'acordar' end,
      'cobertura', pg_catalog.round(r.n::numeric / v_dias, 3),
      'valores', pg_catalog.jsonb_build_object('var_dormir', r.vd, 'var_acordar', r.va, 'n', r.n, 'dias', v_dias));

  elsif p_familia = 'horario_acordar' then
    with n as (
      select m.data_referencia as dia,
             (m.sono_fim at time zone 'UTC') + pg_catalog.make_interval(mins => m.sono_offset_minutos) as f
        from public.metricas_saude_diarias m
       where m.usuario_id_anonimo = v_uid and m.data_referencia between p_ini and p_fim
         and m.sono_fim is not null and m.sono_offset_minutos is not null),
    h as (select extract(isodow from dia) >= 6 as fds, pg_catalog.date_trunc('week', dia::timestamp) as semana,
                 (extract(hour from f) * 60 + extract(minute from f))::int as min from n)
    select count(*) filter (where not fds)::int as a_n,
           count(distinct semana) filter (where fds)::int as semanas,
           avg(min) filter (where not fds) as a, avg(min) filter (where fds) as b,
           min(min) filter (where not fds) as a_min, max(min) filter (where not fds) as a_max,
           min(min) filter (where fds) as b_min, max(min) filter (where fds) as b_max,
           count(*)::int as n
      into r from h;
    if r.semanas < (p_par ->> 'min_semanas')::int or r.a_n < (p_par ->> 'min_a')::int then
      return '{"motivo":"G3_grupo_pequeno"}';
    end if;
    if abs(r.b - r.a) < (p_par ->> 'dif_min')::numeric then return '{"motivo":"abaixo_do_limiar"}'; end if;
    return pg_catalog.jsonb_build_object(
      'direcao', case when r.b > r.a then 'tarde' else 'cedo' end,
      'cobertura', pg_catalog.round(r.n::numeric / v_dias, 3),
      'valores', pg_catalog.jsonb_build_object('dif', abs(r.b - r.a), 'n', r.semanas, 'dias', v_dias),
      'dispersao', pg_catalog.jsonb_build_object('a_min', r.a_min, 'a_max', r.a_max, 'b_min', r.b_min, 'b_max', r.b_max));

  elsif p_familia in ('amplitude', 'razao_extremos', 'faixa_habitual') then
    select count(*)::int as n, min(valor) as mi, max(valor) as ma,
           pg_catalog.percentile_disc(0.15) within group (order by valor) as p_baixo,
           pg_catalog.percentile_disc(0.85) within group (order by valor) as p_alto
      into r from public.motor_serie(v_ind, p_ini, p_fim);
    if r.n < v_min then return '{"motivo":"G3_poucos_dias"}'; end if;
    if p_familia = 'amplitude' then
      if r.ma - r.mi < (p_par ->> 'dif_min')::numeric then return '{"motivo":"abaixo_do_limiar"}'; end if;
      return pg_catalog.jsonb_build_object('direcao', 'valor',
        'cobertura', pg_catalog.round(r.n::numeric / v_dias, 3),
        'valores', pg_catalog.jsonb_build_object('min', r.mi, 'max', r.ma, 'n', r.n, 'dias', v_dias));
    elsif p_familia = 'razao_extremos' then
      if r.ma / r.mi < (p_par ->> 'razao_min')::numeric then return '{"motivo":"abaixo_do_limiar"}'; end if;
      return pg_catalog.jsonb_build_object('direcao', 'valor',
        'cobertura', pg_catalog.round(r.n::numeric / v_dias, 3),
        -- arredonda para baixo: a frase nunca diz mais do que aconteceu
        'valores', pg_catalog.jsonb_build_object('multiplo', pg_catalog.floor(r.ma / r.mi),
            'max', r.ma, 'min', r.mi, 'n', r.n, 'dias', v_dias));
    end if;
    select count(*)::int into v_n from public.motor_serie(v_ind, p_ini, p_fim) x
     where x.valor < r.p_baixo or x.valor > r.p_alto;
    v_x := (r.n - v_n)::numeric / r.n;
    if v_x < 0.60 or v_x > 0.80 or v_n < 2 then return '{"motivo":"sem_faixa_habitual"}'; end if;
    return pg_catalog.jsonb_build_object('direcao', 'valor',
      'cobertura', pg_catalog.round(r.n::numeric / v_dias, 3),
      'valores', pg_catalog.jsonb_build_object('min', r.p_baixo, 'max', r.p_alto, 'n_fora', v_n,
          'pct', v_x * 100, 'n', r.n, 'dias', v_dias));

  elsif p_familia = 'dia_semana' then
    select l.limiar_minimo into v_lim from public.limiares_praticos l where l.indicador = v_ind;
    if v_lim is null then return '{"motivo":"sem_limiar"}'; end if;
    -- sentido 'maior' (passos) ou 'menor' (sono). O sono pertence à noite que
    -- começou na véspera da data gravada (data = dia em que acordou).
    v_y := case when p_par ->> 'sentido' = 'menor' then -1 else 1 end;
    with d as (
      select extract(isodow from dia - (p_par ->> 'recuo_dias')::int)::int as dow, valor
        from public.motor_serie(v_ind, p_ini, p_fim)),
    g as (select dow, count(*)::int as n, avg(valor) as media, min(valor) as mi, max(valor) as ma
            from d group by dow)
    select g.*, (select avg(d.valor) from d where d.dow <> g.dow) as outros,
           pg_catalog.lead(g.media) over (order by g.media * v_y desc, g.dow) as segundo,
           (select count(*) from d)::int as total
      into r from g order by g.media * v_y desc, g.dow limit 1;
    if r.dow is null or r.n < (p_par ->> 'min_ocorrencias')::int or r.segundo is null then
      return '{"motivo":"G3_grupo_pequeno"}';
    end if;
    if (r.media - r.outros) * v_y < greatest(v_lim, coalesce((p_par ->> 'dif_min')::numeric, 0),
          coalesce((p_par ->> 'pct_min')::numeric, 0) * r.outros) then
      return '{"motivo":"abaixo_do_limiar"}';
    end if;
    if (r.media - r.segundo) * v_y < v_lim then return '{"motivo":"segundo_dia_muito_perto"}'; end if;
    return pg_catalog.jsonb_build_object('direcao', 'valor', 'grupo', r.dow::text,
      'cobertura', pg_catalog.round(r.total::numeric / v_dias, 3),
      'valores', pg_catalog.jsonb_build_object('dia', coalesce(p_par ->> 'rotulo_dia', 'dia') || ':' || r.dow, 'a', r.media, 'b', r.outros,
          'n', r.n, 'dias', v_dias),
      'dispersao', pg_catalog.jsonb_build_object('a_min', r.mi, 'a_max', r.ma));

  elsif p_familia = 'composicao_treino' then
    with t as (
      select case
               when x.tipo_atividade_codigo like 'RUNNING%' then 'corrida'
               when x.tipo_atividade_codigo in ('STRENGTH_TRAINING', 'WEIGHTLIFTING') then 'musculacao'
               when x.tipo_atividade_codigo like 'WALKING%' then 'caminhada'
               when x.tipo_atividade_codigo like 'BIKING%' then 'ciclismo'
               when x.tipo_atividade_codigo like 'SWIMMING%' then 'natacao'
               when x.tipo_atividade_codigo = 'YOGA' then 'yoga'
               else 'outras' end as modalidade,
             extract(epoch from x.fim_atividade - x.inicio_atividade) / 60 as min
        from public.atividades_fisicas_treinos x
       where x.usuario_id = v_uid and x.inicio_atividade::date between p_ini and p_fim
         and x.fim_atividade > x.inicio_atividade),
    g as (select modalidade, sum(min) as min, count(*) as n from t group by modalidade)
    select (select sum(n) from g)::int as n, count(*)::int as modalidades,
           (pg_catalog.array_agg(modalidade order by min desc, modalidade))[1] as maior,
           max(min) / nullif(sum(min), 0) * 100 as pct,
           (pg_catalog.array_agg('modalidade:' || modalidade order by min desc, modalidade))[2:] as outras
      into r from g;
    if coalesce(r.n, 0) < (p_par ->> 'min_sessoes')::int then return '{"motivo":"G3_poucas_sessoes"}'; end if;
    -- "outras" como modalidade principal não descreve nada
    if r.modalidades < 2 or r.maior = 'outras' then return '{"motivo":"uma_so_modalidade"}'; end if;
    return pg_catalog.jsonb_build_object(
      'direcao', case when r.modalidades = 2 then 'uma' else 'varias' end, 'grupo', r.maior,
      'cobertura', 1,
      -- 99,6% não vira "100%" com outra modalidade ao lado
      'valores', pg_catalog.jsonb_build_object('modalidade', 'Modalidade:' || r.maior,
          'pct', least(r.pct, 99), 'outras', pg_catalog.to_jsonb(r.outras), 'n', r.n, 'dias', v_dias));

  elsif p_familia = 'jejum_noturno' then
    -- o app só tem a hora do REGISTRO; vale o registro feito no próprio dia,
    -- no fuso mais recente do relógio (sem fuso conhecido, não calcula)
    select m.sono_offset_minutos into v_off from public.metricas_saude_diarias m
     where m.usuario_id_anonimo = v_uid and m.sono_offset_minutos is not null
     order by m.data_referencia desc limit 1;
    if v_off is null then return '{"motivo":"sem_fuso"}'; end if;
    with e as (
      select c.data_coleta as dia, (c.criado_em at time zone 'UTC') + pg_catalog.make_interval(mins => v_off) as h
        from public.coleta_diaria c
       where c.usuario_id = v_uid and c.atributo = 'refeicao' and c.data_coleta between p_ini and p_fim),
    d as (select dia, min(h) as primeira, max(h) as ultima from e where h::date = dia group by dia),
    p as (select extract(epoch from b.primeira - a.ultima) / 60 as min
            from d a join d b on b.dia = a.dia + 1)
    select count(*)::int as n, pg_catalog.percentile_cont(0.5) within group (order by min) as meio,
           min(min) as mi, max(min) as ma
      into r from p where min > 0 and min < 1440;
    if r.n < v_min then return '{"motivo":"G3_poucos_pares"}'; end if;
    return pg_catalog.jsonb_build_object('direcao', 'valor',
      'cobertura', pg_catalog.round(r.n::numeric / v_dias, 3),
      'valores', pg_catalog.jsonb_build_object('horas', r.meio, 'n', r.n, 'dias', v_dias),
      'dispersao', pg_catalog.jsonb_build_object('min', r.mi, 'max', r.ma));

  elsif p_familia = 'declarado_medido' then
    select (a.resultado_motor_v1 ->> 'tdee_medio')::numeric into v_x from public.anamneses a
     where a.usuario_id = v_uid and a.status_vigencia = 'ativo'
     order by a.data_preenchimento desc limit 1;
    if v_x is null then return '{"motivo":"sem_gasto_declarado"}'; end if;
    select count(*)::int as n, avg(m.calorias_totais) as media,
           min(m.calorias_totais) as mi, max(m.calorias_totais) as ma
      into s from public.metricas_saude_diarias m
     where m.usuario_id_anonimo = v_uid and m.data_referencia between p_ini and p_fim and m.calorias_totais > 0;
    if s.n < v_min then return '{"motivo":"G2_poucos_dias"}'; end if;
    select l.limiar_minimo into v_lim from public.limiares_praticos l where l.indicador = 'energia';
    if v_lim is null then return '{"motivo":"sem_limiar"}'; end if;
    if abs(s.media - v_x) < v_lim then return '{"motivo":"abaixo_do_limiar"}'; end if;
    -- a diferença é a dos números exibidos (arredondados de 10 em 10)
    return pg_catalog.jsonb_build_object('direcao', 'valor',
      'cobertura', pg_catalog.round(s.n::numeric / v_dias, 3),
      'valores', pg_catalog.jsonb_build_object('declarado', pg_catalog.round(v_x, -1),
          'medido', pg_catalog.round(s.media, -1),
          'dif', abs(pg_catalog.round(s.media, -1) - pg_catalog.round(v_x, -1)), 'n', s.n, 'dias', v_dias),
      'dispersao', pg_catalog.jsonb_build_object('min', s.mi, 'max', s.ma));

  elsif p_familia = 'passos_km' then
    select a.altura_cm into v_x from public.anamneses a
     where a.usuario_id = v_uid and a.altura_cm > 0
     order by a.data_preenchimento desc limit 1;
    -- passada estimada = altura x fator, guardado no template (regra 16)
    v_y := (p_par ->> 'fator_passada')::numeric;
    if v_x is null or v_y is null then return '{"motivo":"sem_altura"}'; end if;
    select count(*)::int as n, sum(valor) as total into r from public.motor_serie('passos', p_ini, p_fim);
    if r.n < v_dias * (p_par ->> 'min_cobertura')::numeric then return '{"motivo":"G1_poucos_dias"}'; end if;
    return pg_catalog.jsonb_build_object('direcao', 'valor',
      'cobertura', pg_catalog.round(r.n::numeric / v_dias, 3),
      'valores', pg_catalog.jsonb_build_object('passos_total', r.total,
          'km', r.total * v_x * v_y / 100000, 'n', r.n, 'dias', v_dias));
  end if;

  return '{"motivo":"familia_nao_implementada"}';
end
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
  v_r jsonb;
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

    -- famílias da N42: cálculo próprio; o formato do candidato é o mesmo
    if v_t.familia not in ('media_periodo', 'periodo_anterior', 'estrato_semanal') then
      v_r := public.motor_calcular_familia(v_t.familia, v_t.parametros, v_ini, v_fim);
      if v_r ? 'motivo' then
        v_descartados := v_descartados
          || pg_catalog.jsonb_build_object('template_id', v_t.template_id, 'motivo', v_r ->> 'motivo');
      else
        v_candidatos := v_candidatos || pg_catalog.jsonb_build_object(
          'template_id', v_t.template_id,
          'versao', v_t.versao,
          'nivel', v_t.nivel,
          'gate', v_t.gate,
          'familia', v_t.familia,
          'indicador', v_ind,
          'direcao', v_r ->> 'direcao',
          'semantic_key', v_t.semantic_key || '|' || (v_r ->> 'direcao')
              || coalesce('|' || (v_r ->> 'grupo'), '') || '|' || p_dias || 'd',
          'prioridade', coalesce((v_t.parametros ->> 'prioridade')::int, 100),
          'cobertura', v_r -> 'cobertura',
          'valores', v_r -> 'valores',
          'dispersao', coalesce(v_r -> 'dispersao', '{}'::jsonb));
      end if;
      continue;
    end if;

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
  if p_formato = 'hora' then  -- minutos desde a meia-noite
    v_n := pg_catalog.mod(pg_catalog.round(p_valor), 1440);
    return pg_catalog.lpad(pg_catalog.div(v_n, 60)::text, 2, '0')
      || case p_locale when 'pt' then 'h' else ':' end
      || pg_catalog.lpad(pg_catalog.mod(v_n, 60)::text, 2, '0');
  end if;
  v_n := case p_formato
    when 'centena' then pg_catalog.round(p_valor, -2)
    when 'dezena' then pg_catalog.round(p_valor, -1)
    else pg_catalog.round(p_valor) end;
  v_t := pg_catalog.to_char(v_n, 'FM999,999,990');
  return case when p_locale = 'en' then v_t else pg_catalog.replace(v_t, ',', '.') end;
end
$$;

-- Rótulo de grupo (dia, refeição, modalidade) por idioma: a única coisa além
-- de número que uma variável carrega (regra 30).
create or replace function public.motor_rotulo(p_valor jsonb, p_locale text)
returns text
language plpgsql immutable security invoker set search_path = ''
as $$
declare
  v_mapa jsonb := '{"pt":{"noite:1":"segunda-feira","noite:2":"terça-feira","noite:3":"quarta-feira","noite:4":"quinta-feira","noite:5":"sexta-feira","noite:6":"sábado","noite:7":"domingo","dia:1":"Segunda-feira","dia:2":"Terça-feira","dia:3":"Quarta-feira","dia:4":"Quinta-feira","dia:5":"Sexta-feira","dia:6":"Sábado","dia:7":"Domingo","refeicao:cafe_da_manha":"do café da manhã","refeicao:almoco":"do almoço","refeicao:lanche":"do lanche","refeicao:jantar":"do jantar","modalidade:corrida":"corrida","Modalidade:corrida":"Corrida","modalidade:musculacao":"musculação","Modalidade:musculacao":"Musculação","modalidade:caminhada":"caminhada","Modalidade:caminhada":"Caminhada","modalidade:ciclismo":"ciclismo","Modalidade:ciclismo":"Ciclismo","modalidade:natacao":"natação","Modalidade:natacao":"Natação","modalidade:yoga":"yoga","Modalidade:yoga":"Yoga","modalidade:outras":"outras atividades","Modalidade:outras":"Outras atividades","e":" e "},"en":{"noite:1":"Monday","noite:2":"Tuesday","noite:3":"Wednesday","noite:4":"Thursday","noite:5":"Friday","noite:6":"Saturday","noite:7":"Sunday","dia:1":"Monday","dia:2":"Tuesday","dia:3":"Wednesday","dia:4":"Thursday","dia:5":"Friday","dia:6":"Saturday","dia:7":"Sunday","refeicao:cafe_da_manha":"breakfast","refeicao:almoco":"lunch","refeicao:lanche":"snacks","refeicao:jantar":"dinner","modalidade:corrida":"running","Modalidade:corrida":"Running","modalidade:musculacao":"strength training","Modalidade:musculacao":"Strength training","modalidade:caminhada":"walking","Modalidade:caminhada":"Walking","modalidade:ciclismo":"cycling","Modalidade:ciclismo":"Cycling","modalidade:natacao":"swimming","Modalidade:natacao":"Swimming","modalidade:yoga":"yoga","Modalidade:yoga":"Yoga","modalidade:outras":"other activities","Modalidade:outras":"Other activities","e":" and "},"es":{"noite:1":"lunes","noite:2":"martes","noite:3":"miércoles","noite:4":"jueves","noite:5":"viernes","noite:6":"sábado","noite:7":"domingo","dia:1":"lunes","dia:2":"martes","dia:3":"miércoles","dia:4":"jueves","dia:5":"viernes","dia:6":"sábado","dia:7":"domingo","refeicao:cafe_da_manha":"del desayuno","refeicao:almoco":"del almuerzo","refeicao:lanche":"de la merienda","refeicao:jantar":"de la cena","modalidade:corrida":"carrera","Modalidade:corrida":"Carrera","modalidade:musculacao":"musculación","Modalidade:musculacao":"Musculación","modalidade:caminhada":"caminata","Modalidade:caminhada":"Caminata","modalidade:ciclismo":"ciclismo","Modalidade:ciclismo":"Ciclismo","modalidade:natacao":"natación","Modalidade:natacao":"Natación","modalidade:yoga":"yoga","Modalidade:yoga":"Yoga","modalidade:outras":"otras actividades","Modalidade:outras":"Otras actividades","e":" y "}}'::jsonb -> p_locale;
  v_itens text[];
  v_n integer;
begin
  if pg_catalog.jsonb_typeof(p_valor) = 'string' then
    return v_mapa ->> (p_valor #>> '{}');
  end if;
  select pg_catalog.array_agg(v_mapa ->> e.v order by e.i) into v_itens
    from pg_catalog.jsonb_array_elements_text(p_valor) with ordinality e(v, i);
  v_n := pg_catalog.cardinality(v_itens);
  if v_n is null then return null; end if;
  if v_n = 1 then return v_itens[1]; end if;
  return pg_catalog.array_to_string(v_itens[1:v_n - 1], ', ') || (v_mapa ->> 'e') || v_itens[v_n];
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
  v_bruto jsonb;
  v_saida jsonb := '{}'::jsonb;
begin
  select * into strict v_t from public.templates_descobertas t
   where t.template_id = p_candidato ->> 'template_id';
  v_formato := coalesce(v_t.parametros ->> 'formato', 'inteiro');

  foreach v_loc in array array['pt', 'en', 'es'] loop
    v_titulo := v_t.titulo_i18n -> v_loc ->> v_direcao;
    v_corpo := v_t.corpo_i18n -> v_loc ->> v_direcao;
    v_contexto := v_t.contexto_i18n -> v_loc ->> v_direcao;

    for v_chave, v_bruto in
      select e.key, e.value
        from pg_catalog.jsonb_each((p_candidato -> 'valores') || (p_candidato -> 'dispersao')) e
    loop
      -- formato: o da variável; contagens são inteiras; senão o do template
      v_valor := case pg_catalog.jsonb_typeof(v_bruto)
        when 'number' then public.motor_formatar(
          (v_bruto #>> '{}')::numeric,
          coalesce(v_t.parametros -> 'formatos' ->> v_chave,
                   case when v_chave in ('a_n', 'b_n', 'dias', 'n') then 'inteiro' else v_formato end),
          v_loc)
        when 'null' then null
        else public.motor_rotulo(v_bruto, v_loc) end;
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

revoke execute on function
  public.motor_calcular_familia(text, jsonb, date, date),
  public.motor_rotulo(jsonb, text)
  from public, anon, authenticated;
grant execute on function public.motor_calcular_familia(text, jsonb, date, date) to authenticated;
