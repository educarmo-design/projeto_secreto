-- Apelidos repetidos em várias linhas empatavam o casamento exato, e o termo
-- caía na busca semântica ("arroz" -> arroz cru, "feijao" -> Feijoada). Cada
-- termo genérico passa a apontar para UMA linha. Só dados; idempotente.
--   arroz / arroz branco / arroz cozido -> Arroz, tipo 1, cozido
--   arroz cru                           -> Arroz, tipo 1, cru
--   feijao / feijao cozido              -> Feijão, carioca, cozido
--   feijoada                            -> Feijoada
--   chá                                 -> Chá, coado
--   charque                             -> Carne, bovina, charque, cozido

-- Primeiro tira os termos de todas as linhas; depois recoloca na linha certa.
update public.alimentos_referencia
   set aliases = array(
     select a from unnest(aliases) as a
      where a <> all (array['arroz', 'arroz branco', 'arroz cozido', 'arroz cru',
                            'feijao', 'feijão', 'feijao cozido', 'feijão cozido',
                            'feijoada', 'cha', 'chá', 'charque'])
   )
 where aliases && array['arroz', 'arroz branco', 'arroz cozido', 'arroz cru',
                        'feijao', 'feijão', 'feijao cozido', 'feijão cozido',
                        'feijoada', 'cha', 'chá', 'charque'];

update public.alimentos_referencia as r
   set aliases = r.aliases || v.novos
  from (values
    ('Arroz, tipo 1, cozido', array['arroz', 'arroz branco', 'arroz cozido']),
    ('Arroz, tipo 1, cru', array['arroz cru']),
    ('Feijão, carioca, cozido', array['feijao', 'feijao cozido']),
    ('Feijoada', array['feijoada']),
    ('Chá, coado', array['cha', 'chá']),
    ('Carne, bovina, charque, cozido', array['charque'])
  ) as v(nome, novos)
 where r.nome_taco = v.nome;
