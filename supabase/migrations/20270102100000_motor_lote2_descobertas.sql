-- Motor de Descobertas, lote 2 (Catálogo v2.1): 18 templates com dado real.
-- Segurança (decisão 97): funções INVOKER, search_path vazio, EXECUTE nominal.

insert into public.limiares_praticos (indicador, limiar_minimo, unidade, justificativa) values
  ('distancia',     0,  'km',      'Catálogo: o gate é percentual'),
  ('andares',       0,  'andares', 'Catálogo: o gate é percentual'),
  ('sono_profundo', 10, 'min',     'Definido no lote 2; o catálogo não fixa')
on conflict (indicador) do nothing;

insert into public.templates_descobertas
  (template_id, nivel, familia, gate, semantic_key, dados_exigidos, parametros, cadencia_permitida,
   titulo_i18n, corpo_i18n, contexto_i18n)
values
('N2-DIS-001', 'N2', 'periodo_anterior', 'G2', 'distancia:periodo_anterior', '["distancia"]',
 '{"indicador":"distancia","formato":"decimal","min_dias":15,"max_dif_cobertura":0.2,"pct_min":0.1,"prioridade":31}', '{dashboard}',
 '{"pt":{"mais":"Você percorreu mais distância","menos":"Você percorreu menos distância"},"en":{"mais":"You covered more distance","menos":"You covered less distance"},"es":{"mais":"Recorriste más distancia","menos":"Recorriste menos distancia"}}',
 '{"pt":{"mais":"Você percorreu mais distância: {a} km por dia, contra {b} antes.","menos":"Você percorreu menos distância: {a} km por dia, contra {b} antes."},"en":{"mais":"You covered more distance: {a} km a day, up from {b}.","menos":"You covered less distance: {a} km a day, down from {b}."},"es":{"mais":"Recorriste más distancia: {a} km al día, frente a {b} antes.","menos":"Recorriste menos distancia: {a} km al día, frente a {b} antes."}}',
 '{"pt":{"mais":"Últimos {dias} dias ({a_n} com dado, de {a_min} a {a_max}) e os {dias} anteriores ({b_n}, de {b_min} a {b_max}).","menos":"Últimos {dias} dias ({a_n} com dado, de {a_min} a {a_max}) e os {dias} anteriores ({b_n}, de {b_min} a {b_max})."},"en":{"mais":"Last {dias} days ({a_n} with data, {a_min} to {a_max}) and the {dias} before ({b_n}, {b_min} to {b_max}).","menos":"Last {dias} days ({a_n} with data, {a_min} to {a_max}) and the {dias} before ({b_n}, {b_min} to {b_max})."},"es":{"mais":"Últimos {dias} días ({a_n} con dato, de {a_min} a {a_max}) y los {dias} anteriores ({b_n}, de {b_min} a {b_max}).","menos":"Últimos {dias} días ({a_n} con dato, de {a_min} a {a_max}) y los {dias} anteriores ({b_n}, de {b_min} a {b_max})."}}'),

('N2-AND-001', 'N2', 'periodo_anterior', 'G2', 'andares:periodo_anterior', '["andares"]',
 '{"indicador":"andares","formato":"inteiro","min_dias":15,"max_dif_cobertura":0.2,"pct_min":0.25,"prioridade":32}', '{dashboard}',
 '{"pt":{"mais":"Você subiu mais andares","menos":"Você subiu menos andares"},"en":{"mais":"You climbed more floors","menos":"You climbed fewer floors"},"es":{"mais":"Subiste más pisos","menos":"Subiste menos pisos"}}',
 '{"pt":{"mais":"Você subiu mais andares: {a} por dia, contra {b} antes.","menos":"Você subiu menos andares: {a} por dia, contra {b} antes."},"en":{"mais":"You climbed more floors: {a} a day, up from {b}.","menos":"You climbed fewer floors: {a} a day, down from {b}."},"es":{"mais":"Subiste más pisos: {a} al día, frente a {b} antes.","menos":"Subiste menos pisos: {a} al día, frente a {b} antes."}}',
 '{"pt":{"mais":"Últimos {dias} dias ({a_n} com dado, de {a_min} a {a_max}) e os {dias} anteriores ({b_n}, de {b_min} a {b_max}).","menos":"Últimos {dias} dias ({a_n} com dado, de {a_min} a {a_max}) e os {dias} anteriores ({b_n}, de {b_min} a {b_max})."},"en":{"mais":"Last {dias} days ({a_n} with data, {a_min} to {a_max}) and the {dias} before ({b_n}, {b_min} to {b_max}).","menos":"Last {dias} days ({a_n} with data, {a_min} to {a_max}) and the {dias} before ({b_n}, {b_min} to {b_max})."},"es":{"mais":"Últimos {dias} días ({a_n} con dato, de {a_min} a {a_max}) y los {dias} anteriores ({b_n}, de {b_min} a {b_max}).","menos":"Últimos {dias} días ({a_n} con dato, de {a_min} a {a_max}) y los {dias} anteriores ({b_n}, de {b_min} a {b_max})."}}'),

('N2-SON-001', 'N2', 'periodo_anterior', 'G2', 'sono:periodo_anterior', '["sono"]',
 '{"indicador":"sono","formato":"duracao","min_dias":15,"max_dif_cobertura":0.2,"dif_min":15,"prioridade":33}', '{dashboard}',
 '{"pt":{"mais":"Você dormiu mais","menos":"Você dormiu menos"},"en":{"mais":"You slept more","menos":"You slept less"},"es":{"mais":"Dormiste más","menos":"Dormiste menos"}}',
 '{"pt":{"mais":"Você dormiu {dif} a mais por noite: {a} contra {b} antes.","menos":"Você dormiu {dif} a menos por noite: {a} contra {b} antes."},"en":{"mais":"You slept {dif} more a night: {a} against {b} before.","menos":"You slept {dif} less a night: {a} against {b} before."},"es":{"mais":"Dormiste {dif} más por noche: {a} frente a {b} antes.","menos":"Dormiste {dif} menos por noche: {a} frente a {b} antes."}}',
 '{"pt":{"mais":"Últimos {dias} dias ({a_n} com dado, de {a_min} a {a_max}) e os {dias} anteriores ({b_n}, de {b_min} a {b_max}).","menos":"Últimos {dias} dias ({a_n} com dado, de {a_min} a {a_max}) e os {dias} anteriores ({b_n}, de {b_min} a {b_max})."},"en":{"mais":"Last {dias} days ({a_n} with data, {a_min} to {a_max}) and the {dias} before ({b_n}, {b_min} to {b_max}).","menos":"Last {dias} days ({a_n} with data, {a_min} to {a_max}) and the {dias} before ({b_n}, {b_min} to {b_max})."},"es":{"mais":"Últimos {dias} días ({a_n} con dato, de {a_min} a {a_max}) y los {dias} anteriores ({b_n}, de {b_min} a {b_max}).","menos":"Últimos {dias} días ({a_n} con dato, de {a_min} a {a_max}) y los {dias} anteriores ({b_n}, de {b_min} a {b_max})."}}'),

('N2-SON-002', 'N2', 'periodo_anterior', 'G2', 'sono_profundo:periodo_anterior', '["sono_profundo"]',
 '{"indicador":"sono_profundo","formato":"duracao","min_dias":15,"max_dif_cobertura":0.2,"mesma_fonte":true,"prioridade":34}', '{dashboard}',
 '{"pt":{"mais":"Seu sono profundo mudou","menos":"Seu sono profundo mudou"},"en":{"mais":"Your deep sleep changed","menos":"Your deep sleep changed"},"es":{"mais":"Tu sueño profundo cambió","menos":"Tu sueño profundo cambió"}}',
 '{"pt":{"mais":"Seu sono profundo foi de {b} para {a} por noite.","menos":"Seu sono profundo foi de {b} para {a} por noite."},"en":{"mais":"Your deep sleep went from {b} to {a} a night.","menos":"Your deep sleep went from {b} to {a} a night."},"es":{"mais":"Tu sueño profundo pasó de {b} a {a} por noche.","menos":"Tu sueño profundo pasó de {b} a {a} por noche."}}',
 '{"pt":{"mais":"Estágios estimados pelo dispositivo. Últimos {dias} dias ({a_n} noites) e os {dias} anteriores ({b_n}).","menos":"Estágios estimados pelo dispositivo. Últimos {dias} dias ({a_n} noites) e os {dias} anteriores ({b_n})."},"en":{"mais":"Stages estimated by the device. Last {dias} days ({a_n} nights) and the {dias} before ({b_n}).","menos":"Stages estimated by the device. Last {dias} days ({a_n} nights) and the {dias} before ({b_n})."},"es":{"mais":"Fases estimadas por el dispositivo. Últimos {dias} días ({a_n} noches) y los {dias} anteriores ({b_n}).","menos":"Fases estimadas por el dispositivo. Últimos {dias} días ({a_n} noches) y los {dias} anteriores ({b_n})."}}'),

('N2-FCR-001', 'N2', 'periodo_anterior', 'G2', 'fc_repouso:periodo_anterior', '["fc_repouso"]',
 '{"indicador":"fc_repouso","formato":"inteiro","min_dias":15,"max_dif_cobertura":0.2,"mesma_fonte":true,"prioridade":35}', '{dashboard}',
 '{"pt":{"mais":"Sua frequência de repouso mudou","menos":"Sua frequência de repouso mudou"},"en":{"mais":"Your resting heart rate changed","menos":"Your resting heart rate changed"},"es":{"mais":"Tu frecuencia en reposo cambió","menos":"Tu frecuencia en reposo cambió"}}',
 '{"pt":{"mais":"Sua frequência de repouso subiu de {b} para {a} bpm.","menos":"Sua frequência de repouso caiu de {b} para {a} bpm."},"en":{"mais":"Your resting heart rate went up from {b} to {a} bpm.","menos":"Your resting heart rate went down from {b} to {a} bpm."},"es":{"mais":"Tu frecuencia en reposo subió de {b} a {a} lpm.","menos":"Tu frecuencia en reposo bajó de {b} a {a} lpm."}}',
 '{"pt":{"mais":"Últimos {dias} dias ({a_n} com dado, de {a_min} a {a_max}) e os {dias} anteriores ({b_n}, de {b_min} a {b_max}).","menos":"Últimos {dias} dias ({a_n} com dado, de {a_min} a {a_max}) e os {dias} anteriores ({b_n}, de {b_min} a {b_max})."},"en":{"mais":"Last {dias} days ({a_n} with data, {a_min} to {a_max}) and the {dias} before ({b_n}, {b_min} to {b_max}).","menos":"Last {dias} days ({a_n} with data, {a_min} to {a_max}) and the {dias} before ({b_n}, {b_min} to {b_max})."},"es":{"mais":"Últimos {dias} días ({a_n} con dato, de {a_min} a {a_max}) y los {dias} anteriores ({b_n}, de {b_min} a {b_max}).","menos":"Últimos {dias} días ({a_n} con dato, de {a_min} a {a_max}) y los {dias} anteriores ({b_n}, de {b_min} a {b_max})."}}'),

('N2-TRE-001', 'N2', 'periodo_treino_qtd', 'G2', 'treino:qtd', '["treino"]',
 '{"indicador":"treino","formato":"inteiro","min_sessoes":1,"dif_min":2,"prioridade":36}', '{dashboard}',
 '{"pt":{"mais":"Você treinou mais vezes","menos":"Você treinou menos vezes"},"en":{"mais":"You trained more often","menos":"You trained less often"},"es":{"mais":"Entrenaste más veces","menos":"Entrenaste menos veces"}}',
 '{"pt":{"mais":"Você treinou mais vezes: {a} sessões, contra {b} antes.","menos":"Você treinou menos vezes: {a} sessões, contra {b} antes."},"en":{"mais":"You trained more often: {a} sessions, up from {b}.","menos":"You trained less often: {a} sessions, down from {b}."},"es":{"mais":"Entrenaste más veces: {a} sesiones, frente a {b} antes.","menos":"Entrenaste menos veces: {a} sesiones, frente a {b} antes."}}',
 '{"pt":{"mais":"Últimos {dias} dias e os {dias} anteriores.","menos":"Últimos {dias} dias e os {dias} anteriores."},"en":{"mais":"Last {dias} days and the {dias} before.","menos":"Last {dias} days and the {dias} before."},"es":{"mais":"Últimos {dias} días y los {dias} anteriores.","menos":"Últimos {dias} días y los {dias} anteriores."}}'),

('N2-TRE-002', 'N2', 'periodo_treino_duracao', 'G2', 'treino:duracao', '["treino"]',
 '{"indicador":"treino","formato":"duracao","min_sessoes":4,"pct_min":0.15,"prioridade":37}', '{dashboard}',
 '{"pt":{"mais":"Seus treinos ficaram mais longos","menos":"Seus treinos ficaram mais curtos"},"en":{"mais":"Your workouts got longer","menos":"Your workouts got shorter"},"es":{"mais":"Tus entrenamientos se alargaron","menos":"Tus entrenamientos se acortaron"}}',
 '{"pt":{"mais":"Seus treinos de {modalidade} ficaram mais longos: {a} em média, contra {b} antes.","menos":"Seus treinos de {modalidade} ficaram mais curtos: {a} em média, contra {b} antes."},"en":{"mais":"Your {modalidade} sessions got longer: {a} on average, up from {b}.","menos":"Your {modalidade} sessions got shorter: {a} on average, down from {b}."},"es":{"mais":"Tus entrenamientos de {modalidade} se alargaron: {a} en promedio, frente a {b} antes.","menos":"Tus entrenamientos de {modalidade} se acortaron: {a} en promedio, frente a {b} antes."}}',
 '{"pt":{"mais":"{a_n} sessões nos últimos {dias} dias e {b_n} nos {dias} anteriores.","menos":"{a_n} sessões nos últimos {dias} dias e {b_n} nos {dias} anteriores."},"en":{"mais":"{a_n} sessions in the last {dias} days and {b_n} in the {dias} before.","menos":"{a_n} sessions in the last {dias} days and {b_n} in the {dias} before."},"es":{"mais":"{a_n} sesiones en los últimos {dias} días y {b_n} en los {dias} anteriores.","menos":"{a_n} sesiones en los últimos {dias} días y {b_n} en los {dias} anteriores."}}'),

('N3-PAS-501', 'N3', 'faixa_habitual', 'G3', 'passos:faixa', '["passos"]',
 '{"indicador":"passos","formato":"centena","formatos":{"n_fora":"inteiro","pct":"inteiro"},"min_dias":20,"prioridade":38}', '{dashboard}',
 '{"pt":{"valor":"Sua faixa habitual de passos"},"en":{"valor":"Your usual step range"},"es":{"valor":"Tu rango habitual de pasos"}}',
 '{"pt":{"valor":"Na maioria dos dias você anda entre {min} e {max} passos."},"en":{"valor":"Most days you walk between {min} and {max} steps."},"es":{"valor":"La mayoría de los días caminas entre {min} y {max} pasos."}}',
 '{"pt":{"valor":"Faixa que cobre {pct}% dos {n} dias com dado."},"en":{"valor":"Range covering {pct}% of {n} days with data."},"es":{"valor":"Rango que cubre el {pct}% de {n} días con dato."}}'),

('N3-SON-302', 'N3', 'dia_semana', 'G3', 'sono:noite_mais_longa', '["sono"]',
 '{"indicador":"sono","formato":"duracao","sentido":"maior","rotulo_dia":"noite","recuo_dias":1,"min_ocorrencias":4,"dif_min":30,"prioridade":39}', '{dashboard}',
 '{"pt":{"valor":"A noite da semana em que você dorme mais"},"en":{"valor":"The night of the week you sleep most"},"es":{"valor":"La noche de la semana en que duermes más"}}',
 '{"pt":{"valor":"Suas noites de {dia} são as mais longas: {a}, contra {b} nas outras."},"en":{"valor":"Your {dia} nights are the longest: {a}, against {b} on the others."},"es":{"valor":"Tus noches de {dia} son las más largas: {a}, frente a {b} las demás."}}',
 '{"pt":{"valor":"Com base em {n} dessas noites, de {a_min} a {a_max}. A noite conta no dia em que começa."},"en":{"valor":"Based on {n} of these nights, {a_min} to {a_max}. A night counts on the day it starts."},"es":{"valor":"Con base en {n} de esas noches, de {a_min} a {a_max}. La noche cuenta en el día en que empieza."}}'),

('N3-DIS-201', 'N3', 'estrato_semanal', 'G3', 'distancia:util_x_fds', '["distancia"]',
 '{"indicador":"distancia","formato":"decimal","min_a":8,"min_b":4,"pct_min":0.2,"prioridade":40}', '{dashboard}',
 '{"pt":{"uteis":"Você percorre mais distância durante a semana","fds":"Você percorre mais distância no fim de semana"},"en":{"uteis":"You cover more distance on weekdays","fds":"You cover more distance on weekends"},"es":{"uteis":"Recorres más distancia entre semana","fds":"Recorres más distancia el fin de semana"}}',
 '{"pt":{"uteis":"Você percorre mais distância nos dias úteis: {a} km contra {b} no fim de semana.","fds":"Você percorre mais distância no fim de semana: {b} km contra {a} nos dias úteis."},"en":{"uteis":"You cover more distance on weekdays: {a} km against {b} on weekends.","fds":"You cover more distance on weekends: {b} km against {a} on weekdays."},"es":{"uteis":"Recorres más distancia en días laborables: {a} km frente a {b} el fin de semana.","fds":"Recorres más distancia el fin de semana: {b} km frente a {a} en días laborables."}}',
 '{"pt":{"uteis":"{a_n} dias úteis e {b_n} de fim de semana com dado.","fds":"{a_n} dias úteis e {b_n} de fim de semana com dado."},"en":{"uteis":"{a_n} weekdays and {b_n} weekend days with data.","fds":"{a_n} weekdays and {b_n} weekend days with data."},"es":{"uteis":"{a_n} días laborables y {b_n} de fin de semana con dato.","fds":"{a_n} días laborables y {b_n} de fin de semana con dato."}}'),

('N3-PAS-701', 'N3', 'sequencia_passos', 'G3', 'passos:sequencia', '["passos"]',
 '{"indicador":"passos","formato":"inteiro","formatos":{"limiar":"inteiro"},"min_dias":20,"min_sequencia":5,"prioridade":41}', '{dashboard}',
 '{"pt":{"valor":"Sua maior sequência de dias ativos"},"en":{"valor":"Your longest run of active days"},"es":{"valor":"Tu racha más larga de días activos"}}',
 '{"pt":{"valor":"Sua maior sequência foi de {sequencia} dias seguidos acima de {limiar} passos."},"en":{"valor":"Your longest run was {sequencia} days in a row above {limiar} steps."},"es":{"valor":"Tu racha más larga fue de {sequencia} días seguidos por encima de {limiar} pasos."}}',
 '{"pt":{"valor":"O limite é o meio dos seus próprios {n} dias com dado."},"en":{"valor":"The threshold is the middle of your own {n} days with data."},"es":{"valor":"El umbral es el punto medio de tus {n} días con dato."}}'),

('N3-TRE-701', 'N3', 'pausa_treino', 'G3', 'treino:pausa', '["treino"]',
 '{"indicador":"treino","formato":"inteiro","min_sessoes":6,"prioridade":42}', '{dashboard}',
 '{"pt":{"valor":"Seu maior intervalo sem treinar"},"en":{"valor":"Your longest break from training"},"es":{"valor":"Tu mayor intervalo sin entrenar"}}',
 '{"pt":{"valor":"Seu maior intervalo sem treinar foi de {pausa} dias."},"en":{"valor":"Your longest break from training was {pausa} days."},"es":{"valor":"Tu mayor intervalo sin entrenar fue de {pausa} días."}}',
 '{"pt":{"valor":"Com base em {n} sessões."},"en":{"valor":"Based on {n} sessions."},"es":{"valor":"Con base en {n} sesiones."}}'),

('N3-TRE-201', 'N3', 'treino_dias_uteis', 'G3', 'treino:dias_uteis', '["treino"]',
 '{"indicador":"treino","formato":"inteiro","min_sessoes":8,"min_parte":0.85,"prioridade":43}', '{dashboard}',
 '{"pt":{"valor":"Seus treinos se concentram nos dias úteis"},"en":{"valor":"Your workouts cluster on weekdays"},"es":{"valor":"Tus entrenamientos se concentran entre semana"}}',
 '{"pt":{"valor":"Seus treinos se concentram nos dias úteis: {uteis} das {n} sessões foram de segunda a sexta."},"en":{"valor":"Your workouts cluster on weekdays: {uteis} of {n} sessions were Monday to Friday."},"es":{"valor":"Tus entrenamientos se concentran entre semana: {uteis} de {n} sesiones fueron de lunes a viernes."}}',
 '{"pt":{"valor":"Últimos {dias} dias."},"en":{"valor":"Last {dias} days."},"es":{"valor":"Últimos {dias} días."}}'),

('N3-TRE-301', 'N3', 'treino_mesmo_dia', 'G3', 'treino:mesmo_dia', '["treino"]',
 '{"indicador":"treino","formato":"inteiro","min_sessoes":8,"min_parte":0.45,"prioridade":44}', '{dashboard}',
 '{"pt":{"valor":"O dia em que você mais treina"},"en":{"valor":"The day you train most"},"es":{"valor":"El día en que más entrenas"}}',
 '{"pt":{"valor":"O dia em que você mais treina é {dia}: {no_dia} das {n} sessões."},"en":{"valor":"The day you train most is {dia}: {no_dia} of {n} sessions."},"es":{"valor":"El día en que más entrenas es el {dia}: {no_dia} de {n} sesiones."}}',
 '{"pt":{"valor":"Últimos {dias} dias."},"en":{"valor":"Last {dias} days."},"es":{"valor":"Últimos {dias} días."}}'),

('N3-TRE-401', 'N3', 'treino_duracao_extremos', 'G3', 'treino:duracao_extremos', '["treino"]',
 '{"indicador":"treino","formato":"duracao","min_sessoes":8,"razao_min":2.5,"prioridade":45}', '{dashboard}',
 '{"pt":{"valor":"Suas sessões variam muito de duração"},"en":{"valor":"Your sessions vary a lot in length"},"es":{"valor":"Tus sesiones varían mucho de duración"}}',
 '{"pt":{"valor":"Seu treino de {modalidade} mais longo teve {max} e o mais curto, {min}."},"en":{"valor":"Your longest {modalidade} session was {max} and the shortest, {min}."},"es":{"valor":"Tu entrenamiento de {modalidade} más largo duró {max} y el más corto, {min}."}}',
 '{"pt":{"valor":"Com base em {n} sessões."},"en":{"valor":"Based on {n} sessions."},"es":{"valor":"Con base en {n} sesiones."}}'),

('N3-TRE-501', 'N3', 'treino_duracao_faixa', 'G3', 'treino:duracao_faixa', '["treino"]',
 '{"indicador":"treino","formato":"duracao","min_sessoes":8,"prioridade":46}', '{dashboard}',
 '{"pt":{"valor":"Sua faixa habitual de duração de treino"},"en":{"valor":"Your usual workout length"},"es":{"valor":"Tu duración habitual de entrenamiento"}}',
 '{"pt":{"valor":"Seus treinos de {modalidade} duram quase sempre entre {min} e {max}."},"en":{"valor":"Your {modalidade} sessions usually last between {min} and {max}."},"es":{"valor":"Tus entrenamientos de {modalidade} suelen durar entre {min} y {max}."}}',
 '{"pt":{"valor":"Com base em {n} sessões."},"en":{"valor":"Based on {n} sessions."},"es":{"valor":"Con base en {n} sesiones."}}'),

('N3-FCM-401', 'N3', 'treino_fc', 'G3', 'treino:fc_variacao', '["treino"]',
 '{"indicador":"treino","formato":"inteiro","min_sessoes":6,"prioridade":47}', '{dashboard}',
 '{"pt":{"valor":"A frequência cardíaca varia entre treinos"},"en":{"valor":"Your heart rate varies between workouts"},"es":{"valor":"Tu frecuencia cardíaca varía entre entrenamientos"}}',
 '{"pt":{"valor":"Nos seus treinos de {modalidade}, sua frequência média foi de {min} a {max} bpm."},"en":{"valor":"In your {modalidade} sessions, your average heart rate ranged from {min} to {max} bpm."},"es":{"valor":"En tus entrenamientos de {modalidade}, tu frecuencia media fue de {min} a {max} lpm."}}',
 '{"pt":{"valor":"Com base em {n} sessões da mesma modalidade."},"en":{"valor":"Based on {n} sessions of the same type."},"es":{"valor":"Con base en {n} sesiones de la misma modalidad."}}'),

('N3-VOL-001', 'N3', 'treino_volume', 'G3', 'treino:volume', '["treino"]',
 '{"indicador":"treino","formato":"duracao","min_sessoes":6,"prioridade":48}', '{dashboard}',
 '{"pt":{"valor":"Seu volume por modalidade"},"en":{"valor":"Your training time by type"},"es":{"valor":"Tu volumen por modalidad"}}',
 '{"pt":{"valor":"Você somou {h_a} de {mod_a} e {h_b} de {mod_b}."},"en":{"valor":"You logged {h_a} of {mod_a} and {h_b} of {mod_b}."},"es":{"valor":"Sumaste {h_a} de {mod_a} y {h_b} de {mod_b}."}}',
 '{"pt":{"valor":"Com base em {n} sessões nos últimos {dias} dias."},"en":{"valor":"Based on {n} sessions in the last {dias} days."},"es":{"valor":"Con base en {n} sesiones en los últimos {dias} días."}}')
on conflict (template_id) do nothing;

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
  select m.data_referencia,
         case p_indicador when 'distancia' then m.distancia_metros / 1000.0
                          when 'andares' then m.andares_subidos::numeric
                          when 'sono_profundo' then m.sono_profundo_minutos::numeric
                          else m.fc_repouso::numeric end
    from public.metricas_saude_diarias m
   where p_indicador in ('distancia', 'andares', 'sono_profundo', 'fc_repouso')
     and m.usuario_id_anonimo = (select auth.uid())
     and m.data_referencia between p_inicio and p_fim
     and case p_indicador when 'distancia' then m.distancia_metros
                          when 'andares' then m.andares_subidos::numeric
                          when 'sono_profundo' then m.sono_profundo_minutos::numeric
                          else m.fc_repouso::numeric end > 0
  union all
  select c.data_coleta, sum((c.valor_jsonb -> 'totais' ->> 'calorias')::numeric)
    from public.coleta_diaria c
   where p_indicador = 'energia' and c.usuario_id = (select auth.uid())
     and c.atributo = 'refeicao' and c.data_coleta between p_inicio and p_fim
     and pg_catalog.jsonb_typeof(c.valor_jsonb -> 'totais' -> 'calorias') = 'number'
   group by c.data_coleta
  having sum((c.valor_jsonb -> 'totais' ->> 'calorias')::numeric) > 0
$$;

create or replace function public.motor_modalidade(p_codigo text)
returns text
language sql immutable security invoker set search_path = ''
as $$
  select case
    when p_codigo like 'RUNNING%' then 'corrida'
    when p_codigo in ('STRENGTH_TRAINING', 'WEIGHTLIFTING') then 'musculacao'
    when p_codigo like 'WALKING%' then 'caminhada'
    when p_codigo like 'BIKING%' then 'ciclismo'
    when p_codigo like 'SWIMMING%' then 'natacao'
    when p_codigo = 'YOGA' then 'yoga'
    when p_codigo = 'PILATES' then 'pilates'
    else 'outras' end
$$;

-- Treinos do próprio usuário com data LOCAL (fuso mais recente do relógio).
-- Sem fuso conhecido, não devolve nada.
create or replace function public.motor_treinos(p_inicio date, p_fim date)
returns table (dia date, modalidade text, minutos numeric, fc numeric)
language sql stable security invoker set search_path = ''
as $$
  with f as (
    select m.sono_offset_minutos as off from public.metricas_saude_diarias m
     where m.usuario_id_anonimo = (select auth.uid()) and m.sono_offset_minutos is not null
     order by m.data_referencia desc limit 1),
  t as (
    select ((x.inicio_atividade at time zone 'UTC') + pg_catalog.make_interval(mins => f.off))::date as dia,
           public.motor_modalidade(x.tipo_atividade_codigo) as modalidade,
           (extract(epoch from x.fim_atividade - x.inicio_atividade) / 60)::numeric as minutos,
           nullif(x.fc_media, 0)::numeric as fc
      from public.atividades_fisicas_treinos x, f
     where x.usuario_id = (select auth.uid()) and x.fim_atividade > x.inicio_atividade)
  select t.dia, t.modalidade, t.minutos, t.fc from t where t.dia between p_inicio and p_fim
$$;

-- Lote 2: treinos e sequências. Mesmo contrato de motor_calcular_familia.
create or replace function public.motor_calcular_lote2(
  p_familia text, p_par jsonb, p_ini date, p_fim date)
returns jsonb
language plpgsql stable security invoker set search_path = ''
as $$
declare
  v_dias integer := p_fim - p_ini + 1;
  v_min integer := (p_par ->> 'min_sessoes')::int;
  r record;
  s record;
  v_mod text;
begin
  if (select auth.uid()) is null then
    raise exception 'motor: sessão sem usuário' using errcode = '42501';
  end if;

  if p_familia = 'sequencia_passos' then
    -- limiar = o próprio meio dos dias do usuário, arredondado de 500 em 500
    select count(*)::int as n,
           pg_catalog.round((pg_catalog.percentile_cont(0.5) within group (order by valor))::numeric / 500) * 500 as lim
      into r from public.motor_serie('passos', p_ini, p_fim);
    if r.n < (p_par ->> 'min_dias')::int then return '{"motivo":"G3_poucos_dias"}'; end if;
    select max(c)::int as maior into s from (
      select count(*) as c from (
        select dia - (row_number() over (order by dia))::int as bloco
          from public.motor_serie('passos', p_ini, p_fim) where valor > r.lim) a
       group by bloco) b;
    if coalesce(s.maior, 0) < (p_par ->> 'min_sequencia')::int then return '{"motivo":"abaixo_do_limiar"}'; end if;
    return pg_catalog.jsonb_build_object('direcao', 'valor',
      'cobertura', pg_catalog.round(r.n::numeric / v_dias, 3),
      'valores', pg_catalog.jsonb_build_object('sequencia', s.maior, 'limiar', r.lim, 'n', r.n, 'dias', v_dias));

  elsif p_familia = 'pausa_treino' then
    with d as (select distinct dia from public.motor_treinos(p_ini, p_fim)),
    g as (select dia - pg_catalog.lag(dia) over (order by dia) - 1 as pausa from d)
    select (select count(*) from public.motor_treinos(p_ini, p_fim))::int as n, max(pausa)::int as maior into r from g;
    if r.n < v_min then return '{"motivo":"G3_poucas_sessoes"}'; end if;
    if coalesce(r.maior, 0) < 2 then return '{"motivo":"abaixo_do_limiar"}'; end if;
    return pg_catalog.jsonb_build_object('direcao', 'valor', 'cobertura', 1,
      'valores', pg_catalog.jsonb_build_object('pausa', r.maior, 'n', r.n, 'dias', v_dias));

  elsif p_familia = 'treino_dias_uteis' then
    select count(*)::int as n, count(*) filter (where extract(isodow from dia) < 6)::int as uteis
      into r from public.motor_treinos(p_ini, p_fim);
    if r.n < v_min then return '{"motivo":"G3_poucas_sessoes"}'; end if;
    if r.uteis::numeric / r.n < (p_par ->> 'min_parte')::numeric then return '{"motivo":"sem_concentracao"}'; end if;
    return pg_catalog.jsonb_build_object('direcao', 'valor', 'cobertura', 1,
      'valores', pg_catalog.jsonb_build_object('uteis', r.uteis, 'n', r.n, 'dias', v_dias));

  elsif p_familia = 'treino_mesmo_dia' then
    with g as (select extract(isodow from dia)::int as dow, count(*)::int as c
                 from public.motor_treinos(p_ini, p_fim) group by 1)
    select g.dow, g.c, (select sum(c) from g)::int as n,
           pg_catalog.lead(g.c) over (order by g.c desc, g.dow) as segundo
      into r from g order by g.c desc, g.dow limit 1;
    if coalesce(r.n, 0) < v_min then return '{"motivo":"G3_poucas_sessoes"}'; end if;
    if r.c::numeric / r.n < (p_par ->> 'min_parte')::numeric or r.c = coalesce(r.segundo, 0) then
      return '{"motivo":"sem_concentracao"}';
    end if;
    return pg_catalog.jsonb_build_object('direcao', 'valor', 'grupo', r.dow::text, 'cobertura', 1,
      'valores', pg_catalog.jsonb_build_object('dia', 'noite:' || r.dow, 'no_dia', r.c, 'n', r.n, 'dias', v_dias));

  elsif p_familia in ('treino_duracao_extremos', 'treino_duracao_faixa', 'treino_fc') then
    -- sempre a modalidade com mais sessões (nunca a de maior diferença)
    select modalidade into v_mod from public.motor_treinos(p_ini, p_fim)
     where modalidade <> 'outras' and (p_familia <> 'treino_fc' or fc is not null)
     group by modalidade order by count(*) desc, modalidade limit 1;
    select count(*)::int as n,
           min(case when p_familia = 'treino_fc' then fc else minutos end) as mi,
           max(case when p_familia = 'treino_fc' then fc else minutos end) as ma,
           pg_catalog.percentile_disc(0.15) within group (order by minutos) as p_baixo,
           pg_catalog.percentile_disc(0.85) within group (order by minutos) as p_alto
      into r from public.motor_treinos(p_ini, p_fim)
     where modalidade = v_mod and (p_familia <> 'treino_fc' or fc is not null);
    if r.n < v_min then return '{"motivo":"G3_poucas_sessoes"}'; end if;
    if p_familia = 'treino_duracao_extremos' and (r.mi < 1 or r.ma / r.mi < (p_par ->> 'razao_min')::numeric) then
      return '{"motivo":"abaixo_do_limiar"}';
    end if;
    if p_familia = 'treino_duracao_faixa' then r.mi := r.p_baixo; r.ma := r.p_alto; end if;
    if pg_catalog.round(r.mi) = pg_catalog.round(r.ma) then return '{"motivo":"abaixo_do_limiar"}'; end if;
    return pg_catalog.jsonb_build_object('direcao', 'valor', 'grupo', v_mod, 'cobertura', 1,
      'valores', pg_catalog.jsonb_build_object('modalidade', 'modalidade:' || v_mod,
          'min', r.mi, 'max', r.ma, 'n', r.n, 'dias', v_dias));

  elsif p_familia = 'treino_volume' then
    with g as (select modalidade, sum(minutos) as m, count(*) as c
                 from public.motor_treinos(p_ini, p_fim) where modalidade <> 'outras' group by 1)
    select (select sum(c) from g)::int as n, count(*)::int as modalidades,
           (pg_catalog.array_agg(modalidade order by m desc, modalidade)) as nomes,
           (pg_catalog.array_agg(m order by m desc, modalidade)) as totais
      into r from g;
    if coalesce(r.n, 0) < v_min then return '{"motivo":"G3_poucas_sessoes"}'; end if;
    if r.modalidades < 2 then return '{"motivo":"uma_so_modalidade"}'; end if;
    return pg_catalog.jsonb_build_object('direcao', 'valor', 'grupo', r.nomes[1] || '+' || r.nomes[2], 'cobertura', 1,
      'valores', pg_catalog.jsonb_build_object('h_a', r.totais[1], 'mod_a', 'modalidade:' || r.nomes[1],
          'h_b', r.totais[2], 'mod_b', 'modalidade:' || r.nomes[2], 'n', r.n, 'dias', v_dias));

  elsif p_familia in ('periodo_treino_qtd', 'periodo_treino_duracao') then
    -- só compara se o usuário já registrava treinos antes do período anterior
    if not exists (select 1 from public.motor_treinos(date '1900-01-01', p_ini - v_dias)) then
      return '{"motivo":"G2_sem_periodo_anterior"}';
    end if;
    if p_familia = 'periodo_treino_duracao' then
      select modalidade into v_mod from public.motor_treinos(p_ini, p_fim)
       where modalidade <> 'outras' group by 1 order by count(*) desc, 1 limit 1;
      if v_mod is distinct from (select modalidade from public.motor_treinos(p_ini - v_dias, p_ini - 1)
            where modalidade <> 'outras' group by 1 order by count(*) desc, 1 limit 1) then
        return '{"motivo":"G2_modalidade_diferente"}';
      end if;
    end if;
    select count(*)::int as n, avg(minutos) as media into r
      from public.motor_treinos(p_ini, p_fim) where v_mod is null or modalidade = v_mod;
    select count(*)::int as n, avg(minutos) as media into s
      from public.motor_treinos(p_ini - v_dias, p_ini - 1) where v_mod is null or modalidade = v_mod;
    if r.n < v_min or s.n < v_min then return '{"motivo":"G2_poucas_sessoes"}'; end if;
    if p_familia = 'periodo_treino_qtd' then
      if abs(r.n - s.n) < (p_par ->> 'dif_min')::int then return '{"motivo":"abaixo_do_limiar"}'; end if;
      return pg_catalog.jsonb_build_object('direcao', case when r.n > s.n then 'mais' else 'menos' end,
        'grupo', pg_catalog.to_char(p_fim, 'YYYY-MM'), 'cobertura', 1,
        'valores', pg_catalog.jsonb_build_object('a', r.n, 'b', s.n, 'dias', v_dias));
    end if;
    if abs(r.media - s.media) < s.media * (p_par ->> 'pct_min')::numeric then return '{"motivo":"abaixo_do_limiar"}'; end if;
    return pg_catalog.jsonb_build_object('direcao', case when r.media > s.media then 'mais' else 'menos' end,
      'grupo', v_mod || '|' || pg_catalog.to_char(p_fim, 'YYYY-MM'), 'cobertura', 1,
      'valores', pg_catalog.jsonb_build_object('modalidade', 'modalidade:' || v_mod, 'a', r.media, 'b', s.media,
          'a_n', r.n, 'b_n', s.n, 'dias', v_dias));
  end if;

  return '{"motivo":"familia_nao_implementada"}';
end
$$;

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
      select public.motor_modalidade(x.tipo_atividade_codigo) as modalidade,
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
      if v_r ->> 'motivo' = 'familia_nao_implementada' then
        v_r := public.motor_calcular_lote2(v_t.familia, v_t.parametros, v_ini, v_fim);
      end if;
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
        elsif coalesce((v_t.parametros ->> 'mesma_fonte')::boolean, false)
          and (select count(distinct m.origem) from public.metricas_saude_diarias m
                where m.usuario_id_anonimo = (select auth.uid())
                  and m.data_referencia between v_ini - p_dias and v_fim) > 1 then
          v_motivo := 'G2_fontes_diferentes';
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
  if p_formato = 'decimal' then  -- uma casa: 6,8
    v_t := pg_catalog.to_char(pg_catalog.round(p_valor, 1), 'FM999,999,990.0');
    return case when p_locale = 'en' then v_t else pg_catalog.translate(v_t, ',.', '.,') end;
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
  v_mapa jsonb := '{"pt":{"noite:1":"segunda-feira","noite:2":"terça-feira","noite:3":"quarta-feira","noite:4":"quinta-feira","noite:5":"sexta-feira","noite:6":"sábado","noite:7":"domingo","dia:1":"Segunda-feira","dia:2":"Terça-feira","dia:3":"Quarta-feira","dia:4":"Quinta-feira","dia:5":"Sexta-feira","dia:6":"Sábado","dia:7":"Domingo","refeicao:cafe_da_manha":"do café da manhã","refeicao:almoco":"do almoço","refeicao:lanche":"do lanche","refeicao:jantar":"do jantar","modalidade:corrida":"corrida","Modalidade:corrida":"Corrida","modalidade:musculacao":"musculação","Modalidade:musculacao":"Musculação","modalidade:caminhada":"caminhada","Modalidade:caminhada":"Caminhada","modalidade:ciclismo":"ciclismo","Modalidade:ciclismo":"Ciclismo","modalidade:natacao":"natação","Modalidade:natacao":"Natação","modalidade:yoga":"yoga","Modalidade:yoga":"Yoga","modalidade:outras":"outras atividades","Modalidade:outras":"Outras atividades","modalidade:pilates":"pilates","Modalidade:pilates":"Pilates","e":" e "},"en":{"noite:1":"Monday","noite:2":"Tuesday","noite:3":"Wednesday","noite:4":"Thursday","noite:5":"Friday","noite:6":"Saturday","noite:7":"Sunday","dia:1":"Monday","dia:2":"Tuesday","dia:3":"Wednesday","dia:4":"Thursday","dia:5":"Friday","dia:6":"Saturday","dia:7":"Sunday","refeicao:cafe_da_manha":"breakfast","refeicao:almoco":"lunch","refeicao:lanche":"snacks","refeicao:jantar":"dinner","modalidade:corrida":"running","Modalidade:corrida":"Running","modalidade:musculacao":"strength training","Modalidade:musculacao":"Strength training","modalidade:caminhada":"walking","Modalidade:caminhada":"Walking","modalidade:ciclismo":"cycling","Modalidade:ciclismo":"Cycling","modalidade:natacao":"swimming","Modalidade:natacao":"Swimming","modalidade:yoga":"yoga","Modalidade:yoga":"Yoga","modalidade:outras":"other activities","Modalidade:outras":"Other activities","modalidade:pilates":"Pilates","Modalidade:pilates":"Pilates","e":" and "},"es":{"noite:1":"lunes","noite:2":"martes","noite:3":"miércoles","noite:4":"jueves","noite:5":"viernes","noite:6":"sábado","noite:7":"domingo","dia:1":"lunes","dia:2":"martes","dia:3":"miércoles","dia:4":"jueves","dia:5":"viernes","dia:6":"sábado","dia:7":"domingo","refeicao:cafe_da_manha":"del desayuno","refeicao:almoco":"del almuerzo","refeicao:lanche":"de la merienda","refeicao:jantar":"de la cena","modalidade:corrida":"carrera","Modalidade:corrida":"Carrera","modalidade:musculacao":"musculación","Modalidade:musculacao":"Musculación","modalidade:caminhada":"caminata","Modalidade:caminhada":"Caminata","modalidade:ciclismo":"ciclismo","Modalidade:ciclismo":"Ciclismo","modalidade:natacao":"natación","Modalidade:natacao":"Natación","modalidade:yoga":"yoga","Modalidade:yoga":"Yoga","modalidade:outras":"otras actividades","Modalidade:outras":"Otras actividades","modalidade:pilates":"pilates","Modalidade:pilates":"Pilates","e":" y "}}'::jsonb -> p_locale;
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

revoke execute on function
  public.motor_modalidade(text),
  public.motor_treinos(date, date),
  public.motor_calcular_lote2(text, jsonb, date, date)
  from public, anon, authenticated;
grant execute on function
  public.motor_modalidade(text),
  public.motor_treinos(date, date),
  public.motor_calcular_lote2(text, jsonb, date, date)
  to authenticated;
