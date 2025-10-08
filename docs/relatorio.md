# Relatório Técnico — Implementação do Mundo de Blocos com Tamanhos Variáveis

**Disciplina:** Fundamentos de Inteligência Artificial  
**Professor:** Edjard Mota  
**Aluna:** Beatriz Aguiar  
**Arquivo:** `blocos.pl`  
**Tema:** Extensão do modelo STRIPS para o Mundo dos Blocos com restrições espaciais e tamanhos heterogêneos.

---

##  1. Introdução

O módulo `blocos.pl` representa uma **implementação completa e estendida do problema clássico do mundo dos blocos**, originalmente modelado no formalismo STRIPS (*Stanford Research Institute Problem Solver*).  
A proposta foi evoluir de uma representação **puramente relacional e simbólica** para um sistema que incorpora **aspectos físicos e geométricos**, como largura, espaço contíguo e estabilidade.

Essa versão é inspirada no relatório *“Estendendo a estrutura de planejamento STRIPS para um mundo de blocos com tamanhos heterogêneos e restrições espaciais”* (Mota, 2025), e foi desenvolvida com o auxílio de um chatbot para detalhamento conceitual, depuração e validação do raciocínio lógico.

---

##  2. Estrutura Geral do Módulo

O código foi organizado em **camadas conceituais**, seguindo princípios de clareza e modularidade:

| Seção | Responsabilidade |
|-------|------------------|
| **Configuração Estática** | Define propriedades fixas (tamanho dos blocos, slots da mesa). |
| **Predicados Auxiliares** | Calculam ocupação, topos livres, coordenadas e apoios múltiplos. |
| **Pré-condições (`preconds/2`)** | Valida ações com base em leis físicas (estabilidade e espaço). |
| **Efeitos (`adds/3`, `dels/3`)** | Define as consequências das ações. |
| **Aplicadores (`aplica/3`)** | Atualiza o estado do mundo após cada ação. |
| **Visualização ASCII** | Exibe graficamente o mundo dos blocos. |

---

##  3. Fundamentos Teóricos

### 3.1. Limitações do STRIPS Clássico

No STRIPS original, o estado é definido apenas por predicados como `on(a,b)` e `clear(b)`.  
Essa abordagem ignora dimensões físicas e impede o raciocínio espacial, permitindo, por exemplo, empilhar blocos maiores sobre menores.

### 3.2. Nova Base de Conhecimento

O modelo proposto introduz dois conceitos fundamentais:

1. **Tamanho dos blocos (atributos físicos estáticos):**
   ```prolog
   size(a,1). size(b,1). size(c,2). size(d,3).
   ```

2. **Mesa discretizada:**
   ```prolog
   table_width(6).
   table_slot(S) :- integer(S), S >= 0, table_width(W), S < W.
   ```

Esses elementos permitem um **raciocínio físico realista**, transformando o espaço em um plano linear de coordenadas discretas.

---

##  4. Representação de Estado Unificada

O predicado `pos(Block, Support)` substitui os antigos `on/2` e `on_table/2`.  
Ele unifica posição e apoio, podendo representar:

| Tipo de posição | Exemplo | Significado |
|-----------------|----------|-------------|
| `pos(a, table(3))` | a ocupa os slots 3..(3+W-1) | posição absoluta |
| `pos(b, on(a))` | b está sobre a base de a | empilhamento simples |
| `pos(c, on([a,b]))` | c está apoiado sobre múltiplos blocos | apoio múltiplo |

Essa estrutura reduz ambiguidades e reflete a geometria real do cenário.

---

##  5. Conhecimento Derivado

Em vez de armazenar informações redundantes (como quais slots estão livres), o código **deduz dinamicamente** propriedades espaciais a partir de `pos/2`.  
Principais predicados auxiliares:

```prolog
clear_of(B, State) :- \+ on_top_of(B, State, _).
busy_slots(State, Slots) :- ...
slot_free(S, State) :- ...
current_supports(B, State, Sups) :- ...
top_surface_free(T, State) :- ...
```

Esses predicados formam uma “camada cognitiva” que permite que o planejador raciocine sobre o mundo sem inflar a base de estados.

---

##  6. Pré-condições (`preconds/2`)

As **pré-condições de ação** foram redefinidas para incorporar lógica física.  
Elas substituem o antigo `can/2` do STRIPS clássico.

### 6.1. Mover bloco para a mesa

```prolog
preconds(move(B, table(X)), State) :-
  block(B), clear_of(B, State),
  size(B, W),
  contiguous_ok_for_move_to_table(B, X, W, State).
```

Regras aplicadas:
- O bloco deve estar livre (`clear_of`).
- Deve haver espaço contíguo na mesa suficiente.
- A posição final deve estar dentro dos limites da mesa.

### 6.2. Mover bloco sobre outro bloco

```prolog
preconds(move(B, on(T)), State) :-
  block(B), clear_of(B, State),
  supports_ok_single_mixed(B, T, State).
```

- Permite empilhar blocos **somente se houver estabilidade**:
  - Se `size(B) <= size(T)`: empilhamento permitido.
  - Se `size(B) > size(T)`: só é permitido se `T` estiver vazio (caso de *overhang*).

---

##  7. Aplicação de Ações

A transição de estados segue a semântica STRIPS:

```prolog
aplica(Action, State, NewState) :-
  preconds(Action, State),
  adds(Action, State, Adds),
  dels(Action, State, Dels),
  subtract(State, Dels, Tmp),
  append(Adds, Tmp, Tmp2),
  sort(Tmp2, NewState).
```

- `adds/3` insere novos fatos (`pos(B, Dest)`).
- `dels/3` remove os antigos e libera o topo do suporte anterior.

Essa estrutura assegura **consistência causal** e atualização automática de “limpeza” (`clear`).

---

##  8. Visualização ASCII

Uma das inovações mais úteis é a **renderização visual em ASCII**, que traduz a lógica em uma representação geométrica:

```
 2 |   |   | C | C |   |   |
 1 |   | B | B |   |   |   |
 0 | A | A |   |   |   |   |
    +---+---+---+---+---+---+
     0   1   2   3   4   5
```

Cada célula representa um slot da mesa, e a altura é calculada com o predicado `altura/3`.  
Isso permite **verificar empiricamente** a coerência espacial de cada estado do plano.

---

##  9. Depuração Explicativa

O predicado `explain/2` foi desenvolvido para **diagnosticar as razões pelas quais uma ação é ou não válida**:

```prolog
explain(move(B, table(X)), State) :-
  (block(B) -> writeln("✓ block(B)") ; writeln("✗ block(B)")),
  (clear_of(B,State) -> writeln("✓ clear_of(B)") ; writeln("✗ clear_of(B)")),
  (contiguous_ok_for_move_to_table(B,X,W,State) ->
      writeln("✓ contiguidade/mesa") ; writeln("✗ contiguidade/mesa")).
```

Essa funcionalidade implementa uma forma simples de **IA explicável (XAI)** no domínio lógico.

---

##  10. Relação com o Modelo Teórico

| Conceito teórico (Mota, 2025) | Implementação prática |
|--------------------------------|------------------------|
| `size(Block, Width)` | Define largura física dos blocos. |
| `table_slot/1`, `table_width/1` | Criação da malha espacial. |
| `pos(Block, Support)` | Representa posição e apoio de forma unificada. |
| `clear_of/2` | Verifica acessibilidade de blocos. |
| `supports_ok_single_mixed/3` | Garante estabilidade física. |
| `adds/3` e `dels/3` | Aplicam as consequências lógicas e físicas das ações. |
| `run_ascii/2` | Visualiza o estado final em formato gráfico. |

O código, portanto, é uma **materialização direta** do modelo conceitual descrito por Edjard Mota, servindo como **validação prática da teoria**.

---

##  11. Cenário de Teste: “Situação 3”

### Estado Inicial
```prolog
S0 = [
  pos(d, table(0)),
  pos(b, on(d)),
  pos(a, on(b)),
  pos(c, on(a))
].
```

### Estado Final Desejado
```prolog
Goal = [
  pos(b, table(2)),
  pos(a, on(b)),
  pos(c, on(a)),
  pos(d, on(c))
].
```

O planejador, ao aplicar as regras de `preconds/2` e `aplica/3`, encontra uma sequência de ações válidas, rejeitando movimentos fisicamente impossíveis como `move(d, on(a))`.

---

