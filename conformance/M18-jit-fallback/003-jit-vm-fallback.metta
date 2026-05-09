; M18 jit: complex pattern falls back to VM
(= (rec $n) (if (== $n 0) 0 (+ $n (rec (- $n 1)))))
!(rec 5)
