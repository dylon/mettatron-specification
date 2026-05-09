; M18: JIT bail test
; Deep recursion that triggers JIT runtime stack-overflow detection.
; T2/T3 must demote to T0; user observation must be identical.
(= (count-down $n)
   (if (== $n 0)
       done
       (count-down (- $n 1))))
!(count-down 1000)
