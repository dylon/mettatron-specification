; M06 interpreter: nested function calls preserve operand stack
(= (double $x) (+ $x $x))
(= (triple $x) (* $x 3))
!(double (triple 4))
