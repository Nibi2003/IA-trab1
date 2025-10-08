% =========================================================
% Torre de Hanói — Planejamento em Prolog (IDDFS minimo)
% Estado = state(A, B, C), onde A/B/C são pilhas (listas)
%   Convenção: cabeça da lista é o TOPO da pilha
%   Discos numerados 1..N (1 = MENOR, N = MAIOR)
%   Um estado legal tem pilhas com discos em ordem estritamente crescente
%   (ex.: [1,2,3] significa topo=1 ... base=3)
%
% Exemplo (N=3):
%   Inicial: state([1,2,3], [], [])
%   Meta:    state([], [], [1,2,3])
%
% Plano = lista de movimentos move(From, To) com From/To ∈ {a,b,c}
% =========================================================

:- module(hanoi_planner, [
    hanoi_plan/2,         % hanoi_plan(N, Plan)  -> encontra plano minimo
    hanoi_initial/2,      % hanoi_initial(N, S0)
    hanoi_goal/2,         % hanoi_goal(N, GoalState)
    simulate/3,           % simulate(State0, Plan, StateF)
    pprint_state/1,       % pretty print de estado
    pprint_plan/1         % pretty print de plano
]).

% ------------ Estado inicial e meta ------------

hanoi_initial(N, state(A, [], [])) :-
    numlist(1, N, A).        % A = [1,2,...,N], 1 é o menor (topo)

hanoi_goal(N, state([], [], C)) :-
    numlist(1, N, C).

% ------------ Gerador de movimentos legais ------------

% move_legal(+State, -Move, -NextState)
% Move = move(From, To) onde From/To ∈ {a,b,c}
move_legal(state(A,B,C), move(a,b), state(A2,B2,C)) :- pop_push(A,B,A2,B2).
move_legal(state(A,B,C), move(a,c), state(A2,B,C2)) :- pop_push(A,C,A2,C2).
move_legal(state(A,B,C), move(b,a), state(A2,B2,C)) :- pop_push(B,A,B2,A2).
move_legal(state(A,B,C), move(b,c), state(A,B2,C2)) :- pop_push(B,C,B2,C2).
move_legal(state(A,B,C), move(c,a), state(A2,B,C2)) :- pop_push(C,A,C2,A2).
move_legal(state(A,B,C), move(c,b), state(A,B2,C2)) :- pop_push(C,B,C2,B2).

% pop_push(+FromPile, +ToPile, -FromPile2, -ToPile2)
% Regra: só move o TOPO de From -> To se To estiver vazio ou com topo MAIOR
pop_push([D|RestFrom], To, RestFrom, [D|To]) :-
    ( To = [] -> true
    ; To = [Top|_], Top > D ).

% ------------ Busca: IDDFS para plano minimo ------------

hanoi_plan(N, Plan) :-
    hanoi_initial(N, S0),
    hanoi_goal(N, Goal),
    iddfs(S0, Goal, Plan).

% Aprofundamento iterativo: tenta profundidade 0,1,2,...
iddfs(S0, Goal, Plan) :-
    between(0, 10_000, D),                    % limite grande; para N moderado, converge rápido
    dls(S0, Goal, D, [], Plan), !.

% DLS (Depth-Limited Search)
% dls(+State, +Goal, +Depth, +Visited, -Plan)
dls(State, Goal, _Depth, _Visited, []) :-
    State = Goal, !.

dls(State, Goal, Depth, Vis, [Move|Rest]) :-
    Depth > 0,
    move_legal(State, Move, Next),
    \+ member(Next, Vis),                      % evita laço por estado repetido
    D1 is Depth - 1,
    dls(Next, Goal, D1, [State|Vis], Rest).

% ------------ Simulação e utilitários ------------

simulate(State, [], State).
simulate(State, [M|Ms], Final) :-
    move_legal(State, M, Next),
    simulate(Next, Ms, Final).

pprint_state(state(A,B,C)) :-
    format("A: ~w~nB: ~w~nC: ~w~n", [A,B,C]).

pprint_plan([]) :- writeln("(plano vazio)").
pprint_plan([move(F,T)|Rest]) :-
    format("mover topo de ~w -> ~w~n", [F,T]),
    pprint_plan(Rest).


% ================== Impressão passo a passo ==================

% 1) imprime o plano numerado
print_plan_numbered(Plan) :-
    length(Plan, L),
    format("Plano (~d movimentos):~n", [L]),
    forall(nth1(I, Plan, move(F,T)),
           format("~d. mover topo de ~w -> ~w~n", [I, F, T])).

% 2) executa e imprime cada passo com o estado resultante
show_steps(State0, Plan) :-
    writeln("Estado inicial:"),
    pprint_state(State0),
    show_steps_(1, State0, Plan),
    writeln("fim.").

show_steps_(_, State, []) :- !, pprint_state(State).
show_steps_(K, State, [move(F,T)|Rest]) :-
    move_legal(State, move(F,T), Next),
    format("~d) acao: ~w -> ~w~n", [K, F, T]),
    pprint_state(Next),
    K1 is K + 1,
    show_steps_(K1, Next, Rest).

% 3) atalho: planeja, imprime plano e mostra execucao (tudo em 1 comando)
run_hanoi(N) :-
    hanoi_initial(N, S0),
    hanoi_plan(N, Plan),
    print_plan_numbered(Plan),
    writeln("Execucao:"),
    show_steps(S0, Plan),
    !.  % corta para nao procurar "mais solucoes"

% 4) versao que salva a saida em arquivo (para o relatorio)
run_hanoi_to_file(N, File) :-
    setup_call_cleanup(
        open(File, write, Out),
        (   current_output(Old),
            set_output(Out),
            run_hanoi(N),
            set_output(Old)
        ),
        close(Out)
    ),
    format('OK. Saida salva em "~w".~n', [File]).
