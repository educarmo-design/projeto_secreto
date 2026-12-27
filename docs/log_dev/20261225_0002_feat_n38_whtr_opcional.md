# 20261225_0002 — N38: WHtR opcional (relação cintura-altura)

**Data:** 2026-12-25
**Branch:** `feat/n38-whtr-opcional` (a partir de `main` em `61ff6f3`, já com o PR #30)
**Base:** Documento Mestre v9.2.1, decisão 67; regras 16, 23, 27, 29; Parte 5.0.

## Retomada após reinício da máquina
Antes de mexer em qualquer coisa foi feita uma auditoria (git, GitHub, banco, arquivos):

| Item | Estado encontrado |
|---|---|
| PR #30 | Já **MERGED** (22:19Z, `61ff6f3`); faltava só o registro (feito: log 0001 + INDICE, decisão 96) |
| Branch/PR do N38 | Branch local criada, **sem commit e sem PR** |
| Migration `20261225100000_n38_faixas_whtr.sql` | Existia só como arquivo não rastreado, **mas já aplicada em produção** (aparece em `supabase migration list --linked`). Verificado no catálogo: 3 faixas, RLS ligado, 4 policies (select authenticated / escrita admin), **nenhum grant para anon**, `cliente_whtr_imc_limite_faixa` = 35. **Não foi reaplicada nem recriada.** |
| Código Flutter / Painel Web / logs | Nada |

Feito antes do reinício: migration (arquivo + aplicação). Feito agora: todo o resto.

## O que mudou
- **Banco (já aplicado):** tabela `faixas_whtr` (NICE NG7 2022: 0,40–0,49 / 0,50–0,59 / ≥ 0,60) + config `cliente_whtr_imc_limite_faixa`. Sem função/RPC (decisão 97 não se aplica).
- **Cálculo:** `lib/features/nutricao/domain/whtr.dart` (puro) e espelho `web_painel/src/core/whtr.ts`. WHtR = `circunferencia_cintura_cm ÷ altura_cm` dos campos que a anamnese **já** tem; nada novo é coletado nem persistido (G.9).
- **App Flutter:** `AnamneseRepository.buscarReferenciaWhtr()` + linha na seção "Dados Físicos" de `AnamneseDetalhesPage`; strings em pt/en/es.
- **Painel Web:** `AnamneseHistoricoView` mostra cintura e WHtR; tipo `faixas_whtr` em `database.ts`.

## Regras
- **16:** nenhuma faixa nem limite de IMC no código — vêm de `faixas_whtr` / `configuracoes_sistema`.
- **Fidelidade à fonte:** IMC ≥ limite (35) → só o número, faixa omitida. IMC desconhecido também omite. Valor abaixo de 0,40 → só o número (a fonte não classifica).
- **Sem cintura:** nada é exibido (e o app nem busca a referência).
- **23:** falha ao ler faixas/limite → aviso visível ("Não foi possível carregar a faixa de referência agora."), nunca faixa chutada. O restante da tela continua.
- **29:** a data da medição é declarada ("medida em dd/mm/aaaa" = data da avaliação, pois a cintura é coletada na anamnese).
- **Parte 5.0:** texto só descritivo ("Faixa de 0,50 a 0,59 (NICE NG7 (2022))"), sem "risco"/"atenção"/conduta; o teste de widget garante a ausência dessas palavras.

## Verificação
- `flutter analyze`: 30 itens (= teto, nenhum novo). `flutter test`: 634 passam (8 novos de domínio, 4 de tela).
- Painel Web: `tsc -b` e `eslint` sem erros (o painel não tem runner de testes).
- Produção (somente leitura): catálogo conferido como descrito acima.

## Riscos / pendências
- `authenticated` tem TRUNCATE/REFERENCES/TRIGGER em `faixas_whtr` (default do Supabase, igual em `anamneses` e `configuracoes_sistema`); o PostgREST não expõe TRUNCATE. Não alterado por consistência; vale uma revisão geral dos defaults.
- Não verificado: tela real no aparelho e no painel publicado (o app precisa recompilar).
- `analysis_options.yaml` aparece modificado na árvore (+5 linhas) por alteração local do fundador; **não foi tocado nem commitado**.

## Mesclagem (decisao 96)
PR #31 mesclado em `main` em 2026-12-26 00:49Z (`dd9e0a7`), com autorizacao explicita do fundador, depois de todos os checks do CI verdes (o check de Edge Functions falhou uma vez por "Integrity check failed" do esm.sh, sem relacao com o diff, e passou no re-run). Registro feito na abertura do N31 (log 20261225_0003).
