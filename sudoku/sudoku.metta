;; ============================================================
;; Sudoku Solver — Constraint Propagation + Search in Pure MeTTa
;; ============================================================
;;
;; Grid: Expression of 81 cells, each cell is an expression of
;; possible digits.  Cell index = row*9 + col (0-80).
;;   ((1 2 3 4 5 6 7 8 9) (1 2 3 4 5 6 7 8 9) (5) ...)
;; Solved cell: (5)    Unconstrained: (1 2 3 4 5 6 7 8 9)
;;
;; Algorithm:
;;   1. Build grid with givens pre-set, empties as (1..9)
;;   2. Iterative batch propagation: each pass rebuilds the entire
;;      grid via map-atom, subtracting solved-peer digits from each
;;      cell.  Repeat until fixpoint (Jacobi-style iteration).
;;   3. Search with MRV heuristic: pick the cell with fewest
;;      possibilities, try each digit via (superpose $cell).
;;      Each branch sets the digit and re-propagates.
;;      Failed branches return (empty) and are pruned.
;;
;; Performance note: metta-py is interpreted and slow for iterative
;; computation.  The map-based propagation avoids O(81) set-at per
;; cell update.  Easy puzzles (solvable by propagation alone) run
;; in seconds; harder ones requiring search take longer.

;; ---- Integer division ----
(= (div $a $b) (if (< $a $b) 0 (+ 1 (div (- $a $b) $b))))

;; ---- Unit generation (rows, columns, 3x3 boxes) ----

(= (gen-row-unit $r)
   (collapse (let $c (superpose (0 1 2 3 4 5 6 7 8))
               (+ (* $r 9) $c))))

(= (gen-col-unit $c)
   (collapse (let $r (superpose (0 1 2 3 4 5 6 7 8))
               (+ (* $r 9) $c))))

(= (gen-box-unit $b)
   (let* (($r0 (* (div $b 3) 3))
          ($c0 (* (% $b 3) 3)))
     (collapse (let* (($dr (superpose (0 1 2)))
                      ($dc (superpose (0 1 2))))
                 (+ (* (+ $r0 $dr) 9) (+ $c0 $dc))))))

(= (units-of-cell $i)
   (let* (($r (div $i 9))
          ($c (% $i 9))
          ($b (+ (* (div $r 3) 3) (div $c 3)))
          ($ru (gen-row-unit $r))
          ($cu (gen-col-unit $c))
          ($bu (gen-box-unit $b)))
     ($ru $cu $bu)))

;; ---- Precompute units for all 81 cells ----
!(let* (($r (superpose (0 1 2 3 4 5 6 7 8)))
        ($c (superpose (0 1 2 3 4 5 6 7 8)))
        ($i (+ (* $r 9) $c))
        ($units (units-of-cell $i)))
   (add-atom &self (= (units-of $i) $units)))

;; ---- Precompute peers for all 81 cells ----
;; Peers = all cells sharing a unit, minus self.
;; Pre-evaluating avoids repeated union/unique/subtraction during solving.
(= (compute-peers $i)
   (let ($u1 $u2 $u3) (units-of-cell $i)
     (let* (($u23   (union-atom $u2 $u3))
            ($all   (union-atom $u1 $u23))
            ($uniq  (unique-atom $all))
            ($peers (subtraction-atom $uniq ($i))))
       $peers)))

!(let* (($r (superpose (0 1 2 3 4 5 6 7 8)))
        ($c (superpose (0 1 2 3 4 5 6 7 8)))
        ($i (+ (* $r 9) $c))
        ($p (compute-peers $i)))
   (add-atom &self (= (peers-of $i) $p)))

;; ---- Helpers ----

;; Hardcoded to avoid collapse/superpose ordering uncertainty.
;; (collapse with nested superpose produced the right order in testing,
;; but the reversed-inner-column trick is fragile and hard to reason about.)
(= (range81)
   (0 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17
    18 19 20 21 22 23 24 25 26 27 28 29 30 31 32 33 34 35
    36 37 38 39 40 41 42 43 44 45 46 47 48 49 50 51 52 53
    54 55 56 57 58 59 60 61 62 63 64 65 66 67 68 69 70 71
    72 73 74 75 76 77 78 79 80))

;; Replace cell at index $i with $val
(= (set-at $grid $i $val) (set-at-helper $grid $i $val 0))
(= (set-at-helper $grid $i $val $idx)
   (if-decons-expr $grid $head $tail
     (if (== $idx $i)
       (cons-atom $val $tail)
       (let $rest (set-at-helper $tail $i $val (+ $idx 1))
         (cons-atom $head $rest)))
     ()))

;; Build grid: 0 → (1..9), N → (N)
(= (init-cell $d) (if (== $d 0) (1 2 3 4 5 6 7 8 9) ($d)))
(= (build-grid $puzzle) (map-atom $puzzle $x (init-cell $x)))

;; Count unsolved cells
(= (unsolved-count $grid)
   (foldl-atom $grid 0 $acc $cell
     (if (> (size-atom $cell) 1) (+ $acc 1) $acc)))

;; Check if grid is valid (no empty possibility sets)
(= (is-valid $grid)
   (foldl-atom $grid True $acc $cell
     (and $acc (> (size-atom $cell) 0))))

;; MRV: find cell index with fewest possibilities > 1
(= (find-min-cell $grid)
   (let ($bi $_ $_)
     (foldl-atom $grid (-1 10 0) $acc $cell
       (let ($ai $as $ci) $acc
         (let $cs (size-atom $cell)
           (if (and (> $cs 1) (< $cs $as))
             ($ci $cs (+ $ci 1))
             ($ai $as (+ $ci 1))))))
     $bi))

;; ---- Batch Propagation (map-based, no set-at) ----

;; Collect digits from all solved peers of cell $i
(= (collect-peer-digits $grid $i)
   (let $peers (peers-of $i)
     (foldl-atom $peers () $acc $p
       (let $cell (index-atom $grid $p)
         (if (== (size-atom $cell) 1)
           (union-atom $acc $cell)
           $acc)))))

;; Compute reduced possibilities for one cell
(= (reduce-cell $grid $i)
   (let $cell (index-atom $grid $i)
     (if (== (size-atom $cell) 1) $cell
       (let $conflicts (collect-peer-digits $grid $i)
         (subtraction-atom $cell $conflicts)))))

;; One cleanup pass: rebuild entire grid via map-atom (no set-at)
(= (cleanup-pass $grid)
   (let $indices (range81)
     (map-atom $indices $i (reduce-cell $grid $i))))

;; Iterate cleanup until fixpoint
(= (propagate $grid $prev-unsolved)
   (let* (($grid2 (cleanup-pass $grid))
          ($u (unsolved-count $grid2)))
     (if (or (== $u 0) (== $u $prev-unsolved))
       $grid2
       (propagate $grid2 $u))))

;; ---- Search ----

;; Search: pick min-cell, try each digit, propagate, recurse.
;; (superpose $cell) provides nondeterministic backtracking.
(= (search $grid)
   (let $u (unsolved-count $grid)
     (if (== $u 0) $grid
       (let* (($s    (find-min-cell $grid))
              ($cell (index-atom $grid $s))
              ($d    (superpose $cell))
              ($grid2 (set-at $grid $s ($d)))
              ($grid3 (propagate $grid2 $u)))
         (if (not (is-valid $grid3))
           (empty)
           (search $grid3))))))

;; ---- Solve pipeline ----

(= (solve $puzzle)
   (let* (($grid  (build-grid $puzzle))
          ($grid2 (propagate $grid 81)))
     (search $grid2)))

;; ---- Pretty printer ----

(= (grid-to-digits $grid)
   (map-atom $grid $cell (car-atom $cell)))

(= (print-sudoku-row $digits $r)
   (let* (($b  (* $r 9))
          ($d0 (index-atom $digits $b))
          ($d1 (index-atom $digits (+ $b 1)))
          ($d2 (index-atom $digits (+ $b 2)))
          ($d3 (index-atom $digits (+ $b 3)))
          ($d4 (index-atom $digits (+ $b 4)))
          ($d5 (index-atom $digits (+ $b 5)))
          ($d6 (index-atom $digits (+ $b 6)))
          ($d7 (index-atom $digits (+ $b 7)))
          ($d8 (index-atom $digits (+ $b 8))))
     (println! (format-args " {} {} {} | {} {} {} | {} {} {}"
       ($d0 $d1 $d2 $d3 $d4 $d5 $d6 $d7 $d8)))))

;; print-grid and print-sudoku-row use unrolled let* chains rather than
;; collapse/superpose or for-each-in-atom because the MeTTa spec does not
;; guarantee evaluation order for those constructs.  The unrolled form is
;; sequentially ordered by construction, ensuring rows print top-to-bottom.
(= (print-grid $grid)
   (let* (($d (grid-to-digits $grid))
          (() (print-sudoku-row $d 0))
          (() (print-sudoku-row $d 1))
          (() (print-sudoku-row $d 2))
          (() (println! " ------+-------+------"))
          (() (print-sudoku-row $d 3))
          (() (print-sudoku-row $d 4))
          (() (print-sudoku-row $d 5))
          (() (println! " ------+-------+------"))
          (() (print-sudoku-row $d 6))
          (() (print-sudoku-row $d 7))
          (() (print-sudoku-row $d 8)))
     Done))

;; ---- Puzzles ----

;; Easy: 5 empty cells — solvable by one propagation pass
(= (puzzle-easy)
   (0 8 3 9 2 1 6 5 7
    9 0 7 3 4 5 8 2 1
    2 5 0 8 7 6 4 9 3
    5 4 8 1 3 2 9 7 6
    7 2 9 5 0 4 1 3 8
    1 3 6 7 9 8 2 4 5
    3 7 2 6 8 9 5 1 4
    8 1 4 2 5 3 7 6 9
    6 9 5 4 1 7 3 8 0))

;; Medium: 49 empty cells — requires multiple propagation passes
;; 0 0 3 | 0 2 0 | 6 0 0
;; 9 0 0 | 3 0 5 | 0 0 1
;; 0 0 1 | 8 0 6 | 4 0 0
;; ------+-------+------
;; 0 0 8 | 1 0 2 | 9 0 0
;; 7 0 0 | 0 0 0 | 0 0 8
;; 0 0 6 | 7 0 8 | 2 0 0
;; ------+-------+------
;; 0 0 2 | 6 0 9 | 5 0 0
;; 8 0 0 | 2 0 3 | 0 0 9
;; 0 0 5 | 0 1 0 | 3 0 0
(= (puzzle-medium)
   (0 0 3 0 2 0 6 0 0
    9 0 0 3 0 5 0 0 1
    0 0 1 8 0 6 4 0 0
    0 0 8 1 0 2 9 0 0
    7 0 0 0 0 0 0 0 8
    0 0 6 7 0 8 2 0 0
    0 0 2 6 0 9 5 0 0
    8 0 0 2 0 3 0 0 9
    0 0 5 0 1 0 3 0 0))

;; ---- Run: easy puzzle ----
!(println! "=== Easy puzzle (5 empty cells) ===")
!(let* (($solution (solve (puzzle-easy)))
        (() (print-grid $solution))
        ($u (unsolved-count $solution)))
   $u)

;; ---- Run: medium puzzle ----
!(println! "=== Medium puzzle (49 empty cells) ===")
!(let* (($solution (solve (puzzle-medium)))
        (() (print-grid $solution))
        ($u (unsolved-count $solution)))
   $u)
