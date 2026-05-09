; M07 typing: type-check returns Unit on well-typed expressions
(: f (-> Number Number))
(= (f $x) (* $x 2))
!(f 3)
