# Fix — alimentos da TACO gravados com 0 kcal

**Data:** 2026-12-28 · **Branch:** `fix/taco-alimentos-zerados` · **Base:** `main` (`ab56b71`, PR #35 mesclado)

## Causa raiz
Não foi vírgula nem coluna deslocada. A TACO escreve `*` ou `NA` nesses itens e a geração original do `taco.json` (`ba4e0f1`, gerador não versionado) converteu não-número em 0. As colunas `NOT NULL` impediam gravar "sem dado".

## Antes × depois (kcal / P / C / G · fibra · sódio mg, por 100 g)
| Alimento | Antes | Depois | Fonte |
|---|---|---|---|
| Leite, de vaca, integral | 0/0/0/0 · 0 · 63,76 | nulo · 0 · 63,76 | `*` |
| Leite, de vaca, desnatado, UHT | 0/0/0/0 · 0 · 51,14 | nulo · 0 · 51,14 | `*` |
| Iogurte, sabor abacaxi | 0/0/0/0 · nulo · nulo | nulo · nulo · nulo | `*` |
| Coco, verde, cru | 0/0/0/0 · nulo · nulo | nulo · nulo · nulo | `*` |
| Sal, grosso | 0/0/0/0 · nulo · 39943,20 | sem mudança | `NA` |
| Sal, dietético | 0/0/0/0 · nulo · 23431,52 | sem mudança | `NA` |

Sem duplicatas nos 6. Carga 2x: 4 linhas anuladas na 1ª, 0 na 2ª.

## Feito (tudo já em produção)
- Migration `20261228120000`: 4 colunas de macros nuláveis.
- `taco.json` (4 itens com macros `null`) e `etl_carga_taco.ts` (nulo só substitui "tudo zero").
- `extract-metric-photo`: alimento sem macros casa e vira não reconhecido `sem_dado_nutricional`. `search-food`: não oferece. Ambas publicadas.
- App: texto do novo motivo (pt/en/es). Painel: campo de macro vazio grava nulo, não 0.

## Decisões | motivo
| Decisão | Motivo |
|---|---|
| Migration e Edge Functions, apesar da restrição "se não for necessário" | `NOT NULL` impedia nulo; `Number(null)` voltaria a ser 0 |
| Manter o alimento no casamento | Sem a linha UHT, "leite desnatado" casaria só com o leite em pó |
| Sal continua 0 | Zero por natureza; sódio confere |
| Sem usar outra fonte (USDA etc.) | Pedido: só a TACO, que não tem o valor |
| Cachaça (macros em branco) fica 0 | Tem kcal; destilado não tem macros |

## Problemas encontrados (não corrigidos)
- Outros não-números viraram 0 (`Tr` em gordura/proteína, `NA` em óleos): zero correto.
- **Linha "Maria mole" parece ser um queijo** (fonte id 468, entre os queijos; 257 kcal, 23 g de gordura). O doce (id 504, 301 kcal) foi descartado como nome duplicado.
- Há duplicatas curadas ("Leite, integral", "Iogurte natural"). "leite integral" e "leite desnatado" são ambíguos no casamento exato e caem na busca semântica, que pode escolher o leite em pó.
- O apelido "leite" pertence à linha sem dado: dizer só "leite" mostra "sem dado".
- 1 refeição salva (31/08) usa um desses alimentos com 0; não alterada.

## Verificação
`flutter test` 654 ok; analyze 30; Deno 144 + 19; `tsc` e eslint ok; `OPTIONS` 200; casamento simulado com o catálogo de produção. **Não feito:** teste no aparelho; chamada autenticada às funções.

## Como testar (app recompilado)
Registrar por texto "coco verde" ou "leite": aparece "Sem dado nutricional na fonte". "Copo de leite" casa com "Leite, integral" e pede a quantidade em ml.

## Mesclagem (decisao 96)
PR #36 mesclado em `main` por autorizacao do fundador (28/12/2026), sem force push. Sozinho ele deixa o item sem dado virar 0 kcal ao "Resolver"; a correcao esta no PR #37, mesclado em seguida.
