; M07 typing: function arrow type
(: incr (-> Number Number))
(= (incr $x) (+ $x 1))
!(get-type incr)
!(incr 4)
