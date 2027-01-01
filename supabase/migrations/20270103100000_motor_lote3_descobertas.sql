-- Motor de Descobertas, lote 3 (Catálogo v2.1, seções 8, 9, 10 e 11).
-- Dos cruzamentos N4, só a pergunta 7 da biblioteca (aprovado_fundador).
-- Sono x treino e passos x sono são pendente_revisor e NÃO entram.
-- Segurança (decisão 97): funções novas INVOKER, search_path vazio, EXECUTE
-- nominal. motor_selecionar_descoberta continua DEFINER (ver N41) e passa a
-- gravar pergunta_id.

insert into public.perguntas_analiticas
  (pergunta_id, status, texto_da_pergunta, indicador_a, indicador_b, definicao_grupo_a, definicao_grupo_b,
   unidade_analise, janela, n_minimo_a, n_minimo_b, medida_dispersao, limiar_pratico_minimo, template_ids,
   aprovado_em, vigente_desde, ativo)
values ('P07', 'aprovado_fundador', 'Quanto eu me movimento fora do treino em dias com e sem treino?',
  'passos', 'treino', 'dias com treino registrado', 'dias sem treino registrado', 'dia', '30 dias',
  8, 8, 'mínimo e máximo de cada grupo', 1000, '{N4-PAS-TRE-001}', now(), date '2027-01-01', true)
on conflict (pergunta_id) do nothing;

insert into public.templates_descobertas
  (template_id, nivel, familia, gate, semantic_key, dados_exigidos, parametros, cadencia_permitida,
   titulo_i18n, corpo_i18n, contexto_i18n)
values
('N5-SON-001', 'N5', 'lp_regularidade_dormir', 'G5', 'sono:lp_regularidade', '["sono"]',
 '{"indicador":"sono","formato":"duracao","min":20,"dif_min":20,"prioridade":51}', '{dashboard}',
 '{"pt":{"mais":"Seu horário de dormir ficou mais previsível","menos":"Seu horário de dormir passou a variar mais"},"en":{"mais":"Your bedtime became more regular","menos":"Your bedtime now varies more"},"es":{"mais":"Tu hora de acostarte se volvió más regular","menos":"Tu hora de acostarte ahora varía más"}}',
 '{"pt":{"mais":"A variação do seu horário de dormir caiu de {antes} para {depois}.","menos":"A variação do seu horário de dormir subiu de {antes} para {depois}."},"en":{"mais":"The variation in your bedtime went down from {antes} to {depois}.","menos":"The variation in your bedtime went up from {antes} to {depois}."},"es":{"mais":"La variación de tu hora de acostarte bajó de {antes} a {depois}.","menos":"La variación de tu hora de acostarte subió de {antes} a {depois}."}}',
 '{"pt":{"mais":"Duas janelas de {dias} dias ({a_n} e {b_n} com dado), mesma fonte.","menos":"Duas janelas de {dias} dias ({a_n} e {b_n} com dado), mesma fonte."},"en":{"mais":"Two {dias}-day windows ({a_n} and {b_n} with data), same source.","menos":"Two {dias}-day windows ({a_n} and {b_n} with data), same source."},"es":{"mais":"Dos ventanas de {dias} días ({a_n} y {b_n} con dato), misma fuente.","menos":"Dos ventanas de {dias} días ({a_n} y {b_n} con dato), misma fuente."}}'),

('N5-SON-009', 'N5', 'lp_acordado', 'G5', 'sono:lp_acordado', '["sono"]',
 '{"indicador":"sono","formato":"duracao","min":18,"dif_min":15,"prioridade":52}', '{dashboard}',
 '{"pt":{"valor":"Seus despertares mudaram"},"en":{"valor":"Your time awake at night changed"},"es":{"valor":"Tus despertares cambiaron"}}',
 '{"pt":{"valor":"Seu tempo acordado por noite passou de {antes} para {depois}."},"en":{"valor":"Your time awake per night went from {antes} to {depois}."},"es":{"valor":"Tu tiempo despierto por noche pasó de {antes} a {depois}."}}',
 '{"pt":{"valor":"Estimado pelo dispositivo. Duas janelas de {dias} dias ({a_n} e {b_n} noites), mesma fonte."},"en":{"valor":"Estimated by the device. Two {dias}-day windows ({a_n} and {b_n} nights), same source."},"es":{"valor":"Estimado por el dispositivo. Dos ventanas de {dias} días ({a_n} y {b_n} noches), misma fuente."}}'),

('N5-SON-008', 'N5', 'lp_profundo_pct', 'G5', 'sono_profundo:lp_proporcao', '["sono_profundo"]',
 '{"indicador":"sono_profundo","formato":"inteiro","min":18,"dif_min":3,"prioridade":53}', '{dashboard}',
 '{"pt":{"valor":"Seu sono profundo mudou de proporção"},"en":{"valor":"Your share of deep sleep changed"},"es":{"valor":"Tu proporción de sueño profundo cambió"}}',
 '{"pt":{"valor":"Seu sono profundo representava {antes}% da noite e passou a representar {depois}%."},"en":{"valor":"Deep sleep was {antes}% of your night and is now {depois}%."},"es":{"valor":"El sueño profundo era el {antes}% de tu noche y ahora es el {depois}%."}}',
 '{"pt":{"valor":"Estágios estimados pelo dispositivo. {a_n} e {b_n} noites, mesma fonte."},"en":{"valor":"Stages estimated by the device. {a_n} and {b_n} nights, same source."},"es":{"valor":"Fases estimadas por el dispositivo. {a_n} y {b_n} noches, misma fuente."}}'),

('N5-SON-010', 'N5', 'lp_faixa_dormir', 'G5', 'sono:lp_faixa_dormir', '["sono"]',
 '{"indicador":"sono","formato":"hora","min":18,"dif_min":20,"prioridade":54}', '{dashboard}',
 '{"pt":{"valor":"Seu horário habitual de dormir se deslocou"},"en":{"valor":"Your usual bedtime shifted"},"es":{"valor":"Tu horario habitual de acostarte se desplazó"}}',
 '{"pt":{"valor":"Você ia para a cama habitualmente entre {min_a} e {max_a}; agora, entre {min_b} e {max_b}."},"en":{"valor":"You used to go to bed between {min_a} and {max_a}; now, between {min_b} and {max_b}."},"es":{"valor":"Solías acostarte entre {min_a} y {max_a}; ahora, entre {min_b} y {max_b}."}}',
 '{"pt":{"valor":"Faixa da maioria das noites em cada janela ({a_n} e {b_n} noites)."},"en":{"valor":"Range of most nights in each window ({a_n} and {b_n} nights)."},"es":{"valor":"Rango de la mayoría de las noches en cada ventana ({a_n} y {b_n} noches)."}}'),

('N5-PAS-001', 'N5', 'lp_fds_passos', 'G5', 'passos:lp_ritmo_semanal', '["passos"]',
 '{"indicador":"passos","formato":"centena","min":24,"pct_min":0.3,"prioridade":55}', '{dashboard}',
 '{"pt":{"diminuiu":"Seu ritmo semanal mudou","aumentou":"Seu ritmo semanal mudou"},"en":{"diminuiu":"Your weekly rhythm changed","aumentou":"Your weekly rhythm changed"},"es":{"diminuiu":"Tu ritmo semanal cambió","aumentou":"Tu ritmo semanal cambió"}}',
 '{"pt":{"diminuiu":"Sua diferença de passos entre semana e fim de semana diminuiu: era de {antes} passos, agora é de {depois}.","aumentou":"Sua diferença de passos entre semana e fim de semana aumentou: era de {antes} passos, agora é de {depois}."},"en":{"diminuiu":"The step gap between weekdays and weekends narrowed: it was {antes} steps, now it is {depois}.","aumentou":"The step gap between weekdays and weekends widened: it was {antes} steps, now it is {depois}."},"es":{"diminuiu":"La diferencia de pasos entre semana y fin de semana disminuyó: era de {antes} pasos, ahora es de {depois}.","aumentou":"La diferencia de pasos entre semana y fin de semana aumentó: era de {antes} pasos, ahora es de {depois}."}}',
 '{"pt":{"diminuiu":"Duas janelas de {dias} dias ({a_n} e {b_n} com dado), mesma fonte.","aumentou":"Duas janelas de {dias} dias ({a_n} e {b_n} com dado), mesma fonte."},"en":{"diminuiu":"Two {dias}-day windows ({a_n} and {b_n} with data), same source.","aumentou":"Two {dias}-day windows ({a_n} and {b_n} with data), same source."},"es":{"diminuiu":"Dos ventanas de {dias} días ({a_n} y {b_n} con dato), misma fuente.","aumentou":"Dos ventanas de {dias} días ({a_n} y {b_n} con dato), misma fuente."}}'),

('N5-PAS-002', 'N5', 'lp_concentracao_passos', 'G5', 'passos:lp_concentracao', '["passos"]',
 '{"indicador":"passos","formato":"inteiro","min":24,"dif_min":10,"top":6,"prioridade":56}', '{dashboard}',
 '{"pt":{"distribuida":"Sua atividade ficou mais distribuída","concentrada":"Sua atividade ficou mais concentrada"},"en":{"distribuida":"Your activity became more spread out","concentrada":"Your activity became more concentrated"},"es":{"distribuida":"Tu actividad quedó más repartida","concentrada":"Tu actividad quedó más concentrada"}}',
 '{"pt":{"distribuida":"Seus {top} dias mais ativos concentravam {antes}% dos seus passos; agora concentram {depois}%.","concentrada":"Seus {top} dias mais ativos concentravam {antes}% dos seus passos; agora concentram {depois}%."},"en":{"distribuida":"Your {top} most active days held {antes}% of your steps; now they hold {depois}%.","concentrada":"Your {top} most active days held {antes}% of your steps; now they hold {depois}%."},"es":{"distribuida":"Tus {top} días más activos concentraban el {antes}% de tus pasos; ahora concentran el {depois}%.","concentrada":"Tus {top} días más activos concentraban el {antes}% de tus pasos; ahora concentran el {depois}%."}}',
 '{"pt":{"distribuida":"Duas janelas de {dias} dias ({a_n} e {b_n} com dado), mesma fonte.","concentrada":"Duas janelas de {dias} dias ({a_n} e {b_n} com dado), mesma fonte."},"en":{"distribuida":"Two {dias}-day windows ({a_n} and {b_n} with data), same source.","concentrada":"Two {dias}-day windows ({a_n} and {b_n} with data), same source."},"es":{"distribuida":"Dos ventanas de {dias} días ({a_n} y {b_n} con dato), misma fuente.","concentrada":"Dos ventanas de {dias} días ({a_n} y {b_n} con dato), misma fuente."}}'),

('N5-PAS-004', 'N5', 'lp_faixa_passos', 'G5', 'passos:lp_faixa', '["passos"]',
 '{"indicador":"passos","formato":"centena","min":20,"prioridade":57}', '{dashboard}',
 '{"pt":{"valor":"Sua faixa habitual de passos se deslocou"},"en":{"valor":"Your usual step range shifted"},"es":{"valor":"Tu rango habitual de pasos se desplazó"}}',
 '{"pt":{"valor":"Sua faixa habitual era de {min_a} a {max_a} passos; agora é de {min_b} a {max_b}."},"en":{"valor":"Your usual range was {min_a} to {max_a} steps; now it is {min_b} to {max_b}."},"es":{"valor":"Tu rango habitual era de {min_a} a {max_a} pasos; ahora es de {min_b} a {max_b}."}}',
 '{"pt":{"valor":"Duas janelas de {dias} dias ({a_n} e {b_n} com dado), mesma fonte."},"en":{"valor":"Two {dias}-day windows ({a_n} and {b_n} with data), same source."},"es":{"valor":"Dos ventanas de {dias} días ({a_n} y {b_n} con dato), misma fuente."}}'),

('N5-TRE-001', 'N5', 'lp_treino_mistura', 'G5', 'treino:lp_mistura', '["treino"]',
 '{"indicador":"treino","formato":"inteiro","min":8,"dif_min":15,"prioridade":58}', '{dashboard}',
 '{"pt":{"valor":"Sua mistura de treinos mudou"},"en":{"valor":"Your training mix changed"},"es":{"valor":"Tu mezcla de entrenamientos cambió"}}',
 '{"pt":{"valor":"{modalidade} era {antes}% do seu tempo de treino; agora é {depois}%."},"en":{"valor":"{modalidade} was {antes}% of your training time; now it is {depois}%."},"es":{"valor":"{modalidade} era el {antes}% de tu tiempo de entrenamiento; ahora es el {depois}%."}}',
 '{"pt":{"valor":"Duas janelas de {dias} dias ({a_n} e {b_n} sessões), mesma fonte."},"en":{"valor":"Two {dias}-day windows ({a_n} and {b_n} sessions), same source."},"es":{"valor":"Dos ventanas de {dias} días ({a_n} y {b_n} sesiones), misma fuente."}}'),

('N5-VOL-001', 'N5', 'lp_treino_volume', 'G5', 'treino:lp_volume', '["treino"]',
 '{"indicador":"treino","formato":"duracao","min":6,"pct_min":0.2,"prioridade":59}', '{dashboard}',
 '{"pt":{"valor":"Seu volume de treino mudou"},"en":{"valor":"Your training volume changed"},"es":{"valor":"Tu volumen de entrenamiento cambió"}}',
 '{"pt":{"valor":"Você treinava {antes} por semana; agora treina {depois}."},"en":{"valor":"You trained {antes} a week; now you train {depois}."},"es":{"valor":"Entrenabas {antes} por semana; ahora entrenas {depois}."}}',
 '{"pt":{"valor":"Duas janelas de {dias} dias ({a_n} e {b_n} sessões), mesma fonte."},"en":{"valor":"Two {dias}-day windows ({a_n} and {b_n} sessions), same source."},"es":{"valor":"Dos ventanas de {dias} días ({a_n} y {b_n} sesiones), misma fuente."}}'),

('N5-TRE-004', 'N5', 'lp_treino_intervalo', 'G5', 'treino:lp_intervalo', '["treino"]',
 '{"indicador":"treino","formato":"inteiro","min":8,"prioridade":60}', '{dashboard}',
 '{"pt":{"valor":"Seu intervalo entre treinos mudou"},"en":{"valor":"The gap between your workouts changed"},"es":{"valor":"El intervalo entre tus entrenamientos cambió"}}',
 '{"pt":{"valor":"O intervalo mais comum entre seus dias de treino, em dias, passou de {antes} para {depois}."},"en":{"valor":"The typical gap between your training days, in days, went from {antes} to {depois}."},"es":{"valor":"El intervalo más común entre tus días de entrenamiento, en días, pasó de {antes} a {depois}."}}',
 '{"pt":{"valor":"Duas janelas de {dias} dias ({a_n} e {b_n} sessões), mesma fonte."},"en":{"valor":"Two {dias}-day windows ({a_n} and {b_n} sessions), same source."},"es":{"valor":"Dos ventanas de {dias} días ({a_n} y {b_n} sesiones), misma fuente."}}'),

('N5-FCR-001', 'N5', 'lp_tres_meses', 'G5', 'fc_repouso:lp_tres_meses', '["fc_repouso"]',
 '{"indicador":"fc_repouso","formato":"inteiro","min":20,"prioridade":61}', '{dashboard}',
 '{"pt":{"valor":"Sua frequência de repouso ao longo dos meses"},"en":{"valor":"Your resting heart rate over the months"},"es":{"valor":"Tu frecuencia en reposo a lo largo de los meses"}}',
 '{"pt":{"valor":"Sua frequência de repouso nas três últimas janelas foi {m_a}, {m_b} e {m_c} bpm."},"en":{"valor":"Your resting heart rate in the last three windows was {m_a}, {m_b} and {m_c} bpm."},"es":{"valor":"Tu frecuencia en reposo en las tres últimas ventanas fue de {m_a}, {m_b} y {m_c} lpm."}}',
 '{"pt":{"valor":"Três janelas de {dias} dias, mesma fonte. Três pontos não definem uma tendência."},"en":{"valor":"Three {dias}-day windows, same source. Three points do not make a trend."},"es":{"valor":"Tres ventanas de {dias} días, misma fuente. Tres puntos no definen una tendencia."}}'),

('N5-COO-001', 'N5', 'lp_coocorrencia', 'G5', 'passos:lp_coocorrencia', '["passos"]',
 '{"indicador":"passos","formato":"centena","formatos":{"var_a":"duracao","var_b":"duracao"},"min":20,"dif_min":20,"prioridade":62}', '{dashboard}',
 '{"pt":{"mais_regular":"Duas coisas mudaram no mesmo período","mais_irregular":"Duas coisas mudaram no mesmo período","menos_regular":"Duas coisas mudaram no mesmo período","menos_irregular":"Duas coisas mudaram no mesmo período"},"en":{"mais_regular":"Two things changed in the same period","mais_irregular":"Two things changed in the same period","menos_regular":"Two things changed in the same period","menos_irregular":"Two things changed in the same period"},"es":{"mais_regular":"Dos cosas cambiaron en el mismo período","mais_irregular":"Dos cosas cambiaron en el mismo período","menos_regular":"Dos cosas cambiaron en el mismo período","menos_irregular":"Dos cosas cambiaron en el mismo período"}}',
 '{"pt":{"mais_regular":"Seus passos aumentaram e seu horário de dormir ficou mais regular. Os dois mudaram no mesmo período; não é possível dizer se têm relação.","mais_irregular":"Seus passos aumentaram e seu horário de dormir ficou menos regular. Os dois mudaram no mesmo período; não é possível dizer se têm relação.","menos_regular":"Seus passos diminuíram e seu horário de dormir ficou mais regular. Os dois mudaram no mesmo período; não é possível dizer se têm relação.","menos_irregular":"Seus passos diminuíram e seu horário de dormir ficou menos regular. Os dois mudaram no mesmo período; não é possível dizer se têm relação."},"en":{"mais_regular":"Your steps went up and your bedtime became more regular. Both changed in the same period; it is not possible to say whether they are related.","mais_irregular":"Your steps went up and your bedtime became less regular. Both changed in the same period; it is not possible to say whether they are related.","menos_regular":"Your steps went down and your bedtime became more regular. Both changed in the same period; it is not possible to say whether they are related.","menos_irregular":"Your steps went down and your bedtime became less regular. Both changed in the same period; it is not possible to say whether they are related."},"es":{"mais_regular":"Tus pasos aumentaron y tu hora de acostarte se volvió más regular. Ambos cambiaron en el mismo período; no es posible decir si tienen relación.","mais_irregular":"Tus pasos aumentaron y tu hora de acostarte se volvió menos regular. Ambos cambiaron en el mismo período; no es posible decir si tienen relación.","menos_regular":"Tus pasos disminuyeron y tu hora de acostarte se volvió más regular. Ambos cambiaron en el mismo período; no es posible decir si tienen relación.","menos_irregular":"Tus pasos disminuyeron y tu hora de acostarte se volvió menos regular. Ambos cambiaron en el mismo período; no es posible decir si tienen relación."}}',
 '{"pt":{"mais_regular":"Passos por dia: de {antes} para {depois}. Variação do horário de dormir: de {var_a} para {var_b}. Janelas de {dias} dias.","mais_irregular":"Passos por dia: de {antes} para {depois}. Variação do horário de dormir: de {var_a} para {var_b}. Janelas de {dias} dias.","menos_regular":"Passos por dia: de {antes} para {depois}. Variação do horário de dormir: de {var_a} para {var_b}. Janelas de {dias} dias.","menos_irregular":"Passos por dia: de {antes} para {depois}. Variação do horário de dormir: de {var_a} para {var_b}. Janelas de {dias} dias."},"en":{"mais_regular":"Steps a day: {antes} to {depois}. Bedtime variation: {var_a} to {var_b}. {dias}-day windows.","mais_irregular":"Steps a day: {antes} to {depois}. Bedtime variation: {var_a} to {var_b}. {dias}-day windows.","menos_regular":"Steps a day: {antes} to {depois}. Bedtime variation: {var_a} to {var_b}. {dias}-day windows.","menos_irregular":"Steps a day: {antes} to {depois}. Bedtime variation: {var_a} to {var_b}. {dias}-day windows."},"es":{"mais_regular":"Pasos al día: de {antes} a {depois}. Variación de la hora de acostarte: de {var_a} a {var_b}. Ventanas de {dias} días.","mais_irregular":"Pasos al día: de {antes} a {depois}. Variación de la hora de acostarte: de {var_a} a {var_b}. Ventanas de {dias} días.","menos_regular":"Pasos al día: de {antes} a {depois}. Variación de la hora de acostarte: de {var_a} a {var_b}. Ventanas de {dias} días.","menos_irregular":"Pasos al día: de {antes} a {depois}. Variación de la hora de acostarte: de {var_a} a {var_b}. Ventanas de {dias} días."}}'),

('N4-PAS-TRE-001', 'N4', 'fora_treino_grupos', 'G4', 'passos:dia_de_treino', '["passos"]',
 '{"indicador":"passos","formato":"centena","min":8,"pergunta_id":"P07","prioridade":63}', '{dashboard}',
 '{"pt":{"mais":"Seus dias de treino e o resto do movimento","menos":"Seus dias de treino e o resto do movimento"},"en":{"mais":"Your training days and the rest of your movement","menos":"Your training days and the rest of your movement"},"es":{"mais":"Tus días de entrenamiento y el resto del movimiento","menos":"Tus días de entrenamiento y el resto del movimiento"}}',
 '{"pt":{"mais":"Nos dias de treino, você andou {dif} passos a mais fora dele.","menos":"Nos dias de treino, você andou {dif} passos a menos fora dele."},"en":{"mais":"On training days, you walked {dif} more steps outside the session.","menos":"On training days, you walked {dif} fewer steps outside the session."},"es":{"mais":"En los días de entrenamiento, caminaste {dif} pasos más fuera de él.","menos":"En los días de entrenamiento, caminaste {dif} pasos menos fuera de él."}}',
 '{"pt":{"mais":"Passos da sessão descontados. {a_n} dias com treino (de {a_min} a {a_max}) e {b_n} sem (de {b_min} a {b_max}).","menos":"Passos da sessão descontados. {a_n} dias com treino (de {a_min} a {a_max}) e {b_n} sem (de {b_min} a {b_max})."},"en":{"mais":"Session steps removed. {a_n} training days ({a_min} to {a_max}) and {b_n} other days ({b_min} to {b_max}).","menos":"Session steps removed. {a_n} training days ({a_min} to {a_max}) and {b_n} other days ({b_min} to {b_max})."},"es":{"mais":"Pasos de la sesión descontados. {a_n} días con entrenamiento (de {a_min} a {a_max}) y {b_n} sin él (de {b_min} a {b_max}).","menos":"Pasos de la sesión descontados. {a_n} días con entrenamiento (de {a_min} a {a_max}) y {b_n} sin él (de {b_min} a {b_max})."}}'),

('N3-NEA-001', 'N3', 'fora_treino_estavel', 'G3', 'passos:fora_do_treino', '["passos"]',
 '{"indicador":"passos","formato":"centena","min":8,"prioridade":64}', '{dashboard}',
 '{"pt":{"valor":"Quanto você se move fora dos treinos"},"en":{"valor":"How much you move outside workouts"},"es":{"valor":"Cuánto te mueves fuera de los entrenamientos"}}',
 '{"pt":{"valor":"Fora dos treinos, você anda {passos} passos por dia, com pouca diferença entre dias de treino e de descanso."},"en":{"valor":"Outside workouts, you walk {passos} steps a day, with little difference between training and rest days."},"es":{"valor":"Fuera de los entrenamientos, caminas {passos} pasos al día, con poca diferencia entre días de entrenamiento y de descanso."}}',
 '{"pt":{"valor":"Passos da sessão descontados. {a_n} dias com treino e {b_n} sem."},"en":{"valor":"Session steps removed. {a_n} training days and {b_n} other days."},"es":{"valor":"Pasos de la sesión descontados. {a_n} días con entrenamiento y {b_n} sin él."}}'),

('N3-INT-910', 'N3', 'treino_apos_acordar', 'G3', 'treino:apos_acordar', '["treino"]',
 '{"indicador":"treino","formato":"duracao","min":8,"prioridade":65}', '{dashboard}',
 '{"pt":{"valor":"Quando você treina depois de acordar"},"en":{"valor":"When you train after waking up"},"es":{"valor":"Cuándo entrenas después de despertar"}}',
 '{"pt":{"valor":"Você treina {horas} depois de acordar, na maioria das sessões."},"en":{"valor":"Most sessions start {horas} after you wake up."},"es":{"valor":"La mayoría de las veces entrenas {horas} después de despertar."}}',
 '{"pt":{"valor":"{n} sessões com horário de acordar no mesmo dia, de {min} a {max}."},"en":{"valor":"{n} sessions with a wake time that day, {min} to {max}."},"es":{"valor":"{n} sesiones con hora de despertar ese día, de {min} a {max}."}}'),

('SUP-003', 'SUPORTE', 'sup_cobertura', 'G1', 'suporte:cobertura', '["suporte"]',
 '{"indicador":"suporte","formato":"inteiro","prioridade":66}', '{dashboard}',
 '{"pt":{"valor":"Cobertura dos seus dados"},"en":{"valor":"How much data you have"},"es":{"valor":"Cobertura de tus datos"}}',
 '{"pt":{"valor":"Seus dados cobriram {n} dos {dias} dias. Algumas análises precisam de mais dias para aparecer."},"en":{"valor":"Your data covered {n} of {dias} days. Some analyses need more days to appear."},"es":{"valor":"Tus datos cubrieron {n} de {dias} días. Algunos análisis necesitan más días para aparecer."}}',
 '{"pt":{"valor":"Passos ou sono do relógio."},"en":{"valor":"Steps or sleep from the watch."},"es":{"valor":"Pasos o sueño del reloj."}}'),

('SUP-005', 'SUPORTE', 'sup_fonte', 'G1', 'suporte:fonte', '["suporte"]',
 '{"indicador":"suporte","formato":"inteiro","prioridade":67}', '{dashboard}',
 '{"pt":{"valor":"A fonte do dado mudou"},"en":{"valor":"Your data source changed"},"es":{"valor":"La fuente del dato cambió"}}',
 '{"pt":{"valor":"Seus dados passaram a vir de mais de uma fonte. Comparações que atravessam essa mudança ficam de fora."},"en":{"valor":"Your data now comes from more than one source. Comparisons that cross the change are left out."},"es":{"valor":"Tus datos ahora vienen de más de una fuente. Las comparaciones que cruzan el cambio quedan fuera."}}',
 '{"pt":{"valor":"Olhando os últimos {dias} dias."},"en":{"valor":"Looking at the last {dias} days."},"es":{"valor":"Mirando los últimos {dias} días."}}'),

('SUP-017', 'SUPORTE', 'sup_parcial', 'G1', 'suporte:parcial', '["suporte"]',
 '{"indicador":"suporte","formato":"inteiro","prioridade":68}', '{dashboard}',
 '{"pt":{"valor":"Dias com dado parcial"},"en":{"valor":"Days with partial data"},"es":{"valor":"Días con datos parciales"}}',
 '{"pt":{"valor":"{n} dias do período tiveram dado parcial e entraram apenas nas análises que o suportam."},"en":{"valor":"{n} days had partial data and were only used in the analyses that allow it."},"es":{"valor":"{n} días tuvieron datos parciales y solo entraron en los análisis que lo permiten."}}',
 '{"pt":{"valor":"Dias com passos ou sono, mas não os dois, em {dias} dias."},"en":{"valor":"Days with steps or sleep but not both, out of {dias} days."},"es":{"valor":"Días con pasos o sueño, pero no ambos, en {dias} días."}}')
on conflict (template_id) do nothing;

-- Treinos: o app grava o horário LOCAL do treino sem converter para UTC
-- (health_sync_service.dart, inicio_atividade), então a hora gravada já é a
-- local e o fuso não é descontado de novo. Se o app for corrigido, esta
-- função e os registros antigos têm de ser ajustados juntos.
create or replace function public.motor_treinos(p_inicio date, p_fim date)
returns table (dia date, modalidade text, minutos numeric, fc numeric)
language sql stable security invoker set search_path = ''
as $$
  select (x.inicio_atividade at time zone 'UTC')::date,
         public.motor_modalidade(x.tipo_atividade_codigo),
         (extract(epoch from x.fim_atividade - x.inicio_atividade) / 60)::numeric,
         nullif(x.fc_media, 0)::numeric
    from public.atividades_fisicas_treinos x
   where x.usuario_id = (select auth.uid()) and x.fim_atividade > x.inicio_atividade
     and (x.inicio_atividade at time zone 'UTC')::date between p_inicio and p_fim
$$;

-- Noites com horário local (fuso gravado em cada noite). "deitar" conta a
-- partir do meio-dia, para 23h50 e 00h10 ficarem a 20 minutos.
create or replace function public.motor_noites(p_inicio date, p_fim date)
returns table (dia date, deitar integer, acordar integer, dormido integer, profundo integer, acordado integer)
language sql stable security invoker set search_path = ''
as $$
  select m.data_referencia,
         mod((extract(hour from l.i) * 60 + extract(minute from l.i))::int + 720, 1440),
         (extract(hour from l.f) * 60 + extract(minute from l.f))::int,
         m.minutos_sono, m.sono_profundo_minutos, m.sono_acordado_minutos
    from public.metricas_saude_diarias m
    cross join lateral (select
      (m.sono_inicio at time zone 'UTC') + pg_catalog.make_interval(mins => m.sono_offset_minutos) as i,
      (m.sono_fim at time zone 'UTC') + pg_catalog.make_interval(mins => m.sono_offset_minutos) as f) l
   where m.usuario_id_anonimo = (select auth.uid()) and m.data_referencia between p_inicio and p_fim
     and m.minutos_sono > 0
$$;

-- Comparação entre janelas só vale com uma única origem (relógio e treinos).
create or replace function public.motor_uma_fonte(p_inicio date, p_fim date)
returns boolean
language sql stable security invoker set search_path = ''
as $$
  select (select count(distinct m.origem) from public.metricas_saude_diarias m
           where m.usuario_id_anonimo = (select auth.uid())
             and m.data_referencia between p_inicio and p_fim) <= 1
     and (select count(distinct x.origem) from public.atividades_fisicas_treinos x
           where x.usuario_id = (select auth.uid())
             and x.inicio_atividade::date between p_inicio and p_fim) <= 1
$$;

-- Lote 3: longo prazo (G5), um cruzamento aprovado (G4), rotina e qualidade.
create or replace function public.motor_calcular_lote3(
  p_familia text, p_par jsonb, p_ini date, p_fim date)
returns jsonb
language plpgsql stable security invoker set search_path = ''
as $$
declare
  v_uid uuid := (select auth.uid());
  v_dias integer := p_fim - p_ini + 1;
  v_ant_ini date;
  v_ant_fim date := p_ini - 1;
  v_min integer := (p_par ->> 'min')::int;
  v_dif numeric := (p_par ->> 'dif_min')::numeric;
  v_mes text := pg_catalog.to_char(p_fim, 'YYYY-MM');
  r record;  -- janela anterior
  s record;  -- janela atual
  v_mod text;
  v_x numeric;
  v_y numeric;
  v_n integer;
begin
  if v_uid is null then
    raise exception 'motor: sessão sem usuário' using errcode = '42501';
  end if;
  v_ant_ini := p_ini - v_dias;

  if p_familia like 'lp\_%' then
    if not public.motor_uma_fonte(case when p_familia = 'lp_tres_meses' then p_ini - 2 * v_dias else v_ant_ini end, p_fim) then
      return '{"motivo":"G5_fontes_diferentes"}';
    end if;
  end if;

  if p_familia in ('lp_regularidade_dormir', 'lp_acordado', 'lp_profundo_pct', 'lp_faixa_dormir') then
    select count(deitar)::int as n_h, pg_catalog.stddev_samp(deitar) as dp,
           count(acordado)::int as n_a, avg(acordado) as acordado,
           count(*) filter (where profundo > 0)::int as n_p,
           sum(profundo) filter (where profundo > 0) * 100.0 / nullif(sum(dormido) filter (where profundo > 0), 0) as pct,
           pg_catalog.percentile_disc(0.15) within group (order by deitar) as baixo,
           pg_catalog.percentile_disc(0.85) within group (order by deitar) as alto
      into r from public.motor_noites(v_ant_ini, v_ant_fim);
    select count(deitar)::int as n_h, pg_catalog.stddev_samp(deitar) as dp,
           count(acordado)::int as n_a, avg(acordado) as acordado,
           count(*) filter (where profundo > 0)::int as n_p,
           sum(profundo) filter (where profundo > 0) * 100.0 / nullif(sum(dormido) filter (where profundo > 0), 0) as pct,
           pg_catalog.percentile_disc(0.15) within group (order by deitar) as baixo,
           pg_catalog.percentile_disc(0.85) within group (order by deitar) as alto
      into s from public.motor_noites(p_ini, p_fim);
    if p_familia = 'lp_regularidade_dormir' then
      if r.n_h < v_min or s.n_h < v_min then return '{"motivo":"G5_poucas_noites"}'; end if;
      if abs(s.dp - r.dp) < v_dif then return '{"motivo":"abaixo_do_limiar"}'; end if;
      return pg_catalog.jsonb_build_object('direcao', case when s.dp < r.dp then 'mais' else 'menos' end,
        'grupo', v_mes, 'cobertura', pg_catalog.round((r.n_h + s.n_h)::numeric / (2 * v_dias), 3),
        'valores', pg_catalog.jsonb_build_object('antes', r.dp, 'depois', s.dp, 'a_n', r.n_h, 'b_n', s.n_h, 'dias', v_dias));
    elsif p_familia = 'lp_acordado' then
      if r.n_a < v_min or s.n_a < v_min then return '{"motivo":"G5_poucas_noites"}'; end if;
      if abs(s.acordado - r.acordado) < v_dif then return '{"motivo":"abaixo_do_limiar"}'; end if;
      return pg_catalog.jsonb_build_object('direcao', 'valor', 'grupo', v_mes,
        'cobertura', pg_catalog.round((r.n_a + s.n_a)::numeric / (2 * v_dias), 3),
        'valores', pg_catalog.jsonb_build_object('antes', r.acordado, 'depois', s.acordado,
            'a_n', r.n_a, 'b_n', s.n_a, 'dias', v_dias));
    elsif p_familia = 'lp_profundo_pct' then
      if r.n_p < v_min or s.n_p < v_min then return '{"motivo":"G5_poucas_noites"}'; end if;
      if abs(pg_catalog.round(s.pct) - pg_catalog.round(r.pct)) < v_dif then return '{"motivo":"abaixo_do_limiar"}'; end if;
      return pg_catalog.jsonb_build_object('direcao', 'valor', 'grupo', v_mes,
        'cobertura', pg_catalog.round((r.n_p + s.n_p)::numeric / (2 * v_dias), 3),
        'valores', pg_catalog.jsonb_build_object('antes', r.pct, 'depois', s.pct,
            'a_n', r.n_p, 'b_n', s.n_p, 'dias', v_dias));
    end if;
    if r.n_h < v_min or s.n_h < v_min then return '{"motivo":"G5_poucas_noites"}'; end if;
    if greatest(abs(s.baixo - r.baixo), abs(s.alto - r.alto)) < v_dif then return '{"motivo":"abaixo_do_limiar"}'; end if;
    -- volta do "desde o meio-dia" para a hora do relógio
    return pg_catalog.jsonb_build_object('direcao', 'valor', 'grupo', v_mes,
      'cobertura', pg_catalog.round((r.n_h + s.n_h)::numeric / (2 * v_dias), 3),
      'valores', pg_catalog.jsonb_build_object('min_a', r.baixo + 720, 'max_a', r.alto + 720,
          'min_b', s.baixo + 720, 'max_b', s.alto + 720, 'a_n', r.n_h, 'b_n', s.n_h, 'dias', v_dias));

  elsif p_familia in ('lp_faixa_passos', 'lp_fds_passos', 'lp_concentracao_passos') then
    v_n := (p_par ->> 'top')::int;
    with d as (select valor, extract(isodow from dia) >= 6 as fds,
                      row_number() over (order by valor desc, dia) as pos
                 from public.motor_serie('passos', v_ant_ini, v_ant_fim))
    select count(*)::int as n,
           pg_catalog.percentile_disc(0.15) within group (order by valor) as baixo,
           pg_catalog.percentile_disc(0.85) within group (order by valor) as alto,
           abs(avg(valor) filter (where not fds) - avg(valor) filter (where fds)) as fds_dif,
           sum(valor) filter (where pos <= v_n) * 100 / nullif(sum(valor), 0) as topo
      into r from d;
    with d as (select valor, extract(isodow from dia) >= 6 as fds,
                      row_number() over (order by valor desc, dia) as pos
                 from public.motor_serie('passos', p_ini, p_fim))
    select count(*)::int as n,
           pg_catalog.percentile_disc(0.15) within group (order by valor) as baixo,
           pg_catalog.percentile_disc(0.85) within group (order by valor) as alto,
           abs(avg(valor) filter (where not fds) - avg(valor) filter (where fds)) as fds_dif,
           sum(valor) filter (where pos <= v_n) * 100 / nullif(sum(valor), 0) as topo
      into s from d;
    if r.n < v_min or s.n < v_min then return '{"motivo":"G5_poucos_dias"}'; end if;
    select l.limiar_minimo into v_x from public.limiares_praticos l where l.indicador = 'passos';
    if v_x is null then return '{"motivo":"sem_limiar"}'; end if;
    if p_familia = 'lp_faixa_passos' then
      if greatest(abs(s.baixo - r.baixo), abs(s.alto - r.alto)) < v_x then return '{"motivo":"abaixo_do_limiar"}'; end if;
      return pg_catalog.jsonb_build_object('direcao', 'valor', 'grupo', v_mes,
        'cobertura', pg_catalog.round((r.n + s.n)::numeric / (2 * v_dias), 3),
        'valores', pg_catalog.jsonb_build_object('min_a', r.baixo, 'max_a', r.alto, 'min_b', s.baixo,
            'max_b', s.alto, 'a_n', r.n, 'b_n', s.n, 'dias', v_dias));
    elsif p_familia = 'lp_fds_passos' then
      if r.fds_dif is null or s.fds_dif is null then return '{"motivo":"G5_poucos_dias"}'; end if;
      if abs(s.fds_dif - r.fds_dif) < greatest(v_x, r.fds_dif * (p_par ->> 'pct_min')::numeric) then
        return '{"motivo":"abaixo_do_limiar"}';
      end if;
      return pg_catalog.jsonb_build_object('direcao', case when s.fds_dif < r.fds_dif then 'diminuiu' else 'aumentou' end,
        'grupo', v_mes, 'cobertura', pg_catalog.round((r.n + s.n)::numeric / (2 * v_dias), 3),
        'valores', pg_catalog.jsonb_build_object('antes', r.fds_dif, 'depois', s.fds_dif,
            'a_n', r.n, 'b_n', s.n, 'dias', v_dias));
    end if;
    if abs(s.topo - r.topo) < v_dif then return '{"motivo":"abaixo_do_limiar"}'; end if;
    return pg_catalog.jsonb_build_object('direcao', case when s.topo < r.topo then 'distribuida' else 'concentrada' end,
      'grupo', v_mes, 'cobertura', pg_catalog.round((r.n + s.n)::numeric / (2 * v_dias), 3),
      'valores', pg_catalog.jsonb_build_object('top', v_n, 'antes', r.topo, 'depois', s.topo,
          'a_n', r.n, 'b_n', s.n, 'dias', v_dias));

  elsif p_familia in ('lp_treino_mistura', 'lp_treino_volume', 'lp_treino_intervalo') then
    select count(*)::int as n, sum(minutos) as total into r from public.motor_treinos(v_ant_ini, v_ant_fim);
    select count(*)::int as n, sum(minutos) as total into s from public.motor_treinos(p_ini, p_fim);
    if r.n < v_min or s.n < v_min then return '{"motivo":"G5_poucas_sessoes"}'; end if;
    if p_familia = 'lp_treino_mistura' then
      -- a modalidade é a principal da janela ANTERIOR (escolha fixa)
      select modalidade into v_mod from public.motor_treinos(v_ant_ini, v_ant_fim)
       where modalidade <> 'outras' group by 1 order by sum(minutos) desc, 1 limit 1;
      select sum(minutos) * 100 / r.total into v_x from public.motor_treinos(v_ant_ini, v_ant_fim) where modalidade = v_mod;
      select coalesce(sum(minutos), 0) * 100 / s.total into v_y from public.motor_treinos(p_ini, p_fim) where modalidade = v_mod;
      if v_mod is null or abs(v_y - v_x) < v_dif then return '{"motivo":"abaixo_do_limiar"}'; end if;
      return pg_catalog.jsonb_build_object('direcao', 'valor', 'grupo', v_mod || '|' || v_mes, 'cobertura', 1,
        'valores', pg_catalog.jsonb_build_object('modalidade', 'Modalidade:' || v_mod, 'antes', v_x, 'depois', v_y,
            'a_n', r.n, 'b_n', s.n, 'dias', v_dias));
    elsif p_familia = 'lp_treino_volume' then
      v_x := r.total * 7 / v_dias;
      v_y := s.total * 7 / v_dias;
      if abs(v_y - v_x) < v_x * (p_par ->> 'pct_min')::numeric then return '{"motivo":"abaixo_do_limiar"}'; end if;
    else
      select pg_catalog.percentile_disc(0.5) within group (order by g) into v_x from (
        select dia - pg_catalog.lag(dia) over (order by dia) as g
          from (select distinct dia from public.motor_treinos(v_ant_ini, v_ant_fim)) d) a where g is not null;
      select pg_catalog.percentile_disc(0.5) within group (order by g) into v_y from (
        select dia - pg_catalog.lag(dia) over (order by dia) as g
          from (select distinct dia from public.motor_treinos(p_ini, p_fim)) d) a where g is not null;
      if v_x is null or v_y is null or v_x = v_y then return '{"motivo":"abaixo_do_limiar"}'; end if;
    end if;
    return pg_catalog.jsonb_build_object('direcao', 'valor', 'grupo', v_mes, 'cobertura', 1,
      'valores', pg_catalog.jsonb_build_object('antes', v_x, 'depois', v_y, 'a_n', r.n, 'b_n', s.n, 'dias', v_dias));

  elsif p_familia = 'lp_tres_meses' then
    with j as (
      select (p_fim - m.data_referencia) / v_dias as k, count(*) as n, avg(m.fc_repouso) as media
        from public.metricas_saude_diarias m
       where m.usuario_id_anonimo = v_uid and m.data_referencia between p_ini - 2 * v_dias and p_fim
         and m.fc_repouso > 0
       group by 1)
    select count(*)::int as janelas, min(n)::int as menor_n,
           max(media) filter (where k = 2) as a, max(media) filter (where k = 1) as b,
           max(media) filter (where k = 0) as c, max(media) - min(media) as amplitude
      into r from j;
    if r.janelas < 3 or r.menor_n < v_min then return '{"motivo":"G5_poucos_dias"}'; end if;
    select l.limiar_minimo into v_x from public.limiares_praticos l where l.indicador = 'fc_repouso';
    if v_x is null then return '{"motivo":"sem_limiar"}'; end if;
    if r.amplitude < v_x then return '{"motivo":"abaixo_do_limiar"}'; end if;
    return pg_catalog.jsonb_build_object('direcao', 'valor', 'grupo', v_mes, 'cobertura', 1,
      'valores', pg_catalog.jsonb_build_object('m_a', r.a, 'm_b', r.b, 'm_c', r.c, 'n', r.menor_n, 'dias', v_dias));

  elsif p_familia = 'lp_coocorrencia' then
    -- cada mudança precisa ser robusta por conta própria
    select (select count(*) from public.motor_serie('passos', v_ant_ini, v_ant_fim))::int as n_p,
           (select avg(valor) from public.motor_serie('passos', v_ant_ini, v_ant_fim)) as passos,
           count(deitar)::int as n_h, pg_catalog.stddev_samp(deitar) as dp
      into r from public.motor_noites(v_ant_ini, v_ant_fim);
    select (select count(*) from public.motor_serie('passos', p_ini, p_fim))::int as n_p,
           (select avg(valor) from public.motor_serie('passos', p_ini, p_fim)) as passos,
           count(deitar)::int as n_h, pg_catalog.stddev_samp(deitar) as dp
      into s from public.motor_noites(p_ini, p_fim);
    if least(r.n_p, s.n_p, r.n_h, s.n_h) < v_min then return '{"motivo":"G5_poucos_dias"}'; end if;
    select l.limiar_minimo into v_x from public.limiares_praticos l where l.indicador = 'passos';
    if v_x is null then return '{"motivo":"sem_limiar"}'; end if;
    if abs(s.passos - r.passos) < v_x or abs(s.dp - r.dp) < v_dif then return '{"motivo":"abaixo_do_limiar"}'; end if;
    return pg_catalog.jsonb_build_object(
      'direcao', case when s.passos > r.passos then 'mais' else 'menos' end
                 || case when s.dp < r.dp then '_regular' else '_irregular' end,
      'grupo', v_mes, 'cobertura', pg_catalog.round((r.n_h + s.n_h)::numeric / (2 * v_dias), 3),
      'valores', pg_catalog.jsonb_build_object('antes', r.passos, 'depois', s.passos,
          'var_a', r.dp, 'var_b', s.dp, 'dias', v_dias));

  elsif p_familia in ('fora_treino_estavel', 'fora_treino_grupos') then
    if p_par ? 'pergunta_id' and not exists (
         select 1 from public.perguntas_analiticas q
          where q.pergunta_id = p_par ->> 'pergunta_id' and q.ativo and q.status = 'aprovado_fundador') then
      return '{"motivo":"pergunta_nao_aprovada"}';
    end if;
    with t as (
      select (x.inicio_atividade at time zone 'UTC')::date as dia,
             count(*) as n, count(x.passos_totais) as com, sum(x.passos_totais) as passos
        from public.atividades_fisicas_treinos x
       where x.usuario_id = v_uid group by 1),
    d as (
      select t.dia is not null as treino, p.valor - coalesce(t.passos, 0) as fora,
             coalesce(t.passos, 0) > p.valor as impossivel
        from public.motor_serie('passos', p_ini, p_fim) p
        left join t on t.dia = p.dia
       where t.dia is null or t.com = t.n)
    select count(*) filter (where impossivel)::int as ruins,
           count(*) filter (where treino)::int as a_n, count(*) filter (where not treino)::int as b_n,
           avg(fora) filter (where treino) as a, avg(fora) filter (where not treino) as b, avg(fora) as todos,
           min(fora) filter (where treino) as a_min, max(fora) filter (where treino) as a_max,
           min(fora) filter (where not treino) as b_min, max(fora) filter (where not treino) as b_max
      into r from d;
    -- passos do treino maiores que os do dia: o dado não permite descontar
    if r.ruins > 0 then return '{"motivo":"passos_do_treino_inconsistentes"}'; end if;
    if r.a_n < v_min or r.b_n < v_min then return '{"motivo":"grupo_pequeno"}'; end if;
    select l.limiar_minimo into v_x from public.limiares_praticos l where l.indicador = 'passos';
    if v_x is null then return '{"motivo":"sem_limiar"}'; end if;
    if (p_familia = 'fora_treino_estavel') <> (abs(r.a - r.b) < v_x) then return '{"motivo":"abaixo_do_limiar"}'; end if;
    return pg_catalog.jsonb_build_object(
      'direcao', case when p_familia = 'fora_treino_estavel' then 'valor' when r.a > r.b then 'mais' else 'menos' end,
      'cobertura', pg_catalog.round((r.a_n + r.b_n)::numeric / v_dias, 3),
      'valores', pg_catalog.jsonb_build_object('passos', r.todos, 'dif', abs(r.a - r.b),
          'a_n', r.a_n, 'b_n', r.b_n, 'n', r.a_n + r.b_n, 'dias', v_dias),
      'dispersao', pg_catalog.jsonb_build_object('a_min', r.a_min, 'a_max', r.a_max, 'b_min', r.b_min, 'b_max', r.b_max));

  elsif p_familia = 'treino_apos_acordar' then
    with a as (
      -- treino já está em hora local; o acordar vem em UTC e recebe o fuso
      select extract(epoch from (x.inicio_atividade at time zone 'UTC')
             - ((m.sono_fim at time zone 'UTC') + pg_catalog.make_interval(mins => m.sono_offset_minutos))) / 60 as min
        from public.atividades_fisicas_treinos x
        join public.metricas_saude_diarias m
          on m.usuario_id_anonimo = x.usuario_id and m.sono_fim is not null and m.sono_offset_minutos is not null
         and m.data_referencia = (x.inicio_atividade at time zone 'UTC')::date
       where x.usuario_id = v_uid and m.data_referencia between p_ini and p_fim)
    select count(*)::int as n, pg_catalog.percentile_cont(0.5) within group (order by min) as meio,
           min(min) as mi, max(min) as ma into r from a where min > 0;
    if r.n < v_min then return '{"motivo":"G3_poucas_sessoes"}'; end if;
    return pg_catalog.jsonb_build_object('direcao', 'valor', 'cobertura', 1,
      'valores', pg_catalog.jsonb_build_object('horas', r.meio, 'n', r.n, 'dias', v_dias),
      'dispersao', pg_catalog.jsonb_build_object('min', r.mi, 'max', r.ma));

  elsif p_familia in ('sup_cobertura', 'sup_parcial') then
    select count(*) filter (where coalesce(m.passos, 0) > 0 or coalesce(m.minutos_sono, 0) > 0)::int as n,
           count(*) filter (where (coalesce(m.passos, 0) > 0) <> (coalesce(m.minutos_sono, 0) > 0))::int as parcial
      into r from public.metricas_saude_diarias m
     where m.usuario_id_anonimo = v_uid and m.data_referencia between p_ini and p_fim;
    if p_familia = 'sup_cobertura' then v_n := r.n; else v_n := r.parcial; end if;
    -- sem nenhum dado não há o que qualificar
    if r.n = 0 or (p_familia = 'sup_cobertura' and v_n >= v_dias) or (p_familia = 'sup_parcial' and v_n < 2) then
      return '{"motivo":"nada_a_informar"}';
    end if;
    return pg_catalog.jsonb_build_object('direcao', 'valor', 'grupo', v_mes,
      'cobertura', pg_catalog.round(r.n::numeric / v_dias, 3),
      'valores', pg_catalog.jsonb_build_object('n', v_n, 'dias', v_dias));

  elsif p_familia = 'sup_fonte' then
    if public.motor_uma_fonte(v_ant_ini, p_fim) then return '{"motivo":"nada_a_informar"}'; end if;
    return pg_catalog.jsonb_build_object('direcao', 'valor', 'grupo', v_mes, 'cobertura', 1,
      'valores', pg_catalog.jsonb_build_object('dias', 2 * v_dias));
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
     where t.ativo and not t.exige_profissional and t.gate in ('G1','G2','G3','G4','G5')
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
      if v_r ->> 'motivo' = 'familia_nao_implementada' then
        v_r := public.motor_calcular_lote3(v_t.familia, v_t.parametros, v_ini, v_fim);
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
      (usuario_id, template_id, versao_template, texto_renderizado, valores, pergunta_id,
       janela_inicio, janela_fim, cobertura, dispersao, semantic_key)
    values
      (v_uid, v_c ->> 'template_id', (v_c ->> 'versao')::int, public.motor_renderizar(v_c), v_c -> 'valores',
       (select t.parametros ->> 'pergunta_id' from public.templates_descobertas t
         where t.template_id = v_c ->> 'template_id'),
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
  public.motor_noites(date, date),
  public.motor_uma_fonte(date, date),
  public.motor_calcular_lote3(text, jsonb, date, date)
  from public, anon, authenticated;
grant execute on function
  public.motor_noites(date, date),
  public.motor_uma_fonte(date, date),
  public.motor_calcular_lote3(text, jsonb, date, date)
  to authenticated;
