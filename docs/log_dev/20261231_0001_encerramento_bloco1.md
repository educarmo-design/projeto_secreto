# Encerramento do Bloco 1

Data: 2026-12-31. Só documentação.

O fundador testou o PR #38 no aparelho, aprovou e declarou o Bloco 1 encerrado. PR #38 mesclado em `main` (`0ba40ea`). Isto substitui o "teste no aparelho pendente" dos logs 20261228_0003 a 0005 no que o fundador testou.

Entregue: N44, R25, N43 (Etapas 1 e 2), N45, N38, N31, N30+N39, conferência R39.

## Pendências

### Catálogo / TACO (baixa prioridade)
- "Maria mole" está com dados de queijo (257 kcal, 23 g de gordura); o doce (301 kcal) foi descartado como nome duplicado na fonte.
- "Leite em pó" e "doce de leite" aparecem em ml por conterem a palavra "leite".
- Registro antigo de teste de 31/08 (café com leite) segue com o leite em 0 kcal.
- Falta amostragem humana de `web_painel/scripts/data/taco_classificacao.csv` (regra 26, NOVA e FAO).
- 5 itens USDA sem fibra e sem sódio (conferido no banco).

### Segurança / privacidade (R39)
- F28 (`logs_acesso` populado): a v9.2.1 se contradiz (exigido em 5.1.1, listado em BL.3). Decisão do fundador. Sem ele o R39 não fecha pelo critério da 5.1.1, que é pré-condição do beta (S10).
- F37-fase2: granularidade de consentimento por tipo de dado.
- `garmin-gateway`: conferir vínculo ativo antes de publicar.
- Meu Perfil: falha de carregamento mostra "nenhum profissional" em vez de erro (regra 23).
- 10 vínculos ativos vindos de seed, sem aceite real (conferido no banco).

### Produto / fluxo
- Ligar `fluxoAvulso` ao vínculo real em `vinculos_profissional_paciente` (quando o produto definir o que o paciente acompanhado vê).
- Revisão geral dos grants extras padrão do Supabase (TRUNCATE, REFERENCES, TRIGGER em `authenticated`).
- `tslib`/esm.sh intermitente no `deno.lock` do CI.

### Achadas nos logs do Bloco 1, fora da lista do fundador
- Glicose e pressão críticas ainda geram `eventos_anomalias_saude`; o R25 cobriu só FC. Decisão do fundador (log 20261120_0003).
- Regra de cochilo definida pelo fundador (maior bloco >= 180 min) e não implementada (log 20261123_0002).
- `buscarConsumoHoje` engole erro e mostra zero (regra 23).
- Painel Web não exibe fibra, sódio, NOVA nem grupo FAO.

## Próximo: Bloco 2 (Mestre v9.2.1, 9.1 e D.10.3)
Ordem: N41a (tabelas), N41b (gates), N41d (cartão), N41c (seleção; opcional para o UAU). O item 2.3 (N43 Etapa 2) já foi entregue. As tabelas do Motor ainda não existem no banco.
