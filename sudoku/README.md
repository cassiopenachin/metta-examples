# Sudoku Solver

A pure-MeTTa Sudoku solver using constraint propagation and backtracking search.

## Running

```bash
# Solve the built-in puzzles and print results
metta sudoku/sudoku.metta

# Run unit and integration tests
metta sudoku/test-sudoku.metta

# Run benchmark (easy + medium + hard, timing markers)
time metta sudoku/benchmark.metta
```

## Algorithm

### Grid representation

The grid is a flat 81-element expression where each element is an expression of
**candidate digits** for that cell. Cell index = `row × 9 + col` (0–80).

```
((1 2 3 4 5 6 7 8 9)   ; cell 0: all digits still possible
 (1 2 3 4 5 6 7 8 9)   ; cell 1
 (5)                   ; cell 2: solved — must be 5
 ...)
```

Given digits are initialised as singletons `(d)`; empty cells as `(1 2 3 4 5 6 7 8 9)`.

### Constraint propagation

Each pass (implemented with `map-atom` over all 81 indices) rebuilds the grid by
subtracting the solved-peer digits from every unsolved cell:

```
reduce-cell grid i =
  if cell[i] is a singleton: return unchanged
  else: return cell[i] - {d | peer p of i has cell[p] = (d)}
```

Passes repeat until the unsolved count stops decreasing (Jacobi-style fixpoint).
This is sound but incomplete: it only implements **naked singles** (a cell forced
when its only remaining candidate is eliminated from peers). It does not implement
hidden singles, naked pairs, or other advanced techniques.

### Search with MRV

When propagation reaches a fixpoint with unsolved cells remaining, search takes over:

1. Pick the unsolved cell with the **fewest remaining candidates** (Minimum Remaining
   Values heuristic).
2. Try each candidate digit via `(superpose cell)` — MeTTa's built-in
   nondeterminism handles branching.
3. Set the cell to that digit, re-propagate to fixpoint, check validity
   (`is-valid` returns False if any cell has 0 candidates).
4. If invalid, prune the branch with `(empty)`. Otherwise recurse.

## Performance Optimisations

### 1. Precomputed units and peers

At load time, `units-of $i` (row, column, 3×3 box) and `peers-of $i` (all 20
cells sharing a unit) are computed for every cell and added to the knowledge
space as facts:

```metta
!(let* (($r (superpose (0 1 2 3 4 5 6 7 8)))
        ($c (superpose (0 1 2 3 4 5 6 7 8)))
        ($i (+ (* $r 9) $c))
        ($p (compute-peers $i)))
   (add-atom &self (= (peers-of $i) $p)))
```

Peer lookup during solving is then a single fact retrieval rather than a
set-union computation. This precomputation takes ~24 s in metta-py (interpreted).

### 2. Map-based propagation (no `set-at` per cell)

A naive approach would call `set-at` for every cell updated in each pass —
O(81) list traversals per cell, O(81²) per full pass. Instead, `cleanup-pass`
uses `map-atom` over the precomputed index list, rebuilding the entire grid in
one traversal:

```metta
(= (cleanup-pass $grid)
   (let $indices (range81)
     (map-atom $indices $i (reduce-cell $grid $i))))
```

### 3. Hardcoded `range81`

The 0–80 index list is hardcoded rather than generated at runtime with
`collapse`/`superpose`. The nested-superpose approach produced the correct
indices in testing but relied on an implementation-specific ordering (inner
superpose reversed). The hardcoded list is explicit and portable:

```metta
(= (range81)
   (0 1 2 3 4 5 6 7 8 9 10 11 ... 80))
```

## Benchmark Results

Run with `metta-py` (interpreted Python backend) on an Apple M-series Mac.

| Puzzle | Empty cells | Method | Wall time |
|--------|-------------|--------|-----------|
| Easy | 5 | Propagation only (1 pass) | ~5 s solve / ~29 s total¹ |
| Medium | 49 | Propagation only (multi-pass) | ~3 min |
| Hard (Inkala 2010) | 58 | Requires backtracking | ✗ no solution returned² |

¹ Total includes ~24 s precomputation of units/peers. The precomputation is a
one-time cost per process; in a multi-puzzle session it is paid once.

² Batch propagation cannot reduce any cell on a 23-clue puzzle (no cell is
directly forced by naked singles from the givens). All 58 cells remain unsolved
after initial propagation, requiring deep recursive search. The metta-py
interpreter likely hits Python's default recursion limit during backtracking,
returning empty for all branches. A fix would require cascading propagation
(so each guess triggers a chain of deductions, reducing search depth) or
raising `sys.setrecursionlimit` in a wrapper script.

### Comparison with `sudoku-n-by-n` — easy puzzle

| Solver | Architecture | Easy puzzle (5 empty cells) |
|--------|-------------|------------------------------|
| This solver | Batch (Jacobi) propagation | ~29 s |
| `sudoku-n-by-n` | Cascading propagation + hidden singles | ~21 min 43 s |

The ~45× gap is not primarily algorithmic — `sudoku-n-by-n` is architecturally
more sophisticated. The overhead comes from its iteration structure: 76 given
digits are fed as singletons through `sort-singleton-list` (O(76 × 9) recursive
steps) and then through `transpose-board` / `transpose-block-board`, which
requires pattern-matching against 81-variable row-of-rows expressions on every
iteration. Our flat-list `map-atom`/`foldl-atom` approach sidesteps all of that.

The comparison is expected to reverse for hard puzzles that require search:
`sudoku-n-by-n`'s cascading propagation detects contradictions much earlier,
keeping the search tree small, whereas our batch approach cannot propagate
through guess-triggered chains.

## Files

| File | Purpose |
|------|---------|
| `sudoku.metta` | Solver + two built-in puzzles (easy, medium) + demo output |
| `test-sudoku.metta` | Unit tests (div, set-at, gen-row-unit, unsolved-count) and integration tests |
| `benchmark.metta` | Three puzzle definitions (easy, medium, hard) with timing markers |
