% situacao2_s5.pl — Situação 2: S0 → S5 (plano manual)
:- module(situacao2_s5, [s0/1, s5/1, demo/0]).
:- use_module(blocos).

/*
 S0 (figura):
 - c (2x1) na mesa em 0..1  => table(0)
 - a (1x1) sobre c
 - b (1x1) sobre c
 - d (3x1) na mesa em 3..5  => table(3)
*/
s0([
  pos(c, table(0)),
  pos(a, on(c)),
  pos(b, on(c)),
  pos(d, table(3))
]).

/*
 S5 (figura):
 - d base em 3..5
 - c (2x1) no topo de d, alinhado à direita => on_at(d,4)
 - a e b sobre c (packing: a fica à esquerda, b à direita)
*/
s5([
  pos(d, table(3)),
  pos(c, on_at(d, 4)),
  pos(a, on(c)),
  pos(b, on(c))
]).

/*
 Plano manual (6 passos):

 1) mover b para d  (liberar parcialmente c)
 2) mover a para a mesa no slot 2 (único livre)
 3) empilhar b sobre a (assim d fica com topo vazio e c está livre)
 4) mover c para d com posição explícita à direita (on_at(d,4))
 5) mover a para cima de c
 6) mover b para cima de c

 Resultado: d base; c à direita de d; a/b sobre c.
*/
plano_s0_s5([
  move(b, table(2)),
  move(a, on(b)),
  move(c, on_at(d, 4)),
  move(a, on(c)),
  move(b, on(c))
]).

demo :-
  s0(S0),
  s5(Goal),
  plano_s0_s5(P),

  writeln("== Situacao 2: S0 -> S5 =="),
  run_ascii(S0, P),                 % animação ASCII passo a passo

  aplica_plano(P, S0, SF),
  ( subset_state(Goal, SF)
  -> writeln("OK: S5 atingido.")
  ;  writeln("Falhou: S5 nao atingido."), fail
  ).

% opcional: autoexecutar este demo quando carregar o arquivo
:- initialization(demo, main).
