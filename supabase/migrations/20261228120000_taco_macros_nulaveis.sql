-- Fix dos alimentos "zerados": a TACO não informa energia e macros de alguns
-- itens ("*"), e a carga original gravou 0. Regra 23: sem dado = NULL.
-- Leitores (search-food, extract-metric-photo) tratam NULL como "sem dado".
alter table public.alimentos_referencia
  alter column calorias_kcal_100g drop not null,
  alter column proteinas_g_100g drop not null,
  alter column carboidratos_g_100g drop not null,
  alter column gorduras_g_100g drop not null;
