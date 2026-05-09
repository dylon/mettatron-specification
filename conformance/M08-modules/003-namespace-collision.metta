; M08 modules: same name in different namespaces are distinct
(= (mod-a:square $x) (* $x $x))
(= (mod-b:square $x) (+ $x 100))
!(mod-a:square 4)
!(mod-b:square 4)
