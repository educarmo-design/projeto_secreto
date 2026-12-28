-- Apelidos de leite: saem das linhas que não servem para o termo e vão para a
-- linha certa. Só dados; idempotente.
--  - "leite", "leite integral" etc. apontavam para "Leite, de vaca, integral",
--    que a TACO publica sem energia/macros -> "Leite, integral" (61 kcal).
--  - "leite desnatado" também era apelido do leite EM PÓ.
update public.alimentos_referencia
   set aliases = (
     select array_agg(distinct a order by a)
       from unnest(aliases || array['leite', 'leite integral', 'leite de vaca integral', 'leite de caixinha']) as a
   )
 where nome_taco = 'Leite, integral';

update public.alimentos_referencia
   set aliases = array_remove(array_remove(array_remove(array_remove(
         aliases, 'leite'), 'leite integral'), 'leite de vaca integral'), 'leite de caixinha')
 where nome_taco = 'Leite, de vaca, integral';

update public.alimentos_referencia
   set aliases = array_remove(aliases, 'leite desnatado')
 where nome_taco = 'Leite, de vaca, desnatado, pó';
