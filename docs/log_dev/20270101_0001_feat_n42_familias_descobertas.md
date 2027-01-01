# N42: famílias de cálculo e os 14 templates do UAU

Data: 2027-01-01. Branch: `feat/n42-familias-descobertas`, a partir de main com o PR #40 (b477128, já registrado em 20261231_0002).

## Entregue
Migration `20270101100000` (em produção): `motor_calcular_familia` e `motor_rotulo` (INVOKER, `search_path` vazio, EXECUTE nominal), `motor_avaliar_gates`, `motor_formatar` (formato `hora`) e `motor_renderizar` estendidos, 14 templates. Total: 19. Sem SECURITY DEFINER novo, sem mudança no app.

Famílias: concentração (PAS-101), dia da semana (PAS-301, SON-301), dispersão (SON-401, SON-402, PAS-401), faixa habitual (SON-501), distribuição (PRO-101, TRE-801), intervalos (INT-901), repertório (REP-101), declarado x medido (N2-FOS-001). Fora das oito: SON-202 (dia útil x fim de semana, horário) e N1-PAS-001.

## Dry-run no atleta1000 (02/12 a 31/12/2026)
Podem virar cartão: SON-402 (5h12 a 7h55), SON-501 (6h03 a 6h49), TRE-801 (corrida 97%), PAS-401 (10 vezes), N2-PAS-001 (já publicada em 31/12).
Passam mas nunca viram cartão: N1-PAS-001, N1-SON-001.
Não passam: SON-401, SON-202, SON-201, SON-301, PAS-201 (abaixo do limiar); PAS-101 (sem concentração); PAS-301 (segundo dia muito perto); FOS-001 (anamnese ativa sem resultado do Motor V1); INT-901, PRO-101, REP-101, ENE-201 (poucos dias com refeição).

## Decisões | motivo
- Ordem de escolha = posição no UAU (PAS-201 passou de prioridade 10 para 4) | ordem declarada, regra 28.
- PRO-101 exige mais de 50%, não 45% | o texto diz "mais da metade".
- PAS-101 e REP-101 exigem ao menos 2 | concordância no plural.
- Dia, refeição ou modalidade entram na chave anti-repetição | mudança de dia é descoberta nova.
- Noite de domingo = a que começa no domingo | SON-301. O SON-201 (N41) conta pela data em que acorda.
- Jejum usa a hora do registro feito no próprio dia, no último fuso do relógio; sem fuso, não calcula | o app não guarda a hora da refeição.
- Fator de passada 0,415 nos parâmetros do template | o usuário não lê `configuracoes_sistema`.
- Faixa habitual = percentis 15 a 85, publica só se cobrir 60% a 80%.
- "Variaram X minutos" é o desvio padrão (R5).

## Desvios
- REP-101 não promete "cinco" no título; "no mês" virou "em 30 dias".
- Direções inversas (acorda mais cedo etc.) e textos en/es são meus, sem revisão humana.
- N2-FOS-002 não entrou (não está entre os 14).

## Problemas encontrados
- `sem_altura` em todos os usuários comuns: leitura de configuração bloqueada por permissão. Corrigido.
- "noites de Domingo": corrigido.
- Para corrigir, a migration foi reaplicada duas vezes (`repair --status reverted`); antes apaguei as 2 linhas que ela mesma havia criado (N1-PAS-001, N3-SON-301) e a chave de configuração.
- Duas checagens do teste da N41 eram específicas demais para 19 templates; restringidas às famílias dele.

## Riscos
- A migration está em produção antes do merge: o app já recebe as frases novas.
- Noite mal registrada pelo relógio ou dia de relógio parcial entra em mínimo e máximo.
- Treino é filtrado pela data UTC.

## Verificação
`supabase/tests/motor_n42_familias_test.sql` (usuário sintético, desfeito): N42_OK, os 14 como candidatos, sem republicar, N1 fora do cartão, usuário sem dado sem candidato. `motor_descobertas_test.sql`: MOTOR_OK. analyze 30, 662 testes ok.

## Como testar
Abrir o app (build com o PR #40) como atleta1000: o cartão deve mostrar "Suas noites variam bastante". No máximo uma descoberta nova por dia (UTC).

Mesclagem (decisao 96): PR #41 mesclado em `main` em 2027-01-01 por autorizacao do fundador.
