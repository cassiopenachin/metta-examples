# Towers of Hanoi

A pure-MeTTa implementation of the classic Towers of Hanoi puzzle.

## Running

```bash
metta towers-of-hanoi/hanoi.metta
```

## Algorithm

The standard recursive decomposition: to move `n` disks from peg `from` to peg
`to` using peg `aux` as a temporary:

1. Move `n-1` disks from `from` → `aux` (using `to` as temporary)
2. Move disk `n` from `from` → `to`
3. Move `n-1` disks from `aux` → `to` (using `from` as temporary)

Base case: 0 disks → empty move sequence.

```metta
(= (hanoi $n $from $to $aux)
   (if (> $n 0)
       (let* (($n1    (- $n 1))
              ($first (hanoi $n1 $from $aux $to))
              ($last  (hanoi $n1 $aux $to $from)))
         (append $first (cons-atom (Move $n $from $to) $last)))
       ()))
```

The result is an ordered expression of `(Move <disk> <from> <to>)` steps.
For `n` disks the sequence has exactly `2ⁿ − 1` moves.

The only list operation not in the MeTTa standard library is `append`, which
is defined locally using `car-atom`, `cdr-atom`, and `cons-atom`.

## Example output (3 disks, A → C using B)

```
(Move 1 A C)
(Move 2 A B)
(Move 1 C B)
(Move 3 A C)
(Move 1 B A)
(Move 2 B C)
(Move 1 A C)
```

## Tests

The file includes four `assertEqual` assertions:

- Exact move sequences for 1, 2, and 3 disks
- Move counts follow `2ⁿ − 1` for n = 1, 2, 3, 4
