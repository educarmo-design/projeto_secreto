-- N38 (Documento Mestre v9.2.1, decisão 67, regra 16) — WHtR opcional.
--
-- A circunferência de cintura (`anamneses.circunferencia_cintura_cm`, Bloco 3,
-- coletada desde 18/Set) e a altura (`anamneses.altura_cm`, SSOT) JÁ existem:
-- nenhum campo de coleta é criado aqui. O índice (cintura ÷ altura) é
-- calculado na leitura (G.9: guardar cru, derivar na consulta) — nada é
-- persistido. Esta migration cria só as FAIXAS DE REFERÊNCIA, que mudam
-- comportamento visível e por isso vivem em tabela (regra 16), e o limite de
-- IMC da regra de fidelidade à fonte, em `configuracoes_sistema`.
--
-- Fonte: NICE NG7 (2022) — faixas 0,40–0,49 / 0,50–0,59 / ≥ 0,60, válidas
-- para IMC abaixo de 35. O rótulo é DESCRITIVO (a faixa numérica), de
-- propósito: a fonte usa linguagem de risco, proibida no app avulso (Parte
-- 5.0); o app nunca rotula como "risco"/"atenção" nem dá conduta.
--
-- Sem funções/RPCs nesta migration (decisão 97 não se aplica).

create table if not exists public.faixas_whtr (
  id bigint generated always as identity primary key,
  -- Intervalo semiaberto [limite_inferior, limite_superior): o valor
  -- exibido (2 casas) cai na faixa em que inferior <= valor < superior.
  limite_inferior numeric(4, 2) not null,
  -- NULL = faixa aberta ("a partir de ...").
  limite_superior numeric(4, 2),
  rotulo text not null,
  versao integer not null default 1,
  fonte text not null,
  ativo boolean not null default true,
  criado_em timestamptz not null default now(),
  constraint faixas_whtr_inferior_nao_negativo check (limite_inferior >= 0),
  constraint faixas_whtr_superior_maior check (limite_superior is null or limite_superior > limite_inferior),
  constraint faixas_whtr_rotulo_nao_vazio check (length(btrim(rotulo)) > 0),
  constraint faixas_whtr_versao_inferior_unico unique (versao, limite_inferior)
);

comment on table public.faixas_whtr is
  'N38 / regra 16 — faixas de referência do WHtR (cintura ÷ altura), por versão. Intervalo [limite_inferior, limite_superior); superior NULL = aberta. Rótulo descritivo, sem linguagem de alerta. Leitura: qualquer usuário autenticado (dado de referência, sem PII); escrita: só admin.';
comment on column public.faixas_whtr.fonte is
  'Origem da faixa (ex.: NICE NG7 2022). Faixas só valem para IMC abaixo do limite em configuracoes_sistema.cliente_whtr_imc_limite_faixa.';

alter table public.faixas_whtr enable row level security;

drop policy if exists faixas_whtr_select_autenticado on public.faixas_whtr;
create policy faixas_whtr_select_autenticado on public.faixas_whtr
  for select to authenticated
  using (auth.uid() is not null);

drop policy if exists faixas_whtr_insert_admin on public.faixas_whtr;
create policy faixas_whtr_insert_admin on public.faixas_whtr
  for insert to authenticated
  with check (public.eh_admin());

drop policy if exists faixas_whtr_update_admin on public.faixas_whtr;
create policy faixas_whtr_update_admin on public.faixas_whtr
  for update to authenticated
  using (public.eh_admin())
  with check (public.eh_admin());

drop policy if exists faixas_whtr_delete_admin on public.faixas_whtr;
create policy faixas_whtr_delete_admin on public.faixas_whtr
  for delete to authenticated
  using (public.eh_admin());

-- Grants explícitos (auditoria do PR #25): nada para anon/PUBLIC; DML só via
-- authenticated, e a escrita ainda passa pelas policies de admin acima.
revoke all on table public.faixas_whtr from public;
revoke all on table public.faixas_whtr from anon;
grant select, insert, update, delete on table public.faixas_whtr to authenticated;
grant all on table public.faixas_whtr to service_role;

-- Seed — NICE NG7 (2022). Abaixo de 0,40 não há faixa semeada: o app mostra
-- só o número (regra 23: não inventar classificação que a fonte não dá).
insert into public.faixas_whtr (limite_inferior, limite_superior, rotulo, versao, fonte) values
  (0.40, 0.50, 'Faixa de 0,40 a 0,49', 1, 'NICE NG7 (2022)'),
  (0.50, 0.60, 'Faixa de 0,50 a 0,59', 1, 'NICE NG7 (2022)'),
  (0.60, null, 'Faixa a partir de 0,60', 1, 'NICE NG7 (2022)')
on conflict (versao, limite_inferior) do nothing;

-- Limite de IMC (fidelidade à fonte): a partir dele o app exibe o número do
-- WHtR e OMITE a faixa. Prefixo `cliente_` = legível por usuário autenticado
-- (policy configuracoes_sistema_select_cliente, N43); é parâmetro, não segredo.
insert into public.configuracoes_sistema (chave, valor, descricao)
values (
  'cliente_whtr_imc_limite_faixa',
  '35',
  'N38 — IMC a partir do qual a faixa do WHtR é omitida (o número continua). Fonte: NICE NG7 2022 (faixas valem para IMC abaixo de 35).'
)
on conflict (chave) do nothing;
