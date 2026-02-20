# MeTTa Concepts and Tutorial Guide

Key concepts synthesized from the official tutorials at [metta-lang.dev](https://metta-lang.dev/docs/learn/learn.html).

---

## 1. Atoms, Spaces, and Programs

**Atomspace** is the knowledge database. Every MeTTa program lives inside a Space. `&self` references the current program space.

**A MeTTa program** is a sequence of atoms. Atoms without `!` are added to the space. Atoms preceded by `!` are evaluated immediately:

```metta
Hello                ; added to space as a Symbol
(Hello World)        ; added to space as an Expression
! (+ 1 2)           ; evaluated immediately → 3
! (Hi there)        ; evaluated → (Hi there) (no rule to reduce)
```

**Comments** start with `;`.

---

## 2. Defining Functions with Equalities

`=` defines reduction rules. Functions are defined by equalities between call patterns and bodies:

```metta
; Nullary function
(= (greeting) (Hello world))
! (greeting)  ; → (Hello world)

; With specific value matching (partial function)
(= (only-a A) (Input A is accepted))
! (only-a A)  ; → (Input A is accepted)
! (only-a B)  ; → (only-a B)  [unreduced — no matching equality]

; With variable parameters
(= (duplicate $x) ($x $x))
! (duplicate A)  ; → (A A)

; Structural pattern matching
(= (swap (Pair $x $y)) (Pair $y $x))
! (swap (Pair A B))  ; → (Pair B A)

; Repeated variables in patterns
(= (check ($x $y $x)) ($x $y))
! (check (B A B))  ; → (B A) [$x=B matches both positions]
! (check (B A A))  ; → unreduced [$x can't be both B and A]
```

**Key insight**: Functions are partial by default. No matching equality → expression stays unreduced. There is no hard boundary between function and data constructor.

---

## 3. Nondeterminism

### Multiple Results

Functions can have multiple equalities producing **nondeterministic** (multiple) results:

```metta
(= (bin) 0)
(= (bin) 1)
! (bin)  ; → 0 AND 1 (two results)

; Equalities are NOT mutually exclusive:
(= (f special) caught)
(= (f $x) $x)
! (f special)  ; → caught AND special (both match)
```

### Propagation Through Functions

Nondeterministic arguments cause outer functions to be evaluated on EACH result:

```metta
(= (bin) 0)
(= (bin) 1)
(= (triple $x) ($x $x $x))

! (triple (bin))  ; → (0 0 0) and (1 1 1)
; bin is evaluated FIRST, then each result passed to triple

(= (bin2) ((bin) (bin)))
! (bin2)  ; → (0 0), (0 1), (1 0), (1 1)
; each (bin) in the body evaluates independently
```

### Free Variables in Calls

Unlike imperative languages, variables can be passed as arguments:

```metta
(= (brother Mike) Tom)
(= (brother Sam) Bob)
! (brother $x)  ; → Tom and Bob
! ((brother $x) is the brother of $x)
; → (Tom is the brother of Mike) and (Bob is the brother of Sam)
```

### superpose and collapse

```metta
; superpose: tuple → nondeterministic results
! (superpose (A B C))     ; → A, B, C

; collapse: nondeterministic results → tuple
(= (color) red)
(= (color) green)
! (collapse (color))      ; → (red green)

; Round-trip
! (let $x (collapse (color)) (superpose $x))  ; → red, green
```

### empty — Pruning Branches

```metta
(= (eq $x $x) True)
(= (eq $x $y) (empty))   ; prune non-equal branch
! (eq a b)                ; → no results (empty)
```

---

## 4. Pattern Matching with `match`

`match` searches a space for atoms matching a pattern, substituting into an output template:

```metta
(Parent Tom Bob)
(Parent Pam Bob)
(Parent Tom Liz)
(Parent Bob Ann)

! (match &self (Parent $x Bob) $x)              ; → Tom, Pam
! (match &self (Parent Tom $y) ($y is Tom's child)) ; → (Bob is Tom's child), (Liz is Tom's child)
! (match &self (Parent $x $y) ($x → $y))        ; → all parent-child pairs
```

**Composite queries** match multiple patterns simultaneously:
```metta
(= (get-sister $x)
   (match &self
     (, (Parent $y $x)
        (Parent $y $z)
        (Female $z))
     $z))
```

**Nested queries** — output of one match feeds into another:
```metta
! (match &self (Parent $x Bob)
    (match &self (Parent $x $z) $z))
; First finds parents of Bob (Tom, Pam), then finds THEIR children
```

---

## 5. Functions and Unification

**Function evaluation = equality query**: evaluating `(only-a A)` is equivalent to:
```metta
!(match &self (= (only-a A) $result) $result)
```

**Unification** matches patterns with variables on BOTH sides:
```metta
(Implies (Parent $x $y) (Child $y $x))

(= (deduce $B)
   (match &self (Implies $A $B)
          (match &self $A $B)))

! (deduce (Child $x Tom))  ; → (Child Bob Tom)
```

**`unify` function** for direct atom unification:
```metta
! (unify (parent $x Bob) (parent Tom $y) ($x $y) Fail)
; → (Tom Bob)
```

---

## 6. Recursion

### Basic Recursion
```metta
(= (length ()) 0)
(= (length (:: $x $xs)) (+ 1 (length $xs)))
! (length (:: A (:: B (:: C ()))))  ; → 3
```

### Higher-Order Functions
```metta
(= (map $f ()) ())
(= (map $f (:: $x $xs)) (:: ($f $x) (map $f $xs)))
(= (square $x) (* $x $x))
! (map square (:: 1 (:: 2 (:: 3 ()))))
; → (:: 1 (:: 4 (:: 9 ())))
```

### Conditional with `if`
```metta
(= (factorial $x)
   (if (> $x 0)
       (* $x (factorial (- $x 1)))
       1))
! (factorial 5)  ; → 120
```

`if` does NOT evaluate both branches — only the selected one (because branches have `Atom` type).

### Conditional with `case`
```metta
(= (factorial $x)
   (case $x
     ((0 1)
      ($_ (* $x (factorial (- $x 1)))))))
! (factorial 5)  ; → 120
```

### Recursive Graph Traversal
```metta
(= (predecessor $x $z) (parent $x $z))
(= (predecessor $x $z) (predecessor $x (parent $y $z)))
! (predecessor $x Lil)  ; finds all ancestors of Lil
```

### Nondeterministic Recursion
```metta
(= (bin) 0)
(= (bin) 1)
(= (gen-bin $n)
   (if (> $n 0) (:: (bin) (gen-bin (- $n 1))) ()))
! (gen-bin 3)  ; → all 8 binary strings of length 3
```

---

## 7. Type System in Practice

### Declaring Types
```metta
(: a A)                           ; atom type
(: foo (-> A B))                  ; function type
(: Cons (-> $t (List $t) (List $t))) ; parametric type

! (get-type (foo a))              ; → B
! (get-type (Cons 1 (Cons 2 Nil))) ; → (List Number)
```

### Atom Type Prevents Evaluation
```metta
; Arguments of type Atom are NOT evaluated before the function
(: swap-args (-> Atom Atom))
(= (swap-args ($op $a $b)) ($op $b $a))
! (swap-args (- 15 8))  ; → (- 8 15) → -7
; Without the Atom type, (- 15 8) would reduce to 7 first
```

This is how `if`, `match`, `case`, `quote`, and `Error` work — their unevaluated arguments are typed `Atom`.

### Using `let` to Force Evaluation
When you need to evaluate something before passing to an `Atom`-typed parameter:
```metta
! (let $x (+ 1 2) (quote $x))     ; → (quote 3)
! (let $age (age Bob)
       (match &self (= (age $other) $age) $other))
```

### Type Errors
```metta
(: foo (-> A B))
(: a A)
(: b B)
! (foo a)  ; → (foo a) [OK, no equality defined, stays unreduced]
! (foo b)  ; → (Error (foo b) BadType) [b is type B, expected A]
```

---

## 8. Working with Spaces

### Creating and Populating Spaces
```metta
! (bind! &space (new-space))
! (add-atom &space (Parent Bob Ann))
! (match &space (Parent $x $y) ($x $y))  ; → (Bob Ann)
```

### Graph Rewriting
```metta
(link A B)
(link B C)
! (match &self (link $x $y)
    (let () (remove-atom &self (link $x $y))
            (add-atom &self (link $y $x))))
```

### Dynamic Function Definition
```metta
(= (add-rule $x)
   (add-atom &self (= (foo) $x)))
! (add-rule hello)
! (foo)  ; → hello
```

---

## 9. Debugging Patterns

### trace! for Debugging
```metta
! (trace! (Debug: value is here) (+ 1 2))
; Prints "Debug: value is here" to stdout, returns 3

; Trace with expression quoting:
(: trace-eval (-> Atom Atom))
(= (trace-eval $expr)
   (let $result $expr
        (trace! (EVAL: (quote $expr) --> $result) $result)))
```

### Assertions for Testing
```metta
! (assertEqual (+ 1 2) 3)                    ; → ()
! (assertEqualToResult (bin) (0 1))           ; → ()
! (assertEqualToResult (+ 1 2) (3))           ; → () [note: wrapped in tuple]
! (assertEqualToResult (+ 1 x) ((+ 1 x)))    ; → () [unreduced expression]
```

---

## 10. Inference and Reasoning

### Forward Chaining (Conclude)
```metta
(Parent Tom Bob)
(Parent Bob Ann)
(Implies (Parent $x $y) (Child $y $x))

(= (conclude $A)
   (match &self (Implies $A $B)
          (match &self $A $B)))
! (conclude (Parent Bob $y))  ; → (Child Ann Bob)
```

### Backward Chaining (Deduce)
```metta
(= (deduce $B)
   (match &self (Implies $A $B)
          (match &self $A $B)))
! (deduce (Child $x Tom))  ; → (Child Bob Tom)
```

### Boolean Inference
```metta
(= (croaks Fritz) True)
(= (eats_flies Fritz) True)
(= (frog $x) (and (croaks $x) (eats_flies $x)))
! (if (frog $x) ($x is Frog) ($x is-not Frog))
```

### Using `empty` for Partial Knowledge
```metta
(= (green $x)
   (if (frog $x) True (empty)))
; green is True when frog is True, undefined otherwise
```
