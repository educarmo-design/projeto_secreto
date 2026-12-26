# 20261225_0001 — CI: regenera deno.lock das Edge Functions (hash do tslib no esm.sh)

**Data:** 2026-12-25
**Branch:** `fix/ci-deno-lock-esm-tslib` (a partir de `main` em `5c2ed38` + merge do PR #29)

## Problema
O check "Edge Functions (check + testes)" falhou na `main` (e nas re-execucoes) com "Integrity check failed" em `https://esm.sh/tslib@2.8.1/denonext/tslib.mjs`: o esm.sh passou a servir outro arquivo (hash `ebce3cd5...`) que o `deno.lock` versionado (`c38da5dd...`) nao reconhecia. Nao era codigo do N45 (o mesmo check passou nos PRs #28/#29).

## O que mudou
Apenas os 5 `deno.lock` (calculate-recovery-mode, extract-metric-photo, garmin-gateway, manage-professional-link, search-food). `supabase-js@2` (nao fixado nos imports) passou de 2.110.2 para 2.121.0 e o `tslib` deixou de ser dependencia resolvida. Nenhum codigo de funcao alterado; sem deploy.

## Desvio / aprendizado
A 1a tentativa (apagar o lock e rodar `deno check --reload`) manteve o hash antigo do tslib porque o cache local do Deno ainda o tinha: o CI falhou igual. A regeneracao valida exige **cache limpo** (`DENO_DIR` temporario).

## Verificacao
Com cache limpo: `deno check` + `deno test` por funcao (7, 140, 3, 8 e 18 testes passam) e `_shared` (9 passam). PR #29 (registro da mesclagem do PR #28) mesclado em `main` por pedido do fundador.

## Mesclagem (decisao 96)
PR #30 (este fix do deno.lock) mesclado em `main` em 2026-12-25 22:19Z (`61ff6f3`), com o CI da `main` voltando ao verde. Registro feito na retomada do N38 (log 20261225_0002), depois de um reinicio da maquina que interrompeu a sessao.
