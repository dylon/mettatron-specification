; M02 parsing: nested expressions
!(+ (+ 1 2) (* 3 4))
!(+ (* (+ 1 2) 3) 4)
!((((+ 1 2))))
