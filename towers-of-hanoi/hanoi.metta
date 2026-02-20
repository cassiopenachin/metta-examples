; ============================================================
; Towers of Hanoi in MeTTa
; ============================================================
;
; Returns an ordered expression of (Move <disk> <from> <to>) steps.
; Uses native expressions as lists with stdlib's car-atom, cdr-atom,
; cons-atom, and size-atom. Only append needs to be defined.
;
; Algorithm:
;   To move n disks from $from to $to using $aux:
;     1. Move n-1 disks from $from to $aux (using $to as temp)
;     2. Move disk n from $from to $to
;     3. Move n-1 disks from $aux to $to (using $from as temp)

; --- append: the only list operation we need to define ---

(= (append $xs $ys)
   (if (== $xs ())
       $ys
       (let* (($h    (car-atom $xs))
              ($t    (cdr-atom $xs))
              ($rest (append $t $ys)))
         (cons-atom $h $rest))))

; --- Hanoi solver ---

(= (hanoi $n $from $to $aux)
   (if (> $n 0)
       (let* (($n1    (- $n 1))
              ($first (hanoi $n1 $from $aux $to))
              ($last  (hanoi $n1 $aux $to $from)))
         (append $first (cons-atom (Move $n $from $to) $last)))
       ()))

; ============================================================
; Tests
; ============================================================

; --- Test 1: Single disk ---
!(assertEqual
   (hanoi 1 A C B)
   ((Move 1 A C)))

; --- Test 2: Two disks (exact sequence) ---
!(assertEqual
   (hanoi 2 A C B)
   ((Move 1 A B) (Move 2 A C) (Move 1 B C)))

; --- Test 3: Three disks (exact 7-move sequence) ---
!(assertEqual
   (hanoi 3 A C B)
   ((Move 1 A C) (Move 2 A B) (Move 1 C B)
    (Move 3 A C)
    (Move 1 B A) (Move 2 B C) (Move 1 A C)))

; --- Test 4: Move counts follow 2^n - 1 ---
!(assertEqual (let $m (hanoi 1 A C B) (size-atom $m)) 1)
!(assertEqual (let $m (hanoi 2 A C B) (size-atom $m)) 3)
!(assertEqual (let $m (hanoi 3 A C B) (size-atom $m)) 7)
!(assertEqual (let $m (hanoi 4 A C B) (size-atom $m)) 15)

; --- Display the 3-disk solution ---
!(println! "Solution for 3 disks:")
!(hanoi 3 A C B)
