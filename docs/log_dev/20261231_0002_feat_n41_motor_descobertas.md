# Motor de Descobertas: fundação (N41a, N41b, N41c, N41d)

Data: 2026-12-31. Branch: `feat/n41-motor-descobertas`. Base: main após o PR #39 (autorizado pelo fundador).
Fontes lidas: Catálogo de Descobertas v2.1 (inteiro) e Mestre v9.2.1 (Parte 0 regras 28/30/31, 5.0, 8.5, D, 9.1, V1).

## Mapa do catálogo
277 templates, 36 famílias: N1 18, N2 36, N3 117, N4 38, N5 49, SUPORTE 19.

**Entrou agora:** 4 tabelas, 8 limiares, gates G1 a G3, seleção anti-repetição, renderizador pt/en/es, cartão, e 5 templates em 3 famílias:
| Template | Gate | Indicador |
|---|---|---|
| N1-SON-001 (média; nunca vira cartão) | G1 | sono |
| N2-PAS-001 (período anterior) | G2 | passos |
| N3-PAS-201, N3-SON-201, N3-ENE-201 (dia útil × fim de semana) | G3 | passos, sono, energia |

**N42 (próxima entrega):** as 8 famílias do UAU que faltam (concentração, dia específico, dispersão, faixa habitual, distribuição interna, intervalos, repertório, fosso; estrato semanal já existe) e 14 dos 15 templates do UAU: N3-SON-401, PAS-101, SON-202, REP-101, PRO-101, SON-402, INT-901, SON-501, PAS-301, SON-301, TRE-801, PAS-401, N2-FOS-001, N1-PAS-001 (N3-PAS-201 entrou). Junto: N2-FOS-002 (9.1, Bloco 3.1).
**Depois:** resto de N1 e SUPORTE (Bloco 3); N46 (G4/G5, `perguntas_analiticas` semeada, cadência, N4); N5; lotes de família. FC pareada e N4 `pendente_revisor` não se constroem agora.

## Decisões | motivo
- Avaliador usa `auth.uid()`, sem argumento de usuário | decisão 97; a RLS de métricas também libera o profissional vinculado.
- `motor_selecionar_descoberta` é SECURITY DEFINER (única) | sem isso o cliente precisaria de INSERT e poderia gravar qualquer frase (D.4). Sem argumentos.
- Anti-repetição por `semantic_key` sem números; comparação entre períodos inclui o mês | D.4; padrão que se mantém fica calado (D.7).
- Máximo de 1 publicação por dia (`configuracoes_sistema.motor_max_descobertas_por_dia`) | volume controlado; não está na spec.
- Ordem: indicador menos recente, depois prioridade do template; nunca pelo tamanho da diferença | regra 28.
- Texto renderizado no Postgres | preferência registrada na N41d.
- Cartão só no painel principal, não no Sênior | o Sênior exclui contagem de passos de propósito.

## Infra / entidades novas
Migration `20261231100000` (produção): `templates_descobertas`, `perguntas_analiticas` (vazia), `limiares_praticos`, `descobertas_publicadas`; funções `motor_serie`, `motor_avaliar_gates`, `motor_formatar`, `motor_renderizar`, `motor_selecionar_descoberta`; chave de configuração. Sem Edge Function, sem secret novo.
App: `lib/features/descobertas/`, `main_navigation_page.dart`, i18n `descoberta.*`.

## Desvios
- Direção da frase é uma variante do texto (regra 30) em vez de `{comparativo}`; não há "quase o dobro" (R3).
- Variantes invertidas (ex.: dorme mais na semana) não estão no catálogo.
- Dispersão mostrada como mínimo e máximo.
- Mínimos do N2-PAS-001 (15 dias, diferença de cobertura até 20%) foram definidos por mim; o catálogo só pede diferença >= 10%.
- Textos en/es são tradução minha, sem revisão humana.
- Objetivo da anamnese ainda não pesa na seleção.

## Problemas encontrados
- A função falhava na família de um grupo só (registro não atribuído). Pego pelo teste SQL logo após o `db push`; corrigido no próprio arquivo, com `migration repair --status reverted` e novo push (nada mesclado; migration idempotente).

## Riscos
- Uma chave N3 não vence: padrão que some e volta não é republicado (ciclo de vida é do N46).
- O texto é fixado na publicação: corrigir um template não altera o já publicado.
- O cartão carrega uma vez por abertura do app.
- "Fim de semana" e "hoje" usam a data gravada/UTC; a atribuição da noite de sono à data não foi conferida.
- O teste de widget cobre o cartão, não a posição dele no painel.

## Verificação
`supabase/tests/motor_descobertas_test.sql` (atleta1000, nada gravado): MOTOR_OK. RLS nas 4, 8 limiares, anon sem acesso, cliente sem escrita, segunda execução publica 0 (também sem o limite diário), N1 não publicado, limiar alto remove o candidato, 9 textos renderizados. Avaliação real: 1 candidato de cartão (N2-PAS-001, "andou menos": 8.400 x 9.700); os três N3 ficaram abaixo do limiar ou com grupo pequeno.
`flutter test` 662 ok; `flutter analyze` 30 (teto).
**Não feito:** teste no aparelho; medição de performance.

## Como testar
1. Recompilar o app da branch (`--dart-define-from-file=config_local.json`).
2. Entrar como atleta1000: o cartão aparece no topo do painel.
3. Fechar e reabrir: o mesmo cartão, sem segunda publicação no dia.

Mesclagem (decisao 96): PR #40 mesclado em `main` em 2027-01-01 por autorizacao do fundador. Teste no aparelho continua pendente.
