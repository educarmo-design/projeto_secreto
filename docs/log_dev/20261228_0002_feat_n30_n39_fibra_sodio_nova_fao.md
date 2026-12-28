# N30 + N39 — fibra, sódio, NOVA e grupo FAO

**Data:** 2026-12-28 · **Branch:** `feat/n30-n39-fibra-sodio-nova-fao` · **Base:** `main` (`90640c7`, PR #34 mesclado)
**Spec:** Documento Mestre v9.2.1 — N30/N39, decisões 50, 80, 81, 82; regras 10, 16, 22, 23, 26, 27.

## Feito
- Migration `20261228110000` (aplicada em produção): `fibra_100`, `sodio_100`, `grupo_nova`, `grupo_fao` nuláveis; grants reduzidos (`anon` sem nada); `match_alimentos` recriada devolvendo os 4 campos.
- Carga: `npm run etl:carga-taco` insere o que falta e atualiza só os 4 campos. 637 linhas, 0 inseridas; 2ª execução igual.
- Edge Functions publicadas: `extract-metric-photo` v55, `search-food` v18.
- App: busca manual (por 100 g), confirmação do prato (fim da lista) e card "consumo × meta" (total do dia, com ou sem meta), sempre com cobertura. Os campos são gravados em `coleta_diaria` e nas favoritas.

## Cobertura no banco (637 linhas)
| | fibra | sódio | NOVA | FAO |
|---|---|---|---|---|
| `taco` (632) | 552 | 586 | 507 | 580 |
| `usda` (5) | 0 | 0 | 2 | 2 |

## Decisões | motivo
| Decisão | Motivo |
|---|---|
| Fibra/sódio do `TACO.json` completo da mesma fonte do arquivo original (MIT) | O `taco.json` do repo não tinha esses campos; os 596 itens conferem em calorias e proteínas |
| "Tr" = 0; "NA" de fibra = 0 só em carnes, pescados, ovos, gorduras e leite; resto nulo | Regra 23: não inventar zero |
| `grupo_fao = 0` para "fora dos 10 grupos" (o documento diz 1–10) | Distinguir de "não classificado"; sem isso a cobertura mente |
| NOVA: preparo caseiro de um alimento só = grupo 1; prato composto, empanado e fronteira 3/4 = nulo | Decisões 81/82 |
| Classificação em CSV editável, não em IA na execução | Auditável; regra 26 |
| % in natura sobre as calorias totais, com % classificada ao lado | Parte N40: não superestimar |
| Itens do catálogo fora da TACO ficam sem fibra/sódio | Não há fonte |

## Desvios
- Painel Web: só os tipos; não exibe nem edita os campos novos (a spec pede propagação até o Flutter).
- `etl_carga_taco.ts` passou a ler `.env.local` (antes falhava sem a chave).

## Problema encontrado (preexistente, NÃO corrigido)
Seis itens sem caloria na fonte estão gravados com **0 kcal e 0 macros**: Leite integral, Leite desnatado UHT, Iogurte abacaxi (os três já com `revisao_necessaria`), Coco verde cru, Sal grosso, Sal dietético. Um prato com "Leite, de vaca, integral" conta 0 kcal.

## Riscos
- **Classificação NOVA/FAO feita por IA (Claude), sem amostragem humana** (regra 26): revisar `web_painel/scripts/data/taco_classificacao.csv`.
- Refeições e favoritas antigas não têm os campos: aparecem como sem dado.
- `buscarConsumoHoje` engole erro e mostra zero (preexistente).
- Rodar a carga de novo sobrescreve os 4 campos com o que está nos arquivos.

## Verificação
`flutter test` 654 ok; `flutter analyze` 30 (teto); Deno 142 + 18 ok; `tsc` ok; eslint 2 warnings (teto, preexistentes); `match_alimentos` executada no banco; `OPTIONS` 200 nas duas funções.
**Não feito:** registro real de prato no aparelho (aceite da spec); chamada autenticada às funções publicadas; medição de performance.

## Como testar
1. Recompilar o app da branch (`--dart-define-from-file=config_local.json`).
2. Registrar um prato (ex.: arroz, feijão, frango): o resumo aparece no fim da lista.
3. Confirmar e abrir o dashboard: o card "consumo × meta" mostra o total do dia.

## Mesclagem (decisao 96)
PR #35 mesclado em `main` por autorizacao do fundador (28/12/2026), sem force push. A classificacao NOVA/FAO segue sem amostragem humana e o teste no aparelho segue pendente.
