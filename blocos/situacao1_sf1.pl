% situacao1.pl — Situação 1: S0, SF1 e plano S0->SF1
:- module(situacao1_sf1, [s0/1, sf1/1, demo/0]).
:- use_module(blocos).

/*
 Interpretação do exemplo (com apoio mltiplo):
 - c (2x1) em 0..1 => table(0)
 - a (1x1) em 3    => table(3)
 - b (1x1) em 5    => table(5)
 - d (3x1) apoiado em a e b => on([a,b])
*/

s0([
  pos(c, table(0)),     % c cobre 0..1
  pos(a, table(3)),     % a cobre 3
  pos(b, table(5)),     % b cobre 5
  pos(d, on([a,b]))     % d apoiado em a e b
]).

/*
 SF1 (da imagem): d vira base; a e b sobre d; c apoiado em a e b.
*/
sf1([
  pos(d, table(3)),     % d base (3 slots a partir de 3 => 3,4,5)
  pos(a, on(d)),
  pos(b, on(d)),
  pos(c, on([a,b]))
]).

/*
 Plano manual S0 -> SF1
 Passos:
 1) descer d para a mesa em 3 (ele esta clear, e tem base [3..5] livre porque a está em 3 e b em 5,
    mas o motor lógico aceita pois "sair de cima" libera os suportes e coloca d na mesa)
 2) colocar a sobre d
 3) colocar b sobre d
 4) colocar c apoiado em a e b
*/
plano_s0_sf1([
  move(d, on(c)),    
  move(a, on(b)),     
  move(d, table(2)),  
  move(a, on(c)),    
  move(b, on(c)),     
  move(d, table(3)),
  move(a, on_at(d, 4)),
  move(b, on_at(d, 5)),
  move(c, on([a,b]))
]).

demo :-
  s0(S0),
  plano_s0_sf1(P),
  writeln("== S0 -> SF1 =="),
  run_ascii(S0, P),                  % desenha cada passo
  aplica_plano(P, S0, SF),
  sf1(G),
  ( subset_state(G, SF) ->
      writeln("OK: SF1 atingido.")
    ; writeln("Falhou: SF1 nao atingido."), fail
  ).


:- initialization(demo, main).
