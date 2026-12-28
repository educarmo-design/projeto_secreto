-- R39 (Documento Mestre v9.2.1, Partes 5.1, 5.1.1, 7.4 e S10).
--
-- 1. `planejamento_clinico`: as policies conferiam só `auth.uid() =
--    profissional_id`. Qualquer autenticado inseria plano para outro usuário,
--    e o profissional continuava lendo/alterando depois da revogação. O lado
--    do profissional passa a exigir vínculo 'ativo' com o paciente da linha.
--    O lado do paciente não muda.
-- 2. `admin_aprovar_vinculo`: ativava vínculo sem o aceite do paciente. O
--    aceite é exclusivo do paciente (7.4). A função fica, só para recusar com
--    mensagem clara (um Painel Web antigo em cache ainda pode chamá-la).

drop policy "planejamento_clinico_select_participants" on public.planejamento_clinico;
drop policy "planejamento_clinico_insert_professional" on public.planejamento_clinico;
drop policy "planejamento_clinico_update_participants" on public.planejamento_clinico;

create policy "planejamento_clinico_select_participants"
  on public.planejamento_clinico for select to authenticated
  using (
    auth.uid() = paciente_id_anonimo
    or (
      auth.uid() = profissional_id
      and exists (
        select 1 from public.vinculos_profissional_paciente v
        where v.profissional_id = planejamento_clinico.profissional_id
          and v.paciente_id = planejamento_clinico.paciente_id_anonimo
          and v.status = 'ativo'
      )
    )
  );

create policy "planejamento_clinico_insert_professional"
  on public.planejamento_clinico for insert to authenticated
  with check (
    auth.uid() = profissional_id
    and exists (
      select 1 from public.vinculos_profissional_paciente v
      where v.profissional_id = planejamento_clinico.profissional_id
        and v.paciente_id = planejamento_clinico.paciente_id_anonimo
        and v.status = 'ativo'
    )
  );

create policy "planejamento_clinico_update_participants"
  on public.planejamento_clinico for update to authenticated
  using (
    auth.uid() = paciente_id_anonimo
    or (
      auth.uid() = profissional_id
      and exists (
        select 1 from public.vinculos_profissional_paciente v
        where v.profissional_id = planejamento_clinico.profissional_id
          and v.paciente_id = planejamento_clinico.paciente_id_anonimo
          and v.status = 'ativo'
      )
    )
  )
  with check (
    auth.uid() = paciente_id_anonimo
    or (
      auth.uid() = profissional_id
      and exists (
        select 1 from public.vinculos_profissional_paciente v
        where v.profissional_id = planejamento_clinico.profissional_id
          and v.paciente_id = planejamento_clinico.paciente_id_anonimo
          and v.status = 'ativo'
      )
    )
  );

revoke all on public.planejamento_clinico from anon, authenticated;
grant select, insert, update on public.planejamento_clinico to authenticated;

create or replace function public.admin_aprovar_vinculo(p_vinculo_id uuid)
returns void
language plpgsql
security invoker
set search_path = ''
as $$
begin
  raise exception
    'Aprovação administrativa desativada: só o paciente aceita o vínculo, pelo app. Vínculo % não foi alterado (solicitante %).',
    p_vinculo_id, auth.uid()
    using errcode = '42501';
end;
$$;

comment on function public.admin_aprovar_vinculo(uuid) is
  'DESATIVADA (R39, v9.2.1 Parte 7.4): o aceite do vínculo é exclusivo do paciente (manage-professional-link, aceitar_vinculo). Sempre levanta erro 42501 e não altera nada.';

revoke execute on function public.admin_aprovar_vinculo(uuid) from public, anon;
grant execute on function public.admin_aprovar_vinculo(uuid) to authenticated;
