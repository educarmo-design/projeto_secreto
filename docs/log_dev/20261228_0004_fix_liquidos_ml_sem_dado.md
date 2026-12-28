# Fix — líquidos em ml e "sem dado" sem cálculo

**Data:** 2026-12-28 · **Branch:** `fix/liquidos-ml-sem-dado` · **Base:** `fix/taco-alimentos-zerados` (PR #36, não mesclado)

## Causa raiz
O catálogo estava certo: nenhuma bebida marcada em g. No teste no aparelho:
1. "leite" era apelido da linha sem valores; o item vinha `sem_dado_nutricional` **sem unidade** (diálogo em g).
2. **Bug do PR #36:** o botão "Resolver" aparecia nesse item e o app trocava "sem dado" por 0 kcal (registros "leite 10g" e "coco verde 1g").

Achados na mesma auditoria: o registro salvo não guardava a unidade (favorita/refeição reaberta voltava em g); a busca manual não recebia a unidade; "Criar Favorita" tinha "g" fixo.

## Feito
- `extract-metric-photo`: item sem dado informa a unidade. `search-food`: devolve `categoria_consumo` e `unidade_medida_padrao`. Publicadas.
- App: sem macros não há "Resolver" (tela e controller); unidade gravada no registro; busca manual e favorita usam a unidade do catálogo.
- Migration `20261228130000` (aplicada): apelidos.

## Antes × depois
| Termo | Antes | Depois |
|---|---|---|
| leite, leite integral, leite de vaca integral, leite de caixinha | linha sem valores / ambíguo | Leite, integral (61 kcal, ml) |
| leite desnatado | ambíguo com o leite em pó | UHT: "sem dado", ml |
| Bebidas do catálogo | já em ml | sem mudança |

## Decisões | motivo
| Decisão | Motivo |
|---|---|
| Mover os 4 apelidos, não só "leite" | Mesma ambiguidade |
| Iogurtes seguem em g | TACO não tem iogurte líquido; vendidos em pote (g). "Bebida láctea" já é ml |
| Polpas, leite condensado, creme de leite, melado, pós: g | Não são bebidas |
| Sem unidade para registros antigos | Não foram alterados |

## Problemas encontrados (não corrigidos)
- `pareceLiquido` casa pedaço de palavra: "cha" em charque/chantilly, "agua" em "água doce"; "leite em pó" e "doce de leite" contam como líquido (podem aparecer em ml).
- Casamento no seu teste: "arroz" → "Arroz, tipo 1, cru"; "feijao" → "Feijoada".
- "cafe" e "refrigerante cola" são ambíguos no casamento exato (seguem para a busca semântica).
- Os dois registros de teste com 0 kcal continuam no banco.

## Verificação
`flutter test` 658; analyze 30; Deno 145 + 19; `tsc` ok; `OPTIONS` 200; simulação com o catálogo de produção. **Não feito:** teste no aparelho; chamada autenticada.

## Como testar
Recompilar desta branch. Por texto: "1 copo de leite" (200 ml, 122 kcal); "1 copo de suco de uva" (ml); "coco verde" (sem dado, sem botão Resolver). Apagar os dois registros de teste com 0 kcal.

## Mesclagem (decisao 96)
PR #37 mesclado em `main` por autorizacao do fundador (28/12/2026), depois do #36, sem force push. O teste no aparelho segue pendente.
