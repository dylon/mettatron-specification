; M06 interpreter: rule definitions then evaluation
(= (square $n) (* $n $n))
(= (cube $n) (* $n (square $n)))
!(square 4)
!(cube 3)
