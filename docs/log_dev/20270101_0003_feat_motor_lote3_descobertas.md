# Motor de Descobertas, lote 3: longo prazo, um cruzamento, qualidade

Data: 2027-01-01. Branch: `feat/motor-lote3-descobertas`, a partir de main com o PR #42 (2671a69, já registrado em 20270101_0002).

## Entregue
Migration `20270103100000` (em produção): 18 templates (total 55), pergunta P07 em `perguntas_analiticas`, `motor_calcular_lote3`, `motor_noites`, `motor_uma_fonte` (INVOKER, `search_path` vazio, EXECUTE nominal); avaliador passa a aceitar G4 e G5; seleção grava `pergunta_id`; `motor_treinos` corrigida. Sem SECURITY DEFINER novo, sem mudança no app.

- N5 (12): SON-001, SON-008, SON-009, SON-010, PAS-001, PAS-002, PAS-004, TRE-001, TRE-004, VOL-001, FCR-001, COO-001.
- N4 (1): PAS-TRE-001. N3 (2): NEA-001, INT-910.
- SUPORTE (3): SUP-003, SUP-005, SUP-017. **Calculados, mas nenhuma tela os mostra** (nunca viram cartão, R13).

## Não construído por decisão
Sono x treino, passos x sono, sono x passos e regularidades cruzadas: perguntas `pendente_revisor` (Catálogo seção 13; seção 15: não construir antes do revisor). A seção 9 marca alguns como `lib:v1`; prevaleceu a seção 13.

## Dry-run atleta1000 (02/12 a 31/12/2026)
Elegíveis novas (5): N5-PAS-004, N5-TRE-001, N5-VOL-001, N5-TRE-004, N3-INT-910.
Não passam: N5-SON-001/008/009/010, PAS-001, PAS-002, FCR-001, COO-001 (abaixo do limiar); N4-PAS-TRE-001 e N3-NEA-001 (passos do treino inconsistentes); SUP-003/005/017 (nada a informar).
Avaliador: ~220 a 240 ms (antes ~144 ms).

## Contagem
55 de 277. Faltam 222: N1 16, N2 27, N3 89, N4 37, N5 37, SUPORTE 16.

## Problemas encontrados (app, não corrigidos aqui)
1. `health_sync_service.dart` (~1986): `inicio_atividade`/`fim_atividade` vão sem `.toUtc()`; a hora local é gravada como UTC. O sono é convertido corretamente. `motor_treinos` (lote 2) descontava o fuso outra vez; corrigida. Quando o app for corrigido, ajustar juntos os registros antigos e a função.
2. Mesma tela de sync (~1994): `passos_totais` maior que os passos do dia em 35 de 55 dias do atleta1000 (média 249 passos/min). Causa provável: soma de mais de uma fonte; não investigada.

## Decisões | motivo
- N4 exige a pergunta ativa em `perguntas_analiticas` | Regra 28; só a P07 foi semeada.
- Título do N4-PAS-TRE-001 trocado ("mexem no resto do seu dia" afirmava efeito).
- Comparação entre janelas exige uma única origem em métricas e treinos.
- N5 = janelas de 30 dias; FCR-001 usa três.
- Um único dia com passos do treino inconsistentes bloqueia NEA e PAS-TRE.
- Limiares próprios: sono profundo 3 pontos; coocorrência 1.000 passos e 20 min.

## Desvios
- SUP-005 não diz a fonte nova nem a data.
- COO-001 usa 4 variantes de texto (direções).
- Textos en/es sem revisão humana.
- Migration reaplicada uma vez (correção de fuso) com `repair --status reverted`.

## Riscos
- Em produção antes do merge.
- "1 para 2 dias" é mediana: pequena e sensível a poucas sessões.
- Uma frase por dia e cerca de 20 elegíveis: as de lote 3 são as últimas da fila.

## Verificação
`motor_lote3_test.sql` LOTE3_OK; LOTE2_OK, N42_OK, MOTOR_OK.

## Como testar
Abrir o app como atleta1000 em dias seguidos. Para ver uma frase específica antes da vez dela, usar o dry-run.

Mesclagem (decisao 96): PR #43 mesclado em `main` em 2027-01-01 por autorizacao do fundador.
