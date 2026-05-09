; M08 modules: self-reference (cycle) terminates by lattice fixpoint
(= (loop $n) (if (== $n 0) "done" (loop (- $n 1))))
!(loop 5)
