# 20261225_0003 — N31: resultado do Motor no app avulso mostra só manutenção (TDEE)

**Data:** 2026-12-25
**Branch:** `feat/n31-motor-resultado-avulso-manutencao` (a partir de `main` em `dd9e0a7`, já com o PR #31 do N38)
**Base:** Parte 5.0 (finalidade declarada de bem-estar no app avulso); regras 24, 27.

## Fechamento do PR #31
Mesclado em `main` (`dd9e0a7`, 2026-12-26 00:49Z) com autorização do fundador; registrado no log 20261225_0002 e no INDICE (decisão 96).

## Auditoria antes de codar (o prompt trazia premissas parcialmente erradas)
- **Linhas 302/355:** não existem como descritas. A página não tem "card de recomendação" próprio: ele vive no widget compartilhado `MotorMetabolicoResultadoView` (também usado pelo histórico `AnamneseDetalhesPage`). Os chips estão em `_buildProtocoloSelector` (Seção B).
- **Fluxo com profissional:** a página só é aberta por `ConfirmarAnamnesePage` (self-service). Não há fluxo profissional nela hoje; o Painel Web é outro código e não foi tocado.
- **Seção N31 do Documento Mestre v9.2.1:** não está no repositório (as specs locais vão até a v7); a regra foi aplicada pelo texto do prompt.

## O que mudou
- `MotorMetabolicoResultadoView`: parâmetro `somenteManutencao` (padrão `false`). Com `true`, o card de recomendação energética só aparece se a estratégia for `manutencao`; o de déficit é omitido. O histórico continua com o padrão `false` (comportamento inalterado).
- `ResultadoMotorMetabolicoPage`: parâmetro `fluxoAvulso` (padrão `true`, pois o único chamador é o self-service). Avulso → `somenteManutencao: true` e **sem chips de protocolo MACRO** (os 4 campos de meta ficam em branco, sem atalho). `fluxoAvulso: false` mantém o comportamento completo para um futuro fluxo com profissional.
- **Regra 27:** comentário de cabeçalho da página reescrito — dizia que o app nunca sugere valores na Seção B, mas os chips preenchiam os campos.
- Sem banco, sem migration, sem Edge Function, sem Painel Web.

## Testes (Regra 24)
- Ajustado: o teste "recomendação energética de déficit" afirmava que o déficit APARECIA; no avulso isso virou o comportamento errado. Agora há um teste do avulso (déficit ausente; TDEE e qualidade presentes) e o caso antigo foi mantido com `fluxoAvulso: false`.
- Os 4 testes dos chips passam a abrir a tela com `fluxoAvulso: false` (o código do atalho continua existindo e testado).
- Novo: avulso sem nenhum `ChoiceChip` e com os 4 campos vazios. O teste de manutenção existente cobre "manutenção visível" no avulso.
- `flutter analyze`: 30 itens (= teto). `flutter test`: tudo passa.

## Pontos para decisão do fundador
- O **comparativo estático** de protocolos MACRO-001..004 (cards de leitura, não chips) continua na Seção A do avulso — o pedido citava só os chips. Se também deve sumir, é uma linha (`mostrarMacrosRecomendados: !widget.fluxoAvulso`).
- Quando não há recomendação de manutenção (usuário em déficit), o avulso não mostra nenhum card de energia: só TMB e TDEE.
- `analysis_options.yaml` aparece modificado localmente; não foi tocado nem commitado.

## Mesclagem (decisao 96)
PR #32 mesclado em `main` em 2026-12-27 (`7aa9374`), com autorizacao explicita do fundador e os 5 checks do CI verdes. O app so reflete a mudanca depois de recompilar a `main`.
