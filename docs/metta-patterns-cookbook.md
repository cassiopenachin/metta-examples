# MeTTa Patterns Cookbook

Common idioms and patterns for MeTTa programming, extracted from tutorials and examples.

---

## Defining Facts and Rules

### Knowledge Base Facts
```metta
; Simple relation facts
(Parent Tom Bob)
(Parent Pam Bob)
(Female Pam)
(Male Tom)

; Query facts
! (match &self (Parent $x Bob) $x)  ; → Tom, Pam
```

### Function Definitions
```metta
; Simple function
(= (square $x) (* $x $x))

; Multi-case function (pattern matching)
(= (length ()) 0)
(= (length (:: $x $xs)) (+ 1 (length $xs)))

; Partial function (only defined for some inputs)
(= (only-positive $x) (if (> $x 0) $x (empty)))
```

### Type-Safe Functions
```metta
(: square (-> Number Number))
(= (square $x) (* $x $x))

; Parametric type
(: first (-> (List $t) $t))
(= (first (Cons $x $xs)) $x)
```

---

## Nondeterministic Patterns

### Generator Function
```metta
(= (bin) 0)
(= (bin) 1)
! (bin)  ; → 0, 1

; Generate all binary strings of length n
(= (gen-bin $n)
   (if (> $n 0)
       (:: (bin) (gen-bin (- $n 1)))
       ()))
! (gen-bin 3)  ; → all 8 combinations
```

### Map Over Nondeterministic Results
```metta
; superpose acts like a set to map over
! (+ 2 (superpose (3 4 5)))  ; → 5, 6, 7
```

### Filter with empty
```metta
(= (positive $x) (if (> $x 0) $x (empty)))
! (positive (superpose (-1 2 -3 4)))  ; → 2, 4
```

### Pruning a Search Tree with empty

The same `(empty)` mechanism that filters flat lists also prunes recursive search trees.
When a nondeterministic branch fails a validity check, returning `(empty)` abandons that
branch entirely — the runtime backtracks to the next `superpose` alternative.

```metta
;; Backtracking search: try each candidate digit, propagate constraints,
;; prune invalid branches, recurse on remaining unsolved cells.
(= (search $grid)
   (let $u (unsolved-count $grid)
     (if (== $u 0) $grid                      ; solved — return it
       (let* (($cell  (best-candidates $grid)) ; e.g. (3 7 9)
              ($d     (superpose $cell))        ; try each: 3, 7, 9
              ($grid2 (assign-and-propagate $grid $d)))
         (if (not (is-valid $grid2))
           (empty)                              ; ← prune this branch
           (search $grid2))))))                 ; recurse on remaining
```

This differs from the filter idiom in that `(empty)` is inside a recursive call:
the runtime unwinds the entire branch back to the most recent `superpose`, not just
one level. See `sudoku/sudoku.metta` for the full working version.

### Collect Results
```metta
(= (color) red)
(= (color) green)
(= (color) blue)

! (collapse (color))       ; → (red green blue) [one tuple]
! (size-atom (collapse (color)))  ; → 3
```

---

## Control Flow Patterns

### If-Then-Else
```metta
(= (abs $x) (if (< $x 0) (* -1 $x) $x))
```

### Case / Pattern Match
```metta
(= (describe $x)
   (case $x
     ((0 "zero")
      (1 "one")
      ($_ "other"))))
```

### Case on Match Results
```metta
(= (lookup $key)
   (case (match &self ($key $val) $val)
     ((Empty "not found")
      ($v $v))))
```

### Sequential Side Effects with let
```metta
; Chain side-effect operations with unit matching
(= (add-and-print $atom)
   (let () (add-atom &self $atom)
           (println! (Added: $atom))))
```

### Sequential Side Effects with let*
```metta
(= (transfer $from $to $amount)
   (let* (($balance (get-balance $from))
          (()       (remove-atom &self (balance $from $balance)))
          (()       (add-atom &self (balance $from (- $balance $amount))))
          (()       (println! (Transferred $amount))))
         Done))
```

---

## Knowledge Graph Patterns

### Querying Relations
```metta
(Parent Tom Bob)
(Parent Bob Ann)

; Direct query
! (match &self (Parent Tom $child) $child)

; Chained query (grandchildren)
! (match &self (Parent Tom $child)
    (match &self (Parent $child $grandchild) $grandchild))
```

### Composite Queries
```metta
; Multiple conditions joined with ','
! (match &self
    (, (Parent $p $child)
       (Female $child))
    ($p has-daughter $child))
```

### Transitive Closure
```metta
(= (ancestor $x $y) (match &self (Parent $x $y) $x))
(= (ancestor $x $z)
   (match &self (Parent $x $y)
          (ancestor $x $z)))  ; WRONG — doesn't chain properly

; Correct version using functional composition:
(= (parent-of $y) (match &self (Parent $x $y) $x))
(= (ancestor-of $y) (parent-of $y))
(= (ancestor-of $y) (ancestor-of (parent-of $y)))
```

### Rule-Based Inference
```metta
(Implies (Parent $x $y) (Child $y $x))
(Implies (Parent $x $y) (Ancestor $x $y))

(= (infer $conclusion)
   (match &self (Implies $premise $conclusion)
          (match &self $premise $conclusion)))

! (infer (Child $x Tom))
```

---

## Data Structure Patterns

### Custom List with Constructors
```metta
(: Nil (List $t))
(: Cons (-> $t (List $t) (List $t)))

; Example list
(Cons 1 (Cons 2 (Cons 3 Nil)))

; Map over list
(= (map $f Nil) Nil)
(= (map $f (Cons $x $xs)) (Cons ($f $x) (map $f $xs)))
```

### Using Built-in Expressions as Lists
```metta
; car/cdr style with stdlib operations
! (car-atom (1 2 3))    ; → 1
! (cdr-atom (1 2 3))    ; → (2 3)
! (cons-atom 0 (1 2 3)) ; → (0 1 2 3)

; Note: car-atom/cdr-atom/cons-atom expect Atom-typed args
; Use let to evaluate before passing:
! (let $tail (cdr-atom (1 2 3))
       (cons-atom 0 $tail))  ; → (0 2 3)
```

### Peano Numbers
```metta
(: Z Nat)
(: S (-> Nat Nat))
(= (Greater (S $x) Z) True)
(= (Greater Z $x) False)
(= (Greater (S $x) (S $y)) (Greater $x $y))
```

---

## Space Manipulation Patterns

### Dynamic Knowledge Base
```metta
; Add facts at runtime
! (add-atom &self (Color sky blue))
! (match &self (Color sky $c) $c)  ; → blue

; Remove facts
! (remove-atom &self (Color sky blue))
```

### Separate Spaces for Modularity
```metta
! (bind! &kb (new-space))
! (add-atom &kb (fact A))
! (add-atom &kb (fact B))
! (match &kb (fact $x) $x)  ; → A, B
! (match &self (fact $x) $x)  ; → nothing (different space)
```

### Graph Rewriting
```metta
; Reverse all links in cycles
! (match &self (, (link $x $y) (link $y $z) (link $z $x))
    (let () (remove-atom &self (link $x $y))
            (add-atom &self (link $y $x))))
```

### Load-Time Precomputation with add-atom &self

Use a top-level `!` expression with `superpose` and `add-atom &self` to precompute
facts at load time. This is MeTTa's equivalent of memoization or compile-time constants —
expensive derivations run once and their results are stored as facts for O(1) lookup.

```metta
;; Precompute peer cells for all 81 Sudoku positions at load time.
;; After this runs, (peers-of 0), (peers-of 1), … are instant lookups.
!(let* (($r (superpose (0 1 2 3 4 5 6 7 8)))
        ($c (superpose (0 1 2 3 4 5 6 7 8)))
        ($i (+ (* $r 9) $c))
        ($p (compute-peers $i)))
   (add-atom &self (= (peers-of $i) $p)))

;; Now (peers-of 0) immediately returns the precomputed peer list
;; instead of recomputing it every time.
```

The `superpose` generates all 81 combinations nondeterministically, and each branch
executes `add-atom &self` to insert one fact. Because this is at the top level (prefixed
with `!`), it runs once during file loading. See `sudoku/sudoku.metta` for the full example.

---

## Debugging Patterns

### Trace Function Calls
```metta
(= (traced-foo $x)
   (let $r (foo $x)
        (trace! (quote (foo $x = $r)) $r)))
```

### Trace with Quote (prevents infinite loops)
```metta
(= (add-bin $x)
   (let $r (+ $x 1)
        (trace! (quote ((add-bin $x) is $r)) $r)))
```

### Test Nondeterministic Functions
```metta
(= (bin) 0)
(= (bin) 1)
! (assertEqualToResult (bin) (0 1))

; For comparing with another nondeterministic result:
! (assertEqual
    (match &self (= (color) $x) $x)
    (superpose (green yellow)))
```

---

## Python Interop Patterns

### Running MeTTa from Python
```python
from hyperon import MeTTa
metta = MeTTa()
metta.run('''
    (= (square $x) (* $x $x))
''')
result = metta.run('! (square 5)')
print(result)  # [[25]]
```

### Creating Atoms in Python
```python
from hyperon import S, V, E, MeTTa
# S=Symbol, V=Variable, E=Expression
expr = E(S('Parent'), V('x'), S('Bob'))  # (Parent $x Bob)
metta.space().query(expr)  # [{ $x <- Tom }, { $x <- Pam }]
```

### Using Python Libraries in MeTTa
```metta
! (bind! abs (py-atom numpy.absolute))
! (abs -5)  ; → 5

! (bind! np (py-atom numpy))
! ((py-dot np random.randint) 0 100)
```

---

## Anti-Patterns to Avoid

### Don't: Evaluate inside match patterns
```metta
; BAD: (+ 20 14) won't be evaluated inside match pattern
! (match &self ($who is (+ 20 14) years old) $who)  ; fails

; GOOD: Use let to evaluate first
! (let $age (+ 20 14)
    (match &self ($who is $age years old) $who))
```

### Don't: Expect superpose inside collapse to work
```metta
; BAD: collapse won't see superpose as its argument
! (collapse (superpose (1 2 3)))  ; each item collapses separately

; GOOD: Use let for round-trips
! (let $x (collapse (my-func)) (superpose $x))
```

### Don't: Create new-space in an equality (creates fresh each call)
```metta
; BAD:
(= (get-space) (new-space))  ; creates new space every call

; GOOD:
! (add-reduct &self (= (get-space) (new-space)))
; or
! (bind! &space (new-space))
```

### Don't: Forget that == evaluates both sides
```metta
; == evaluates: (== (+ 1 2) 3) → True
; For structural comparison without evaluation, use unify or =alpha
```

### Don't: Pass unevaluated calls directly to assertEqual
```metta
; BAD: assertEqual has Atom-typed parameters, so arguments are NOT evaluated.
; (gen-row-unit 0) is never called — size-atom sees the 2-element expression.
! (assertEqual (size-atom (gen-row-unit 0)) 9)  ; silently wrong

; GOOD: Use let to force evaluation before passing to assertEqual.
! (let $row (gen-row-unit 0)
    (assertEqual (size-atom $row) 9))
```
This applies to all `assert*` functions (`assertEqual`, `assertEqualToResult`, etc.) —
their parameters have type `Atom`, which prevents evaluation. Always `let`-bind
computed values before passing them in.

### Don't: Rely on the order of collapse/superpose results
```metta
; BAD: Assumes collapse preserves the superpose order.
; In metta-py the inner superpose may reverse or reorder.
! (collapse (let $c (superpose (0 1 2 3 4 5 6 7 8))
              (do-something $c)))  ; order not guaranteed

; GOOD: Hardcode explicit sequences when order matters.
(= (range9) (0 1 2 3 4 5 6 7 8))
! (map-atom (range9) $c (do-something $c))
```
The MeTTa spec treats nondeterministic results as unordered sets.
Use `collapse` results only when order doesn't matter (set operations,
counting, validity checks). For ordered processing, use explicit tuples
with `map-atom` or `foldl-atom`.

### Don't: Use path separators in import! module names
```metta
; BAD: Slashes in module names — these fail silently or with cryptic errors.
! (import! &self ../shared/utils)
! (import! &self subdir/helpers)

; GOOD: Bare name, same directory only.
! (import! &self utils)
```
`import!` resolves bare module names in the same directory as the importing file.
For multi-file projects, co-locate modules in a single directory or inline definitions.

### Don't: Use superpose or collapse for ordered side effects
```metta
; BAD: Driving println! via collapse/superpose — output order not guaranteed.
! (collapse (let $r (superpose (row1 row2 row3))
              (println! $r)))  ; may print in any order

; GOOD: Unrolled let* chain — sequentially ordered by construction.
! (let* ((() (println! "row 1"))
         (() (println! "row 2"))
         (() (println! "row 3")))
    Done)
```
`let*` evaluates each binding strictly left-to-right, top-to-bottom.
Binding to `()` discards the result while preserving order. This is
the reliable way to sequence side effects in MeTTa.
