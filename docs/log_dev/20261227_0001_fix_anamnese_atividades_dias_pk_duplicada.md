# 20261227_0001 — Fix: `anamneses_atividades_dias_pkey` duplicada ao "Confirmar e enviar"

**Data:** 2026-12-27
**Branch:** `fix/anamnese-atividades-dias-pk-duplicada` (a partir de `main` em `dd9e0a7`; separada do PR #32 do N31)
**Sintoma (teste no aparelho):** `duplicate key value violates unique constraint "anamneses_atividades_dias_pkey"` ao enviar a anamnese self-service.

## Causa raiz
- **PK:** `(anamnese_id, atividade_id, dia_semana)` (migration `20260915120000`): no banco, a mesma atividade não pode aparecer duas vezes no mesmo dia da mesma anamnese, mesmo com minutos/intensidade diferentes.
- **O app deixava passar:** a importação do smartwatch (`anamnese_self_service_page.dart`) evitava duplicar com `_atividadesSelecionadas.contains(atividade)`. `contains` usa a igualdade por valor de `AtividadeSelecionada`, que inclui minutos e intensidade. Então "Corrida / segunda / 30 min" (à mão, ou vinda da anamnese anterior) e "Corrida / segunda / 45 min" (smartwatch, minutos editados na revisão) eram "diferentes" para o app, mas a MESMA chave para o banco. As duas linhas iam no mesmo INSERT em lote e o banco rejeitava. A adição manual já filtrava por atividade+dia (não era a causa).
- **Não era duplo clique:** esse bug já foi corrigido em 20261101_0002 (guarda síncrono `_enviando`, botão desabilitado) e foi reconferido. **Retry após falha de rede** também não colide: cada tentativa cria uma anamnese nova (id novo).

## Correção (só código Flutter; sem migration/RPC/banco)
- `anamnese_models.dart`: `AtividadeSelecionada.chave`, `incorporarAtividade()` (uma linha por atividade+dia; a escolha aceita na revisão SUBSTITUI a existente) e `chavesDuplicadasDeAtividades()`.
- `anamnese_self_service_page.dart`: a importação do smartwatch usa `incorporarAtividade` em vez de `contains`.
- `anamnese_repository.dart` (`salvarAnamnese`): rede de segurança (regra 23) — se a lista tiver chave repetida, lança `ArgumentError` descritivo **antes de gravar qualquer coisa** (antes, a falha vinha depois de a anamnese ser criada, deixando-a órfã).
- `confirmar_anamnese_page.dart`: esse `ArgumentError` aparece na mensagem (não cai no texto genérico). Comentários atualizados (regra 27).

## Testes
- Novo `atividade_selecionada_test.dart` (reproduz o bug: `!=` por valor, mesma chave; substituição; reimportar não acumula; mesmas atividades em dias diferentes são válidas).
- `anamnese_repository_test.dart`: duplicidade lança `ArgumentError` sem tocar o Supabase; atividades legítimas (outro dia / outra atividade) gravam 3 linhas.
- `flutter analyze`: 30 itens (= teto). `flutter test`: tudo passa.

## Riscos / limites
- Não há teste de widget da importação do smartwatch na tela (a lógica está coberta no modelo e no repositório).
- Limitação conhecida e antiga: se um INSERT depois da anamnese falhar (rede), a anamnese fica órfã de parte das relações (sem transação client-side); o usuário refaz e o trigger versiona. Não alterado aqui.
- Anamneses já gravadas não são afetadas (a PK sempre impediu duplicatas no banco).
- `analysis_options.yaml` aparece modificado localmente; não foi tocado nem commitado.

## Mesclagem (decisao 96)
PR #33 mesclado em `main` em 2026-12-27 por autorizacao explicita do fundador, junto com o #32. O #33 conflitou so no `INDICE.md` (ambos acrescentavam linha no fim); resolvido trazendo a `main` para a branch (sem force push) e mantendo as duas linhas.
