# Motor de Descobertas, lote 2: 18 templates

Data: 2027-01-01. Branch: `feat/motor-lote2-descobertas`, a partir de main com o PR #41 (c43d7c5, já registrado em 20270101_0001; fundador confirmou o N42 no aparelho). Nome sem "n43" porque N43 é a etapa do horário de sono.

## Entregue
Migration `20270102100000` (em produção): 18 templates (total 37), `motor_calcular_lote2`, `motor_treinos`, `motor_modalidade` (INVOKER, `search_path` vazio, EXECUTE nominal); `motor_serie` ganhou distância, andares, sono profundo e FC de repouso; 3 limiares novos; formato decimal; rótulo de pilates. Sem SECURITY DEFINER novo, sem mudança no app.

- Entre períodos (7): N2-DIS-001, AND-001, SON-001, SON-002, FCR-001, TRE-001, TRE-002.
- Comportamento (11): N3-PAS-501, SON-302, DIS-201, PAS-701, TRE-701, TRE-201, TRE-301, TRE-401, TRE-501, FCM-401, VOL-001.

## Dry-run atleta1000 (02/12 a 31/12/2026)
Elegíveis novas (9): N2-DIS-001, N2-AND-001, N2-TRE-001, N3-PAS-501, N3-TRE-701, N3-TRE-501, N3-FCM-401, N3-VOL-001 e, das anteriores, N2-PAS-001 segue. Novas não elegíveis: FCR-001, SON-001, SON-002, TRE-002, DIS-201, PAS-701, TRE-401 (abaixo do limiar); TRE-201, TRE-301 (sem concentração); SON-302 (poucas ocorrências).
Avaliador: ~144 ms (3 medições).

## Falta do catálogo (240 de 277; N1 16, N2 27, N3 91, N4 38, N5 49, SUPORTE 19)
- Dado que não existe: passos intradiários (N3-CAD-001 e afins).
- Existe, mas o atleta1000 tem pouco: alimentação (2 dias com refeição em 30), água, peso e composição (~25 medições no histórico).
- Bloqueado por decisão: 6 de FC pareada (R25), N4 `pendente_revisor`, 15 só do profissional, 3 de parceiro.
- Próximos lotes: resto de N2/N3 (nutrição, metas, peso, bimodalidade), N5 (há 5 meses de métricas), N4 aprovado (precisa G4 e `perguntas_analiticas`), N1/SUPORTE.

## Decisões | motivo
- TRE-201 exige 85% em dias úteis, não os 70% do catálogo | 5 de 7 dias já são 71% ao acaso.
- Treinos por modalidade usam a que tem mais sessões | nunca a de maior diferença (regra 28).
- Data do treino no fuso mais recente do relógio; sem fuso, não calcula.
- SON-002 e FCR-001 só comparam se os dois períodos têm uma única origem.
- PAS-701: limite = mediana dos próprios dias, de 500 em 500.
- Comparação de treinos exige registro anterior ao período comparado.
- Prioridades 31 a 48, depois de tudo que já existia.
- Limiar de sono profundo 10 min, e 0 para distância e andares (o gate é percentual).

## Desvios
- "Este mês / anterior" virou duas janelas de 30 dias; distância e andares são média por dia, não total.
- "Mesma balança/fonte" é checado só pela coluna `origem`.
- Textos en/es e direções inversas sem revisão humana.
- TRE-801 (N42) passou a reconhecer pilates.
- Testes anteriores restringidos aos próprios templates.

## Riscos
- Migration em produção antes do merge: o app já recebe as frases.
- Uma frase por dia e cerca de 15 elegíveis: as novas (prioridade 31+) demoram a aparecer.
- TRE-501 e TRE-801 podem parecer redundantes com VOL-001.

## Verificação
`motor_lote2_test.sql` LOTE2_OK (18 como candidatos, fontes misturadas não comparam), N42_OK, MOTOR_OK.

## Como testar
Abrir o app como atleta1000 em um novo dia. O cartão segue a ordem: primeiro o indicador há mais tempo sem publicação.

Mesclagem (decisao 96): PR #42 mesclado em `main` em 2027-01-01 por autorizacao do fundador.
