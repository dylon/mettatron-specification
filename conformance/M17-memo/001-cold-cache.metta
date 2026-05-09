; M17: memo cold-cache test
; Note: new-memo requires a name argument (arity 1+), and memo is arity-2:
; (memo memo-table expr) — NOT 3-arg as earlier draft claimed.
(= (slow-func $x) (* $x $x))
!(let $h (new-memo my-memo) (memo $h (slow-func 5)))
