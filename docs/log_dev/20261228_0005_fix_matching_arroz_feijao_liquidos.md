# Casamento de "arroz"/"feijao", líquidos por palavra inteira e limpeza de teste

Data: 2026-12-28. Branch: `fix/matching-arroz-feijao-liquidos`.

## Registros apagados (conta atleta1000@teste.com, autorizado pelo fundador)
- `coleta_diaria` id 161: "Coco, verde, cru", 1g, 0 kcal.
- `coleta_diaria` id 162: "Leite, de vaca, integral", 10g, 0 kcal.
Cada um era uma refeição de um item só. Linhas da conta: 160 antes, 158 depois.

## Causa raiz
- Apelidos repetidos ("arroz", "arroz cru", "feijao", "feijoada", "chá", "charque" em 2+ linhas) empatavam o casamento exato e o termo caía na busca semântica.
- `search-food` não olhava apelidos; o cache guardava "arroz" -> arroz cru e "feijao" -> Feijoada.
- Líquido era detectado por substring: "cha" casava charque, chantilly, "concha de feijao".

## Antes × depois
| Termo | Antes | Depois |
|---|---|---|
| arroz | arroz cru | Arroz, tipo 1, cozido |
| arroz cru | empate | Arroz, tipo 1, cru |
| feijao | Feijoada | Feijão, carioca, cozido |
| feijoada | empate | Feijoada |
| chá | empate | Chá, coado (ml) |
| charque | empate, detectado como líquido | charque cozido (g) |
| chantilly | detectado como líquido | chantilly (g) |

## Decisões | motivo
- Arroz tipo 1 cozido (e não "Arroz, branco, cozido") | é a linha TACO com fibra e sódio.
- Feijão carioca cozido (e não preto) | é o mais consumido no país.
- "charque" -> cozido | é como se come.
- `search-food` responde direto quando o apelido é de um só alimento | corrige sem apagar o cache; as entradas erradas do cache ficam, mas não são mais lidas para esses termos.

## O que mudou
Migration `20261228140000_apelidos_arroz_feijao_cha.sql` (aplicada em produção); `extract-metric-photo` (`pareceLiquido`) e `search-food` publicadas. Sem mudança no app.

## Verificação
Deno: extract-metric-photo 147, search-food 23. Simulação com o catálogo de produção nos 7 casos; 14 alimentos deixaram de ser tratados como líquido, nenhum é bebida. `OPTIONS` 200 nas duas funções. CI no PR.
**Não feito:** teste no aparelho; chamada autenticada às funções.

## Problemas em aberto
- "leite em pó" e "doce de leite" ainda contam como líquido (contêm a palavra "leite").
- Refeições antigas não são recalculadas. O registro de 31/08 (café + leite) segue com o leite em 0 kcal.
- Na busca manual, "arroz" mostra só o arroz tipo 1 cozido; para outro, digitar o nome ("arroz integral").

## Como testar
Não precisa recompilar. Registrar "arroz", "feijao", "chá" e conferir nome, unidade e calorias.

## Mesclagem (decisao 96)
PR #38 mesclado em `main` por autorizacao do fundador (31/12/2026), sem force push. O teste no aparelho segue pendente.
