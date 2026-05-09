; M08 modules: private symbol behavior (no export marker)
(= (private-helper $x) (+ $x 7))
(= (public-fn $x) (private-helper (* $x 2)))
!(public-fn 3)
