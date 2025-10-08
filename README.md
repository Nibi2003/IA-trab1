# Mundo dos Blocos (tamanhos variáveis) — Proposta auxiliada por Chatbot

Trabalho — Fundamentos de IA — Prof. Edjard Mota

## Integrantes
- beatriz emily silva aguiar — beatriz.aguiar@icomp.ufam.edu.br

## O que está aqui
- Uma proposta de solução para planejamento no mundo dos blocos com **larguras diferentes** e **restrições espaciais**, baseada em:
  1) Exemplo clássico (tamanho 1),
  2) Análise em Lógica de Primeira Ordem (Prolog),
  3) “Planning as Model Checking”.
- Implementação **Prolog** mínima com:
  - `size/2`, `table_slot/1`, `pos/2`, `clear/1`
  - checagens de estabilidade e espaço (ocupação contígua)
  - esqueleto de `can(move/2)` e das listas `adds/2` e `deletes/2`.

```bash
202  swipl -q -s blocos.pl -s situacao1_sf1.pl -t halt
203  swipl -s blocos.pl -s situacao2_s5.pl -t halt
204  swipl -s blocos.pl -s situacao3_s7.pl -t halt
205  swipl -q -s blocos.pl -s impossiveis.pl -g impossiveis:demo_all -t halt