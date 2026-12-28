# R39 — revogação no app, aviso honesto, aceite só do paciente e RLS de `planejamento_clinico`

**Data:** 2026-12-28 · **Branch:** `fix/r39-consentimento-revogacao-rls` · **Base:** `main` (`e41372d`)
**Spec:** Documento Mestre v9.2.1, Partes 5.1, 5.1.1, 7.4 e S10.

## Feito
- Meu Perfil: botão "Revogar acesso" por vínculo ativo, com confirmação (`encerrar_vinculo`). Só sai da lista após o servidor confirmar; erro aparece na tela.
- Aviso em pt/en/es no convite e em Meu Perfil: leitura, escrita, tudo ou nada, revogável.
- Painel: removido "Aprovar"; rótulo "Aguardando aceite".
- Migration `20261228100000` (aplicada em produção): `planejamento_clinico` exige vínculo `ativo` do lado do profissional; `anon` sem grant; `admin_aprovar_vinculo` desativada.

## Decisões | motivo
| Decisão | Motivo |
|---|---|
| Bloqueio de `admin_aprovar_vinculo` no banco, sem tocar na Edge Function | A ação não existe em `manage-professional-link`: é RPC. A função já recusa ação desconhecida (400). Sem deploy |
| RPC mantida, sempre erro `42501`, `SECURITY INVOKER` (decisão 97) | Painel antigo em cache recebe mensagem clara em vez de "função não existe" |
| Aviso lista metas, sugestões, planos, sexo biológico e região do ranking | As RPCs de profissional gravam isso e a view de perfil expõe a região; a tarefa citava só métricas e anamnese |
| Grants de `planejamento_clinico` reduzidos a SELECT/INSERT/UPDATE | Não há policy nem uso de DELETE |
| Cabeçalhos de sessão movidos para o gateway | Mesmo código nas duas telas |

## Infra / entidades
`supabase db push --linked` feito. Nenhuma tabela, RPC ou Edge Function nova. Nenhum deploy de função. Novo valor de enum no app: `AcaoVinculoPaciente.revogar`.

## Verificação
- Banco, script em bloco `DO` com rollback (nada gravado). Antes: profissional revogado lia, alterava e inseria; admin ativava pendente. Depois: select 0, update 0, insert `42501`; vínculo ativo segue lendo, inserindo e alterando; paciente segue lendo; `anon` `42501`; aprovar `42501`, status continua `pendente`.
- `flutter test` 647 ok; `flutter analyze` 30 (teto 30); Deno `manage-professional-link` ok; `tsc` ok; eslint 2 warnings (teto 2, preexistentes).
- **Não feito:** fluxo de ponta a ponta no aparelho/Painel (S10 pede verificação em uso); performance não medida.

## Pendências registradas (fora deste PR)
- F37-fase2: consentimento por categoria.
- F28: `logs_acesso` / registro de consentimento (data/hora, autor, versão do texto). A v9.2.1 pede registro de acesso em 5.1.1/S10 e lista F28 no backlog: **R39 não fecha sem essa decisão**.

## Riscos mapeados
- `garmin-gateway` usa service role e não confere vínculo ativo. Não está publicado; corrigir antes de publicar.
- `carregarVinculosAtivos` engole erro: falha de carga aparece como "nenhum profissional" (preexistente).
- O aviso é texto fixo: nova policy de profissional exige atualizar os 3 idiomas.
- Os 10 vínculos `ativo` existentes parecem de seed (sem aceite real); não alterados.
- Paciente ainda pode alterar `profissional_id` nas próprias linhas de `planejamento_clinico` (preexistente).

## Como testar
1. Recompilar o app da branch (`--dart-define-from-file=config_local.json`).
2. No Painel, convidar o paciente de teste; no app, aceitar em Convites de Profissionais lendo o aviso.
3. Meu Perfil → Revogar acesso → confirmar.
4. No Painel, o paciente deve sumir da lista e não aceitar prescrição.

## Mesclagem (decisao 96)
PR #34 mesclado em `main` em 2026-12-28 por autorizacao explicita do fundador, sem force push e sem conflitos.
