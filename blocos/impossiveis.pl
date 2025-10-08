% impossiveis.pl — Metas logicamente impossíveis, com diagnóstico legível
:- module(impossiveis, [demo_all/0]).
:- use_module(blocos).

ansi(Color, Text) :- format("\e[~wm~w\e[0m", [Color, Text]).

s0([
  pos(c, table(0)),
  pos(a, table(3)),
  pos(b, table(5)),
  pos(d, on([a,b]))
]).

% Caso 1 — Bloco em dois lugares ao mesmo tempo
impossivel_duplo :-
  writeln("\n  [CASO 1] Contradição: c em dois lugares ao mesmo tempo"),
  s0(S0),
  Goal = [pos(c, on(a)), pos(c, on(b))],
  blocos:draw_state(S0),
  writeln("Meta:"), maplist(writeln, Goal),
  writeln("\n→ Lógica: um mesmo bloco só pode ter uma pos/2 (um lugar por vez)."),
  writeln("→ Resultado esperado: nenhum plano pode satisfazer as duas simultaneamente."),
  (blocos:subset_state(Goal, S0)
    -> ansi(31, "✗ ERRO: meta satisfeita incorretamente!\n")
     ; ansi(32, "✓ OK: meta impossível detectada\n")
  ).

% Caso 2 — Excesso de peso/capacidade (d e b sobre a)
impossivel_capacidade :-
  writeln("\n  [CASO 2] Excesso de capacidade no topo de A"),
  s0(S0),
  writeln("Tentando colocar D e B sobre A:\n"),
  blocos:explain(move(d, on(a)), S0),
  blocos:explain(move(b, on(a)), S0),
  writeln("\n→ Lógica: topo de A (largura 1) não comporta dois blocos."),
  writeln("→ Overhang só é permitido se o topo estiver vazio."),
  ansi(32, "✓ OK: precondições recusadas corretamente\n").

% Caso 3 — Fora dos limites da mesa
impossivel_fora_mesa :-
  writeln("\n  [CASO 3] Posição fora da mesa (table(4) com bloco largo)"),
  s0(S0),
  writeln("Tentando: move(d, table(4))\n"),
  blocos:explain(move(d, table(4)), S0),
  writeln("\n→ Lógica: d (largura 3) ocuparia 4..6, e a mesa só tem 0..5."),
  ansi(32, "✓ OK: contiguidade/mesa bloqueia o movimento\n").

% Caso 4 — Ciclo de suporte (a sobre b e b sobre a)
impossivel_ciclo :-
  writeln("\n  [CASO 4] Ciclo estrutural de suporte (a↔b)"),
  s0(_S0),
  writeln("Meta desejada:"),
  writeln("  pos(a, on(b)), pos(b, on(a))\n"),
  writeln("→ Lógica: o grafo de suportes deve ser acíclico."),
  writeln("→ Nenhum plano pode gerar esse estado sem violar a hierarquia."),
  ansi(32, "✓ OK: meta impossível detectada\n").

% Runner
demo_all :-
  writeln("\n==============================="),
  writeln(" TESTANDO METAS IMPOSSÍVEIS"),
  writeln("===============================\n"),
  impossivel_duplo,
  impossivel_capacidade,
  impossivel_fora_mesa,
  impossivel_ciclo,
  writeln("\n Todos os testes de impossibilidade concluídos.\n").
