% situacao3_s7.pl — Situação 3: S0 -> S7
:- module(situacao3_s7, [s0/1, s7/1, demo/0]).
:- use_module(blocos).

/*
 S0 (igual ao slide base):
   - c na mesa em 0..1
   - a na mesa em 3
   - b na mesa em 5
   - d apoiado em [a,b]
*/
s0([
  pos(c, table(0)),
  pos(a, table(3)),
  pos(b, table(5)),
  pos(d, on([a,b]))
]).

/*
 S7 desejado:
   - d base na mesa em 3..5
   - c permanece em 0..1
   - a e b sobre c (ordem não importa; packing cuida)
*/
s7([
  pos(d, table(3)),
  pos(c, table(0)),
  pos(a, on(c)),
  pos(b, on(c))
]).

/*
 Plano S0 -> S7 (3 passos):
 1) descer d para a mesa em 3..5
    (nosso domínio permite ocupar temporariamente os slots dos suportes atuais)
 2) mover a para cima de c
 3) mover b para cima de c
*/
plano_s0_s7([
  move(d, on(c)),
  move(a, on(b)),
  move(d, table(2)),
  move(a, on(c)),
  move(b, on(c)),
  move(d, table(3))

]).

demo :-
  s0(S0),
  s7(Goal),
  plano_s0_s7(P),

  writeln("== Situacao 3: S0 -> S7 =="),
  run_ascii(S0, P),

  aplica_plano(P, S0, SF),
  ( subset_state(Goal, SF)
  -> writeln("OK: S7 atingido.")
  ;  writeln("Falhou: S7 nao atingido."), fail
  ).

% se quiser autoexecutar ao carregar o arquivo, descomente:
:- initialization(demo, main).
