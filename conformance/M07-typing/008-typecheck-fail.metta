; M07 typing: badly-typed application produces BadType (HE) / Error (PT)
(: g (-> Number Number))
(= (g $x) (+ $x 1))
!(g "string-not-a-number")
