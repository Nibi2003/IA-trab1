% ============================================================
% blocos.pl — Motor do Mundo de Blocos (larguras, mesa 0..5,
%             apoio mltiplo, topo livre e visualização ASCII)
% ============================================================

:- module(blocos, [
  % domínio
  size/2, block/1, table_width/1, table_slot/1,

  % consulta de estado / metas
  pos_of/3, subset_state/2,

  % aplicar ações
  aplica/3, aplica_plano/3,

  % prints
  print_plan_numbered/1, show_steps/2, run/2, run_ascii/2
]).

:- use_module(library(lists)).

% ----------------- CONFIG ESTÁTICA -----------------

% Larguras dos blocos (ajuste se quiser)
size(a,1).  size(b,1).  size(c,2).  size(d,3).
block(a). block(b). block(c). block(d).

% Mesa: slots 0..5
table_width(6).
table_slot(S) :- integer(S), S>=0, table_width(W), S < W.

% ----------------- HELPERS DE ESTADO -----------------

% pos_of(B, State, Pos)  Pos = table(X) | on(T) | on([T1,..])
pos_of(B, State, Pos) :- member(pos(B,Pos), State).

% alguém está em cima de T? (T pode estar dentro de uma lista de suportes)
on_top_of(T, State, Upper) :-
  member(pos(Upper, on(SUP)), State),
  ( is_list(SUP) -> member(T, SUP) ; SUP = T ).
on_top_of(T, State, Upper) :-
  member(pos(Upper, on_at(T, _X0)), State).


% clear_of(B, State): ninguém em cima de B
clear_of(B, State) :- \+ on_top_of(B, State, _).

% slots ocupados na mesa por quem está NA mesa
busy_slots(State, Slots) :-
  findall(S, (
    member(pos(B, table(X)), State),
    size(B, W), X1 is X+W-1,
    between(X, X1, S)
  ), L),
  sort(L, Slots).

slot_free(S, State) :- table_slot(S), busy_slots(State, L), \+ member(S, L).

% lista de suportes ATUAIS de um bloco ([], [T], [T1,..])
current_supports(B, State, Sups) :-
  ( pos_of(B, State, on(T)) ->
      ( is_list(T) -> Sups=T ; Sups=[T] )
  ; Sups=[]
  ).

% Quem ocupa um slot na mesa?
slot_occupied_by(S, State, Who) :-
  member(pos(Who, table(X0)), State),
  size(Who, Ww), X1 is X0+Ww-1,
  between(X0, X1, S).

% slots atuais do próprio bloco B na mesa (se já estiver na mesa)
self_table_slots(B, State, Slots) :-
  ( pos_of(B, State, table(X0)) ->
      size(B, Wb),
      X1 is X0 + Wb - 1,
      findall(S, between(X0, X1, S), Slots)
  ; Slots = []
  ).

% Destino [X..X+W-1] é válido se:
%  - todos os slots da faixa estão LIVRES
%  - OU (apenas no caso de deslizamento) pertencem aos slots que o próprio B ocupa hoje
%  (Não permitimos mais "ocupar slots dos suportes".)
contiguous_ok_for_move_to_table(B, X, W, State) :-
  X1 is X + W - 1,
  table_width(TW), X1 < TW,
  self_table_slots(B, State, Self),
  forall(between(X, X1, S),
    ( slot_free(S, State)
    ; member(S, Self)  % permite deslizamento sobre os próprios slots
    )).


% ----------------- PRÉ-CONDIÇÕES -----------------
% Ação: move(B, Dest)  Dest = table(X) | on(T) | on([T1,..])

% colocar na mesa
preconds(move(B, table(X)), State) :-
  block(B), clear_of(B, State),
  size(B, W),
  contiguous_ok_for_move_to_table(B, X, W, State).

% empilhar (suporte único OU mltiplo)
% - alvo único: regra "mista" (capacidade OU overhang solitário)
% - mltiplo: soma das larguras dos suportes >= largura de B + topo livre em cada suporte

% colocar em posição explícita no topo de um único suporte:
% - topo do alvo deve estar vazio (nenhum bloco sobre T)
% - B deve caber dentro da largura de T (sem overhang em on_at/2)
% - X0 dentro da faixa [XT .. XT+Wt-Wb]
preconds(move(B, on_at(T, X0)), State) :-
  block(B), block(T), clear_of(B, State),
  used_width_on_top(T, State, UsedTop), UsedTop =:= 0,  % topo vazio
  size(B, Wb), size(T, Wt), Wb =< Wt,
  esquerda(T, State, XT),
  X0 >= XT, X1 is X0 + Wb - 1, X1 =< XT + Wt - 1.

preconds(move(B, on(T)), State) :-
  block(B), clear_of(B, State),
  (   is_list(T)
  ->  supports_ok(B, T),
      forall(member(Alvo, T), top_surface_free(Alvo, State))
  ;   supports_ok_single_mixed(B, T, State)
  ).


% largura já usada por blocos apoiados diretamente sobre T
used_width_on_top(T, State, Used) :-
  findall(Wb,
    ( member(pos(Bx, on(T)), State),
      size(Bx, Wb)
    ), Ws),
  ( Ws = [] -> Used = 0 ; sum_list(Ws, Used) ).


% alvo único: regra "mista"
% - se cabe (Wb =< Wt): respeita capacidade lateral (pode ter vários)
% - se NÃO cabe (Wb > Wt): permite overhang somente se não houver ninguém sobre T
supports_ok_single_mixed(B, T, State) :-
  block(T),
  size(B, Wb),
  size(T, Wt),
  (   Wb =< Wt
  ->  used_width_on_top(T, State, Used),
      Free is Wt - Used,
      Free >= Wb
  ;   % overhang (maior que o alvo): só se estiver sozinho no topo
      used_width_on_top(T, State, UsedTop),
      UsedTop =:= 0
  ).


supports_ok(B, TList) :-
  is_list(TList),
  forall(member(T,TList), block(T)),
  size(B, Wb),
  findall(Wt, (member(T,TList), size(T,Wt)), Ws),
  sum_list(Ws, Base), Base >= Wb.

% ----------------- EFEITOS (adds / dels) -----------------

adds(move(B, table(X)), _State, [pos(B, table(X))]).
adds(move(B, on(T)),   _State, [pos(B, on(T))]).
adds(move(B, on_at(T, X0)), _State, [pos(B, on_at(T, X0))]).

dels(move(B, _), State, Dels) :-
  pos_of(B, State, OldPos),
  ( ( OldPos = on(OldT)
    ; OldPos = on_at(OldT, _)
    ) ->
      ( is_list(OldT) -> OldSup=OldT ; OldSup=[OldT] ),
      findall(clear(S), member(S, OldSup), Frees),
      Dels = [pos(B, OldPos) | Frees]
  ; OldPos = table(_) ->
      Dels = [pos(B, OldPos)]
  ).

% ----------------- APLICAÇÃO -----------------

aplica(Action, State, NewState) :-
  preconds(Action, State),
  adds(Action, State, Adds),
  dels(Action, State, Dels),
  subtract(State, Dels, Tmp),
  append(Adds, Tmp, Tmp2),
  sort(Tmp2, NewState).

aplica_plano([], S, S).
aplica_plano([A|R], S0, SF) :- aplica(A, S0, S1), aplica_plano(R, S1, SF).

% ----------------- META (subset) -----------------

% normaliza um termo pos/2 para comparação com metas:
% - on_at(T, _) é tratado como on(T)
% - on(List) tem a lista ordenada (comparação como conjunto)
normalize_pos(pos(B, table(X)), pos(B, table(X))).
normalize_pos(pos(B, on(T)), pos(B, on(NT))) :-
  ( is_list(T) ->
      sort(T, NT)
  ;   NT = T
  ).
normalize_pos(pos(B, on_at(T, _)), pos(B, on(T))).  % on_at conta como on/1

% "casa" meta com fato do estado, após normalização
matches_goal(G, SFact) :-
  normalize_pos(G, NG),
  normalize_pos(SFact, NS),
  % se a meta é on(T) e o estado é on(T) (com listas normalizadas), bate
  ( NG = NS
  % também aceitamos meta on([a,b]) contra estado on_at([a,b], _) se um dia estendermos isso
  ).

subset_state([], _).
subset_state([G|R], S) :-
  % ou o fato/meta está exatamente no estado
  member(G, S)
  ; % ou existe um fato equivalente sob normalização
    ( member(SF, S), matches_goal(G, SF) ),
  subset_state(R, S).


% ----------------- PRINT SIMPLES -----------------
print_plan_numbered(Plan) :-
  length(Plan, L),
  format("Plano (~d passos):~n", [L]),
  forall(nth1(I, Plan, A), (format("~d. ", [I]), writeln(A))).

show_steps(S0, Plan) :-
  writeln("Estado inicial:"), writeln(S0), nl,
  show_(1, S0, Plan), nl.
show_(_, S, []) :- writeln("Estado final:"), writeln(S).
show_(K, S, [A|R]) :-
  format("~d) ~w~n", [K,A]),
  aplica(A, S, S1),
  writeln(S1), nl,
  K1 is K+1, show_(K1, S1, R).

run(S0, Plan) :- print_plan_numbered(Plan), show_steps(S0, Plan).

% ================== VISUAL ASCII ==================

% altura: 0 na mesa; senão 1 + max(alturas dos suportes)
altura(B, State, 0) :- pos_of(B, State, table(_)), !.
altura(B, State, H) :-
  pos_of(B, State, on(T)), !,
  ( is_list(T)
  -> findall(Hs, (member(S,T), altura(S,State,Hs)), L), max_list(L, HM)
  ;  altura(T, State, HM)
  ),
  H is HM + 1.

% *** NOVO: altura quando a posição é on_at(T, X0) ***
altura(B, State, H) :-
  pos_of(B, State, on_at(T, _X0)), !,
  altura(T, State, HT),
  H is HT + 1.

% coluna esquerda do bloco
esquerda(B, State, X) :-
  pos_of(B, State, table(X)), !.


% coluna esquerda quando posição explícita foi escolhida
esquerda(B, State, X) :-
  pos_of(B, State, on_at(T, X0)), !,
  % se o alvo moveu, você continua colado em X0 absoluto na mesa (como combinamos)
  X = X0.


% coluna esquerda do bloco
esquerda(B, State, X) :-
  pos_of(B, State, on(T)), !,
  ( is_list(T)
  ->  % apoio mltiplo: segue o mnimo das esquerdas dos suportes
      findall(Xs, (member(S,T), esquerda(S,State,Xs)), L), min_list(L, X)
  ;   % alvo único: usa empacotamento lateral no topo
      packed_left_edge(B, State, X)
  ).


% ---------- Packing lateral no topo de um único suporte ----------

% lista de blocos apoiados DIRETAMENTE em T (alvo único)
blocks_on_single_target(T, State, BsSorted) :-
  findall(Bx, member(pos(Bx, on(T)), State), Bs0),
  sort(Bs0, BsSorted).   % ordem determinística (alfabética)

% constrói pares pair(B, X0) empacotando da esquerda para a direita
build_single_top_packing(T, State, Pairs) :-
  esquerda(T, State, XT),
  size(T, Wt),
  blocks_on_single_target(T, State, Bs),
  pack_loop(Bs, XT, XT, Wt, State, [], RevPairs),
  reverse(RevPairs, Pairs).

% pack_loop(+Bs, +XT, +Pos, +Wt, +State, +Acc, -Pairs)
% Pos é a próxima coluna livre; cabe se Pos+Wb-1 =< XT+Wt-1
pack_loop([], _XT, _Pos, _Wt, _State, Acc, Acc).
pack_loop([B|Rest], XT, Pos, Wt, State, Acc, Pairs) :-
  size(B, Wb),
  Max is XT + Wt - 1,
  X1 is Pos + Wb - 1,
  X1 =< Max,                          % capacidade já foi checada na precondição
  Acc1 = [pair(B, Pos)|Acc],
  Pos2 is Pos + Wb,
  pack_loop(Rest, XT, Pos2, Wt, State, Acc1, Pairs).

% esquerda "empacotada" para blocos sobre alvo único (com suporte a overhang)
packed_left_edge(B, State, X0) :-
  pos_of(B, State, on(T)),
  \+ is_list(T), !,
  size(B, Wb),
  size(T, Wt),
  esquerda(T, State, XT),
  ( Wb =< Wt ->
      % Caso NORMAL: cabe no topo -> usa packing (a,b lado a lado)
      build_single_top_packing(T, State, Pairs),
      ( member(pair(B, X0), Pairs)
      -> true
      ;  % fallback: se por algum motivo o par não está em Pairs, alinha à esquerda do suporte
         X0 = XT
      )
  ; % Caso OVERHANG: bloco maior que o suporte -> alinhar à ESQUERDA do suporte
    X0 = XT
  ).


% células ocupadas (altura, slot, bloco)
cells(State, Cells) :-
  findall(cell(H,S,B),
    ( member(pos(B,_), State),
      altura(B, State, H),
      esquerda(B, State, X0),
      size(B, W), X1 is X0+W-1,
      between(X0, X1, S)
    ), L),
  sort(L, Cells).

print_block(B) :- atom_chars(B,[C]), format(" ~w ", [C]).

draw_state(State) :-
  cells(State, Cells),
  findall(H, member(cell(H,_,_), Cells), HL),
  ( HL = [] -> MaxH = 0 ; max_list(HL, MaxH) ),
  table_width(W), W1 is W - 1,
  forall((between(0, MaxH, I), R is MaxH - I),
    ( format("~|~` t~d~2+ |", [R]),
      forall(between(0, W1, S),
        ( ( member(cell(R,S,B), Cells) -> print_block(B) ; write('   ') ),
          ( S =:= W1 -> true ; write('|') )
        )),
      nl
    )),
  write("   "), forall(between(0, W1, _), write("+---")), nl,
  write("  "), forall(between(0, W1, S), format(" ~d  ", [S])), nl, nl.

show_steps_ascii(S0, Plan) :-
  writeln("Estado inicial:"), draw_state(S0),
  show_steps_ascii_(1, S0, Plan),
  writeln("fim.").

show_steps_ascii_(_, S, []) :- writeln("Estado final:"), draw_state(S), !.
show_steps_ascii_(K, S, [A|R]) :-
  format("~d) ~w~n", [K,A]),
  aplica(A, S, S1),
  draw_state(S1),
  K1 is K+1, show_steps_ascii_(K1, S1, R).

run_ascii(S0, Plan) :- print_plan_numbered(Plan), show_steps_ascii(S0, Plan).

% ----------------- TOPO LIVRE (checagem geométrica) -----------------

% faixa horizontal do bloco (X0..X1)
faixa_horizontal(B, State, X0, X1) :-
  esquerda(B, State, X0),
  size(B, W), X1 is X0 + W - 1.

% altura do "teto" do bloco (um nível acima)
altura_teto(B, State, HT) :-
  altura(B, State, H), HT is H + 1.

% existe algum bloco ocupando (em H >= HT) algum slot na faixa de T?
covered_top(T, State) :-
  faixa_horizontal(T, State, X0, X1),
  altura_teto(T, State, HT),
  cells(State, Cells),
  member(cell(H,S,_Other), Cells),
  H >= HT,
  S >= X0, S =< X1.

% topo livre se NÃO há ocupação acima na mesma faixa horizontal
top_surface_free(T, State) :-
  \+ covered_top(T, State).


% ========== DEBUG DE PRÉ-CONDICOES ==========

explain(Action, State) :-
  ( Action = move(B, table(X)) ->
      format("Checando move(~w, table(~w))~n", [B,X]),
      (block(B) -> writeln("  ✓ block(B)") ; writeln("  ✗ block(B)")),
      (clear_of(B,State) -> writeln("  ✓ clear_of(B)") ; writeln("  ✗ clear_of(B)")),
      (size(B,W) -> format("  ✓ size(B)=~w~n",[W]) ; writeln("  ✗ size(B)")),
      (contiguous_ok_for_move_to_table(B,X,W,State) -> writeln("  ✓ contiguidade/mesa (com suportes atuais)") ; writeln("  ✗ contiguidade/mesa")),
      ! 
  ; Action = move(B, on(T)) ->
      format("Checando move(~w, on(~w))~n", [B,T]),
      (block(B) -> writeln("  ✓ block(B)") ; writeln("  ✗ block(B)")),
      (clear_of(B,State) -> writeln("  ✓ clear_of(B)") ; writeln("  ✗ clear_of(B)")),
      ( is_list(T) ->
          (supports_ok(B,T) -> writeln("  ✓ supports_ok(list)") ; writeln("  ✗ supports_ok(list)")),
          (forall(member(Alvo,T), top_surface_free(Alvo,State)) -> writeln("  ✓ topo livre em todos os suportes") ; writeln("  ✗ topo livre (algum suporte coberto)"))
        ;
          (supports_ok_single_mixed(B,T,State) -> writeln("  ✓ supports_ok_single_mixed") ; writeln("  ✗ supports_ok_single_mixed")),
          (top_surface_free(T,State) -> writeln("  ✓ topo livre de T") ; writeln("  ✗ topo livre de T"))
        ),
      !
  ; writeln("Ação não reconhecida para debug.")
  ).


