; M16: tier-consistency for Ext-3 (Empty annihilation via (empty) call form).
; Note: must use (empty) function call, not literal Empty symbol.
; This test must produce identical observation under T0, T1.
; T2 and T3 demote to T1; the demotion is transparent (R.5).
!(+ (empty) 5)
!(+ 5 (empty))
!(+ (empty) (empty))
