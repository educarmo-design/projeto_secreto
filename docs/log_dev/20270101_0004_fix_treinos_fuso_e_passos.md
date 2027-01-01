# Treinos: passos por sessão e fuso horário

Data: 2027-01-01. Branch: `fix/treinos-fuso-e-passos`, a partir de main com o PR #43 (e436fdc, já registrado em 20270101_0003).

## Passos do treino maiores que os do dia (corrigido no app)
**Causa:** o plugin `health` 13.3.1 (`HealthDataReader.kt`) calcula `totalSteps` somando todo `StepsRecord` que a janela do treino alcança, de **todas as fontes**, sem filtro nem deduplicação. O app gravava esse valor. A distância já era recalculada por esse mesmo motivo.
**Correção:** `health_sync_service.dart` soma os passos granulares dentro do treino, de uma única fonte (mesma Hierarquia de Fontes da distância). Sem ponto granular grava `null`, inclusive por cima do valor antigo.
**Dado antigo:** só muda ao reler. Histórico de Telemetria > "GERAR LOG DIAGNÓSTICO (30 DIAS)" relê os últimos 30 dias. Anteriores seguem inflados.

## Fuso horário dos treinos (não alterado: pendência)
**Causa:** `inicio_atividade`/`fim_atividade` (e `timestamp_ponto` das rotas, hoje 0 linhas) vão sem `.toUtc()`: a hora local é gravada como UTC. O histórico exibe sem converter, então **a tela mostra a hora certa**. A suspeita de 3 horas a menos, registrada no lote 3, estava errada. O Motor compensa (`motor_treinos`).
**Por que não agora:** corrigir exige, juntos: app gravando UTC e exibindo local, reescrita dos 141 registros (fuso antigo não gravado no banco antes de ~68 noites) e do motor. A chave `(usuario_id, inicio_atividade)` muda, então um app antigo ou uma releitura antes da reescrita duplicaria treinos.
**Feito:** comentário no código e teste que trava a exibição.

## Dry-run "movimento fora do treino" (atleta1000)
N3-NEA-001 e N4-PAS-TRE-001: `passos_do_treino_inconsistentes` (banco ainda com os valores antigos). Reavaliar depois da releitura no aparelho.

## Decisões | motivo
- Sem fallback para `totalSteps` | é o valor sabidamente errado.
- Registro que só encosta na janela fica de fora, como na distância | nada de rateio estimado; pode contar a menos.
- Sem migration nem Edge Function.

## Pendências (backlog)
1. Migrar horários de treino e rota para UTC verdadeiro (app, dados, motor, juntos).
2. `energia_queimada_kcal` do treino vem da mesma soma sem filtro do plugin: provável inflação, não medida.
3. Passos de treinos com mais de 30 dias continuam inflados.
4. SUP-003, SUP-005 e SUP-017 são calculados e não têm tela.
5. SUP-005 não diz a fonte nova nem a data.
6. Textos en/es do Motor sem revisão humana.
7. Sono x treino e passos x sono aguardam revisor (`pendente_revisor`).

## Verificação
`flutter test` 664 ok; `flutter analyze` 30 (teto). Banco não mudou; testes SQL não foram rodados de novo. **Não testado no aparelho.**

## Como testar
Compilar a branch, abrir Histórico de Telemetria, tocar em "GERAR LOG DIAGNÓSTICO (30 DIAS)" e conferir passos de uma corrida com o Garmin Connect.
